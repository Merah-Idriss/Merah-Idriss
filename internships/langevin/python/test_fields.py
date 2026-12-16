"""Small parser fixtures and a numerical regression against the poster."""
import tempfile
import unittest
from pathlib import Path

import numpy as np
from scipy.io import loadmat

from poster_results import DATA, reproduce
from prepare_fields import from_ffs, select_angles


class FieldTests(unittest.TestCase):
    def test_poster(self):
        theta, score, table = reproduce()
        self.assertEqual(theta[score.argmax()], 50)
        self.assertTrue(np.all((score >= 0) & (score <= 1 + 1e-12)))
        np.testing.assert_array_equal(table[:, 0], np.arange(-15, 26, 5))
        np.testing.assert_allclose(table[:, 1], [
            46.21904369, 31.69227035, 14.17656517, 7.13617545, 3.97492138,
            2.47487373, .97467943, 0., 0.,
        ], rtol=0, atol=1e-7)
        self.assertAlmostEqual(table[3, 2], 11.89096122, places=6)

    def test_export_provenance(self):
        for file, start in [(DATA, 4e9), (DATA.with_name("cst-cuts.mat"), 4.6e9)]:
            data = loadmat(file)
            self.assertEqual(data["frequencyHz"][0, 0], start)
            self.assertEqual(data["frequencyHz"][-1, 0], 6e9)
            np.testing.assert_equal(data["phiDeg"].ravel(), [30, 210])
            np.testing.assert_equal(data["thetaDeg"].ravel(), np.arange(0, 181, 5))
            for key in ["E_theta", "E_phi"]:
                self.assertEqual(data[key].shape, (220, 2, 37))
                self.assertTrue(np.isfinite(data[key]).all())

    def test_ffs_round_trip(self):
        header = "// #Frequencies\n2\n// Radiated/Accepted/Stimulated Power , Frequency\n"
        header += "1\n2\n3\n4e9\n\n1\n2\n3\n5e9\n"
        block = "// Grid\n2 2\n// Field\n0 0 1 0 2 0\n0 5 1 0 2 0\n"
        block += "30 0 4 3 2 1\n30 5 8 7 6 5\n"
        with tempfile.TemporaryDirectory() as folder:
            source = Path(folder) / "in.ffs"
            output = source.with_suffix(".mat")
            source.write_text(header + block * 2)
            cuts = from_ffs(source, [30])
            cuts.write(output)
            self.assertEqual(loadmat(output)["E_phi"][1, 0, 1], 6 + 5j)
            self.assertEqual(cuts.e_theta[0, 0, 0], 4 + 3j)
            with self.assertRaises(FileExistsError):
                cuts.write(output)
            source.write_text(header + block + block.replace("30 5", "30 6"))
            with self.assertRaises(ValueError):
                from_ffs(source, [30])
            source.write_text(header + block)
            with self.assertRaises(ValueError):
                from_ffs(source, [30])

    def test_invalid_angles(self):
        for angles in [[10, 10], [35], []]:
            with self.assertRaises(ValueError):
                select_angles(np.array([0., 10., 20.]), angles)


if __name__ == "__main__":
    unittest.main()
