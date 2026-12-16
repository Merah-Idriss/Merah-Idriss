"""Recompute the poster's single-source peak, angular RMSE and moving mean."""
from pathlib import Path

import numpy as np
from scipy.io import loadmat

DATA = Path(__file__).resolve().parents[1] / "data" / "matlab-cuts.mat"


def dictionary(data, distance_m):
    """Project the spherical field onto y for the known 30-degree azimuth."""
    frequencies = data["frequencyHz"]
    theta = np.deg2rad(data["thetaDeg"])
    index, = np.flatnonzero(data["phiDeg"].ravel() == 30.)
    projected = (0.5 * np.cos(theta) * data["E_theta"][:, index, :]
                 + np.sqrt(0.75) * data["E_phi"][:, index, :])
    field = projected * np.exp(-2j * np.pi * frequencies * distance_m / 3e8)
    return field / np.linalg.norm(field, axis=0)


def observe(signal, snr_db, draws, rng):
    """Match the MATLAB loop's measured-power calibration at each frequency."""
    shape = signal.size, draws
    noise = rng.standard_normal(shape) + 1j * rng.standard_normal(shape)
    std = np.abs(signal[:, None]) * 10. ** (-snr_db / 20) / np.sqrt(2.)
    return signal[:, None] + noise * std


def reproduce(path=DATA):
    data = loadmat(path)
    theta = data["thetaDeg"].ravel()
    rng = np.random.default_rng(2024)
    signatures = dictionary(data, 20_000)
    signal = (.1 + .3j) * signatures[:, theta == 50].ravel()
    x = observe(signal, 5., 1, rng)
    score = np.abs(signatures.conj().T @ x).ravel() / np.linalg.norm(x)

    signatures = dictionary(data, 1_000)
    signal = signatures[:, theta == 60].ravel()
    snr_db = np.arange(-15., 26., 5.)
    error = np.empty_like(snr_db)
    for k, snr in enumerate(snr_db):
        observed = observe(signal, snr, 1_000, rng)
        estimated = theta[np.abs(signatures.conj().T @ observed).argmax(axis=0)]
        error[k] = np.sqrt(np.mean((estimated - 60.) ** 2))
    smoothed = np.empty_like(error)
    for k in range(len(error)):
        radius = min(2, k, len(error) - k - 1)
        smoothed[k] = error[k - radius:k + radius + 1].mean()
    return theta, score, np.column_stack((snr_db, error, smoothed))


if __name__ == "__main__":
    angles, correlation, results = reproduce()
    print(f"Best match {angles[correlation.argmax()]:g} deg, score {correlation.max():.4f}")
    print("SNR (dB)   RMSE (deg)   Moving mean (deg)")
    for snr, raw, averaged in results:
        print(f"{snr:8.0f}   {raw:10.4f}   {averaged:17.4f}")
