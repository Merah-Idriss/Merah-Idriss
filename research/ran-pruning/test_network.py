"""Small invariants that distinguish numerical convergence from feasibility."""
import math
import unittest
import network as n


class NetworkTests(unittest.TestCase):
    def test_isolated_transmitter(self):
        state = n.solve([2], .02)
        expected = [n.GAIN*g[2]/n.NOISE for _, _, g in n.PIXELS]
        self.assertEqual(list(state.sinr), expected)
        work = sum(.02*d/(n.BANDWIDTH*math.log2(1+s))
                   for (_, d, _), s in zip(n.PIXELS, expected))
        self.assertAlmostEqual(work, state.offered[2])
        self.assertLessEqual(state.residual, n.TOL)

    def test_saturated_cell_is_not_stable(self):
        state = n.solve([0], 10)
        self.assertFalse(state.stable)
        self.assertAlmostEqual(state.activity[0], 1)
        self.assertGreater(state.offered[0], 1)
        self.assertEqual(max(state.rates), 0.)

    def test_association_conserves_demand(self):
        for sites in (n.ALL, (0, 3, 5), (1,)):
            state = n.solve(sites)
            self.assertTrue(set(state.owner) <= set(sites))
            recovered = sum(sum(d for (_, d, _), j in zip(n.PIXELS, state.owner)
                                if j == i) for i in sites)
            self.assertAlmostEqual(recovered, sum(d for _, d, _ in n.PIXELS))

    def test_quantile_and_retention(self):
        self.assertEqual(n.quantile([9, 1, 3], [95, 4, 1], .05), 3)
        score = [.1, .2, .8]
        p = n.probabilities(score, keep=.77)
        self.assertTrue(p[0] < p[1] < p[2])
        self.assertAlmostEqual(sum(p), 3*.77)
        self.assertAlmostEqual(max(n.probabilities(score, .6, 0)), .6)

    def test_wakes_and_power(self):
        a, b = n.solve([1], .01), n.solve([1, 2], .01)
        self.assertAlmostEqual(n.energy([1, 2], [a, b])-n.energy([1, 2], [b, a]), 2)
        self.assertAlmostEqual(n.energy([1, 2], [a])-n.energy([1], [a]), 12)

    def test_candidate(self):
        base, selected = n.solve(), n.select_design(draws=8)
        self.assertTrue(selected.stable)
        self.assertGreaterEqual(selected.coverage, .88*base.coverage)
        self.assertGreaterEqual(selected.edge, .60*base.edge)
        s = n.sleep(selected.sites, .28)
        self.assertTrue(set(s.sites) <= set(selected.sites))
        self.assertTrue(s.stable)

    def test_invalid_input(self):
        for sites in ([], [0, 0], [-1], [9]):
            with self.assertRaises(ValueError):
                n.solve(sites)


if __name__ == '__main__':
    unittest.main()
