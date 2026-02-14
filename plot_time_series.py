import pandas as pd
import seaborn as sns
import matplotlib.pyplot as plt
import os

# Configuration
ENV_TYPE = "split"
LOG_FILE = f"logs/simulation_data_{ENV_TYPE}.csv"
OUTPUT_DIR = "plots"

def load_data(filepath):
    if not os.path.exists(filepath):
        print(f"Error: File '{filepath}' not found.")
        return None
    
    print(f"Loading data from {filepath}...")
    try:
        df = pd.read_csv(filepath)
        return df
    except Exception as e:
        print(f"Error reading CSV: {e}")
        return None

def main():
    if not os.path.exists(OUTPUT_DIR):
        os.makedirs(OUTPUT_DIR)

    df = load_data(LOG_FILE)
    if df is None or df.empty:
        return

    # Map Modes
    mode_map = {0: "Perfect", 1: "PNG", 2: "None"}
    df["ModeName"] = df["Mode"].map(mode_map)

    # Get unique Scales and ChangeFrames
    scales = sorted(df["Scale"].unique())
    change_frames = sorted(df["ChangeFrame"].unique())

    # Set style
    sns.set_theme(style="whitegrid")
    
    # Custom Palette
    palette = {"Perfect": "tab:red", "PNG": "tab:orange", "None": "tab:blue"}

    print(f"Found Scales: {scales}")
    print(f"Found ChangeFrames: {change_frames}")

    # Generate one plot per Scale
    for scale in scales:
        print(f"Generating plot for Scale {scale}...")
        
        # Create figure with 3 rows (for each ChangeFrame)
        fig, axes = plt.subplots(len(change_frames), 1, figsize=(10, 12), sharex=True, sharey=True)
        
        if len(change_frames) == 1:
            axes = [axes] # Make iterable if only one change frame

        for i, change_frame in enumerate(change_frames):
            ax = axes[i]
            
            # Filter data
            subset = df[(df["Scale"] == scale) & (df["ChangeFrame"] == change_frame)]
            
            if subset.empty:
                print(f"  Warning: No data for Scale={scale}, ChangeFrame={change_frame}")
                continue

            # Plot
            sns.lineplot(
                data=subset,
                x="SimFrame",
                y="ConsensusRatio",
                hue="ModeName",
                hue_order=["Perfect", "PNG", "None"],
                palette=palette,
                ax=ax
                # Removed explicit errorbar arg to support older seaborn versions (default is 95% CI)
            )
            
            # Add vertical line for the ChangeFrame
            ax.axvline(x=change_frame, color='black', linestyle='--', label='Environment Change')
            
            # Titles and Labels
            ax.set_title(f"Time Change: {change_frame}")
            ax.set_ylabel("Consensus Ratio")
            if i == len(change_frames) - 1:
                ax.set_xlabel("Time (Frame)")
            else:
                ax.set_xlabel("")
            
            # Adjust Legend
            # Only keep legend on first plot, or standard seaborn behavior handling
            if i > 0:
                ax.get_legend().remove()
            
        
        plt.suptitle(f"Consensus Ratio over Time (Scale: {scale})", y=0.99)
        plt.tight_layout()
        
        filename = f"{OUTPUT_DIR}/time_series_scale_{ENV_TYPE}_{scale}.png"
        plt.savefig(filename, dpi=300)
        print(f"Saved {filename}")
        plt.close()

if __name__ == "__main__":
    main()
