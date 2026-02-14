import pandas as pd
import os
import numpy as np

# Configuration
LOG_FILE = "logs/simulation_data_075disrupt.csv"
SAVE_PATH = "summaries/experiment_summary_075disrupt.csv"
CONVERGENCE_DURATION = 500
CONVERGENCE_THRESHOLD = 0.999 # Treat >= 0.999 as 1.0/Converged
LOG_STEP = 1

def load_data(filepath):
    if not os.path.exists(filepath):
        print(f"Error: File '{filepath}' not found.")
        return None
    
    print(f"Loading data from {filepath}...")
    try:
        # Load the dataset
        df = pd.read_csv(filepath)
        return df
    except Exception as e:
        print(f"Error reading CSV: {e}")
        return None

def has_continuous_sequence(frames, min_length, boundary_start=None, boundary_end=None):
    """
    Checks if there is a continuous sequence of frames of at least min_length.
    If boundary_start is set, sequence must start >= boundary_start.
    If boundary_end is set, sequence must end < boundary_end.
    """
    if len(frames) == 0:
        return False
        
    # Find breaks in the sequence (diff > LOG_STEP)
    breaks = np.where(np.diff(frames) > LOG_STEP)[0]
    
    # Calculate lengths of consecutive sequences
    # Add bounds to breaks to get segments
    segment_starts = np.insert(frames[breaks + 1], 0, frames[0])
    segment_ends = np.append(frames[breaks], frames[-1])
    
    for start, end in zip(segment_starts, segment_ends):
        # Length is end - start + LOG_STEP
        length = end - start + LOG_STEP
        
        if length >= min_length:
            # Check boundaries if provided
            valid = True
            if boundary_end is not None:
                
                # Intersection of [start, end] and [0, boundary_end-1]
                overlap_start = max(start, 0)
                overlap_end = min(end, boundary_end - 1)
                overlap_len = overlap_end - overlap_start + LOG_STEP
                
                if overlap_len < min_length:
                     valid = False
            
            if boundary_start is not None:
                
                overlap_start = max(start, boundary_start)
                overlap_end = end # assuming interval goes to end of this segment
                overlap_len = overlap_end - overlap_start + LOG_STEP
                
                if overlap_len < min_length:
                    valid = False

                    
            if valid:
                return True
                
    return False

def analyze_run(run_df, change_frame):
    """
    Analyzes a single run to check for convergence pre and post change.
    Returns (bool converged_pre, bool converged_post)
    """
    if run_df.empty:
        return False, False
        
    # Sort just in case
    run_df = run_df.sort_values("SimFrame")
    
    # Filter for Consensus
    # We use boolean indexing
    converged_mask = run_df["ConsensusRatio"] >= CONVERGENCE_THRESHOLD
    converged_frames = run_df.loc[converged_mask, "SimFrame"].values
    
    # Bug Fix: If there is no data, return False immediately to avoid numpy errors
    if len(converged_frames) == 0:
        return False, False

    if len(converged_frames) * LOG_STEP < CONVERGENCE_DURATION:
        return False, False
        
    # Check Pre-Change
    # Convergence must be achieved such that 500 consecutive frames occur BEFORE change_frame
    converged_pre = has_continuous_sequence(converged_frames, CONVERGENCE_DURATION, boundary_end=change_frame)
    
    # Check Post-Change
    # Convergence must be achieved such that 500 consecutive frames occur AFTER change_frame
    converged_post = has_continuous_sequence(converged_frames, CONVERGENCE_DURATION, boundary_start=change_frame)
    
    return converged_pre, converged_post

def process_results(df):
    results = []
    
    # Group by RunID
    grouped = df.groupby("RunID")
    
    print(f"Processing {len(grouped)} runs...")
    
    count = 0
    for run_id, group in grouped:
        first_row = group.iloc[0]
        mode = int(first_row["Mode"])
        scale = float(first_row["Scale"])
        change_frame = int(first_row["ChangeFrame"])
        
        c_pre, c_post = analyze_run(group, change_frame)
        
        results.append({
            "RunID": run_id,
            "Mode": mode,
            "Scale": scale,
            "ChangeFrame": change_frame,
            "ConvergedPre": c_pre,
            "ConvergedPost": c_post
        })
        
        count += 1
        if count % 100 == 0:
            print(f"Processed {count} runs...", end="\r")

    print(f"Processed {count} runs... Done.")
    results_df = pd.DataFrame(results)
    return results_df

def aggregate_stats(results_df):
    # Group by Scenario (Mode, Scale, ChangeFrame)
    mode_map = {0: "Perfect", 1: "PNG", 2: "None"}
    
    summary = results_df.groupby(["Mode", "Scale", "ChangeFrame"]).agg(
        TotalRuns=("RunID", "count"),
        RunsConvergedPre=("ConvergedPre", "sum"),
        RunsConvergedPost=("ConvergedPost", "sum")
    ).reset_index()
    
    # Calculate percentages
    summary["PreConvergence%"] = (summary["RunsConvergedPre"] / summary["TotalRuns"]) * 100
    summary["PostConvergence%"] = (summary["RunsConvergedPost"] / summary["TotalRuns"]) * 100
    
    # Map mode names
    summary["ModeName"] = summary["Mode"].map(mode_map)
    
    # Reorder columns
    summary = summary[["ModeName", "Scale", "ChangeFrame", "TotalRuns", "PreConvergence%", "PostConvergence%"]]
    
    return summary

def main():
    df = load_data(LOG_FILE)
    if df is not None:
        if df.empty:
            print("dataset is empty.")
            return

        results_df = process_results(df)
        
        print("\nanalysis complete. Aggregating...")
        summary = aggregate_stats(results_df)
        
        print("\n=== Experiment Summary ===")
        print(summary.to_string(index=False))
        
        # Save summary
        summary.to_csv(SAVE_PATH, index=False)
        print(f"\nSummary saved to '{SAVE_PATH}'")

if __name__ == "__main__":
    main()
