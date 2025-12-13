module Integrity
    using DataFrames
    using Statistics

    export analyze_integrity

    """
        analyze_integrity(df::DataFrame)

    performs a series of integrity checks on the processed Voteview DataFrame.
    
    # Checks:
    1. Alignment: All `Voteview_res` strings must be of the same length.
    2. Character Check: Only valid characters (digits 0-9 and hyphen -) are allowed.
    3. Sparsity: Reports the percentage of missing values (hyphens) per member.
    4. Continuity: Reports fully continuous vs partial members.

    # Returns
    - A Dict containing validation results and stats.
    """
    function analyze_integrity(df::DataFrame)
        println("\n--- Starting Data Integrity Analysis ---")
        
        # 1. Alignment Check
        lengths = length.(df.Voteview_res)
        if isempty(lengths)
            println("[WARN] DataFrame is empty. Skipping integrity check.")
            return Dict(
                "length" => 0,
                "avg_sparsity" => 0.0,
                "full_participation_count" => 0
            )
        end
        unique_lengths = unique(lengths)
        
        if length(unique_lengths) > 1
            error("ALIGNMENT ERROR: Found multiple string lengths: $unique_lengths. All rows must have equal length.")
        end
        n_votes = unique_lengths[1]
        println("[PASS] Alignment Check: All $(nrow(df)) rows have length $n_votes.")

        # 2. Character Check
        # Valid cast codes in Voteview are usually digits 0-9. '- ' is our filler.
        # We also want to ensure no 'missing' values in the column itself (which should be strings).
        # Allowed: 0-9, -, and now Y, N, A, M (if simplify_votes is used)
        invalid_chars_mask = occursin.(r"[^0-9\-YNAM]", df.Voteview_res)
        if any(invalid_chars_mask)
            bad_rows = findall(invalid_chars_mask)
            println("INVALID CHARACTERS found in rows: $bad_rows")
            println("Sample: $(df.Voteview_res[bad_rows[1]])")
            error("CHARACTER CHECK FAILED: Invalid characters detected in output strings.")
        else
            println("[PASS] Character Check: Only valid characters detected.")
        end

        # 3. Sparsity Report (Percentage of '-')
        # Count '-' in each string
        hyphen_counts = count.(isequal('-'), df.Voteview_res)
        sparsity_rates = hyphen_counts ./ n_votes
        
        avg_sparsity = mean(sparsity_rates)
        max_sparsity = maximum(sparsity_rates)
        min_sparsity = minimum(sparsity_rates)

        println("\n[INFO] Sparsity Statistics (Hyphens '-'):")
        println("  Average Sparsity: $(round(avg_sparsity * 100, digits=2))%")
        println("  Max Sparsity:     $(round(max_sparsity * 100, digits=2))%")
        println("  Min Sparsity:     $(round(min_sparsity * 100, digits=2))%")

        # 4. Continuity Summary
        # A fully continuous member has sparsity < 1.0 (some votes) ? 
        # Or maybe "fully continuous" logic means they voted in every rollcall of the universe?
        # Usually, 'fully continuous' means they existed in the chamber for the full duration.
        # But here we proxy by sparsity. If 0% sparsity, they voted (or abstained explicitly) in every rollcall.
        # If Voteview uses codes 0-9 for all explicit states including 'Not Voting', then '-' is only for 'Not a member'.
        full_participation = count(sparsity_rates .== 0.0)
        println("\n[INFO] Continuity:")
        println("  Full Participation (0% gaps): $full_participation members")
        println("  Partial Participation (>0% gaps): $(nrow(df) - full_participation) members")

        return Dict(
            "length" => n_votes,
            "avg_sparsity" => avg_sparsity,
            "full_participation_count" => full_participation
        )
    end
end
