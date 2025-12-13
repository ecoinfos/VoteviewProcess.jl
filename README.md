# VoteviewProcess.jl

[![Stable](https://img.shields.io/badge/docs-stable-blue.svg)](https://ecoinfos.github.io/VoteviewProcess.jl/stable/)
[![Dev](https://img.shields.io/badge/docs-dev-blue.svg)](https://ecoinfos.github.io/VoteviewProcess.jl/dev/)
[![Build Status](https://github.com/ecoinfos/VoteviewProcess.jl/actions/workflows/CI.yml/badge.svg?branch=master)](https://github.com/ecoinfos/VoteviewProcess.jl/actions/workflows/CI.yml?query=branch%3Amaster)
[![Coverage](https://codecov.io/gh/ecoinfos/VoteviewProcess.jl/branch/master/graph/badge.svg)](https://codecov.io/gh/ecoinfos/VoteviewProcess.jl)

**VoteviewProcess.jl** is a Julia package designed to process legislative roll-call data from [Voteview.com](https://voteview.com) into a sequence format compatible with **BinarizeComp.jl**.

## Key Features

* **Data Pipeline**: Automates the transformation of raw Voteview CSVs into clean sequence data.
* **Integrity Checks**: Automatically verifies data quality, including sequence alignment, valid character sets, and sparsity analysis.
* **Compatibility**: Certified to produce `SampleID`, `Categories`, and `Voteview_res` formats required by downstream biological sequence analysis tools.

## Installation

```julia
using Pkg
Pkg.add(url="[https://github.com/ecoinfos/VoteviewProcess.jl](https://github.com/ecoinfos/VoteviewProcess.jl)")
```

# Quick Start
1. Prepare Data
Download the following files from Voteview.com (House and Senate) and place them in your Data/ directory:

HSall_members.csv

HSall_rollcalls.csv

HSall_votes.csv

HSall_parties.csv

2. Run the Pipeline
Use generate_voteview_data to process the data for a specific Congress range.

Julia

using VoteviewProcess

# Configuration
data_path = "Data/"
start_congress = 110
end_congress = 113

# Generate Data
df = generate_voteview_data(
    data_path;
    start_congress = start_congress,
    end_congress = end_congress,
    active_only = true,         # Filter for active members only
    strict_continuity = false   # Set true to exclude members with gaps
)

# Output is a DataFrame with: SampleID, Categories, Voteview_res
Data Integrity & Metrics
The package performs rigorous checks during processing:

Alignment: Ensures all output sequences have identical lengths corresponding to the total rollcalls.

Sparsity: Calculates the percentage of missed votes (hyphens) for each member.

Continuity: Identifies members with full vs. partial participation.

License
This project is licensed under the MIT License - see the LICENSE file for details.
