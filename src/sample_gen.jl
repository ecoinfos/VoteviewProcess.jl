module SampleGen
    using CSV
    using DataFrames
    using ..Pipeline

    export generate_sample_from_local

    """
        generate_sample_from_local()

    Reads data from the standard `/Data` directory, processes a sample range (Congress 110-111),
    and exports `input_data_sample.csv`.
    """
    function generate_sample_from_local(data_path::String = "Data", output_file::String = "input_data_sample.csv")
        println("Generating sample from $data_path ...")
        
        # Standard Voteview range sample
        start_c = 110
        end_c = 110 # Keep it small for speed, or 110-111
        
        df = generate_voteview_data(
            data_path;
            start_congress=start_c,
            end_congress=end_c,
            category_col="party_code" 
        )
        
        println("Saving to $output_file...")
        CSV.write(output_file, df)
        println("Done.")
        return df
    end
end
