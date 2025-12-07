module UnitTests
    using Test
    using DataFrames
    using VoteviewProcess

    function run_unit_tests()
        @testset "Integrity Checks" begin
            # Test Good Df
            good_df = DataFrame(SampleID=[1], Categories=["A"], Voteview_res=["101"])
            stats = analyze_integrity(good_df)
            @test stats["length"] == 3
            @test stats["avg_sparsity"] == 0.0
            
            # Test Bad Alignment
            bad_align_df = DataFrame(SampleID=[1, 2], Voteview_res=["11", "1"])
            @test_throws ErrorException analyze_integrity(bad_align_df)
            
            # Test Bad Char
            bad_char_df = DataFrame(SampleID=[1], Voteview_res=["1X1"])
            @test_throws ErrorException analyze_integrity(bad_char_df)
        end
    end
end
