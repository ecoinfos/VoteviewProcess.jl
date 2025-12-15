module OutputStructureTests
    using Test
    using DataFrames
    using CSV
    using VoteviewProcess
    # using YAML # Dependency not present in Project.toml yet

    function run_output_structure_tests()
        @testset "Output Structure and Saving Tests" begin
            # Setup Mock Data
            mktempdir() do dir
                # println("Temporary Directory for Output Tests: $dir")
                
                # 1. Metadata
                metadata = DataFrame(
                    congress = [110, 110],
                    chamber = ["House", "House"],
                    rollnumber = [1, 2],
                    date = ["2007-01-01", "2007-01-02"],
                    vote_desc = ["D1", "D2"],
                    vote_question = ["Q1", "Q2"]
                )
                CSV.write(joinpath(dir, "HSall_rollcalls.csv"), metadata)
                
                # 2. Members
                members = DataFrame(
                    congress = [110, 110],
                    icpsr = [1001, 1002], 
                    party_code = [100, 200], 
                    chamber = ["House", "House"],
                    state_abbrev = ["NY", "CA"],
                    bioname = ["A", "B"]
                )
                CSV.write(joinpath(dir, "HSall_members.csv"), members)
                
                # 3. Votes
                votes = DataFrame(
                    congress = [110, 110, 110, 110], 
                    chamber = ["House", "House", "House", "House"], 
                    rollnumber = [1, 1, 2, 2], 
                    icpsr = [1001, 1002, 1001, 1002], 
                    cast_code = [1, 6, 1, 1]
                )
                CSV.write(joinpath(dir, "HSall_votes.csv"), votes)
                
                # 4. Parties
                parties = DataFrame(party_code = [100, 200], party_name = ["Dem", "Rep"])
                CSV.write(joinpath(dir, "HSall_parties.csv"), parties)
                
                # Run Pipeline
                # Updated to match current pipeline signature (single return)
                members_df = generate_voteview_data(dir; start_congress=110, end_congress=110)
                
                # println("\n--- Members DataFrame ---")
                # println(members_df)
                
                # Check Columns
                required_cols = ["icpsr", "party_code", "chamber", "state_abbrev", "bioname", "Voteview_res"]
                for col in required_cols
                    @test col in names(members_df)
                end
                
                # Check Values
                # 1001: 1, 1 -> "11"
                row_1001 = members_df[members_df.icpsr .== 1001, :][1, :]
                @test row_1001.Voteview_res == "11" 
                
                # TODO: Implement save_voteview_data and enable these tests
                # println("\nTesting Save...")
                # save_voteview_data(members_df, votes_df, joinpath(dir, "verify_out"))
                # if isfile(joinpath(dir, "verify_out_members.yaml"))
                #     println("[PASS] YAML file created.")
                # else
                #     println("[FAIL] YAML file not created.")
                # end
            end
        end
    end
end


