"""Small, deterministic RAN planning model. All lengths are normalized.

Each quadrature point represents the same area. Its demand is measured in
Mbit/s, not in number of users. Only the standard library is needed.
"""
from dataclasses import dataclass
from math import exp, fsum, hypot, log2
from random import Random

# Fictional layout. No file reader, coordinates from a deployment, or traces.
SITES = ((.17, .18), (.47, .12), (.82, .25), (.25, .48),
         (.58, .54), (.16, .83), (.53, .88), (.87, .78))
ALL = tuple(range(len(SITES)))
SLOTS = (.28, .70, 1., .48)
GRID = 20
BANDWIDTH = 12.0   # MHz
NOISE = .08        # in units of path gain at reference distance
GAIN = 3.0         # desired beam gain in a scalar link budget
THRESHOLD = 3.0    # linear SINR
TOL = 1e-9


def geometry():
    """Sample square pixels at their centres. Freeze demand across designs."""
    for r in range(GRID):
        for c in range(GRID):
            x, y = (c + .5) / GRID, (r + .5) / GRID
            hotspot = exp(-((x - .62)**2 + (y - .38)**2) / .025)
            demand = (86 + 420 * hotspot) / GRID**2
            gains = tuple((.23 / hypot(.06, x-u, y-v))**3.4 for u, v in SITES)
            yield (x, y), demand, gains


PIXELS = tuple(geometry())


@dataclass(frozen=True)
class Snapshot:
    sites: tuple
    activity: tuple
    offered: tuple
    coverage: float
    edge: float
    stable: bool
    residual: float
    iterations: int
    owner: tuple
    rates: tuple
    sinr: tuple
    intensity: float


def quantile(values, weights, p):
    """Generalized inverse of the demand-weighted empirical CDF."""
    target = p * fsum(weights)
    cumulative = 0.0
    for value, weight in sorted(zip(values, weights)):
        cumulative += weight
        if cumulative >= target:
            return value
    return max(values)


def solve(sites=ALL, intensity=1.0):
    """Solve activity at one instant and retain uncapped work for stability."""
    sites = tuple(sorted(sites))
    if not sites or len(set(sites)) != len(sites) or not set(sites) <= set(ALL):
        raise ValueError('Specify a nonempty subset of site indices.')
    if not 0 < intensity < float('inf'):
        raise ValueError('Demand multiplier must be finite and positive.')
    owner = tuple(max(sites, key=g.__getitem__) for _, _, g in PIXELS)
    demand = [d * intensity for _, d, _ in PIXELS]
    # Precompute who can interfere. A serving site never interferes with itself.
    links = [(GAIN*g[i], [(j, g[j]) for j in sites if j != i])
             for i, (_, _, g) in zip(owner, PIXELS)]
    activity = [0.] * len(ALL)
    for step in range(1, 501):
        sinr = [s/(NOISE + sum(g * activity[j] for j, g in other))
                for s, other in links]
        peak = [BANDWIDTH * log2(1 + v) for v in sinr]
        offered = [0.] * len(ALL)
        for i, bits, capacity in zip(owner, demand, peak):
            offered[i] += bits/capacity
        target = [min(1., x) for x in offered]
        residual = max(abs(a - b) for a, b in zip(activity, target))
        if residual <= TOL:
            break
        activity = [(a + b)/2 for a, b in zip(activity, target)]
    else:
        raise ArithmeticError('Activity iteration did not converge.')
    # Zero is an outage convention for overloaded cells, not a steady-state rate.
    rates = tuple(c * max(0., 1-offered[i]) for i, c in zip(owner, peak))
    coverage = sum(v >= THRESHOLD for v in sinr)/len(PIXELS)
    return Snapshot(sites, tuple(activity), tuple(offered), coverage,
                    quantile(rates, demand, .05), max(offered) < 1., residual,
                    step, owner, rates, tuple(sinr), intensity)


def scores(base):
    """Combine four normalized reasons for keeping a site during thinning."""
    indicators = []
    for i in base.sites:
        pixels = [k for k, site in enumerate(base.owner) if site == i]
        edge = sum(base.rates[k] <= base.edge for k in pixels)/len(pixels)
        outage = sum(base.sinr[k] < THRESHOLD for k in pixels)/len(pixels)
        isolation = min(hypot(SITES[i][0]-SITES[j][0], SITES[i][1]-SITES[j][1])
                        for j in base.sites if j != i)
        indicators.append((base.activity[i], edge, outage, isolation))
    scale = [max(col) or 1. for col in zip(*indicators)]
    return [sum(v/m for v, m in zip(row, scale))/4 for row in indicators]


def probabilities(score, keep=.75, selectivity=5.):
    """Calibrate a logistic intercept to an expected retained fraction."""
    if not 0 < keep < 1 or not 0 <= selectivity <= 100:
        raise ValueError('Require 0 < keep < 1 and 0 <= selectivity <= 100.')
    lo, hi = -180., 80.
    for _ in range(80):
        b = (lo + hi)/2
        prob = [1/(1+exp(-b-selectivity*x)) for x in score]
        if fsum(prob) < keep*len(score):
            lo = b
        else:
            hi = b
    return prob


def select_design(draws=36, seed=41):
    """Search a sampled family at peak demand. The full layout is admissible."""
    base = solve()
    if not base.stable:
        raise ValueError('The reference layout must be stable.')
    rng = Random(seed)
    prob = probabilities(scores(base))
    layouts = {ALL}
    for _ in range(draws):
        candidate = tuple(i for i, p in enumerate(prob) if rng.random() < p)
        if candidate:
            layouts.add(candidate)
    # This additional neighbourhood makes single-site effects inspectable.
    layouts.update(tuple(j for j in ALL if j != i) for i in ALL)
    best = None
    for sites in sorted(layouts):
        state = solve(sites)
        margin = min(state.coverage/(.88*base.coverage), state.edge/(.60*base.edge))
        if state.stable and margin >= 1:
            key = (len(sites), -margin, sites)
            if best is None or key < best[0]:
                best = (key, state)
    return best[1]


def sleep(installed, intensity, low=.24, wake=.82):
    """Rebuild the active set per period. Report QoS separately after selection."""
    if not 0 <= low < wake < 1:
        raise ValueError('Require 0 <= low < wake < 1.')
    state = solve(installed, intensity)
    while len(state.sites) > 1:
        for i in sorted(state.sites, key=state.activity.__getitem__):
            if state.activity[i] > low:
                return state
            candidate = solve([x for x in state.sites if x != i], intensity)
            if max(candidate.offered) < wake:
                state = candidate
                break  # reassess loads before the next removal
        else:
            break
    return state


def energy(installed, states, hours=1., wake_wh=2.):
    """Return Wh. Slots are ordered, with every installed site initially awake."""
    previous = set(installed)
    total = 0.
    for state in states:
        active = set(state.sites)
        if not active <= set(installed):
            raise ValueError('An uninstalled site cannot wake up.')
        watts = 12*(len(installed)-len(active)) + sum(
            95 + 60*state.activity[i] for i in active)
        total += hours*watts + wake_wh*len(active-previous)
        previous = active
    return total


if __name__ == '__main__':
    retained = select_design().sites
    print('Synthetic example | 4 one-hour periods | edge rate in Mbit/s')
    print('Plan          Sites   Active per slot      Min cov    Min P05    Wh   Stable')
    for label, installed in [('Full', ALL), ('Pruned', retained)]:
        for policy in [solve, sleep]:
            states = [policy(installed, t) for t in SLOTS]
            name = label + (' + sleep' if policy is sleep else '')
            active = ' / '.join(str(len(s.sites)) for s in states)
            print(f'{name:15} {len(installed)}     {active:16}  '
                  f'{min(s.coverage for s in states):7.1%}   '
                  f'{min(s.edge for s in states):8.2f} {energy(installed, states):6.0f}   '
                  f'{all(s.stable for s in states)}')
