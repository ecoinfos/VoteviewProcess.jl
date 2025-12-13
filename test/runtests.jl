using Test
using VoteviewProcess
include("unit_tests.jl")
include("pipeline_tests.jl")

@testset "VoteviewProcess.jl Tests" begin
    # 1. Unit Tests
    UnitTests.run_unit_tests()

    # 2. Pipeline Tests
    PipelineTests.run_pipeline_tests()
end
