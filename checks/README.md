# Validation notes

Python tests for the standalone RAN model can be launched with:

```bash
cd research/ran-pruning
python -m unittest -v test_network.py
```

The MATLAB projects include fixtures and assertions. From the repository root:

```matlab
addpath('checks')
run_portfolio
```

MATLAB was not available during the portfolio preparation, so passing native MATLAB tests and reproducing paper figures are **not claimed**. Review the project-specific assumptions, reconstructed implementations and reporting conventions before using the research drivers for quantitative conclusions. The public demonstrations use fictional or simulated inputs, and generated outputs are ignored by Git.
