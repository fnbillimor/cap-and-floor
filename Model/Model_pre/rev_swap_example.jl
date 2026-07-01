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

base_ops_dir = "./ops/base_5/"
sens_ops_dir = "./ops/sens_5/"
results_sub_dir = "./results/stor_5/"
mkpath(results_sub_dir)

base_disp_jld = "base_disp.jld"
base_disp_dict = load("$base_ops_dir$base_disp_jld")["1"]

sens_disp_jld = "sens_disp.jld"
sens_disp_dict = load("$sens_ops_dir$sens_disp_jld")

stor_S = 5
base_uncert = 25

# Revenue swap
base_con_out = rev_swap(pm_dict,stor_S,base_disp_dict,0,1.0,0,0)
