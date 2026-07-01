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
results_sub_dir = "./results/stor_4/"
mkpath(results_sub_dir)

base_disp_jld = "base_disp.jld"
base_disp_dict = load("$base_ops_dir$base_disp_jld")["1"]

sens_disp_jld = "sens_disp.jld"
sens_disp_dict = load("$sens_ops_dir$sens_disp_jld")

stor_S = 4
base_uncert = 25

# Revenue swap
base_con_out = rev_swap(pm_dict,stor_S,base_disp_dict,0,1.0,0,0)

con_price = value.(base_con_out[:con_price])
debt_out = value.(base_con_out[:debt])
equity_out = value.(base_con_out[:equity])
total_cap = debt_out+equity_out
gearing_ratio = debt_out / (debt_out+equity_out)
equity_cf = value.(base_con_out[:eq_distrib_qtr])
eq_ret = equity_cf*4 / equity_out
mean_eq_ret = mean(eq_ret)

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
    base_con_out_v = rev_swap(pm_dict,stor_S,base_disp_dict,con_price,v_i,0,0)
    stat_out = termination_status(base_con_out_v)
    if stat_out != MOI.OPTIMAL
        base_con_out_v = rev_swap(pm_dict,stor_S,base_disp_dict,con_price,v_i,1,0.0)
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
        sens_con_out = rev_swap(pm_dict,stor_S,sens_disp_dict_n,con_price,v_i,1,gearing_ratio_v)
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
    CSV.write("$(results_sub_dir)swap_$(v).csv",DataFrame(div_yld_qtr[:,v,:]))
end

# Floor only
# open gearing ~50%
floor_thres_f = 1.5e6
base_con_out = floor_con(pm_dict,stor_S,base_disp_dict,floor_thres_f,1,0.65)
#floor_con(pm_dict,g,disp_res,floor_thres,fixed_fin,gearing_ratio)


debt_out = value.(base_con_out[:debt])
equity_out = value.(base_con_out[:equity])
total_cap = debt_out+equity_out
gearing_ratio = debt_out / (debt_out+equity_out)
equity_cf = value.(base_con_out[:eq_distrib_qtr])
eq_ret = equity_cf*4 / equity_out
mean_eq_ret = mean(eq_ret)
min_eq_ret = minimum(eq_ret)
dscr_out = value.(base_con_out[:cfads_qtr])./value.(base_con_out[:debt_service_qtr])
plot(dscr_out)

uncert_matrix = [0 10 20 30 40 50]
N_u = length(uncert_matrix)

cfads_qtr = zeros(Nqtr,N_u)
cfe_qtr = zeros(Nqtr,N_u)
div_yld_qtr = zeros(Nqtr,N_u)

for n in 1:N_u
    n_unc = uncert_matrix[n]
    n_str = string(n)
    sens_disp_dict_n = sens_disp_dict[n_str]
    sens_con_out = floor_con(pm_dict,stor_S,sens_disp_dict_n,floor_thres_f,1,gearing_ratio)
    #floor_con(pm_dict,g,disp_res,floor_thres,fixed_fin,gearing_ratio)
    cfads_qtr[:,n] = value.(sens_con_out[:cfads_qtr])
    cfe_qtr[:,n] = value.(sens_con_out[:eq_distrib_qtr])
    div_yld_qtr[:,n] = cfe_qtr[:,n] .* 100 ./ equity_out
end

cfads_qtr
cfe_qtr
div_yld_qtr
histogram(div_yld_qtr[:,1],bins=20)
histogram!(div_yld_qtr[:,6],bins=20)
density(div_yld_qtr)
plot(div_yld_qtr[:,1])
plot!(div_yld_qtr[:,6])



CSV.write("$(results_sub_dir)floor_cal.csv",DataFrame(div_yld_qtr[:,:]))


# Floor only
# fixed gearing ~70%

floor_thres_g = -1.52e10
base_con_out = floor_con(pm_dict,stor_S,base_disp_dict,floor_thres_g,1,0.65)
#floor_con(pm_dict,g,disp_res,floor_thres,fixed_fin,gearing_ratio)

debt_out = value.(base_con_out[:debt])
equity_out = value.(base_con_out[:equity])
total_cap = debt_out+equity_out
gearing_ratio = debt_out / (debt_out+equity_out)
equity_cf = value.(base_con_out[:eq_distrib_qtr])
eq_ret = equity_cf*4 / equity_out
mean_eq_ret = mean(eq_ret)
min_eq_ret = minimum(eq_ret)


uncert_matrix = [0 10 20 30 40 50]
N_u = length(uncert_matrix)

cfads_qtr = zeros(Nqtr,N_u)
cfe_qtr = zeros(Nqtr,N_u)
div_yld_qtr = zeros(Nqtr,N_u)

for n in 1:N_u
    n_unc = uncert_matrix[n]
    n_str = string(n)
    sens_disp_dict_n = sens_disp_dict[n_str]
    sens_con_out = floor_con(pm_dict,stor_S,sens_disp_dict_n,floor_thres_g,1,gearing_ratio)
    #floor_con(pm_dict,g,disp_res,floor_thres,fixed_fin,gearing_ratio)
    cfads_qtr[:,n] = value.(sens_con_out[:cfads_qtr])
    cfe_qtr[:,n] = value.(sens_con_out[:eq_distrib_qtr])
    div_yld_qtr[:,n] = cfe_qtr[:,n] .* 100 ./ equity_out
end

cfads_qtr
cfe_qtr
div_yld_qtr

CSV.write("$(results_sub_dir)floor_fixed_gearing.csv",DataFrame(div_yld_qtr[:,:]))
density(cfads_qtr)
plot(div_yld_qtr)
boxplot(cfads_qtr)
histogram(div_yld_qtr)
plot!(div_yld_qtr[:,6])

div_yld_qtr[:,6]
# Collar
floor_thres_c = 1.5e6
cap_thres_c = 3e6
cap_share_proj_c = 0.25
base_con_out = collar(pm_dict,stor_S,base_disp_dict,floor_thres_c,cap_thres_c,cap_share_proj_c,0,0.5)
#collar(pm_dict,g,disp_res,floor_thres,cap_thres,cap_share_proj,fixed_fin,gearing_ratio)

debt_out = value.(base_con_out[:debt])
equity_out = value.(base_con_out[:equity])
total_cap = debt_out+equity_out
gearing_ratio = debt_out / (debt_out+equity_out)
equity_cf = value.(base_con_out[:eq_distrib_qtr])
eq_ret = equity_cf*4 / equity_out
mean_eq_ret = mean(eq_ret)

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
    base_con_out_v = collar(pm_dict,stor_S,base_disp_dict,floor_thres_c,cap_thres_c,v_i,0,0.5)
    stat_out = termination_status(base_con_out_v)
    if stat_out != MOI.OPTIMAL
        base_con_out_v = collar(pm_dict,stor_S,base_disp_dict,floor_thres_c,cap_thres_c,v_i,1,0.0)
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
        sens_con_out = collar(pm_dict,stor_S,sens_disp_dict_n,floor_thres_c,cap_thres_c,v_i,1,gearing_ratio_v)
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
    CSV.write("$(results_sub_dir)collar_$(v).csv",DataFrame(div_yld_qtr[:,v,:]))
    CSV.write("$(results_sub_dir)collar_cfads$(v).csv",DataFrame(cfads_qtr[:,v,:]))
end

# Collar time series

#base_con_out = collar(pm_dict,stor_S,base_disp_dict,floor_thres_c,cap_thres_c,cap_share_proj_c,0,0.5)
uncapped_out = collar(pm_dict,stor_S,base_disp_dict,floor_thres_c,cap_thres_c,1.00,0,0.5)

rev_base = value.(base_con_out[:rev_qtr_out])
rev_uncapped = value.(uncapped_out[:rev_qtr_out])

quart_revs = DataFrame()
quart_revs.rev_base = rev_base
quart_revs.rev_uncapped = rev_uncapped
CSV.write("$(results_sub_dir)collar_quart_revs.csv",quart_revs)

#base_disp_dict
a_net_spot_rev_di = base_disp_dict["act_net_rev_di"]

collar_time_series = DataFrame()
collar_time_series.datetime = gen_avail_f.datetime
collar_time_series.day = gen_avail_f.day
collar_time_series.qtr = gen_avail_f.qtr
collar_time_series.scen_qtr = gen_avail_f.scen_qtr
collar_time_series.DI = gen_avail_f.DI
collar_time_series.price = gen_avail_f."SA1 Price"
collar_time_series.a_net_rev = a_net_spot_rev_di
CSV.write("$(results_sub_dir)collar_time_series.csv",collar_time_series)


# Availability contract
# open gearing ~50%
floor_thres_a = 0.45e6
base_con_out = avail(pm_dict,stor_S,base_disp_dict,floor_thres_a,0,0.5)
#avail(pm_dict,g,disp_res,avail_thres,fixed_fin,gearing_ratio)

debt_out = value.(base_con_out[:debt])
equity_out = value.(base_con_out[:equity])
total_cap = debt_out+equity_out
gearing_ratio = debt_out / (debt_out+equity_out)
equity_cf = value.(base_con_out[:eq_distrib_qtr])
eq_ret = equity_cf*4 / equity_out
mean_eq_ret = mean(eq_ret)
min_eq_ret = minimum(eq_ret)

uncert_matrix = [0 10 20 30 40 50]
N_u = length(uncert_matrix)

cfads_qtr = zeros(Nqtr,N_u)
cfe_qtr = zeros(Nqtr,N_u)
div_yld_qtr = zeros(Nqtr,N_u)

for n in 1:N_u
    n_unc = uncert_matrix[n]
    n_str = string(n)
    sens_disp_dict_n = sens_disp_dict[n_str]
    sens_con_out = avail(pm_dict,stor_S,base_disp_dict,floor_thres_f,1,gearing_ratio)
    #floor_con(pm_dict,g,disp_res,floor_thres,fixed_fin,gearing_ratio)
    cfads_qtr[:,n] = value.(sens_con_out[:cfads_qtr])
    cfe_qtr[:,n] = value.(sens_con_out[:eq_distrib_qtr])
    div_yld_qtr[:,n] = cfe_qtr[:,n] .* 100 ./ equity_out
end

cfads_qtr
cfe_qtr
gearing_mat
div_yld_qtr

CSV.write("$(results_sub_dir)avail_cal.csv",DataFrame(div_yld_qtr[:,:]))

# Availability threshold
base_con_out = avail(pm_dict,stor_S,base_disp_dict,floor_thres_f,0,0.5)
#avail(pm_dict,g,disp_res,avail_thres,fixed_fin,gearing_ratio)

debt_out = value.(base_con_out[:debt])
equity_out = value.(base_con_out[:equity])
total_cap = debt_out+equity_out
gearing_ratio = debt_out / (debt_out+equity_out)
equity_cf = value.(base_con_out[:eq_distrib_qtr])
eq_ret = equity_cf*4 / equity_out
mean_eq_ret = mean(eq_ret)
min_eq_ret = minimum(eq_ret)

uncert_matrix = [0 10 20 30 40 50]
N_u = length(uncert_matrix)

cfads_qtr = zeros(Nqtr,N_u)
cfe_qtr = zeros(Nqtr,N_u)
div_yld_qtr = zeros(Nqtr,N_u)

for n in 1:N_u
    n_unc = uncert_matrix[n]
    n_str = string(n)
    sens_disp_dict_n = sens_disp_dict[n_str]
    sens_con_out = avail(pm_dict,stor_S,base_disp_dict,floor_thres_g,1,gearing_ratio)
    #floor_con(pm_dict,g,disp_res,floor_thres,fixed_fin,gearing_ratio)
    cfads_qtr[:,n] = value.(sens_con_out[:cfads_qtr])
    cfe_qtr[:,n] = value.(sens_con_out[:eq_distrib_qtr])
    div_yld_qtr[:,n] = cfe_qtr[:,n] .* 100 ./ equity_out
end

cfads_qtr
cfe_qtr
gearing_mat
div_yld_qtr

CSV.write("$(results_sub_dir)avail_fixed_gearing.csv",DataFrame(div_yld_qtr[:,:]))

# Yardstick revenue swap

perf_str = string(1)
perf_disp_dict = sens_disp_dict[perf_str]

base_con_out = rev_swap_yardstick(pm_dict,stor_S,base_disp_dict,perf_disp_dict,0,1.0,0,0)
#rev_swap_yardstick(pm_dict,g,disp_res,disp_res_perfect,con_price_f,vol,fixed_fin,gearing_ratio)

con_price = value.(base_con_out[:con_price])
debt_out = value.(base_con_out[:debt])
equity_out = value.(base_con_out[:equity])
total_cap = debt_out+equity_out
gearing_ratio = debt_out / (debt_out+equity_out)
equity_cf = value.(base_con_out[:eq_distrib_qtr])
eq_ret = equity_cf*4 / equity_out
mean_eq_ret = mean(eq_ret)
min_eq_ret = minimum(eq_ret)

uncert_matrix = [0 10 20 30 40 50]
N_u = length(uncert_matrix)

cfads_qtr = zeros(Nqtr,N_u)
cfe_qtr = zeros(Nqtr,N_u)
div_yld_qtr = zeros(Nqtr,N_u)

for n in 1:N_u
    n_unc = uncert_matrix[n]
    n_str = string(n)
    sens_disp_dict_n = sens_disp_dict[n_str]
    sens_con_out = rev_swap_yardstick(pm_dict,stor_S,sens_disp_dict_n,perf_disp_dict,con_price,1.0,1,gearing_ratio)
    #floor_con(pm_dict,g,disp_res,floor_thres,fixed_fin,gearing_ratio)
    cfads_qtr[:,n] = value.(sens_con_out[:cfads_qtr])
    cfe_qtr[:,n] = value.(sens_con_out[:eq_distrib_qtr])
    div_yld_qtr[:,n] = cfe_qtr[:,n] .* 100 ./ equity_out
end

cfads_qtr
cfe_qtr
gearing_mat
div_yld_qtr

CSV.write("$(results_sub_dir)swap_yardstick.csv",DataFrame(div_yld_qtr[:,:]))
