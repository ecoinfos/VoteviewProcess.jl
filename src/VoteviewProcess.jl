module VoteviewProcess

    # Sub-modules
    include("loader.jl")
    include("integrity.jl")
    include("pipeline.jl")
    include("sample_gen.jl")

    using .Loader
    using .Integrity
    using .Pipeline
    using .SampleGen

    # Re-export key functions for user convenience
    export load_data
    export analyze_integrity
    export generate_voteview_data
    export generate_sample_from_local

end
