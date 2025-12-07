using VoteviewProcess
using Documenter

DocMeta.setdocmeta!(VoteviewProcess, :DocTestSetup, :(using VoteviewProcess); recursive=true)

makedocs(;
    modules=[VoteviewProcess],
    authors="Kwang-Seuk <kjeong@bhug.ac.kr> and contributors",
    sitename="VoteviewProcess.jl",
    format=Documenter.HTML(;
        canonical="https://ecoinfos.github.io/VoteviewProcess.jl",
        edit_link="master",
        assets=String[],
    ),
    pages=[
        "Home" => "index.md",
        "Workflow" => "workflow.md",
        "Compatibility" => "compatibility.md",
    ],
)

deploydocs(;
    repo="github.com/ecoinfos/VoteviewProcess.jl",
    devbranch="master",
)
