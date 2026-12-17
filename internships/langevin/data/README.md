# Complex field samples

[Project overview](../) · [Converter](../python/prepare_fields.py) · [MATLAB dictionary](../matlab/+doa/dictionary.m)

The archive contains field exports on different frequency grids. Each file retains both complex spherical components for $N_f$ frequencies, $N_\phi$ azimuth cuts and $N_\theta$ polar angles. Use the coordinate vectors stored with that file.

| Input | Frequency axis | Use |
| --- | --- | --- |
| [matlab-cuts.mat](matlab-cuts.mat) | 4–6 GHz, linearly spaced by convention in the original MATLAB scripts | Poster calculations and default examples |
| [cst-cuts.mat](cst-cuts.mat) | 4.6–6 GHz, taken directly from the separate CST far-field export | Independent example with the exported frequency metadata |

The report discusses antenna resonances in the 5–6 GHz band. The original MAT file stores only the fields. Its frequency axis follows the analysis scripts. The CST export contains different field values, so its frequencies cannot be applied to the MAT arrays.

| Variable | Dimensions | Meaning |
| --- | --- | --- |
| `E_theta`, `E_phi` | $N_f\times N_\phi\times N_\theta$ | Complex spherical field components, ordered by frequency, azimuth and polar angle |
| `frequencyHz` | $N_f\times 1$ | Frequency in hertz |
| `phiDeg` | $1\times N_\phi$ | Azimuth in degrees |
| `thetaDeg` | $1\times N_\theta$ | Polar-angle grid in degrees |

The cuts preserve the values at the selected coordinates. [Conversion instructions](../python/) explain how to extract other angles from the full local files. These inputs are simulation outputs from the Institut Langevin internship.

## Reconstructing the response

Each field component has one frequency axis, one azimuth axis and one polar-angle axis. Selecting a single azimuth gives a $N_f\times N_\theta$ matrix. For a fixed range $r$, the relative propagation phase between two frequencies is

$$
\Delta\phi=-2\pi (f_2-f_1)r/c.
$$

This phase depends on the frequency **difference**, so substituting a different frequency grid can shift the angular match even if the row counts agree. The [MATLAB dictionary](../matlab/+doa/dictionary.m) reads the grid stored with each field.

![Field samples indexed by frequency and polar angle, followed by a normalized angle match.](../../../assets/illustrations/rendered/langevin.png)
