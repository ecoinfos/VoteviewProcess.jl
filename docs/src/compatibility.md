# Compatibility Certification

**VoteviewProcess.jl** is specifically designed to produce input data compatible with **BinarizeComp.jl**.

## Certified Logic

The output of this package has been verified against the `BC_codefiles` logic found in `PrepareData.jl`.

### Key Compatibility Features:

1.  **Sequence Alignment**: The `Voteview_res` column allows direct use of `split_sequences()`.
2.  **Gap Detection**: Hyphens (`-`) are correctly recognized as gaps by `detect_gaps()`.
3.  **Missing Values**: No `missing` types are present in the sequence data, ensuring `detect_missing_values()` returns a clean state for the sequence columns.

## Integration Test

The package includes an automated compatibility test (`test/compatibility_test.jl`) that:
1.  Loads the reference logic from `BC_codefiles`.
2.  Passes VoteviewProcess-style data to `PrepareData` functions.
3.  Verifies that no errors occur and logic remains consistent.
