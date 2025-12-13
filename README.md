# VoteviewProcess.jl

[![Stable](https://img.shields.io/badge/docs-stable-blue.svg)](https://ecoinfos.github.io/VoteviewProcess.jl/stable/)
[![Dev](https://img.shields.io/badge/docs-dev-blue.svg)](https://ecoinfos.github.io/VoteviewProcess.jl/dev/)
[![Build Status](https://github.com/ecoinfos/VoteviewProcess.jl/actions/workflows/CI.yml/badge.svg?branch=master)](https://github.com/ecoinfos/VoteviewProcess.jl/actions/workflows/CI.yml?query=branch%3Amaster)
[![Coverage](https://codecov.io/gh/ecoinfos/VoteviewProcess.jl/branch/master/graph/badge.svg)](https://codecov.io/gh/ecoinfos/VoteviewProcess.jl)

**VoteviewProcess.jl** is a Julia package designed to process legislative roll-call data from [Voteview.com](https://voteview.com) into a sequence format compatible with **BinarizeComp.jl**.

It automates the transformation of raw CSV data into clean, aligned sequences of voting behavior, ensuring data integrity for downstream biological or social sequence analysis.

## Key Features

* **Automated Pipeline**: Converts raw Voteview CSVs into aligned sequence data.
* **Integrity Checks**: Automatically verifies data quality (sequence alignment, valid characters, sparsity).
* **Compatibility**: Produces `SampleID`, `Categories`, and `Voteview_res` formats certified for **BinarizeComp.jl**.
* **Gap Detection**: accurately identifies and handles missing votes or non-membership periods.

## Installation

This package is currently not registered in the General registry. You can install it directly from GitHub:

```julia
using Pkg
Pkg.add(url="[https://github.com/ecoinfos/VoteviewProcess.jl](https://github.com/ecoinfos/VoteviewProcess.jl)")
```

## Quick Start

### 1. Data Preparation

First, download the raw data files from [Voteview.com](https://voteview.com/data) (Select "House" or "Senate" or both). You need the following four files placed in a `Data/` directory:

* `HSall_members.csv`
* `HSall_rollcalls.csv`
* `HSall_votes.csv`
* `HSall_parties.csv`

### 2. Running the Pipeline

Use the `generate_voteview_data` function to process the data for a specific Congress range.

```julia
using VoteviewProcess
using DataFrames

# Configuration
data_path = "Data/"      # Directory containing the CSV files
start_congress = 110     # Starting Congress number
end_congress = 113       # Ending Congress number

# Execute Pipeline
df = generate_voteview_data(
    data_path;
    start_congress = start_congress,
    end_congress = end_congress,
    active_only = true,         # true: Process only members active in this range
    strict_continuity = false,  # false: Allow members with some gaps/absences
    category_col = "party_code" # Column to use for categorization
)

# Output is a DataFrame containing:
# - SampleID: The member's ICPSR code
# - Categories: The member's party code (or specified category)
# - Voteview_res: The sequence string of votes (0-9) and gaps (-)
```

### 3. Output Format

The resulting `DataFrame` is ready for analysis or further processing:

| SampleID | Categories | Voteview_res |
| :--- | :--- | :--- |
| `1001` | `100` | `161116-11...` |
| `1002` | `200` | `111611111...` |

## Data Integrity & Metrics

The pipeline automatically runs `analyze_integrity(df)` to ensure the quality of the generated data. It checks:

1.  **Alignment**: Ensures every sequence string has the exact same length (matching the total rollcalls in the selected universe).
2.  **Character Validity**: Checks that only valid voting codes (0-9) and gap markers (-) are present.
3.  **Sparsity**: Reports the percentage of gaps (`-`) for each member.
4.  **Continuity**: Summarizes how many members have full participation vs. partial participation.

## Compatibility with BinarizeComp.jl

The output of `VoteviewProcess.jl` is strictly tested to be compatible with `BinarizeComp.jl`.
* Hyphens (`-`) are correctly interpreted as gaps.
* No `missing` types are left in the sequence column.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
