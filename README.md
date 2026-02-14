# Getting Started with Collective Intelligence Project

This guide provides instructions on how to set up, configure, run, and analyze the Collective Intelligence simulation project.

## Prerequisites

### 1. Processing IDE
The simulation is built using [Processing](https://processing.org/).
- Download and install **Processing 4** from [processing.org/download](https://processing.org/download).
- Ensure you have the Java mode selected (default).

### 2. Python Environment
The analysis and plotting scripts are written in Python.
- Install [Python 3.x](https://www.python.org/downloads/).
- Install the required libraries:
  ```bash
  pip install pandas seaborn matplotlib
  ```

---

## Project Structure

- **`Project.pde`**: Main entry point. Handles setup, the draw loop, and experiment orchestration.
- **`Parameters.pde`**: Configuration file for simulation settings (grid size, agent count, environment type).
- **`Agent.pde` / `Environment.pde`**: Core logic for agents and the grid environment.
- **`logs/`**: Directory where raw simulation data is saved.
- **`summaries/`**: Directory for aggregated experiment results.
- **`plots/`**: Directory where generated plots are saved.
- **`*.py`**: Python scripts for analyzing data and generating plots.

---

## Running the Simulation

You can run the simulation in two modes: **Interactive Mode** (visual) or **Experiment Mode** (headless/batch).

### 1. Interactive Mode (Visual)
Use this mode to observe agent behavior in real-time.

> **⚠️ Warning:** When running in this mode, the program may crash randomly due to NullPointerException or some concurrentcy issues. If this happens, please simply restart the simulation.

1.  Open `Project.pde` in the Processing IDE.
2.  In `Project.pde`, ensure:
    ```java
    boolean RUN_EXPERIMENT = false;
    ```
3.  Open `Parameters.pde` to configure the environment:
    - **Display**: Set `DISPLAY_MODE = DISPLAY_ALL;` to see the grid and graphs.
    - **Environment**: Change `ENV_STRUCTURE` to `ENV_UNIFORM`, `ENV_SPLIT`, `ENV_STRIPED`, or `ENV_BLOCKS`.
    - **Scale**: Adjust `SCALE` to change the grid size and agent count.
    - **Logging**: You might want to  set `LOGGING_ENABLED = false;` to disable data logging for this run.
4.  Click the **Run** button (Play icon) in Processing.

### 2. Experiment Mode (Batch)
Use this mode to run multiple simulations automatically and collect data.

1.  In `Project.pde`, set:
    ```java
    boolean RUN_EXPERIMENT = true;
    ```
2.  In `Parameters.pde`, you *must* disable the display, I did not test running experiments with the display on, but it will likely blow up your system. Set:
    ```java
    static final int DISPLAY_MODE = DISPLAY_NONE;
    ```
3.  **Configure the Experiment**:
    - Modify the `initExperiment()` function in `Project.pde` to define the range of parameters to test (Modes, Scales, ChangeFrames).
    - *Note:* The simulation uses multi-threading to run experiments in parallel.
4.  Run the sketch. Progress will be printed to the console.
5.  Data will be saved to the `logs/` directory, with the file name reflecting the experiment parameters.

---

## configuration

Key settings in `Parameters.pde`:

| Parameter | Description |
| :--- | :--- |
| `SCALE` | Scalling factor for grid size and agent count (1.0 = baseline). |
| `DENSITY_MULT` | Multiplier for agent density without changing grid size. |
| `DOMINANT_RATIO` | Ratio of white cells in the environment (e.g., 0.55). |
| `ENV_STRUCTURE` | Layout of the environment/resources (`ENV_UNIFORM`, `ENV_SPLIT`, etc.). |
| `LOGGING_ENABLED` | Set to `true` to save CSV data during interactive runs. |
| `LOG_FILE_NAME` | Name of the output CSV file (e.g., "simulation_data.csv"). |

---

## Data Analysis & Plotting

After running experiments, use the provided Python scripts to visualize the results.

### 1. Process Data
**Script:** `process_results.py`
- **Input:** Raw simulation logs (e.g., `logs/simulation_data_....csv`).
- **Logic:** Scans each run to determine if it "converged" (maintained Consensus Ratio >= 0.999 for 500 continuous frames). It checks for convergence *continuously* both before and after the environment change.
- **Output:** An aggregated summary CSV (e.g., `summaries/experiment_summary_....csv`) containing success rates for each configuration.

```bash
python process_results.py
```

### 2. Generate Plots
Use the following scripts to generate visualizations from the processed data. Open each file to modify input/output paths (`SUMMARY_FILE`, `SAVE_PATH`) or configuration variables.

| Script | Input | Description |
| :--- | :--- | :--- |
| `plot_results.py` | Summary CSV | Generates bar charts showing the **percentage of successful runs** (convergence rate). Breaks down results by Mode, Scale, and whether convergence happened Pre- or Post-Change. |
| `plot_time_series.py` | Raw Logs CSV | Generates line graphs of **Consensus Ratio over time**. Creates one figure per Scale, with subplots for different Change Frames, comparing the 3 modes (Perfect, PNG, None). Useful for seeing *how* fast agents converge. |
| `plot_disruption_comparison.py` | Multiple Summary CSVs | Compares how different **disruption ratios** (0.05, 0.1, etc.) affect the convergence rate. It globs all `*disrupt.csv` summary files and the baseline to create a comparative analysis. |

**Example Usage:**

To run the time series plotter:

```bash
# 1. Open plot_time_series.py
# 2. Update LOG_FILE to point to your raw data (e.g., "logs/simulation_data_...csv")
# 3. Run:
python plot_time_series.py
```

The output images will be saved to the `plots/` directory.

## Settings Used in Paper

All experiments were conducted across multiple scales and timeframes using the following baseline configuration:

```java
// Common Parameters
int[] modes = {MODE_NONE, MODE_PNG, MODE_PERFECT};
float[] scales = {1.0, 2.0, 5.0};
int[] changeFrames = {6000, 10000, 14000};
float dominantRatio = 0.55;
```

Specific experiment variations include:

### 1. Environment Structures
Experiments were run across four different environment types:
*   `ENV_UNIFORM`
*   `ENV_SPLIT`
*   `ENV_STRIPED`
*   `ENV_BLOCKS`

### 2. Block Environment Variations
For the **Checkerboard (Blocks)** environment (`ENV_BLOCKS`), additional dominant ratios were additionally tested:
*   Dominant Ratios: `0.6`, `0.7`

### 3. Disruption Analysis
For the **Uniform** environment (`ENV_UNIFORM`, ratio `0.55`), the Naming Game disruptor (`DISRUPTOR_TYPE = NG_disruptor`) was tested with varying magnitudes:
*   Disruption Magnitudes: `0.05`, `0.1`, `0.2`, `0.5`, `0.75`
