# Validation notes

## Eight portable projects

With the repository root as the current directory in MATLAB or GNU Octave, run

~~~matlab
check_portfolio
~~~

[The runner](../check_portfolio.m) checks the NDI synthetic model, a two-cell MU-MIMO network, the end-to-end MIMO link, digital predistortion, Rician K estimates, antenna currents, Doppler and direction finding. It restores the original working directory, path and random state. The portable examples passed in GNU Octave 9.4.0 before integration into this folder layout. The integrated version has been checked for file paths and dependencies. A native MATLAB run remains unverified.

## Python RAN model

The seven tests for the independent single-period model passed with the standard library. Run them from the repository root with

~~~bash
cd research/ran-pruning
python -m unittest -v test_network.py
~~~

## Additional MATLAB exercises and research drivers

The original broader test runner also calls the teaching labs, file splitting and the full MATLAB geometry checks. From the repository root, run

~~~matlab
addpath('checks')
run_portfolio
~~~

This broader runner uses MATLAB features including tables and polygons. It is separate from the portable suite. The random deployment experiments require additional MATLAB functions and have not been run as part of these checks. All network demonstrations use synthetic inputs.
