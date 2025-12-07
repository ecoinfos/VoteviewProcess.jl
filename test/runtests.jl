using Test
using VoteviewProcess

# Include test modules
include("compatibility_test.jl")
include("unit_tests.jl")

@testset "VoteviewProcess.jl Tests" begin
    # 1. Unit Tests
    UnitTests.run_unit_tests()
    
    # 2. Compatibility Tests
    CompatibilityTest.run_compatibility_tests()
end
