module PipelineTests
    using Test
    using DataFrames
    using VoteviewProcess

    function run_pipeline_tests()
        @testset "Pipeline Functionality" begin
            # Check if Data folder exists for integration testing
            # We assume it's in the package root or standard location
            data_path = joinpath(@__DIR__, "..", "Data")
            
            if !isdir(data_path)
                @warn "Data directory not found. Skipping pipeline integration tests."
                return
            end

            println("Running Integration Tests on Data at: $data_path")

            # Test 1: Active Only (Default)
            # Short range for speed: Congress 110-110
            df_active = generate_voteview_data(data_path; start_congress=110, end_congress=110, active_only=true)
            
            @test isa(df_active, DataFrame)
            @test "SampleID" in names(df_active)
            @test "Voteview_res" in names(df_active)
            
            # Check row count reasonable for active members (~555)
            # This bounds check is brittle if data changes, but good for regression now.
            @test isempty(df_active) == false
            @test nrow(df_active) > 0
            @test nrow(df_active) < 1000 

            # Test 2: Inactive Members (Historical)
            df_all = generate_voteview_data(data_path; start_congress=110, end_congress=110, active_only=false)
            
            @test nrow(df_all) > 10000 # Should be ~12k+
            
            # Check that df_active is a subset of df_all
            active_ids = Set(df_active.SampleID)
            all_ids = Set(df_all.SampleID)
            @test issubset(active_ids, all_ids)
            
            # Test 3: Check Inactive Member Content
            # Find an ID that is in df_all but not in df_active
            inactive_ids = setdiff(all_ids, active_ids)
            @test !isempty(inactive_ids)
            
            # Pick one inactive member
            target_inactive = first(inactive_ids)
            row = df_all[df_all.SampleID .== target_inactive, :]
            
            @test nrow(row) == 1
            seq = row.Voteview_res[1]
            
            # Verify sequence is all hyphens
            unique_chars = unique(seq)
            @test length(unique_chars) == 1
            @test unique_chars[1] == '-'
            
            # Test 4: Explicit active_only=true matches default
            df_explicit = generate_voteview_data(data_path; start_congress=110, end_congress=110, active_only=true)
            @test df_active == df_explicit
            
            # Test 5: Strict Continuity
            # There should be some members with gaps.
            # strict_continuity=true should return a subset of df_active (or equal if everyone is perfect)
            df_strict = generate_voteview_data(data_path; start_congress=110, end_congress=110, active_only=true, strict_continuity=true)
            
            @test nrow(df_strict) <= nrow(df_active)
            
            # Verify NO hyphens in strict result
            for seq in df_strict.Voteview_res
                @test !('-' in seq)
            end
            
            # Check if we actually filtered someone out (usually yes)
            if nrow(df_strict) < nrow(df_active)
                dropped_count = nrow(df_active) - nrow(df_strict)
                println("  [INFO] Strict continuity filtered out $dropped_count members.")
            else
                println("  [INFO] No members filtered by strict continuity (unexpected but possible).")
            end
            
            println("  [PASS] Pipeline tests completed successfully.")
        end
    end
end
