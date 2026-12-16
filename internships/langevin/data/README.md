# Complex field samples

[Project overview](../) · [Converter](../python/prepare_fields.py) · [MATLAB dictionary](../matlab/+doa/dictionary.m)

The original archive contains two field exports with different samples. Each compact file retains both complex components at azimuths **30° and 210°** for all 220 frequencies and 37 polar angles. The two cuts form opposite sides of one plane. The examples use 30° by default.

| Input | Frequency axis | Use |
| --- | --- | --- |
| [matlab-cuts.mat](matlab-cuts.mat) | 4–6 GHz, linearly spaced by convention in the original MATLAB scripts | Poster calculations and default examples |
| [cst-cuts.mat](cst-cuts.mat) | 4.6–6 GHz, taken directly from the separate CST far-field export | Independent example with the exported frequency metadata |

The report discusses antenna resonances in the 5–6 GHz band. The original MAT file stores only the fields. Its frequency axis follows the analysis scripts. The CST export contains different field values, so its frequencies cannot be applied to the MAT arrays.

| Variable | Dimensions | Meaning |
| --- | --- | --- |
| `E_theta`, `E_phi` | 220 × 2 × 37 | Complex spherical field components, ordered by frequency, azimuth and polar angle |
| `frequencyHz` | 220 × 1 | Frequency in hertz |
| `phiDeg` | 1 × 2 | Azimuth in degrees |
| `thetaDeg` | 1 × 37 | Polar angle from 0° through 180° in 5° increments |

The cuts preserve the values at the selected coordinates. [Conversion instructions](../python/) explain how to extract other angles from the full local files. These inputs are simulation outputs from the Institut Langevin internship.

## Reconstructing the response

Each field component has one frequency axis, one azimuth axis and one polar-angle axis. Selecting a single azimuth gives a $220\times37$ matrix. For a fixed range $r$, the relative propagation phase between two frequencies is

$$
\Delta\phi=-2\pi (f_2-f_1)r/c.
$$

This phase depends on the frequency **difference**, so substituting a different frequency grid can shift the angular match even if both files contain 220 rows. The [MATLAB dictionary](../matlab/+doa/dictionary.m) reads the grid stored with each field.

![Field samples indexed by frequency and polar angle, followed by a normalized angle match.](../../../assets/illustrations/rendered/langevin.png)
