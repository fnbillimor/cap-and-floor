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

# Queanbeyan storage earned $243/kW in 2023.  10MW/20MWh storage system.
LB_rev_2023 = 261000 # $/MW

#t_index = 1
horizon = "week"
stor_S = 2# 
junk_bid_pct = 0.0
x_factor = 1.0

imperf_res = full_storage_dispatch_imperfect(pm_dict, stor_S, horizon, junk_bid_pct,x_factor)
imperf_res_yearly = imperf_res["yearly_agg"][:,2][1]
perf_res = full_storage_dispatch_perfect(pm_dict, stor_S, horizon)
perf_res_yearly = perf_res["yearly_agg"][:,2][1]

pop = imperf_res_yearly/perf_res_yearly

GANN = 0.38
QB = 0.52
LB = 0.50

calibration_pop = LB_rev_2023/perf_res_yearly