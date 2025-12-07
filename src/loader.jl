module Loader
    using CSV
    using DataFrames
    using Dates

    export load_data

    """
        load_data(data_path::String)

    Loads the four required Voteview CSV files from the specified directory.
    
    # Arguments
    - `data_path`: Path to the directory containing the files.

    # Returns
    - A named tuple: `(parties, metadata, member_votes, members)`.
      - `parties`: HSall_parties.csv
      - `metadata`: HSall_rollcalls.csv (Vote Metadata)
      - `member_votes`: HSall_votes.csv (Individual Votes)
      - `members`: HSall_members.csv
    """
    function load_data(data_path::String)
        # Define expected filenames
        # Based on inspection:
        # HSall_rollcalls.csv contains [congress, chamber, rollnumber, date, ...] -> This is METADATA.
        # HSall_votes.csv contains [congress, chamber, rollnumber, icpsr, cast_code, ...] -> This is MEMBER VOTES.
        
        files = Dict(
            :parties => "HSall_parties.csv",
            :metadata => "HSall_rollcalls.csv", 
            :member_votes => "HSall_votes.csv", 
            :members => "HSall_members.csv"
        )

        data = Dict{Symbol, DataFrame}()

        for (key, filename) in files
            full_path = joinpath(data_path, filename)
            if !isfile(full_path)
                error("Required file not found: $full_path")
            end
            
            println("Loading $filename...")
            # For member_votes (huge), we might want to specify types to save memory/speed?
            # but usually CSV.jl is fast.
            data[key] = CSV.read(full_path, DataFrame; missingstring=["", "NA"])
        end

        return (
            parties = data[:parties],
            metadata = data[:metadata],
            member_votes = data[:member_votes],
            members = data[:members]
        )
    end
end
