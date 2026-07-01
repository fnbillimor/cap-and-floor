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

include("functions_mod.jl")
include("load_data.jl")
include("load_dicts_stor.jl")

# Gannawarra storage earned $140/kW in 2023. Gannawarra 25MW/50MWh storage system.
# Gannawarra earned $140000/MW in 2023.
GW_rev_2023 = 140000 # $/MW

#t_index = 1
horizon = "week"
stor_S = 2# 
junk_bid_pct = 0.05
x_factor = 1.0

imperf_res = full_storage_dispatch_imperfect(pm_dict, stor_S, horizon, junk_bid_pct,x_factor)
perf_res = full_storage_dispatch_perfect(pm_dict, stor_S, horizon)
perf_res_yearly = perf_res["yearly_agg"][:,2][1]

calibration_pop = GW_rev_2023/perf_res_yearly

0.38
