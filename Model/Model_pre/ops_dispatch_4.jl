using JuMP
using Gurobi
using DataFrames
using DataStructures
using CSV
using StatsBase
using Statistics
using Plots
using Dates
using NPFinancial
using Random
using Distributions
using JLD

include("functions.jl")
include("load_data.jl")
include("load_dicts_stor.jl")

base_ops_dir = "./ops/base_4/"
sens_ops_dir = "./ops/sens_4/"

base_disp_dict = Dict{Any,Any}()
stor_S = 4
base_uncert = 25

base_stor_out = stor_dispatch(pm_dict,stor_S,base_uncert)
push!(base_disp_dict, string(1) => base_stor_out)
base_disp_jld = "base_disp.jld"
save("$base_ops_dir$base_disp_jld",base_disp_dict)

sens_disp_dict = Dict{Any,Any}()
uncert_matrix = [0 10 20 30 40 50]
N_u = length(uncert_matrix)

for n in 1:N_u
    n_unc = uncert_matrix[n]
    sens_stor_out = stor_dispatch(pm_dict,stor_S,n_unc)
    push!(sens_disp_dict, string(n) => sens_stor_out)
end

sens_disp_jld = "sens_disp.jld"
save("$sens_ops_dir$sens_disp_jld",sens_disp_dict)
