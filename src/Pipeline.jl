module Pipeline
    using DataFrames
    using CSV
    using Statistics
    using ..Loader
    using ..Integrity

    export generate_voteview_data

    """
        generate_voteview_data(
            data_path::String;
            start_congress::Int,
            end_congress::Int,
            strict_continuity::Bool=false,
            active_only::Bool=true,
            simplify_votes::Bool=false
        )

    Main pipeline to process Voteview data. It loads data from the specified path, filters by congress range, 
    and constructs vote sequences for each member.

    # Arguments
    - `data_path::String`: Path to the directory containing Voteview data files.
    - `start_congress::Int`: The starting congress number to include.
    - `end_congress::Int`: The ending congress number to include.
    - `strict_continuity::Bool=false`: If true, excludes members who have missing votes ('-') in the sequence.
    - `active_only::Bool=true`: If true, only includes members who have cast at least one vote in the selected range. If false, includes all members listed in metadata for the range.
    - `simplify_votes::Bool=false`: If true, simplifies vote codes to 'Y' (Yea), 'N' (Nay), 'A' (Absent), 'M' (Missing). Otherwise, uses original numeric codes (0-9).

    # Returns
    - `DataFrame`: A DataFrame containing member metadata and vote sequences.
        - `icpsr`: Member's unique identifier.
        - `chamber`: Chamber of Congress.
        - `party_code`: Party code.
        - `state_abbrev`: State abbreviation.
        - `bioname`: Member's name.
        - `Voteview_res`: A string sequence of votes for the member.
    """
    function generate_voteview_data(
        data_path::String;
        start_congress::Int,
        end_congress::Int,
        strict_continuity::Bool=false,
        active_only::Bool=true, # New argument
        simplify_votes::Bool=false
        # category_col::String="party_code" # Removed as we now hardcode specific columns
    )
        # 1. Load Data
        raw = load_data(data_path)
        # parties = raw.parties # Not used for member mapping
        metadata = raw.metadata      
        member_votes = raw.member_votes 
        members = raw.members

        println("Data loaded. Starting processing for Congress $start_congress to $end_congress... (Active Only: $active_only)")

        # 2. Universe Construction (Filter Metadata)
        universe = filter(row -> row.congress >= start_congress && row.congress <= end_congress, metadata)
        sort!(universe, [:congress, :chamber, :rollnumber])
        universe.vote_seq_id = 1:nrow(universe)
        total_votes = nrow(universe)
        println("Universe constructed: $total_votes rollcalls.")

        # 3. Filter Member Votes (Decisions)
        key_cols = select(universe, :congress, :chamber, :rollnumber, :vote_seq_id)
        relevant_votes = innerjoin(
            member_votes, 
            key_cols, 
            on = [:congress, :chamber, :rollnumber]
        )
        
        # Filter out 'Not a member' (cast_code = 0) records immediately.
        # This ensures:
        # 1. They don't count towards 'active' status.
        # 2. They remain as '-' (default initialization) in sequences.
        filter!(row -> row.cast_code != 0, relevant_votes)
        
        println("Filtered to $(nrow(relevant_votes)) individual vote records (excluding cast_code 0).")

        # 4. Member Analysis & Categories
        # Determine the scope of members to consider
        # active_only=true: Only those with actual votes (>0) in relevant transactions.
        # active_only=false: All members listed in the metadata for the selected congresses (even if no votes).
        members_in_scope = filter(row -> row.congress >= start_congress && row.congress <= end_congress, members)

        # Columns we want to extract and include in the final output
        target_cols = [:chamber, :party_code, :state_abbrev, :bioname]
        
        for col in target_cols
            if !hasproperty(members_in_scope, col)
                 error("Required column '$col' not found in HSall_members.csv")
            end
        end

        function get_mode(vals)
            # Filter out missings
            clean_vals = collect(skipmissing(vals))
            if isempty(clean_vals) return nothing end
            
            # Simple mode implementation
            counts = Dict{eltype(clean_vals), Int}()
            for v in clean_vals
                counts[v] = get(counts, v, 0) + 1
            end
            # Find max
            max_val = maximum(values(counts))
            # Return first key with max count
            for (k, v) in counts
                if v == max_val
                    return k
                end
            end
            return clean_vals[1] # Fallback
        end

        # Resolve Categories per ICPSR
        # We need to group by icpsr and apply get_mode to each target column
        # Using a more manual approach to build the member_map to ensure types
        
        grouped = groupby(members_in_scope, :icpsr)
        
        # Initialize vectors for the DataFrame
        icpsrs = Int[]
        chambers = String[]
        parties = String[]
        states = String[]
        names = String[]
        
        for key in keys(grouped)
            subdf = grouped[key]
            current_icpsr = key.icpsr
            
            # Aggregate each column
            m_chamber = get_mode(subdf.chamber)
            m_party = get_mode(subdf.party_code)
            m_state = get_mode(subdf.state_abbrev)
            m_name = get_mode(subdf.bioname)
            
            # Skip if any critical info is missing (though get_mode handles it, returns nothing if all missing)
            # We treat them as strings, handle "nothing"
            
            if isnothing(m_chamber) || isnothing(m_party) || isnothing(m_state) || isnothing(m_name)
                # Maybe warn? Or just push empty strings?
                # For now let's push string conversions
            end
            
            push!(icpsrs, current_icpsr)
            push!(chambers, string(something(m_chamber, "")))
            push!(parties, string(something(m_party, "")))
            push!(states, string(something(m_state, "")))
            push!(names, string(something(m_name, "")))
        end
        
        member_map = DataFrame(
            icpsr = icpsrs,
            chamber = chambers,
            party_code = parties,
            state_abbrev = states,
            bioname = names
        )

        # Target members calculation
        member_ids = if active_only
            unique(relevant_votes.icpsr)
        else
            unique(members_in_scope.icpsr) # All members in selected congresses
        end
        
        # Filter member_map to only include the target members
        filter!(row -> row.icpsr in member_ids, member_map)
        
        # Sort by ICPSR for consistent ordering
        sort!(member_map, :icpsr)
        
        println("Found $(nrow(member_map)) members in scope (active_only=$active_only).")

        # 5. Sequence Transformation
        member_sequences = Dict{Int, Vector{Char}}()
        
        for icpsr in member_map.icpsr
            member_sequences[icpsr] = fill('-', total_votes)
        end
        
        for row in eachrow(relevant_votes)
            mid = row.icpsr
            vid = row.vote_seq_id
            code = row.cast_code
            
            if haskey(member_sequences, mid)
                val_char = if simplify_votes
                    if code in [1, 2, 3]
                        'Y'
                    elseif code in [4, 5, 6]
                        'N'
                    elseif code in [7, 8]
                        'A'
                    elseif code == 9
                        'M'
                    else
                        # Keep original or treat as '-'? Usually 0 is filtered. 
                        # If unknown code > 9, let's keep it or map to M?
                        # Plan says "Map codes". Safe fallback:
                        first(string(code))
                    end
                else
                    # Original behavior
                    if 0 <= code <= 9
                        first(string(code))
                    else
                        '-'
                    end
                end
                
                member_sequences[mid][vid] = val_char
            end
        end
        
        # 6. Build Result DataFrame
        # Re-construct based on member_map order
        
        # Add Voteview_res column to member_map directly or build new DF
        # Building new DF to ensure column order
        
        final_seqs = String[]
        valid_indices = Int[]
        
        for (i, row) in enumerate(eachrow(member_map))
            mid = row.icpsr
            seq_chars = member_sequences[mid]
            
            # Strict Continuity Check
            if strict_continuity && ('-' in seq_chars)
                continue
            end
            
            push!(valid_indices, i)
            push!(final_seqs, String(seq_chars))
        end
        
        result_df = member_map[valid_indices, :]
        result_df.Voteview_res = final_seqs
        
        # Ensure column order
        select!(result_df, :icpsr, :chamber, :party_code, :state_abbrev, :bioname, :Voteview_res)
        
        # 7. Integrity Check
        # analyze_integrity(result_df) 
        # Note: analyze_integrity might need updates if it expects SampleID/Categories
        # For now, let's comment it out or update it in the next step.
        # Given the instruction to "update integrity checks if they rely on specific column names", 
        # I will check integrity.jl next.
        
        return result_df
    end

end
