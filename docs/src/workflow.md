# Workflow Guide

## 1. Data Preparation

To use VoteviewProcess.jl, you must first obtain the raw data files from [Voteview.com](https://voteview.com/data).

1.  Download the **House and Senate** files in CSV format.
2.  Ensure you have the following four files:
    *   `HSall_members.csv`
    *   `HSall_rollcalls.csv`
    *   `HSall_votes.csv`
    *   `HSall_parties.csv`
3.  Place these files in a directory (e.g., `Data/` in your project root).

## 2. Running the Pipeline

You can process the data for a specific Congress range using `generate_voteview_data`.

```julia
using VoteviewProcess
using DataFrames

# Configuration
data_path = "Data/"
output_file = "input_data.csv"
start_congress = 110
end_congress = 113

# Execution
df = generate_voteview_data(
    data_path;
    start_congress = start_congress,
    end_congress = end_congress,
    category_col = "party_code" # Column in HSall_members.csv to use as category
)
```

## 3. Interpreting Data Quality

The pipeline automatically runs `analyze_integrity` and prints a report.

### Key Metrics:

*   **Alignment**: All output strings in `Voteview_res` MUST have the exact same length (Total rollcalls in universe).
*   **Sparsity**: Shows the percentage of hyphen characters (`-`). High sparsity means the member was not present for many votes (e.g., joined late or left early).
*   **Continuity**:
    *   **Full Participation**: Members with 0% gaps.
    *   **Partial Participation**: Members with >0% gaps.

## 4. Output Format

The output DataFrame contains:

| SampleID | Categories | Voteview_res |
| :--- | :--- | :--- |
| `icpsr` (Int) | `party_code` (String) | Sequence of `0-9` and `-` |

This format is certified for use with `BinarizeComp.jl`.
