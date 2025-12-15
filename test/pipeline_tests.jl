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
            chamber = ["House", "House", "House", "House"],
            state_abbrev = ["NY", "CA", "TX", "FL"],
            bioname = ["MemA", "MemB", "MemC", "MemD"]
        )
        # Add a historical member (Congress 109) who is not in 110
        push!(members, (109, 9999, 100, "House", "NY", "OldMem"))
        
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

        # Vote 4: Explicit Cast Code 0 (Not a Member)
        # Add metadata for Vote 4
        push!(metadata, (110, "House", 4, "2007-01-04")) 
        CSV.write(joinpath(dir, "HSall_rollcalls.csv"), metadata)
        
        # Helper: MemB (1002) is active (1)
        # Helper: MemD (1004) is 0 (Not Member)
        # Helper: MemE (1005) is ONLY 0 (should be excluded from active_only)
        
        push!(votes, (110, "House", 4, 1002, 1))
        push!(votes, (110, "House", 4, 1004, 0)) # Should show as gap '-'
        push!(votes, (110, "House", 4, 1005, 0)) # 1005 Only vote is 0

        # Add 1005 to members
        push!(members, (110, 1005, 100, "House", "WA", "MemE"))
        CSV.write(joinpath(dir, "HSall_members.csv"), members)
        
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
                # Should find 1001, 1002, 1004. 
                # 1003 is inactive (no votes).
                # 1005 has only '0' vote -> Not Active -> Excluded.
                df_active = generate_voteview_data(data_path; start_congress=110, end_congress=110, active_only=true)
                
                @test nrow(df_active) == 3
                @test sort(df_active.icpsr) == [1001, 1002, 1004]
                @test !(1005 in df_active.icpsr)
                
                # Check Metadata Columns
                @test "chamber" in names(df_active)
                @test "party_code" in names(df_active)
                @test "state_abbrev" in names(df_active)
                @test "bioname" in names(df_active)
                
                # Verify types are String
                @test eltype(df_active.chamber) == String
                @test eltype(df_active.party_code) == String
                
                # Check specific values
                # MemA (1001): Party 100 -> "100"
                row_A = df_active[df_active.icpsr .== 1001, :][1, :]
                @test row_A.party_code == "100"
                @test row_A.Voteview_res == "16--"
                
                row_B = df_active[df_active.icpsr .== 1002, :][1, :]
                @test row_B.Voteview_res == "1111"
                
                row_D = df_active[df_active.icpsr .== 1004, :][1, :]
                @test row_D.Voteview_res == "111-"

                # Test 2: Inactive / All Members
                # Should include 1003, 1005 (who has code 0).
                # Should exclude 9999 (Congress 109, out of range).
                df_all = generate_voteview_data(data_path; start_congress=110, end_congress=110, active_only=false)
                
                # Members total available: 1001, 1002, 1003, 1004, 1005, 9999.
                # In Scope (Congress 110): 1001, 1002, 1003, 1004, 1005. (Total 5)
                # Out of Scope: 9999.
                @test nrow(df_all) == 5
                @test 1005 in df_all.icpsr
                @test !(9999 in df_all.icpsr)
                
                # Check Inactive Content (1003 and 1005 should be ----)
                row_1003 = df_all[df_all.icpsr .== 1003, :][1, :]
                @test row_1003.Voteview_res == "----" 
                
                # Test 3: Strict Continuity
                # Should filter out 1001 ('16--'), 1003 ('----'), 9999 ('----'), 1004 ('111-'), 1005 ('---0'->'----')
                # Should keep ONLY 1002 ('1111')
                df_strict = generate_voteview_data(data_path; start_congress=110, end_congress=110, strict_continuity=true)
                
                @test nrow(df_strict) == 1
                @test df_strict.icpsr[1] == 1002
                
                # Test 4: Simplify Votes
                # MemA (1001) in active only has: Vote 1 (1->Y), Vote 2 (6->N), Vote 3 (Total Missing -> '-')
                # MemB (1002) has: Vote 1 (1->Y), Vote 2 (1->Y), Vote 3 (1->Y), Vote 4 (1->Y)
                # Let's add more variety to MemB to test A/M?
                # Actually let's trust the mapping logic if basic Y/N works, or add a specific test.
                
                # We can check defaults again with simplify_votes=true
                df_simp = generate_voteview_data(data_path; start_congress=110, end_congress=110, active_only=true, simplify_votes=true)
                
                row_A_s = df_simp[df_simp.icpsr .== 1001, :][1, :]
                # Original "16--" -> "YN--"
                # Wait, Vote 3 is gap '-' (no record). Vote 4 is gap '-' (no record).
                # Wait, test setup had Vote 1, 2, 3(missing), 4(missing).
                # Actually setup currently:
                # V1: 1001(1)
                # V2: 1001(6)
                # V3: Gap
                # V4: Gap? 
                # (We commented out V3 for 1001. We never added V4 for 1001).
                # So "16--" -> "YN--"
                
                @test row_A_s.Voteview_res == "YN--"
                
                println("  [PASS] Pipeline mock tests passed.")
            end
        end
    end
end
