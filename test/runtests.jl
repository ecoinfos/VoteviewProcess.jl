using Test
using VoteviewProcess
include("UnitTests.jl")
include("PipelineTests.jl")
include("VerifyOutputStructure.jl")

@testset "VoteviewProcess.jl Tests" begin
    # 1. Unit Tests
    UnitTests.run_unit_tests()

    # 2. Pipeline Tests
    PipelineTests.run_pipeline_tests()

    # 3. Output Structure Tests
    OutputStructureTests.run_output_structure_tests()
end
