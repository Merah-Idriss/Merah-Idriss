# Engineering projects

![Signal processing concept](../media/links.png)

## Portable MATLAB examples

Each folder is self-contained. In MATLAB or GNU Octave, change to the directory linked below and use the command in the second column. To check all eight projects without opening figures, run **check_portfolio** from the repository root. The test runner restores the original directory, search path and random state.

| Directory | Entry point | What to inspect |
| --- | --- | --- |
| [RAN pruning](../research/ran-pruning/) | `run_ndi();` | Installed sites, wake-ups, service and kWh |
| [MU-MIMO](../research/mu-mimo/) | `run_grouping(.4);` | Group size, cell activity and file throughput |
| [MIMO link](mimo-link/) | `main` | Pilots, constellations and BER curves |
| [Channel mobility](spatial-consistency/) | `run_mobility();` | Direct and reflected paths |
| [Direction finding](metasurface/) | `run_directions(20,true);` | A correlation peak per pilot sequence |
| [Rician channel](rician-estimation/) | `run_rician();` | Bias and frequency averaging |
| [Predistortion](predistortion/) | `main` | PA spectrum and postinverse error |
| [Wire antenna](dipole/) | `wire_current();` | Current along the conductor |

The numerical checks were run with GNU Octave 9.4.0 before integration into these project folders. Interactive plots need a graphics backend. See the [validation notes](../checks/).

## Original examples and companion models

| Project | Entry point |
|---|---|
| [MIMO link](mimo-link/) | `run_study(mimo_config('quick'))` |
| [Digital predistortion](predistortion/) | `run_dpd('script',true)` |
| [Dipole method of moments](dipole/) | `dipole_mom(25,true)` |
| [Rician estimation](rician-estimation/) | `estimate_k(true)` |

Run commands from the corresponding directory. See the project notes for scope and assumptions.

## Research internships

The original [channel mobility example](spatial-consistency/) remains here. The [5G internship](../internships/spatial-consistency/) adds the clustered MIMO simulator and the two spatial experiments. The [blind speech separation project](../internships/blind-speech-separation/) covers the microphone array and online and offline algorithms. The [Institut Langevin internship](../internships/langevin/) uses the original simulated fields to extend the [direction-finding example](metasurface/).

## Academic presentations and posters

See the [document library](../documents/README.md#engineering) for the original PDF materials accompanying these projects.
