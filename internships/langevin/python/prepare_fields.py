"""Extract complex azimuth cuts from an internship MAT file or a CST 3.0 sweep."""
from __future__ import annotations

import argparse
from dataclasses import dataclass
from itertools import islice
from pathlib import Path
from typing import TextIO

import numpy as np
from scipy.io import loadmat, savemat


@dataclass(frozen=True)
class FieldCuts:
    """Field axes are frequency, azimuth phi and polar angle theta."""

    frequency_hz: np.ndarray
    phi_deg: np.ndarray
    theta_deg: np.ndarray
    e_theta: np.ndarray
    e_phi: np.ndarray

    def write(self, path: Path) -> None:
        axes = self.frequency_hz, self.phi_deg, self.theta_deg
        for axis in axes:
            if axis.size == 0 or not np.isfinite(axis).all() or np.any(np.diff(axis) <= 0):
                raise ValueError("Axes must contain finite values in increasing order")
        if self.frequency_hz[0] <= 0:
            raise ValueError("Frequencies must be positive")
        shape = tuple(axis.size for axis in axes)
        for field in (self.e_theta, self.e_phi):
            if field.shape != shape or not np.isfinite(field).all():
                raise ValueError(f"Expected two finite field tensors with shape {shape}")
        values = dict(frequencyHz=self.frequency_hz[:, None],
                      phiDeg=self.phi_deg[None, :], thetaDeg=self.theta_deg[None, :],
                      E_theta=self.e_theta, E_phi=self.e_phi)
        with path.open("xb") as stream:
            savemat(stream, values, do_compression=True)
            # Omit the creation time so independent exports can be compared.
            stream.seek(0)
            stream.write(b"MATLAB 5.0 MAT-file, Institut Langevin angular field cuts".ljust(116))


def select_angles(axis: np.ndarray, angles: list[float]) -> np.ndarray:
    """Require a unique on-grid match for each requested azimuth."""
    indices = []
    for angle in angles:
        matches = np.flatnonzero(np.isclose(axis, angle, rtol=0, atol=1e-8))
        if matches.size != 1:
            raise ValueError(f"Azimuth {angle} degrees is absent or ambiguous")
        indices.append(matches[0])
    if not indices or len(set(indices)) != len(indices):
        raise ValueError("Select distinct azimuths")
    return np.sort(indices)


def from_mat(path: Path, angles: list[float], band_ghz: tuple[float, float]) -> FieldCuts:
    """The original MATLAB arrays carry no axes. Supply the script's band."""
    raw = loadmat(path, variable_names=["E_theta", "E_phi"])
    et, ep = raw["E_theta"], raw["E_phi"]
    if et.shape != ep.shape or et.ndim != 3 or et.shape[1:] != (73, 37):
        raise ValueError("Expected arrays on the original 5-degree CST grid")
    phi = np.arange(0., 361., 5.)
    keep = select_angles(phi, angles)
    frequencies = np.linspace(*band_ghz, et.shape[0]) * 1e9
    return FieldCuts(frequencies, phi[keep], np.arange(0., 181., 5.),
                     et[:, keep, :], ep[:, keep, :])


def _header(stream: TextIO, prefix: str) -> None:
    for line in stream:
        if line.strip().startswith(prefix):
            return
    raise ValueError(f"Missing CST header {prefix!r}")


def _values(stream: TextIO):
    for line in stream:
        line = line.strip()
        if line and not line.startswith("//"):
            yield line


def from_ffs(path: Path, angles: list[float]) -> FieldCuts:
    """Read one frequency block at a time and retain both polarisations."""
    with path.open(encoding="utf-8-sig") as stream:
        _header(stream, "// #Frequencies")
        count = int(next(stream, "").strip())
        if count <= 0:
            raise ValueError("Invalid frequency count")
        _header(stream, "// Radiated/Accepted/Stimulated Power")
        rows = _values(stream)
        metadata = list(islice(rows, 4 * count))
        if len(metadata) != 4 * count:
            raise ValueError("Incomplete CST frequency table")
        frequencies = np.asarray(metadata, dtype=float).reshape(count, 4)[:, 3]
        et, ep = [], []
        for index in range(count):
            dims = next(rows, "").split()
            if len(dims) != 2:
                raise ValueError(f"Missing grid at frequency index {index}")
            nphi, ntheta = map(int, dims)
            if nphi < 1 or ntheta < 1:
                raise ValueError("Empty angular grid")
            lines = list(islice(rows, nphi * ntheta))
            if len(lines) != nphi * ntheta:
                raise ValueError(f"Incomplete field block {index}")
            block = np.loadtxt(lines, ndmin=2)
            if block.shape[1] != 6 or not np.isfinite(block).all():
                raise ValueError("Each field sample must have six finite values")
            block = block.reshape(nphi, ntheta, 6)
            if index == 0:
                phi = block[:, 0, 0].copy()
                theta = block[0, :, 1].copy()
                keep = select_angles(phi, angles)
            if (block.shape[:2] != (phi.size, theta.size)
                    or not np.all(block[:, :, 0] == phi[:, None])
                    or not np.all(block[:, :, 1] == theta[None, :])):
                raise ValueError(f"Inconsistent coordinates in field block {index}")
            cut = block[keep]
            et.append(cut[:, :, 2] + 1j * cut[:, :, 3])
            ep.append(cut[:, :, 4] + 1j * cut[:, :, 5])
        if next(rows, None) is not None:
            raise ValueError("Extra samples after the declared frequency blocks")
    return FieldCuts(frequencies, phi[keep], theta, np.stack(et), np.stack(ep))


def main() -> None:
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("output", type=Path, help="Name of a new MAT file")
    cli.add_argument("--phi", type=float, nargs="+", default=[30., 210.])
    cli.add_argument("--band-ghz", type=float, nargs=2, metavar=("START", "END"),
                     help="Required for the original axis-free MAT input only")
    args = cli.parse_args()
    if args.output.suffix.lower() != ".mat":
        cli.error("Use a .mat output file")
    kind = args.source.suffix.lower()
    if kind == ".mat" and args.band_ghz:
        cuts = from_mat(args.source, args.phi, tuple(args.band_ghz))
    elif kind == ".ffs" and args.band_ghz is None:
        cuts = from_ffs(args.source, args.phi)
    else:
        cli.error("Supply either an .ffs file or a .mat file with --band-ghz START END")
    cuts.write(args.output)
    print(f"Saved {cuts.e_theta.shape} complex field samples per component to {args.output}")


if __name__ == "__main__":
    main()
