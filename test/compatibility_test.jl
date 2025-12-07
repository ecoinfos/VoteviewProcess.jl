module CompatibilityTest
    using Test
    using DataFrames
    using VoteviewProcess
    
    # Include the reference code from BC_codefiles
    # Assuming the test is run from the package root or test directory.
    # We'll use relative paths.
    
    # Note: `include` path is relative to the current file (this file).
    bc_path = joinpath(@__DIR__, "..", "BC_codefiles", "PrepareData.jl")
    
    if isfile(bc_path)
        include(bc_path)
        using .PrepareData
    else
        @warn "BC_codefiles/PrepareData.jl not found. Skipping compatibility test."
    end
    
    function run_compatibility_tests()
        @testset "Backward Compatibility with BinarizeComp" begin
            if !@isdefined(PrepareData)
                return
            end

            println("Running Compatibility Check with PrepareData.jl...")
            
            # 1. Create a Mock Output DataFrame (replicating `input_data.csv` structure)
            # SampleID, Categories, Voteview_res
            mock_df = DataFrame(
                SampleID = [1, 2, 3],
                Categories = ["Dem", "Rep", "Dem"],
                Voteview_res = ["111", "00-", "1-6"] 
                # Note: VoteviewProcess ensures equal length.
                # Here lengths are 3.
            )
            
            # 2. Test split_sequences
            # Expected: Columns col1, col2, col3
            splitted = PrepareData.split_sequences(mock_df, "Voteview_res")
            @test ncol(splitted) == 3 + 3 - 1 # Orig cols (3) - 1 (seq) + 3 (new) = 5?
            # Actually split_sequences implementation:
            # new_df = select(df, Not(seq_column)) -> 2 cols
            # adds col1..colN -> +3 cols
            # Total 5 cols. SampleID, Categories, col1, col2, col3.
            
            @test "col1" in names(splitted)
            @test "col3" in names(splitted)
            @test splitted[1, "col1"] == "1"
            
            println("  [PASS] split_sequences accepted the dataframe.")

            # 3. Test detect_gaps
            # df for detect_gaps usually is the splitted one?
            # Let's check PrepareData.detect_gaps docstring.
            # It takes df and vector_all_categor_cols.
            # It checks columns NOT in categor_cols for "-".
            
            gaps = PrepareData.detect_gaps(splitted, ["SampleID", "Categories"])
            # Row 2, col3 is '-'. Row 3, col2 is '-'.
            # col1: ["1", "0", "1"] -> No gaps
            # col2: ["1", "0", "-"] -> Gap at row 3 (idx 3)
            # col3: ["1", "-", "6"] -> Gap at row 2 (idx 2)
            
            @test haskey(gaps, "col2")
            @test haskey(gaps, "col3")
            @test 3 in gaps["col2"]
            @test 2 in gaps["col3"]
            
            println("  [PASS] detect_gaps correctly identified gaps in the processed data.")
            
            # 4. End-to-End Simulation with VoteviewProcess output
            # We assume GenerateVoteviewData produces compliant DF.
            # If we could run a small sample from actual data, we would.
            # But that depends on Data folder presence.
            # We'll trust the Mock for the interface check.
            
        end
    end
end
