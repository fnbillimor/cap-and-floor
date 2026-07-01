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

base_ops_dir = "./ops/base/"
sens_ops_dir = "./ops/sens/"

base_disp_jld = "base_disp.jld"
base_disp_dict = load("$base_ops_dir$base_disp_jld")["1"]

sens_disp_jld = "sens_disp.jld"
sens_disp_dict = load("$sens_ops_dir$sens_disp_jld")

stor_S = 4
base_uncert = 25

floor_thres_f = 1.6205e6
base_con_out = floor_con(pm_dict,stor_S,base_disp_dict,floor_thres_f,0,0.5)
#floor_con(pm_dict,g,disp_res,floor_thres,fixed_fin,gearing_ratio)

debt_out = value.(base_con_out[:debt])
equity_out = value.(base_con_out[:equity])
total_cap = debt_out+equity_out
gearing_ratio = debt_out / (debt_out+equity_out)
equity_cf = value.(base_con_out[:eq_distrib_qtr])
eq_ret = equity_cf*4 / equity_out
mean_eq_ret = mean(eq_ret)
min_eq_ret = minimum(eq_ret)

vol_vec = [0.0 0.25 0.50 0.75 1.00]
N_v = length(vol_vec)

uncert_matrix = [0 10 20 30 40 50]
N_u = length(uncert_matrix)


cfads_qtr = zeros(Nqtr,N_v,N_u)
cfe_qtr = zeros(Nqtr,N_v,N_u)
div_yld_qtr = zeros(Nqtr,N_v,N_u)
gearing_mat = zeros(N_v)

for v in 1:N_v
    v_i = vol_vec[v]
    base_con_out_v = floor_con(pm_dict,stor_S,base_disp_dict,con_price,v_i,0,0)
    stat_out = termination_status(base_con_out_v)
    if stat_out != MOI.OPTIMAL
        base_con_out_v = floor_con(pm_dict,stor_S,base_disp_dict,con_price,v_i,1,0.0)
    end
    debt_out_v = value.(base_con_out_v[:debt])
    equity_out_v = value.(base_con_out_v[:equity])
    total_cap_v = debt_out_v+equity_out_v
    gearing_ratio_v = debt_out_v / (debt_out_v+equity_out_v)
    gearing_mat[v] = gearing_ratio_v
    for n in 1:N_u
        n_unc = uncert_matrix[n]
        n_str = string(n)
        sens_disp_dict_n = sens_disp_dict[n_str]
        sens_con_out = floor_con(pm_dict,stor_S,sens_disp_dict_n,con_price,v_i,1,gearing_ratio_v)
        #rev_swap(pm_dict,g,disp_res,con_price,vol,fixed_fin,gearing_rat
        cfads_qtr[:,v,n] = value.(sens_con_out[:cfads_qtr])
        cfe_qtr[:,v,n] = value.(sens_con_out[:eq_distrib_qtr])
        div_yld_qtr[:,v,n] = cfe_qtr[:,v,n] .* 100 ./ equity_out

    end
end

cfads_qtr
cfe_qtr
gearing_mat
div_yld_qtr

for v in 1:5
    CSV.write("div_yld_$(v).csv",DataFrame(div_yld_qtr[:,v,:]))
end









con_out = avail(pm_dict,stor_S,base_disp_dict,0,0,0)
#avail(pm_dict,g,disp_res,avail_thres,fixed_fin,gearing_ratio)

con_out = floor_con(pm_dict,stor_S,base_disp_dict,2e4,0,0)
#floor_con(pm_dict,g,disp_res,floor_thres,fixed_fin,gearing_ratio)

con_out = collar(pm_dict,g,disp_res,floor_thres,cap_thres,cap_share_proj,fixed_fin,gearing_ratio)

con_out = contract(pm_dict,stor_S,"stor",base_disp_dict,contract_dict,"flat",9,"qtr",
    "net_annuity",300,500000,0,1,1,0,3.07e6)
    #contract(pm_dict,g,disp,disp_res,contract_dict,con,firm_poe,sizing_freq,
    #    price_con,call_strike,floor_thres,deg_cost_inc,set_vol,vol_val,set_price,price_val)

stat_out = termination_status(con_out)
stat_out == MOI.OPTIMAL


uncert_matrix = [0 10 20 30 40 50]
N_u = length(uncert_matrix)



for n in 1:N_u
    n_unc = uncert_matrix[n]
    sens_stor_out = stor_dispatch(pm_dict,stor_S,n_unc)
    push!(sens_disp_dict, string(n) => sens_stor_out)
end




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
