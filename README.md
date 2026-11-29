# On the Generalisability of the Probabilistic Naming Game for Collective Perception

Do robot swarms that invent their own names for what they see still reach a correct collective decision when the environment is structured, or when some agents work against them?

This project stress-tests the **Probabilistic Naming Game (PNG)** from my WIVACE 2024 paper ([doi:10.1007/978-3-031-93631-9_9](https://doi.org/10.1007/978-3-031-93631-9_9)) in two ways:
- **Structured environments:** split, striped and blocks layouts (from the collective perception benchmark of Bartashevich & Mostaghim), next to the uniform layout used in the paper.
- **Adversarial agents:** *disruptors* that swap their words for the dominant and the non-dominant option whenever they broadcast. They make up between 5% and 75% of the swarm.

It is my course project for **CSC_5DA07_TP Collective Intelligence** at Institut Polytechnique de Paris (2026).

📄 [Report](Collective_Intelligence_report.pdf) · 🖥️ [Slides](Emergent%20naming%20system%20in%20an%20unknown%20dynamic%20environment_%20Collective%20Perception%20scenario.pptx)

## Setup

- **Arena:** 1000 × 1000 px, tiled with 50 px cells of two colours. One colour covers 55% of the arena, and the swarm has to agree on which one dominates.
- **Change:** partway through each run, the environment is regenerated so that the previously dominant colour becomes the minority.
- **Agents:** 35 px wide, moving at 10 px per frame, communicating within 250 px.
- **Runs:** 20,000 frames each, with the environment change at frame 6,000, 10,000 or 14,000.
- **Scales:** 1, 2 and 5. The arena and the swarm grow together, so density stays constant.
- **Compared swarms:** perfect information (agents know the option labels), PNG, and no communication.
- **Success:** a run counts as successful when the swarm holds a consensus on the correct option for at least 500 frames. This is checked separately before and after the change, over 100 runs per setting.

## Results

These conclusions come from inspecting the plots; statistical tests are still to do.

- **Uniform:** PNG helps the swarm converge, often close to swarms with perfect information. Its advantage over non-communicating swarms grows with scale, as in the WIVACE paper.
- **Striped:** harder for every swarm, even with perfect information. PNG still clearly beats non-communicating swarms, but trails perfect information.
- **Blocks:**
  - With a 55% dominant colour, no swarm reaches consensus; at 60%, only a few runs do.
  - At 70%, some runs succeed at scale 1 (none at scales 2 and 5), and PNG mostly beats non-communicating swarms.
- **Split:** not even swarms with perfect information reach consensus, so no further experiments were run.
- **Disruptors:** performance holds roughly steady up to 20% disruptors. At 50–75%, PNG swarms still beat non-communicating swarms after the environment change, though not always before it.

![Convergence rate for different disruptor ratios](plots/disruption_comparison_plot.png)

## Getting started

### Prerequisites

1. **Processing:** the simulation is built with [Processing](https://processing.org/). Install **Processing 4** from [processing.org/download](https://processing.org/download) and keep the default Java mode.
2. **Python:** the analysis and plotting scripts need Python 3 and a few libraries:
   ```bash
   pip install pandas seaborn matplotlib
   ```

### Project structure

- **`Project.pde`**: main entry point. Handles setup, the draw loop and experiment orchestration.
- **`Parameters.pde`**: simulation settings (grid size, agent count, environment type).
- **`Agent.pde` / `Environment.pde`**: core logic for the agents and the grid environment.
- **`logs/`**: raw simulation data is saved here.
- **`summaries/`**: aggregated experiment results.
- **`plots/`**: generated plots.
- **`*.py`**: Python scripts for analysing the data and generating plots.

### Running the simulation

There are two modes: **interactive** (visual) and **experiment** (headless batch).

#### Interactive mode

Use this mode to watch the agents in real time.

> **⚠️ Warning:** in this mode the program may crash at random with a NullPointerException or another concurrency issue. If that happens, just restart the simulation.

1. Open `Project.pde` in the Processing IDE.
2. In `Project.pde`, make sure that:
   ```java
   boolean RUN_EXPERIMENT = false;
   ```
3. In `Parameters.pde`, configure the run:
   - **Display:** set `DISPLAY_MODE = DISPLAY_ALL;` to see the grid and the graphs.
   - **Environment:** set `ENV_STRUCTURE` to `ENV_UNIFORM`, `ENV_SPLIT`, `ENV_STRIPED` or `ENV_BLOCKS`.
   - **Scale:** adjust `SCALE` to change the grid size and the agent count.
   - **Logging:** you might want to set `LOGGING_ENABLED = false;` to skip data logging for this run.
4. Click **Run** (the play icon) in Processing.

#### Experiment mode

Use this mode to run many simulations automatically and collect data.

1. In `Project.pde`, set:
   ```java
   boolean RUN_EXPERIMENT = true;
   ```
2. In `Parameters.pde`, you *must* disable the display. I never tested running experiments with the display on, but it will likely blow up your system. Set:
   ```java
   static final int DISPLAY_MODE = DISPLAY_NONE;
   ```
3. Configure the experiment: edit `initExperiment()` in `Project.pde` to set the parameter ranges to test (modes, scales, change frames). Experiments run in parallel on several threads.
4. Run the sketch. Progress is printed to the console.
5. Data is saved to `logs/`, with file names that reflect the experiment parameters.

### Configuration

Key settings in `Parameters.pde`:

| Parameter | Description |
| :--- | :--- |
| `SCALE` | Scaling factor for the grid size and agent count (1.0 = baseline). |
| `DENSITY_MULT` | Multiplier for agent density, without changing the grid size. |
| `DOMINANT_RATIO` | Ratio of white cells in the environment (e.g. 0.55). |
| `ENV_STRUCTURE` | Layout of the environment (`ENV_UNIFORM`, `ENV_SPLIT`, etc.). |
| `LOGGING_ENABLED` | Set to `true` to save CSV data during interactive runs. |
| `LOG_FILE_NAME` | Name of the output CSV file (e.g. "simulation_data.csv"). |

### Data analysis and plotting

After running experiments, use the Python scripts to process and plot the results.

**1. Process the data:** `process_results.py`
- **Input:** raw simulation logs (e.g. `logs/simulation_data_....csv`).
- **Logic:** checks each run for convergence, meaning a consensus ratio ≥ 0.999 held for 500 consecutive frames. It checks continuously, both before and after the environment change.
- **Output:** a summary CSV (e.g. `summaries/experiment_summary_....csv`) with the success rate of each configuration.

```bash
python process_results.py
```

**2. Generate plots.** Open each script to set its input and output paths (`SUMMARY_FILE`, `SAVE_PATH`) and other configuration variables.

| Script | Input | Description |
| :--- | :--- | :--- |
| `plot_results.py` | Summary CSV | Bar charts of the **percentage of successful runs**, broken down by mode, scale, and whether convergence happened before or after the change. |
| `plot_time_series.py` | Raw logs CSV | Line graphs of the **consensus ratio over time**: one figure per scale, with a subplot per change frame, comparing the three modes (perfect, PNG, none). Shows *how fast* agents converge. |
| `plot_disruption_comparison.py` | Several summary CSVs | Compares how different **disruption ratios** (0.05, 0.1, etc.) affect the convergence rate. It reads all `*disrupt.csv` summaries and the baseline. |

For example, to plot a time series:

```bash
# 1. Open plot_time_series.py
# 2. Set LOG_FILE to your raw data (e.g. "logs/simulation_data_...csv")
# 3. Run:
python plot_time_series.py
```

The figures are saved to `plots/`.

## Settings used in the report

All experiments used this baseline configuration, across several scales and change times:

```java
// Common parameters
int[] modes = {MODE_NONE, MODE_PNG, MODE_PERFECT};
float[] scales = {1.0, 2.0, 5.0};
int[] changeFrames = {6000, 10000, 14000};
float dominantRatio = 0.55;
```

Variations:

1. **Environment structures:** `ENV_UNIFORM`, `ENV_SPLIT`, `ENV_STRIPED` and `ENV_BLOCKS`.
2. **Blocks (checkerboard) environment:** dominant ratios `0.6` and `0.7` were also tested.
3. **Disruption:** in the uniform environment (ratio `0.55`), the Naming Game disruptor (`DISRUPTOR_TYPE = NG_disruptor`) was tested at magnitudes `0.05`, `0.1`, `0.2`, `0.5` and `0.75`.
