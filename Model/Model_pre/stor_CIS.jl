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

stor_out = stor_dispatch(pm_dict,n,25)

# Optimal bid of storage under different k_e (CFD-vs-toll) NPV_$, worst case, P90 exposure of govt.  



# Optimal bid of VRE under different k_e


# 

###Results

## Net revenue swap - for all storage - perfect foresight under different degradation assumptions
# C_deg base case $7MWh

perf_swap_disp_dict = Dict{Any,Any}()
Nstor = nrow(stor)
for n in 1:Nstor
    stor_out = stor_dispatch(pm_dict,n,0)
    push!(perf_swap_disp_dict, string(n) => stor_out)
end

perf_disp_jld = "perf_disp.jld"
save("$results_dir$perf_disp_jld",perf_swap_disp_dict)

perf_disp_jld = "perf_disp.jld"
perf_swap_disp_dict = load("$results_dir$perf_disp_jld")

con_price_vec = zeros(Nstor)
gearing_vec = zeros(Nstor)
fair_val_vec = zeros(Nstor)
median_vec = zeros(Nstor)
p75_vec = zeros(Nstor)
p25_vec = zeros(Nstor)
pmax_vec = zeros(Nstor)
pmin_vec = zeros(Nstor)
fcas_rev = zeros(Nstor)

for n in 1:Nstor
    stor_out = perf_swap_disp_dict[string(n)]
    con_out = contract(pm_dict,n,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "net_annuity",300,500000,0,1,1,0,0)
    con_price = value.(con_out[:con_price])
    con_price_vec[n]=con_price
    equity = value.(con_out[:equity])
    debt = value.(con_out[:debt])
    gearing = debt/(debt+equity)
    gearing_vec[n]=gearing
    var_cf = value.(con_out[:contract_out_qtr])
    fair_val_vec[n]=mean(var_cf)
    median_vec[n] = median(var_cf)
    p75_vec[n] = percentile(var_cf,75)
    p25_vec[n] = percentile(var_cf,25)
    pmax_vec[n] = maximum(var_cf)
    pmin_vec[n] = minimum(var_cf)
    fcas_rev[n] = mean(value.(con_out[:fcas_rev_qtr]))/(mean(value.(con_out[:fcas_rev_qtr]))+mean(value.(con_out[:spot_rev_qtr])))
end

stor_list_ann = DataFrame()
stor_list_ann.con_price = con_price_vec
stor_list_ann.gearing = gearing_vec
stor_list_ann.fair_value = fair_val_vec
stor_list_ann.median_vec = median_vec
stor_list_ann.p75_vec = p75_vec
stor_list_ann.p25_vec = p25_vec
stor_list_ann.pmax_vec = pmax_vec
stor_list_ann.pmin_vec = pmin_vec
stor_list_ann.fcas_rev = fcas_rev

stor_annuity_file = "stor_annuity_levels.csv"
CSV.write("$results_dir$stor_annuity_file",stor_list_ann)



## Effect of price uncertainty

stor_S = 4

stor_out = stor_dispatch(pm_dict,stor_S,25)
con_out = contract(pm_dict,stor_S,"stor",stor_out,contract_dict,"flat",9,"qtr",
    "net_annuity",300,500000,0,1,1,0,3.07e6)
con_price = value.(con_out[:con_price])
debt_out = value.(con_out[:debt])
equity_out = value.(con_out[:equity])
gearing_ratio = debt_out / (debt_out+equity_out)
equity_cf = value.(con_out[:eq_distrib_qtr])
equity_df = zeros(41)
equity_df[1] = -equity_out
equity_df[2:41] = equity_cf
equity_df
equity_irr = (equity_cf*4)/equity_out
mean_equity_irr = mean(equity_irr)

# Storage revenue swap with different levels of uncertainty

swap_disp_dict = Dict{Any,Any}()
gen_con_dict = Dict{Any,Any}()
merch_con_dict = Dict{Any,Any}()
buy_con_dict = Dict{Any,Any}()
ret_con_dict = Dict{Any,Any}()

unc_it = 4
net_gen_n = zeros(Nmonth,unc_it)
net_merch_n = zeros(Nmonth,unc_it)
net_buy_n = zeros(Nmonth,unc_it)
net_ret_n = zeros(Nmonth,unc_it)
uncert_matrix = [0 10 20 30 40 50]

stor_out = stor_dispatch(pm_dict,stor_S,25)
con_out = contract_fixed_fin(pm_dict,stor_S,"stor",stor_out,contract_dict,"flat",9,"qtr",
    "net_annuity",300,500000,0,1,1.0,1,con_price,gearing_ratio)

a = 1
for k in 1:unc_it
    u = uncert_matrix[k]
    stor_out = stor_dispatch(pm_dict,stor_S,u)
    con_out = contract_fixed_fin(pm_dict,stor_S,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "net_annuity",300,500000,0,1,1.0,1,con_price,gearing_ratio)
    merch_out = contract(pm_dict,stor_S,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "net_annuity",300,500000,0,1,0,1,con_price)

    push!(swap_disp_dict, k => stor_out)
    push!(gen_con_dict, k => con_out)
    push!(merch_con_dict, k => merch_out)

    gen_cfads_month = value.(con_out[:cfads_month])
    merch_cfads_month = value.(merch_out[:cfads_month])

    gen_contract_in_month = value.(con_out[:contract_in_month])
    gen_contract_out_month = value.(con_out[:contract_out_month])
    buy_out = buyer_contract(pm_dict,gen_contract_in_month,gen_contract_out_month)
    push!(buy_con_dict, k => buy_out)
    net_buy = value.(buy_out[:ebitda_month])

    retail_share = 0.2
    push!(pm_dict, "retail_share" => retail_share)
    ret_out = buyer_contract(pm_dict,gen_contract_in_month,gen_contract_out_month)
    net_ret = value.(ret_out[:ebitda_month])
    retail_share = 0.0
    push!(pm_dict, "retail_share" => retail_share)

    net_gen_n[:,k] = gen_cfads_month
    net_merch_n[:,k] = merch_cfads_month
    net_buy_n[:,k] = net_buy
    net_ret_n[:,k] = net_ret

end


net_gen_n

ann_risk_gen_file = "ann_risk_gen.csv"
CSV.write("$results_dir$ann_risk_gen_file",DataFrame(net_gen_n))

ann_risk_merch_file = "ann_risk_merch.csv"
CSV.write("$results_dir$ann_risk_merch_file",DataFrame(net_merch_n))

ann_risk_buy_file = "ann_risk_buy.csv"
CSV.write("$results_dir$ann_risk_buy_file",DataFrame(net_buy_n))

ann_risk_ret_file = "ann_risk_ret.csv"
CSV.write("$results_dir$ann_risk_ret_file",DataFrame(net_ret_n))

# 50 percent
include("load_dicts_vre_partial.jl")
stor_out = stor_dispatch(pm_dict,stor_S,25)
con_out = contract(pm_dict,stor_S,"stor",stor_out,contract_dict,"flat",9,"qtr",
    "net_annuity",300,500000,0,1,1,0.5,5.717e6)
#contract(pm_dict,g,disp,disp_res,contract_dict,con,firm_poe,sizing_freq,
    #price_con,call_strike,floor_thres,deg_cost_inc,set_vol,vol_val,set_price,price_val)

con_price = value.(con_out[:con_price])

# Storage revenue swap with different levels of uncertainty

swap_disp_dict = Dict{Any,Any}()
gen_con_dict = Dict{Any,Any}()
merch_con_dict = Dict{Any,Any}()
buy_con_dict = Dict{Any,Any}()
ret_con_dict = Dict{Any,Any}()

unc_it = 6
net_gen_n = zeros(Nmonth,unc_it)
net_merch_n = zeros(Nmonth,unc_it)
net_buy_n = zeros(Nmonth,unc_it)
net_ret_n = zeros(Nmonth,unc_it)
uncert_matrix = [0 10 20 30 40 50]

for k in 1:unc_it
    u = uncert_matrix[k]
    stor_out = stor_dispatch(pm_dict,stor_S,u)
    con_out = contract_fixed_fin(pm_dict,stor_S,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "net_annuity",300,500000,0,1,0.5,1,con_price,gearing_ratio)
    #merch_out = contract(pm_dict,stor_S,"stor",stor_out,contract_dict,"flat",9,"qtr",
    #    "net_annuity",300,500000,0,1,0,1,con_price)

    push!(swap_disp_dict, k => stor_out)
    push!(gen_con_dict, k => con_out)
    push!(merch_con_dict, k => merch_out)

    gen_cfads_month = value.(con_out[:cfads_month])
    #merch_cfads_month = value.(merch_out[:cfads_month])

    gen_contract_in_month = value.(con_out[:contract_in_month])
    gen_contract_out_month = value.(con_out[:contract_out_month])
    buy_out = buyer_contract(pm_dict,gen_contract_in_month,gen_contract_out_month)
    push!(buy_con_dict, k => buy_out)
    net_buy = value.(buy_out[:ebitda_month])

    retail_share = 0.2
    push!(pm_dict, "retail_share" => retail_share)
    ret_out = buyer_contract(pm_dict,gen_contract_in_month,gen_contract_out_month)
    net_ret = value.(ret_out[:ebitda_month])
    retail_share = 0.0
    push!(pm_dict, "retail_share" => retail_share)

    net_gen_n[:,k] = gen_cfads_month
    #net_merch_n[:,k] = merch_cfads_month
    net_buy_n[:,k] = net_buy
    net_ret_n[:,k] = net_ret

end

ann_risk_gen_file = "ann_risk_gen_50.csv"
CSV.write("$results_dir$ann_risk_gen_file",DataFrame(net_gen_n))

ann_risk_merch_file = "ann_risk_merch_50.csv"
CSV.write("$results_dir$ann_risk_merch_file",DataFrame(net_merch_n))

ann_risk_buy_file = "ann_risk_buy_50.csv"
CSV.write("$results_dir$ann_risk_buy_file",DataFrame(net_buy_n))

ann_risk_ret_file = "ann_risk_ret_50.csv"
CSV.write("$results_dir$ann_risk_ret_file",DataFrame(net_ret_n))



# 25 percent storage

stor_out = stor_dispatch(pm_dict,stor_S,25)
con_out = contract(pm_dict,stor_S,"stor",stor_out,contract_dict,"flat",9,"qtr",
    "net_annuity",300,500000,0,1,0.25,1,3.07e6)
con_price = value.(con_out[:con_price])
value.(con_out[:debt])
# Storage revenue swap with different levels of uncertainty

swap_disp_dict = Dict{Any,Any}()
gen_con_dict = Dict{Any,Any}()
merch_con_dict = Dict{Any,Any}()
buy_con_dict = Dict{Any,Any}()
ret_con_dict = Dict{Any,Any}()

unc_it = 6
net_gen_n = zeros(Nmonth,unc_it)
net_merch_n = zeros(Nmonth,unc_it)
net_buy_n = zeros(Nmonth,unc_it)
net_ret_n = zeros(Nmonth,unc_it)
uncert_matrix = [0 10 20 30 40 50]

for k in 1:unc_it
    u = uncert_matrix[k]
    stor_out = stor_dispatch(pm_dict,stor_S,u)
    con_out = contract(pm_dict,stor_S,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "net_annuity",300,500000,0,1,0.25,1,con_price)
    merch_out = contract(pm_dict,stor_S,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "net_annuity",300,500000,0,1,0,1,con_price)

    push!(swap_disp_dict, k => stor_out)
    push!(gen_con_dict, k => con_out)
    push!(merch_con_dict, k => merch_out)

    gen_cfads_month = value.(con_out[:cfads_month])
    merch_cfads_month = value.(merch_out[:cfads_month])

    gen_contract_in_month = value.(con_out[:contract_in_month])
    gen_contract_out_month = value.(con_out[:contract_out_month])
    buy_out = buyer_contract(pm_dict,gen_contract_in_month,gen_contract_out_month)
    push!(buy_con_dict, k => buy_out)
    net_buy = value.(buy_out[:ebitda_month])

    retail_share = 0.2
    push!(pm_dict, "retail_share" => retail_share)
    ret_out = buyer_contract(pm_dict,gen_contract_in_month,gen_contract_out_month)
    net_ret = value.(ret_out[:ebitda_month])
    retail_share = 0.0
    push!(pm_dict, "retail_share" => retail_share)

    net_gen_n[:,k] = gen_cfads_month
    net_merch_n[:,k] = merch_cfads_month
    net_buy_n[:,k] = net_buy
    net_ret_n[:,k] = net_ret

end

ann_risk_gen_file = "ann_risk_gen_25.csv"
CSV.write("$results_dir$ann_risk_gen_file",DataFrame(net_gen_n))

ann_risk_merch_file = "ann_risk_merch_25.csv"
CSV.write("$results_dir$ann_risk_merch_file",DataFrame(net_merch_n))

ann_risk_buy_file = "ann_risk_buy_25.csv"
CSV.write("$results_dir$ann_risk_buy_file",DataFrame(net_buy_n))

ann_risk_ret_file = "ann_risk_ret_25.csv"
CSV.write("$results_dir$ann_risk_ret_file",DataFrame(net_ret_n))

# 75 percent storage

stor_out = stor_dispatch(pm_dict,stor_S,25)
con_out = contract(pm_dict,stor_S,"stor",stor_out,contract_dict,"flat",9,"qtr",
    "net_annuity",300,500000,0,1,0.75,1,3.07e6)
con_price = value.(con_out[:con_price])
value.(con_out[:debt])
# Storage revenue swap with different levels of uncertainty

swap_disp_dict = Dict{Any,Any}()
gen_con_dict = Dict{Any,Any}()
merch_con_dict = Dict{Any,Any}()
buy_con_dict = Dict{Any,Any}()
ret_con_dict = Dict{Any,Any}()

unc_it = 6
net_gen_n = zeros(Nmonth,unc_it)
net_merch_n = zeros(Nmonth,unc_it)
net_buy_n = zeros(Nmonth,unc_it)
net_ret_n = zeros(Nmonth,unc_it)
uncert_matrix = [0 10 20 30 40 50]

for k in 1:unc_it
    u = uncert_matrix[k]
    stor_out = stor_dispatch(pm_dict,stor_S,u)
    con_out = contract(pm_dict,stor_S,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "net_annuity",300,500000,0,1,0.75,1,con_price)
    merch_out = contract(pm_dict,stor_S,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "net_annuity",300,500000,0,1,0,1,con_price)

    push!(swap_disp_dict, k => stor_out)
    push!(gen_con_dict, k => con_out)
    push!(merch_con_dict, k => merch_out)

    gen_cfads_month = value.(con_out[:cfads_month])
    merch_cfads_month = value.(merch_out[:cfads_month])

    gen_contract_in_month = value.(con_out[:contract_in_month])
    gen_contract_out_month = value.(con_out[:contract_out_month])
    buy_out = buyer_contract(pm_dict,gen_contract_in_month,gen_contract_out_month)
    push!(buy_con_dict, k => buy_out)
    net_buy = value.(buy_out[:ebitda_month])

    retail_share = 0.2
    push!(pm_dict, "retail_share" => retail_share)
    ret_out = buyer_contract(pm_dict,gen_contract_in_month,gen_contract_out_month)
    net_ret = value.(ret_out[:ebitda_month])
    retail_share = 0.0
    push!(pm_dict, "retail_share" => retail_share)

    net_gen_n[:,k] = gen_cfads_month
    net_merch_n[:,k] = merch_cfads_month
    net_buy_n[:,k] = net_buy
    net_ret_n[:,k] = net_ret

end

ann_risk_gen_file = "ann_risk_gen_75.csv"
CSV.write("$results_dir$ann_risk_gen_file",DataFrame(net_gen_n))

ann_risk_merch_file = "ann_risk_merch_75.csv"
CSV.write("$results_dir$ann_risk_merch_file",DataFrame(net_merch_n))

ann_risk_buy_file = "ann_risk_buy_75.csv"
CSV.write("$results_dir$ann_risk_buy_file",DataFrame(net_buy_n))

ann_risk_ret_file = "ann_risk_ret_75.csv"
CSV.write("$results_dir$ann_risk_ret_file",DataFrame(net_ret_n))


# Floors
include("functions.jl")
include("load_data.jl")
include("load_dicts_vre.jl")

#contract(pm_dict,g,disp,disp_res,contract_dict,con,firm_poe,sizing_freq,
#    price_con,call_strike,floor_thres,deg_cost_inc,set_vol,vol_val,set_price,price_val)
stor_S

stor_out = stor_dispatch(pm_dict,4,0)

floor_val_vec = 50000:50000:5000000
N_vec = length(floor_val_vec)

fair_val_vec = zeros(N_vec)
mean_eq_vec = zeros(N_vec)
min_eq_vec = zeros(N_vec)
poe_90_eq_vec = zeros(N_vec)
poe_10_eq_vec = zeros(N_vec)
gearing_vec = zeros(N_vec)

#test of individual
#con_out = contract(pm_dict,4,"stor",stor_out,contract_dict,"flat",9,"qtr",
#    "floor",300,4000000,0,1,1,1,0)

floor_thres = 50000.0
con_out1 = floor(pm_dict,4,stor_out,floor_thres)

    #contract(pm_dict,g,disp,disp_res,contract_dict,con,firm_poe,sizing_freq,
    #    price_con,call_strike,floor_thres,deg_cost_inc,set_vol,vol_val,set_price,price_val)

for x in 1:N_vec
    floor_val = floor_val_vec[x]
    con_out = floor(pm_dict,4,stor_out,floor_val)
    #con_out = contract(pm_dict,4,"stor",stor_out,contract_dict,"flat",9,"qtr",
    #    "floor",300,floor_val,0,1,1,1,0)
    con_debt = value.(con_out[:debt])
    con_equity = value.(con_out[:equity])
    con_gearing = con_debt/(con_debt+con_equity)
    #fair_value = mean(value.(con_out[:contract_in_qtr]))
    eq_dist = value.(con_out[:eq_distrib_qtr])
    #fcas_r = value.(con_out[:fcas_rev_qtr])
    mean_eq_ret = mean(eq_dist)*4/con_equity
    min_eq_ret = minimum(eq_dist)*4/con_equity
    poe_90_eq = percentile(eq_dist,10)*4/con_equity
    poe_10_eq = percentile(eq_dist,90)*4/con_equity
    #fair_val_vec[x] = fair_value
    mean_eq_vec[x] = mean_eq_ret
    min_eq_vec[x] = min_eq_ret
    poe_90_eq_vec[x] = poe_90_eq
    poe_10_eq_vec[x] = poe_10_eq
    gearing_vec[x] = con_gearing
end

floor_vals = Array(floor_val_vec)
floor_risk_df = DataFrame()
floor_risk_df.floor_vals = floor_vals
floor_risk_df.fair_val = fair_val_vec
floor_risk_df.eq_ret = mean_eq_vec
floor_risk_df.min_eq_vec = min_eq_vec
floor_risk_df.poe_90_eq_vec = poe_90_eq_vec
floor_risk_df.poe_10_eq_vec = poe_10_eq_vec
floor_risk_df.gearing = gearing_vec

floor_risk_df
floor_risk_file = "floor_risk.csv"
CSV.write("$results_dir$floor_risk_file",floor_risk_df)

# AVAILABILITY CONTRACTS
include("functions.jl")
include("load_data.jl")
include("load_dicts_vre.jl")

#contract(pm_dict,g,disp,disp_res,contract_dict,con,firm_poe,sizing_freq,
#    price_con,call_strike,floor_thres,deg_cost_inc,set_vol,vol_val,set_price,price_val)
stor_S

stor_out = stor_dispatch(pm_dict,4,0)

floor_val_vec = 50000:50000:5000000
N_vec = length(floor_val_vec)

fair_val_vec = zeros(N_vec)
mean_eq_vec = zeros(N_vec)
min_eq_vec = zeros(N_vec)
poe_90_eq_vec = zeros(N_vec)
poe_10_eq_vec = zeros(N_vec)
gearing_vec = zeros(N_vec)

#test of individual
con_out = contract(pm_dict,4,"stor",stor_out,contract_dict,"flat",9,"qtr",
    "avail",300,4000000,0,1,1,1,0)

for x in 1:N_vec
    floor_val = floor_val_vec[x]
    con_out = contract(pm_dict,4,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "avail",300,floor_val,0,1,1,1,0)
    con_debt = value.(con_out[:debt])
    con_equity = value.(con_out[:equity])
    con_gearing = con_debt/(con_debt+con_equity)
    fair_value = mean(value.(con_out[:contract_in_qtr]))
    eq_dist = value.(con_out[:eq_distrib_qtr])
    fcas_r = value.(con_out[:fcas_rev_qtr])
    mean_eq_ret = mean(eq_dist)*4/con_equity
    min_eq_ret = minimum(eq_dist)*4/con_equity
    poe_90_eq = percentile(eq_dist,10)*4/con_equity
    poe_10_eq = percentile(eq_dist,90)*4/con_equity
    fair_val_vec[x] = fair_value
    mean_eq_vec[x] = mean_eq_ret
    min_eq_vec[x] = min_eq_ret
    poe_90_eq_vec[x] = poe_90_eq
    poe_10_eq_vec[x] = poe_10_eq
    gearing_vec[x] = con_gearing
end

floor_vals = Array(floor_val_vec)
floor_risk_df = DataFrame()
floor_risk_df.floor_vals = floor_vals
floor_risk_df.fair_val = fair_val_vec
floor_risk_df.eq_ret = mean_eq_vec
floor_risk_df.min_eq_vec = min_eq_vec
floor_risk_df.poe_90_eq_vec = poe_90_eq_vec
floor_risk_df.poe_10_eq_vec = poe_10_eq_vec
floor_risk_df.gearing = gearing_vec

avail_risk_file = "avail_risk.csv"
CSV.write("$results_dir$avail_risk_file",floor_risk_df)

# Floor and avaiability value for different price errors
stor_S = 4
floor_val = 2000000
stor_out = stor_dispatch(pm_dict,stor_S,0)


unc_it = 6
net_floor_n = zeros(Nmonth,unc_it)
net_avail_n = zeros(Nmonth,unc_it)
uncert_matrix = [0 10 20 30 40 50]

for k in 1:unc_it
    u = uncert_matrix[k]
    stor_out = stor_dispatch(pm_dict,stor_S,u)
    floor_out = contract_yardstick_fixed_fin(pm_dict,stor_S,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "floor",300,floor_val,0,1,0.75,1,con_price,0.37)
    avail_out = contract_yardstick_fixed_fin(pm_dict,stor_S,"stor",stor_out,contract_dict,"flat",9,"qtr",
            "avail",300,floor_val,0,1,0.75,1,con_price,0.43)

    push!(swap_disp_dict, k => stor_out)
    push!(gen_con_dict, k => con_out)
    push!(merch_con_dict, k => merch_out)

    gen_cfads_month = value.(con_out[:cfads_month])
    merch_cfads_month = value.(merch_out[:cfads_month])

    gen_contract_in_month = value.(con_out[:contract_in_month])
    gen_contract_out_month = value.(con_out[:contract_out_month])
    buy_out = buyer_contract(pm_dict,gen_contract_in_month,gen_contract_out_month)
    push!(buy_con_dict, k => buy_out)
    net_buy = value.(buy_out[:ebitda_month])

    retail_share = 0.2
    push!(pm_dict, "retail_share" => retail_share)
    ret_out = buyer_contract(pm_dict,gen_contract_in_month,gen_contract_out_month)
    net_ret = value.(ret_out[:ebitda_month])
    retail_share = 0.0
    push!(pm_dict, "retail_share" => retail_share)

    net_gen_n[:,k] = gen_cfads_month
    net_merch_n[:,k] = merch_cfads_month
    net_buy_n[:,k] = net_buy
    net_ret_n[:,k] = net_ret

end



# Floor and avail comp for different Storage
floor_val = 1000000
stor_out = stor_dispatch(pm_dict,6,40)

fl_fair_val_vec = zeros(Nstor)
av_fair_val_vec = zeros(Nstor)

for s in 1:Nstor
    stor_out = stor_dispatch(pm_dict,s,40)
    fl_out = contract(pm_dict,s,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "floor",300,floor_val,0,1,1,1,0)
    av_out = contract(pm_dict,s,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "avail",300,floor_val,0,1,1,1,0)
    fl_fair_value = mean(value.(fl_out[:contract_in_qtr]))*4
    av_fair_value = mean(value.(av_out[:contract_in_qtr]))*4
    fl_fair_val_vec[s] = fl_fair_value
    av_fair_val_vec[s] = av_fair_value
end

fl_fair_val_v = Array(fl_fair_val_vec)
fair_val_bottom_df = DataFrame()
fair_val_bottom_df.fl_fair_value = fl_fair_val_v
fair_val_bottom_df.av_fair_value = av_fair_val_vec
fair_val_bottom_df
fv_file = "fair_value_floors.csv"
CSV.write("$results_dir$fv_file",fair_val_bottom_df)

# Collar
include("functions.jl")
include("load_data.jl")
include("load_dicts_vre.jl")
stor_out = stor_dispatch(pm_dict,6,40)

floor_val = 1000000
cap_val = 7500000 # 26820000
v=0.0

coll_con = contract(pm_dict,6,"stor",stor_out,contract_dict,"flat",9,"qtr",
    "net_annuity",v,floor_val,0,1,0,1,cap_val)
con_equity = value.(coll_con[:equity])
con_debt = value.(coll_con[:debt])
con_gearing = con_debt/(con_debt+con_equity)
eq_dist = value.(coll_con[:eq_distrib_qtr])
net_rev_q = value.(coll_con[:net_rev_qtr])
c_deg_q = value.(coll_con[:c_deg_qtr])
net_rev_ex_cdeg = net_rev_q .+ c_deg_q
a_net_spot_rev_di = value.(coll_con[:a_net_spot_rev_di])
net_spot_rev_di = value.(coll_con[:net_spot_rev_di])

collar_df = DataFrame()
collar_df.net_rev_ex_cdeg = net_rev_ex_cdeg
collar_df.eq_dist = eq_dist/con_equity
collar_file = "collar_out.csv"
CSV.write("$results_dir$collar_file",collar_df)

collar_time_series = DataFrame()
collar_time_series.datetime = gen_avail_f.datetime
collar_time_series.day = gen_avail_f.day
collar_time_series.qtr = gen_avail_f.qtr
collar_time_series.scen_qtr = gen_avail_f.scen_qtr
collar_time_series.DI = gen_avail_f.DI
collar_time_series.price = gen_avail_f."SA1 Price"
collar_time_series.a_net_rev = a_net_spot_rev_di
collar_time_series.net_rev = net_spot_rev_di
collar_time_series.c_deg = net_spot_rev_di - a_net_spot_rev_di
collar_time_series_file = "collar_time_series.csv"
CSV.write("$results_dir$collar_time_series_file",collar_time_series)



v_vec=[1 0.75 0.5 0.25 0]

collar_eq_df = DataFrame()
collar_net_rev_df = DataFrame()

for v in v_vec
    coll_con = contract(pm_dict,6,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "collar",v,floor_val,0,1,1,1,cap_val)
    eq_dist = value.(coll_con[:eq_distrib_qtr])
    con_equity = value.(coll_con[:equity])
    net_rev_q = value.(coll_con[:net_rev_qtr])
    c_deg_q = value.(coll_con[:c_deg_qtr])
    net_rev_ex_cdeg = net_rev_q .+ c_deg_q
    collar_eq_df[!,"eq_dist$v"] = eq_dist/con_equity
    collar_net_rev_df[!,"net_rev_q$v"] = net_rev_ex_cdeg
end

collar_eq_df_file = "collar_eq_df.csv"
CSV.write("$results_dir$collar_eq_df_file",collar_eq_df)

collar_net_rev_df_file = "collar_net_rev_df.csv"
CSV.write("$results_dir$collar_net_rev_df_file",collar_net_rev_df)

plot!(net_rev_ex_cdeg)


floor_val_range = 200000:200000:2000000
cap_val_range = 5500000:500000:35000000

nfloor= length(floor_val_range)
ncap = length(cap_val_range)

fair_val_vec = zeros(nfloor,ncap)

# Collar valuation
for x in 1:nfloor
    f = floor_val_range[x]
    for y in 1:ncap
        c = cap_val_range[y]
        coll_con = contract(pm_dict,6,"stor",stor_out,contract_dict,"flat",9,"qtr",
            "collar",1.0,f,0,1,1,1,c)
        contract_in_flows =value.(coll_con[:contract_in_qtr])
        fair_val = mean(contract_in_flows)
        fair_val_vec[x,y]=fair_val
    end
end
fair_val_vec

collar_heatmap = "collar_heatmap.csv"
CSV.write("$results_dir$collar_heatmap",DataFrame(fair_val_vec))

heatmap(fair_val_vec'./1e6,levels=10,
 xlabel="floor_threshold (\$ m)",ylabel="cap_threshold (\$ m)",
 clim=(-2.5,2.5) ,c = range(HSL(colorant"firebrick1"), stop=HSL(colorant"green"), length=15))
savefig("heatmap_collar.pdf")

contour(fair_val_vec)


# perfect dispatch
include("load_dicts_vre_yardstick.jl")
include("functions.jl")

stor_out_perfect = stor_dispatch(pm_dict,stor_S,0)
con_price = 5.717e6
con_base_out = contract_yardstick(pm_dict,stor_S,"stor",stor_out_perfect,stor_out_perfect,contract_dict,"flat",9,"qtr",
    "net_annuity",300,500000,0,1,1,1,con_price)
debt_base = value.(con_base_out[:debt])
equity_base = value.(con_base_out[:equity])
gearing_ratio = debt_base/(debt_base+equity_base)


swap_disp_dict = Dict{Any,Any}()
gen_con_dict = Dict{Any,Any}()
merch_con_dict = Dict{Any,Any}()
buy_con_dict = Dict{Any,Any}()
ret_con_dict = Dict{Any,Any}()

unc_it = 6
net_gen_n = zeros(Nmonth,unc_it)
net_merch_n = zeros(Nmonth,unc_it)
net_buy_n = zeros(Nmonth,unc_it)
net_ret_n = zeros(Nmonth,unc_it)
uncert_matrix = [0 10 20 30 40 50]

for k in 1:unc_it
    u = uncert_matrix[k]
    stor_out = stor_dispatch(pm_dict,stor_S,u)
    con_out = contract_yardstick_fixed_fin(pm_dict,stor_S,"stor",stor_out,stor_out_perfect,contract_dict,"flat",9,"qtr",
        "net_annuity",300,500000,0,1,1,1,con_price,gearing_ratio)
    #merch_out = contract_yardstick(pm_dict,2,"stor",stor_out,stor_out_perfect,contract_dict,"flat",9,"qtr",
    #    "net_annuity",300,500000,0,1,0,1,con_price)

    push!(swap_disp_dict, k => stor_out)
    push!(gen_con_dict, k => con_out)
    #push!(merch_con_dict, k => merch_out)

    gen_cfads_month = value.(con_out[:cfads_month])
    #merch_cfads_month = value.(merch_out[:cfads_month])

    gen_contract_in_month = value.(con_out[:contract_in_month])
    gen_contract_out_month = value.(con_out[:contract_out_month])
    buy_out = buyer_contract(pm_dict,gen_contract_in_month,gen_contract_out_month)
    push!(buy_con_dict, k => buy_out)
    net_buy = value.(buy_out[:ebitda_month])

    retail_share = 0.2
    push!(pm_dict, "retail_share" => retail_share)
    ret_out = buyer_contract(pm_dict,gen_contract_in_month,gen_contract_out_month)
    net_ret = value.(ret_out[:ebitda_month])
    retail_share = 0.0
    push!(pm_dict, "retail_share" => retail_share)

    net_gen_n[:,k] = gen_cfads_month
    #net_merch_n[:,k] = merch_cfads_month
    net_buy_n[:,k] = net_buy
    net_ret_n[:,k] = net_ret
end

ann_risk_gen_file = "ann_risk_gen_yardstick.csv"
CSV.write("$results_dir$ann_risk_gen_file",DataFrame(net_gen_n))

#ann_risk_merch_file = "ann_risk_merch_yardstick.csv"
#CSV.write("$results_dir$ann_risk_merch_file",DataFrame(net_merch_n))

ann_risk_buy_file = "ann_risk_buy_yardstick.csv"
CSV.write("$results_dir$ann_risk_buy_file",DataFrame(net_buy_n))

ann_risk_ret_file = "ann_risk_ret_yardstick.csv"
CSV.write("$results_dir$ann_risk_ret_file",DataFrame(net_ret_n))


swap_disp_dict = Dict{Any,Any}()
gen_con_dict = Dict{Any,Any}()
merch_con_dict = Dict{Any,Any}()
buy_con_dict = Dict{Any,Any}()
ret_con_dict = Dict{Any,Any}()

unc_it = 2
net_gen_n = zeros(Nmonth,unc_it)
net_merch_n = zeros(Nmonth,unc_it)
net_buy_n = zeros(Nmonth,unc_it)
net_ret_n = zeros(Nmonth,unc_it)
uncert_matrix = [5 15]


for k in 1:unc_it
    u = uncert_matrix[k]
    stor_out = stor_dispatch(pm_dict,2,u)
    con_out = contract_yardstick(pm_dict,2,"stor",stor_out,stor_out_perfect,contract_dict,"flat",9,"qtr",
        "net_annuity",300,500000,0,1,1,1,con_price)
    merch_out = contract_yardstick(pm_dict,2,"stor",stor_out,stor_out_perfect,contract_dict,"flat",9,"qtr",
        "net_annuity",300,500000,0,1,0,1,con_price)

    push!(swap_disp_dict, k => stor_out)
    push!(gen_con_dict, k => con_out)
    push!(merch_con_dict, k => merch_out)

    gen_cfads_month = value.(con_out[:cfads_month])
    merch_cfads_month = value.(merch_out[:cfads_month])

    gen_contract_in_month = value.(con_out[:contract_in_month])
    gen_contract_out_month = value.(con_out[:contract_out_month])
    buy_out = buyer_contract(pm_dict,gen_contract_in_month,gen_contract_out_month)
    push!(buy_con_dict, k => buy_out)
    net_buy = value.(buy_out[:ebitda_month])

    retail_share = 0.2
    push!(pm_dict, "retail_share" => retail_share)
    ret_out = buyer_contract(pm_dict,gen_contract_in_month,gen_contract_out_month)
    net_ret = value.(ret_out[:ebitda_month])
    retail_share = 0.0
    push!(pm_dict, "retail_share" => retail_share)

    net_gen_n[:,k] = gen_cfads_month
    net_merch_n[:,k] = merch_cfads_month
    net_buy_n[:,k] = net_buy
    net_ret_n[:,k] = net_ret

end

ann_risk_gen_file = "ann_risk_gen_yardstick_zoom.csv"
CSV.write("$results_dir$ann_risk_gen_file",DataFrame(net_gen_n))

ann_risk_merch_file = "ann_risk_merch_yardstick_zoom.csv"
CSV.write("$results_dir$ann_risk_merch_file",DataFrame(net_merch_n))

ann_risk_buy_file = "ann_risk_buy_yardstick_zoom.csv"
CSV.write("$results_dir$ann_risk_buy_file",DataFrame(net_buy_n))

ann_risk_ret_file = "ann_risk_ret_yardstick_zoom.csv"
CSV.write("$results_dir$ann_risk_ret_file",DataFrame(net_ret_n))

unc_it = 6
con_bid = zeros(unc_it)
uncert_matrix = [0 10 20 30 40 50]


for k in 1:unc_it
    u = uncert_matrix[k]
    stor_out = stor_dispatch(pm_dict,2,u)
    con_bid_out = contract_yardstick(pm_dict,2,"stor",stor_out,stor_out_perfect,contract_dict,"flat",9,"qtr",
        "net_annuity",300,500000,0,1,1,0,con_price)

    con_bid_price = value.(con_bid_out[:con_price])
    con_bid[k] = con_bid_price
end

con_bid

con_bid_file = "con_bid_yardstick.csv"
CSV.write("$results_dir$con_bid_file",DataFrame(con_bid,:auto))

CSV.write("$results_dir$con_bid_file",DataFrame(con_bid))
