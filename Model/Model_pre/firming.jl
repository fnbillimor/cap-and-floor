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
include("load_dicts.jl")

pm_dict

gen_out = gen_dispatch_day(pm_dict,1)
stor_out = stor_dispatch(pm_dict,1)

p_g_out = gen_out["p_g_out"]
acf = mean(p_g_out)/gen.pmax[1]

#gen_contract(pm_dict,g,disp,disp_res,contract_dict,con,firm_poe,sizing_freq,price_con,call_strike,set_vol,vol_val,set_price,price_val)
con_out = gen_contract(pm_dict,1,"disp",gen_out,contract_dict,"flat",9,"qtr","call",300,0,0.9,0,0)

contract_out_out_300 =  value.(con_out[:contract_out_di])
contract_out_out_500 =  value.(con_out[:contract_out_di])

plot(contract_out_out_300)
plot!(contract_out_out_500)

con_price_out = value.(con_out[:con_price])
vol_out = value.(con_out[:vol])
equity = value.(con_out[:equity])
debt = value.(con_out[:debt])
gearing = debt  / (debt+ equity)

cfads_qtr_con = value.(con_out[:cfads_qtr_con])
cfads_yr_con = value.(con_out[:cfads_yr_con])
plot(cfads_yr_con)

gen_min = gen_min_price_vol(pm_dict,contract_dict,17,"ppa",9,"qtr",1,0.5)
con_price_out = value.(gen_min[:con_price])
vol_out = value.(gen_min[:vol])
equity = value.(gen_min[:equity])
debt = value.(gen_min[:debt])
gearing = debt  / (debt+ equity)

gen_min = gen_min_price(pm_dict,contract_dict,17,"ppa",9,"qtr")
con_price_out = value.(gen_min[:con_price])
#vol_out = value.(gen_min[:vol])
equity = value.(gen_min[:equity])
debt = value.(gen_min[:debt])
gearing = debt  / (debt+ equity)


Ngen = nrow(gen)
min_ppa_res = DataFrame()
con = "ppa"
firm_poe = 9
sizing_freq = "qtr"

min_ppa_res.con_price =  zeros(Ngen)
min_ppa_res.fair_value =  zeros(Ngen)
min_ppa_res.gearing =  zeros(Ngen)
min_ppa_res.eq_return =  zeros(Ngen)
for g in 1:Ngen
    model_out = gen_min_price(pm_dict,contract_dict,g,con,firm_poe,sizing_freq)
    equity_out = value.(model_out[:equity])
    debt_out = value.(model_out[:debt])
    gearing = debt_out/ (debt_out+equity_out)
    eq_return = mean(value.(model_out[:eq_distrib_yr]))/value.(model_out[:equity])
    con_price_out = value.(model_out[:con_price])
    fair_value = sum(contract_dict[con][!,string(gen[g,:avail_index])] .* gen_avail_f[!,"SA1 Price"]) / sum(contract_dict[con][!,string(gen[g,:avail_index])])
    #println(con_price_out)
    min_ppa_res[g,:con_price] = con_price_out
    min_ppa_res[g,:fair_value] = fair_value
    min_ppa_res[g,:gearing] = gearing
    min_ppa_res[g,:eq_return] = eq_return
end
