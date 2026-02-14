import pandas as pd
import seaborn as sns
import matplotlib.pyplot as plt
import os
import glob

# Configuration
FILES_PATTERN = "summaries/experiment_summary_*disrupt.csv"
BASELINE_FILE = "summaries/experiment_summary_baseline.csv"
OUTPUT_FILE = "plots/disruption_comparison_plot_vertical.png"

def parse_ratio(filename):
    if "baseline" in filename:
        return "Baseline"
        
    basename = os.path.basename(filename)
    # expected format: experiment_summary_{ratio}disrupt.csv
    # prefix: experiment_summary_ (19 chars)
    # suffix: disrupt.csv (11 chars)
    ratio_part = basename[19:-11]
    
    # Mapping based on known filenames
    if ratio_part == "005": return 0.05
    if ratio_part == "01": return 0.1
    if ratio_part == "02": return 0.2
    if ratio_part == "05": return 0.5
    if ratio_part == "075": return 0.75
    
    # Fallback
    try:
        return float(ratio_part)
    except ValueError:
        return ratio_part

def get_mode_name(row):
    if row["ModeName"] == "None":
        return "None"
    elif row["ModeName"] == "Perfect":
        return "Perfect"
    elif row["ModeName"] == "PNG":
        return f"PNG ({row['DisruptionRatio']})"
    return row["ModeName"]

def main():
    files = glob.glob(FILES_PATTERN)
    if os.path.exists(BASELINE_FILE):
        files.append(BASELINE_FILE)
        
    if not files:
        print("No files found matching the pattern.")
        return

    all_data = []
    # Try to grab "None" and "Perfect" from the first file found (or any)
    none_df_collected = False
    perfect_df_collected = False
    
    # Sort files to process in a deterministic order (though not strictly necessary)
    files.sort()

    for f in files:
        df = pd.read_csv(f)
        ratio = parse_ratio(f)
        
        # We only care about PNG, Perfect (once) and None (once)
        
        # Filter for PNG
        png_subset = df[df["ModeName"] == "PNG"].copy()
        if not png_subset.empty:
            png_subset["DisruptionRatio"] = ratio
            all_data.append(png_subset)
            
        # Filter for None (only once)
        if not none_df_collected:
            none_subset = df[df["ModeName"] == "None"].copy()
            if not none_subset.empty:
                none_subset["DisruptionRatio"] = "N/A" 
                all_data.append(none_subset)
                none_df_collected = True
                
        # Filter for Perfect (only once)
        if not perfect_df_collected:
            perfect_subset = df[df["ModeName"] == "Perfect"].copy()
            if not perfect_subset.empty:
                perfect_subset["DisruptionRatio"] = "N/A"
                all_data.append(perfect_subset)
                perfect_df_collected = True

    if not all_data:
        print("No data found.")
        return

    combined_df = pd.concat(all_data, ignore_index=True)
    
    # Create the display ModeName
    combined_df["DisplayMode"] = combined_df.apply(get_mode_name, axis=1)

    # Prepare for plotting
    plot_results(combined_df)

def plot_results(summary_df):
    print("Generating plot...")
    
    # Melt the dataframe
    melted_df = summary_df.melt(
        id_vars=["DisplayMode", "Scale", "ChangeFrame", "DisruptionRatio"], 
        value_vars=["PreConvergence%", "PostConvergence%"],
        var_name="ConvergenceType", 
        value_name="SuccessRate"
    )
    
    melted_df["ConvergenceType"] = melted_df["ConvergenceType"].replace({
        "PreConvergence%": "Pre-Convergence",
        "PostConvergence%": "Post-Convergence"
    })

    # Separate data
    line_modes = ["Perfect", "None"]
    bar_df = melted_df[~melted_df["DisplayMode"].isin(line_modes)].copy()
    line_df = melted_df[melted_df["DisplayMode"].isin(line_modes)].copy()
    
    # Determine bar hue order (PNGs)
    unique_bar_modes = bar_df["DisplayMode"].unique()
    
    def sort_key(name):
        # Expect "PNG (0.05)" or "PNG (Baseline)"
        try:
            val = name.split("(")[1].split(")")[0]
            if val == "Baseline":
                return 0.0
            return float(val)
        except:
            return 999.0

    bar_hue_order = sorted(unique_bar_modes, key=sort_key)
    
    # Create a palette for PNG bars
    # Using 'viridis' for distinctiveness
    png_colors = sns.color_palette("viridis", n_colors=len(bar_hue_order))
    bar_palette = {mode: color for mode, color in zip(bar_hue_order, png_colors)}

    # Ensure correct sorting order for plotting dataframe
    bar_df = bar_df.sort_values(by=["Scale", "ChangeFrame", "DisplayMode"])
    
    sns.set_theme(style="whitegrid")
    
    # Plot Bars
    g = sns.catplot(
        data=bar_df, 
        x="ChangeFrame", 
        y="SuccessRate", 
        hue="DisplayMode", 
        row="Scale",
        col="ConvergenceType",
        col_order=["Pre-Convergence", "Post-Convergence"],
        kind="bar",
        height=4, 
        aspect=1.5,
        hue_order=bar_hue_order,
        palette=bar_palette,
        margin_titles=True,
        legend_out=True
    )
    
    # Check if ChangeFrame is numeric or categorical
    # catplot treats x as categorical. We need to know the mapping.
    # The x-axis ticks will be 0, 1, 2... corresponding to sorted ChangeFrame values.
    unique_change_frames = sorted(melted_df["ChangeFrame"].unique())
    x_map = {val: i for i, val in enumerate(unique_change_frames)}
    
    # Overlay lines
    # We iterate over the axes and plot the corresponding line data
    # Axes are arranged: Row=Scale, Col=ConvergenceType
    
    axes = g.axes
    col_order = ["Pre-Convergence", "Post-Convergence"]
    # row_vals comes from the dataframe, strictly sorted? sns.catplot sorts numeric cols usually.
    row_vals = sorted(melted_df["Scale"].unique()) # Assuming numeric sort
    
    # Define line styles
    line_styles = {
        "Perfect": {"color": "red", "linestyle": "--", "linewidth": 2},
        "None": {"color": "blue", "linestyle": "--", "linewidth": 2}
    }
    
    for row_idx, row_val in enumerate(row_vals):
        for col_idx, col_name in enumerate(col_order):
            if row_idx < len(axes) and col_idx < len(axes[0]):
                ax = axes[row_idx][col_idx]
                
                # Get relevant line data
                subset = line_df[
                    (line_df["ConvergenceType"] == col_name) & 
                    (line_df["Scale"] == row_val)
                ].sort_values("ChangeFrame")
                
                if subset.empty:
                    continue
                
                for mode in line_modes:
                    mode_subset = subset[subset["DisplayMode"] == mode]
                    if not mode_subset.empty:
                        style_dict = line_styles.get(mode, {"color": "black"})
                        
                        # Draw horizontal lines for the specific category
                        for _, r in mode_subset.iterrows():
                            x_val = r["ChangeFrame"]
                            y_val = r["SuccessRate"]
                            
                            if x_val in x_map:
                                x_idx = x_map[x_val]
                                ax.hlines(y=y_val, xmin=x_idx-0.4, xmax=x_idx+0.4, 
                                          colors=style_dict["color"], linestyles=style_dict["linestyle"], 
                                          linewidth=style_dict["linewidth"], zorder=10)

    # Need to construct a custom legend including the lines
    # The existing legend in g.legend handles the bars.
    # We want to add the lines to the legend.
    
    # Create proxy artists for the legend
    from matplotlib.lines import Line2D
    
    handles_lines = [
        Line2D([0], [0], color="red", lw=2, linestyle='--', label='Perfect'),
        Line2D([0], [0], color="blue", lw=2, linestyle='--', label='None')
    ]
    
    # Just draw a secondary legend for the reference lines
    # We place it at the bottom
    g.fig.legend(handles=handles_lines, loc='lower center', ncol=2, frameon=True)
    
    # Adjust layout to make room for bottom legend if needed
    plt.subplots_adjust(bottom=0.1)

    
    # Save
    print(f"Saving to {OUTPUT_FILE}")
    g.savefig(OUTPUT_FILE)

if __name__ == "__main__":
    main()
