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
            category_col::String="party_code"
        )

    Main pipeline to process Voteview data.
    """
    function generate_voteview_data(
        data_path::String;
        start_congress::Int,
        end_congress::Int,
        strict_continuity::Bool=false,
        active_only::Bool=true, # New argument
        simplify_votes::Bool=false,
        category_col::String="party_code"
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

        if !hasproperty(members_in_scope, Symbol(category_col))
             error("Category column '$category_col' not found in HSall_members.csv")
        end

        # Resolve Category (e.g. party_code) per ICPSR
        member_categories = combine(groupby(members_in_scope, :icpsr), category_col => Ref => :cats)
        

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
        
        member_categories.final_category = [get_mode(c) for c in member_categories.cats]
        # Filter out members with no valid category (likely bad data rows)
        filter!(row -> !isnothing(row.final_category), member_categories)
        
        # Target members calculation
        member_ids = if active_only
            unique(relevant_votes.icpsr)
        else
            unique(members_in_scope.icpsr) # All members in selected congresses
        end
        
        # Filter member_categories to only include the target members
        member_map = filter(row -> row.icpsr in member_ids, member_categories)
        
        # Sort by ICPSR for consistent ordering (optional but good for debugging)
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
        result_df = DataFrame(
            SampleID = Int[],
            Categories = String[],
            Voteview_res = String[]
        )
        
        for row in eachrow(member_map)
            mid = row.icpsr
            cat = string(row.final_category)
            seq = String(member_sequences[mid])
            
            # Strict Continuity Check
            if strict_continuity && ('-' in seq)
                continue
            end
            
            push!(result_df, (mid, cat, seq))
        end
        
        sort!(result_df, :SampleID)
        
        # 7. Integrity Check
        analyze_integrity(result_df)
        
        return result_df
    end

end
