module PipelineTests
    using Test
    using DataFrames
    using CSV
    using VoteviewProcess

    # Helper to create mock CSVs in a temporary directory
    function setup_mock_data(dir::String)
        # 1. HSall_rollcalls.csv (Metadata)
        # Columns: congress, chamber, rollnumber, date, session, clerk_rollnumber, yeas, nays, present, question, result_code, vote_result, vote_desc, vote_question, dt
        # We only strictly need: congress, chamber, rollnumber
        metadata = DataFrame(
            congress = [110, 110, 110],
            chamber = ["House", "House", "House"],
            rollnumber = [1, 2, 3],
            date = ["2007-01-01", "2007-01-02", "2007-01-03"]
        )
        CSV.write(joinpath(dir, "HSall_rollcalls.csv"), metadata)
        
        # 2. HSall_members.csv (Members)
        # Columns: congress, chamber, icpsr, state_code, district_code, state_abbrev, party_code, occupant, last_means, bioname, bioguide_id, born, died
        # We need: congress, icpsr, party_code
        members = DataFrame(
            congress = [110, 110, 110, 110],
            icpsr = [1001, 1002, 1003, 1004], # 1001, 1002 active. 1003 no votes? 1004 active but perfect.
            party_code = [100, 200, 100, 200], # 100=Dem, 200=Rep
            bioname = ["MemA", "MemB", "MemC", "MemD"]
        )
        # Add a historical member (Congress 109) who is not in 110
        push!(members, (109, 9999, 100, "OldMem"))
        
        CSV.write(joinpath(dir, "HSall_members.csv"), members)
        
        # 3. HSall_votes.csv (Votes)
        # Columns: congress, chamber, rollnumber, icpsr, cast_code, prob
        # We need: congress, chamber, rollnumber, icpsr, cast_code
        # Votes for 110, 1, 2, 3
        # MemA (1001): 1, 6, 1
        # MemB (1002): 1, 1, 1
        # MemC (1003): No votes? (Maybe strictly inactive in this session?)
        # MemD (1004): 1, 1, 1
        
        votes = DataFrame(
            congress = Int[], chamber = String[], rollnumber = Int[], icpsr = Int[], cast_code = Int[]
        )
        
        # Vote 1
        push!(votes, (110, "House", 1, 1001, 1))
        push!(votes, (110, "House", 1, 1002, 1))
        push!(votes, (110, "House", 1, 1004, 1)) # 1004
        
        # Vote 2
        push!(votes, (110, "House", 2, 1001, 6)) # 6 is usually "N" or similar active
        push!(votes, (110, "House", 2, 1002, 1))
        push!(votes, (110, "House", 2, 1004, 1))
        
        # Vote 3 (Make MemA have a missing record => '-')
        # push!(votes, (110, "House", 3, 1001, 9)) # REMOVED to create gap 
        
        push!(votes, (110, "House", 3, 1002, 1))
        push!(votes, (110, "House", 3, 1004, 1))
        
        CSV.write(joinpath(dir, "HSall_votes.csv"), votes)
        
        # 4. HSall_parties.csv (Just file existence needed)
        parties = DataFrame(party_code = [100, 200], party_name = ["Dem", "Rep"])
        CSV.write(joinpath(dir, "HSall_parties.csv"), parties)
    end

    function run_pipeline_tests()
        @testset "Pipeline Integration with Mock Data" begin
            mktempdir() do data_path
                setup_mock_data(data_path)
                
                println("Running Integration Tests on Mock Data at: $data_path")

                # Test 1: Active Only (Default)
                # Should find 1001, 1002, 1004. (1003 is in members but no votes in 110)
                df_active = generate_voteview_data(data_path; start_congress=110, end_congress=110, active_only=true)
                
                @test nrow(df_active) == 3
                @test sort(df_active.SampleID) == [1001, 1002, 1004]
                
                # Check Sequences
                # MemA (1001): Vote 1 (1), Vote 2 (6), Vote 3 (Missing -> '-') => "16-"
                # MemB (1002): "111"
                # MemD (1004): "111"
                
                row_A = df_active[df_active.SampleID .== 1001, :][1, :]
                @test row_A.Voteview_res == "16-"
                
                row_B = df_active[df_active.SampleID .== 1002, :][1, :]
                @test row_B.Voteview_res == "111"

                # Test 2: Inactive / All Members
                # Should include 1003 (in 110 but inactive) and 9999 (in 109)
                df_all = generate_voteview_data(data_path; start_congress=110, end_congress=110, active_only=false)
                
                # Members in file: 1001, 1002, 1003, 1004, 9999. Total 5.
                @test nrow(df_all) == 5
                @test 9999 in df_all.SampleID
                @test 1003 in df_all.SampleID
                
                # Check Inactive Content
                row_9999 = df_all[df_all.SampleID .== 9999, :][1, :]
                @test row_9999.Voteview_res == "---"
                
                # Test 3: Strict Continuity
                # Should filter out 1001 (has '-'), 1003 (all '-'), 9999 (all '-')
                # Should keep 1002, 1004 (all '111')
                df_strict = generate_voteview_data(data_path; start_congress=110, end_congress=110, strict_continuity=true)
                
                @test nrow(df_strict) == 2
                @test Set(df_strict.SampleID) == Set([1002, 1004])
                
                println("  [PASS] Pipeline mock tests passed.")
            end
        end
    end
end
