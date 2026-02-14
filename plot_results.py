import pandas as pd
import seaborn as sns
import matplotlib.pyplot as plt
import os

SUMMARY_FILE = "summaries/experiment_summary_075disrupt.csv"
SAVE_PATH = "plots/convergence_plot_075disrupt.png"

def plot_results(summary_df):
    print("Generating plot...")
    
    # Melt the dataframe to have a long format suitable for row splitting
    # This combines Pre and Post columns into one "SuccessRate" column, distinguishing them by "ConvergenceType"
    melted_df = summary_df.melt(
        id_vars=["ModeName", "Scale", "ChangeFrame"], 
        value_vars=["PreConvergence%", "PostConvergence%"],
        var_name="ConvergenceType", 
        value_name="SuccessRate"
    )
    
    # Rename values in ConvergenceType for better reading in the plot titles
    melted_df["ConvergenceType"] = melted_df["ConvergenceType"].replace({
        "PreConvergence%": "Pre-Convergence",
        "PostConvergence%": "Post-Convergence"
    })
    
    # Ensure correct sorting order for plotting
    melted_df = melted_df.sort_values(by=["Scale", "ChangeFrame", "ModeName"])
    
    # Set style
    sns.set_theme(style="whitegrid")
    
    # Setup the plot
    # row="ConvergenceType" gives 2 rows (Pre on top, Post on bottom)
    # col="Scale" gives 3 columns
    g = sns.catplot(
        data=melted_df, 
        x="ChangeFrame", 
        y="SuccessRate", 
        hue="ModeName", 
        col="Scale",
        row="ConvergenceType",
        row_order=["Pre-Convergence", "Post-Convergence"],
        kind="bar",
        height=4, 
        aspect=1.0,
        hue_order=["Perfect", "PNG", "None"],
        palette={"Perfect": "tab:red", "PNG": "tab:orange", "None": "tab:blue"},
        margin_titles=True # Makes the row/col labels look cleaner
    )
    
    g.set_axis_labels("Time Change (Frame)", "Success Rate (%)")
    g.fig.suptitle("Convergence Success: Pre vs Post Change by Scale", y=1.02)
    
    output_file = SAVE_PATH
    plt.savefig(output_file, bbox_inches='tight')
    print(f"Plot saved to {output_file}")

def main():
    if not os.path.exists(SUMMARY_FILE):
        print(f"Error: {SUMMARY_FILE} not found. Please run process_results.py first.")
        return

    print(f"Loading {SUMMARY_FILE}...")
    try:
        summary = pd.read_csv(SUMMARY_FILE)
    except Exception as e:
        print(f"Failed to read CSV: {e}")
        return

    plot_results(summary)

if __name__ == "__main__":
    main()
