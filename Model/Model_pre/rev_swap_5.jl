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



# Check perfect foresight revenue distribution
perf_disp_out = sens_disp_dict["1"]

energy_rev_DI = perf_disp_out["act_spot_rev_di"]
energy_cost_DI = perf_disp_out["act_spot_cost_di"]
fcas_rev_DI = perf_disp_out["act_fcas_rev_di"]
sum_fcas_rev_DI = sum(Array(fcas_rev_DI),dims=2)[:,1]

energy_rev_qtr = zeros(Nqtr)
energy_cost_qtr = zeros(Nqtr)
tot_fcas_rev_qtr = zeros(Nqtr)
fcas_rev_qtr = zeros(Nqtr,8)

for q in 1:Nqtr
    t = gen_avail_f[gen_avail_f.scen_qtr .== q,:].index
    energy_rev_qtr[q] = sum(energy_rev_DI[t])
    energy_cost_qtr[q] = sum(energy_cost_DI[t])
    tot_fcas_rev_qtr[q] = sum(sum_fcas_rev_DI[t])
    #fcas_rev_qtr[q,:] = sum(fcas_rev_DI[t],dims=1)[1,:]
end

rev_mix = DataFrame()
rev_mix.energy_rev_qtr = energy_rev_qtr
rev_mix.energy_cost_qtr = energy_cost_qtr
rev_mix.tot_fcas_rev_qtr= tot_fcas_rev_qtr
CSV.write("$(results_sub_dir)rev_mix.csv",rev_mix)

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
    #rev_swap(pm_dict,g,disp_res,con_price_f,vol,fixed_fin,gearing_ratio)
    stat_out = termination_status(base_con_out_v)
    #if stat_out != MOI.OPTIMAL
    #    base_con_out_v = rev_swap(pm_dict,stor_S,base_disp_dict,con_price,v_i,1,0.0)
    #end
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
        div_yld_qtr[:,v,n] = cfe_qtr[:,v,n] .* 100 ./ equity_out_v

    end
end

merch_con_out = rev_swap(pm_dict,stor_S,sens_disp_dict["1"],con_price,0.5,1,0.22)
merch_debt_out_v = value.(merch_con_out[:debt])
merch_equity_out_v = value.(merch_con_out[:equity])
merch_cfe_qtr = value.(merch_con_out[:eq_distrib_qtr])
merch_div_yld_qtr = merch_cfe_qtr .* 100 ./ merch_equity_out_v
merch_gearing = merch_debt_out_v/(merch_debt_out_v+merch_equity_out_v)

cfads_qtr
cfe_qtr
gearing_mat

div_yld_qtr

for v in 1:5
    CSV.write("$(results_sub_dir)swap_$(v).csv",DataFrame(div_yld_qtr[:,v,:]))
end

for v in 1:5
    CSV.write("$(results_sub_dir)swap_cfads$(v).csv",DataFrame(cfads_qtr[:,v,:]))
end

for v in 1:5
    CSV.write("$(results_sub_dir)swap_cfe$(v).csv",DataFrame(cfe_qtr[:,v,:]))
end


# Floor only
# open gearing ~50%
floor_thres_f = 1.4e6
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
dscr_out = value.(base_con_out[:cfads_qtr])./value.(base_con_out[:debt_service_qtr])
plot(dscr_out)

#using StatsPlots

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

CSV.write("$(results_sub_dir)floor_cal.csv",DataFrame(div_yld_qtr[:,:]))

# Floor only
# fixed gearing ~70%

floor_thres_g = -1.52e10
base_con_out = floor_con(pm_dict,stor_S,base_disp_dict,floor_thres_g,1,0.574)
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

# Collar
floor_thres_c = 1.4e6
cap_thres_c = 6.0e6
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
        cfads_qtr[:,v,n] = value.(sens_con_out[:rev_qtr_out])
        cfe_qtr[:,v,n] = value.(sens_con_out[:eq_distrib_qtr])
        div_yld_qtr[:,v,n] = cfe_qtr[:,v,n] .* 100 ./ equity_out_v

    end
end

cfads_qtr
cfe_qtr
gearing_mat
div_yld_qtr


for v in 1:5
    CSV.write("$(results_sub_dir)collar_$(v).csv",DataFrame(div_yld_qtr[:,v,:]))
    CSV.write("$(results_sub_dir)collar_rev$(v).csv",DataFrame(cfads_qtr[:,v,:]))
end

floor_thres_c
cap_thres_c
# Collar time series
sens_disp_dict
gearing_ratio
cap_share_proj_c
base_cap_out = collar(pm_dict,stor_S,sens_disp_dict["3"],-100.0*floor_thres_c,cap_thres_c,1.0,1,gearing_ratio)
uncapped_out = avail(pm_dict,stor_S,sens_disp_dict["3"],0.0001,1,gearing_ratio)



rev_base = value.(base_cap_out[:rev_qtr_out])
rev_uncapped = value.(uncapped_out[:rev_qtr_out])
k_e_capped = value.(base_cap_out[:eq_distrib_qtr])
k_e_uncapped = value.(uncapped_out[:eq_distrib_qtr])

quart_revs = DataFrame()
quart_revs.rev_base = rev_base
quart_revs.rev_uncapped = rev_uncapped
quart_revs.k_e_capped = k_e_capped .* 100 ./ equity_out
quart_revs.k_e_uncapped = k_e_uncapped .* 100 ./ equity_out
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
floor_thres_a = 1.0e6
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
    sens_con_out = avail(pm_dict,stor_S,sens_disp_dict_n,floor_thres_f,1,gearing_ratio)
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
floor_thres_f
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
    sens_con_out = avail(pm_dict,stor_S,sens_disp_dict_n,floor_thres_f,1,gearing_ratio)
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
