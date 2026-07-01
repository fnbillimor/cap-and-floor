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
include("load_dicts_vre.jl")


# Data analysis

# Correlation
{

    corr_file = "correl.csv"
    corr_table = zeros(10,10)

    for i in 1:10
        for j in 1:10
            corr_table[i,j] = cor(gen_avail[!,string(i)],gen_avail[!,string(j)])
        end
    end

    CSV.write("$results_dir$corr_file",DataFrame(corr_table,:auto))
}

# price uncertainty
{

    price_prob = zeros(48,Nfirm_types)
    for x in 1:Nfirm_types
        ft = firm_types[x]
        for y in 1:48
            price_n = gen_avail_f[!,price_choice]
            DI_price = price_n[gen_avail_f.DI .== y,:]
            poe_DI_price = percentile(vec(DI_price),ft*100)
            price_prob[y,x] = poe_DI_price
        end
    end

    price_uncert = "price_uncert.csv"
    CSV.write("$results_dir$price_uncert",DataFrame(price_prob))
}

# dispatch weighted average price - Quarterly
{

    Nyr_q = 40
    g = 1
    con = "ppa"

    disp_weighted_price_wind = zeros(40)

    for d in 1:Nyr_q
        disp_weighted_price_wind[d] = sum(contract_dict[con][gen_avail_f.scen_qtr .== d,string(gen[g,:avail_index])] .* gen_avail_f[gen_avail_f.scen_qtr .== d,price_choice]) / sum(contract_dict[con][gen_avail_f.scen_qtr .== d,string(gen[g,:avail_index])])
    end
    tot_disp_weighted_price_wind = sum(contract_dict[con][!,string(gen[g,:avail_index])] .* gen_avail_f[!,price_choice]) / sum(contract_dict[con][!,string(gen[g,:avail_index])])

    Nyr_q = 40
    g = 16
    con = "ppa"

    disp_weighted_price_solar = zeros(40)

    for d in 1:Nyr_q
        disp_weighted_price_solar[d] = sum(contract_dict[con][gen_avail_f.scen_qtr .== d,string(gen[g,:avail_index])] .* gen_avail_f[gen_avail_f.scen_qtr .== d,price_choice]) / sum(contract_dict[con][gen_avail_f.scen_qtr .== d,string(gen[g,:avail_index])])
    end

    tot_disp_weighted_price_solar = sum(contract_dict[con][!,string(gen[g,:avail_index])] .* gen_avail_f[!,price_choice]) / sum(contract_dict[con][!,string(gen[g,:avail_index])])
    dw_price_wind = "dw_price_wind.csv"
    CSV.write("$results_dir$dw_price_wind",DataFrame(collect(values(disp_weighted_price_wind))'))
    dw_price_solar = "dw_price_solar.csv"
    CSV.write("$results_dir$dw_price_solar",DataFrame(collect(values(disp_weighted_price_solar))'))
}

# dispatch weighted average price - monthly

{

    Nyr_m = 120
    g = 1
    con = "ppa"

    disp_weighted_price_wind = zeros(Nyr_m)

    for d in 1:Nyr_m
        disp_weighted_price_wind[d] = sum(contract_dict[con][gen_avail_f.scen_month .== d,string(gen[g,:avail_index])] .* gen_avail_f[gen_avail_f.scen_month .== d,price_choice]) / sum(contract_dict[con][gen_avail_f.scen_month .== d,string(gen[g,:avail_index])])
    end

    tot_disp_weighted_price_wind = sum(contract_dict[con][!,string(gen[g,:avail_index])] .* gen_avail_f[!,price_choice]) / sum(contract_dict[con][!,string(gen[g,:avail_index])])

    Nyr_m = 120
    g = 16
    con = "ppa"

    disp_weighted_price_solar = zeros(Nyr_m)

    for d in 1:Nyr_m
        disp_weighted_price_solar[d] = sum(contract_dict[con][gen_avail_f.scen_month .== d,string(gen[g,:avail_index])] .* gen_avail_f[gen_avail_f.scen_month .== d,price_choice]) / sum(contract_dict[con][gen_avail_f.scen_month .== d,string(gen[g,:avail_index])])
    end

    tot_disp_weighted_price_solar = sum(contract_dict[con][!,string(gen[g,:avail_index])] .* gen_avail_f[!,price_choice]) / sum(contract_dict[con][!,string(gen[g,:avail_index])])

    dw_price_wind = "dw_price_wind_mth.csv"
    CSV.write("$results_dir$dw_price_wind",DataFrame(collect(values(disp_weighted_price_wind))'))
    dw_price_solar = "dw_price_solar_mth.csv"
    CSV.write("$results_dir$dw_price_solar",DataFrame(collect(values(disp_weighted_price_solar))'))
}


## Contract analysis

# Generation following CFD:

# Running CFD
{

    Ngen = nrow(gen)
    min_ppa_res = DataFrame()
    con = "ppa"
    firm_poe = 9
    sizing_freq = "qtr"
    set_vol = 0
    vol_val = 0

    min_ppa_res.con_price =  zeros(Ngen)
    min_ppa_res.fair_value =  zeros(Ngen)
    min_ppa_res.gearing =  zeros(Ngen)
    min_ppa_res.eq_return =  zeros(Ngen)
    min_ppa_res.vol =  zeros(Ngen)

    for g in 1:Ngen
        model_out = gen_min_price_vol(pm_dict,contract_dict,g,con,firm_poe,sizing_freq,set_vol,vol_val)
        equity_out = value.(model_out[:equity])
        debt_out = value.(model_out[:debt])
        gearing = debt_out/ (debt_out+equity_out)
        eq_return = mean(value.(model_out[:eq_distrib_yr]))/value.(model_out[:equity])
        con_price_out = value.(model_out[:con_price])
        vol_out = value.(model_out[:vol])
        fair_value = sum(contract_dict[con][!,string(gen[g,:avail_index])] .* gen_avail_f[!,price_choice]) / sum(contract_dict[con][!,string(gen[g,:avail_index])])
        #println(con_price_out)
        min_ppa_res[g,:con_price] = con_price_out
        min_ppa_res[g,:fair_value] = fair_value
        min_ppa_res[g,:gearing] = gearing
        min_ppa_res[g,:eq_return] = eq_return
        min_ppa_res[g,:vol] = vol_out

    end

    println(min_ppa_res)
    min_ppa_file = "min_ppa_res_vol.csv"
    CSV.write("$results_dir$min_ppa_file",min_ppa_res)
}

# zero price clause without shutoff
{
    zpf=1
    push!(pm_dict, "zpf" => zpf)


    Ngen = nrow(gen)
    min_ppa_res_zpf = DataFrame()
    con = "ppa"
    firm_poe = 9
    sizing_freq = "qtr"
    set_vol = 0
    vol_val = 0

    min_ppa_res_zpf.con_price =  zeros(Ngen)
    min_ppa_res_zpf.fair_value =  zeros(Ngen)
    min_ppa_res_zpf.gearing =  zeros(Ngen)
    min_ppa_res_zpf.eq_return =  zeros(Ngen)
    min_ppa_res_zpf.vol =  zeros(Ngen)

    for g in 1:Ngen
        model_out = gen_min_price_vol(pm_dict,contract_dict,g,con,firm_poe,sizing_freq,set_vol,vol_val)
        equity_out = value.(model_out[:equity])
        debt_out = value.(model_out[:debt])
        gearing = debt_out/ (debt_out+equity_out)
        eq_return = mean(value.(model_out[:eq_distrib_yr]))/value.(model_out[:equity])
        con_price_out = value.(model_out[:con_price])
        vol_out = value.(model_out[:vol])
        fair_value = sum(contract_dict[con][!,string(gen[g,:avail_index])] .* gen_avail_f[!,price_choice]) / sum(contract_dict[con][!,string(gen[g,:avail_index])])
        #println(con_price_out)
        min_ppa_res_zpf[g,:con_price] = con_price_out
        min_ppa_res_zpf[g,:fair_value] = fair_value
        min_ppa_res_zpf[g,:gearing] = gearing
        min_ppa_res_zpf[g,:eq_return] = eq_return
        min_ppa_res_zpf[g,:vol] = vol_out

    end

    println(min_ppa_res_zpf)
    min_ppa_file = "min_ppa_res_zpf_vol.csv"
    CSV.write("$results_dir$min_ppa_file",min_ppa_res_zpf)
}
# zero price clause with switchoff
{
    zsw=1
    push!(pm_dict, "zsw" => zsw)
    Ngen = nrow(gen)
    min_ppa_res_zsw = DataFrame()
    con = "ppa"
    firm_poe = 9
    sizing_freq = "qtr"
    set_vol = 0
    vol_val = 0

    min_ppa_res_zsw.con_price =  zeros(Ngen)
    min_ppa_res_zsw.fair_value =  zeros(Ngen)
    min_ppa_res_zsw.gearing =  zeros(Ngen)
    min_ppa_res_zsw.eq_return =  zeros(Ngen)
    min_ppa_res_zsw.vol =  zeros(Ngen)

    for g in 1:Ngen
        model_out = gen_min_price_vol(pm_dict,contract_dict,g,con,firm_poe,sizing_freq,set_vol,vol_val)
        equity_out = value.(model_out[:equity])
        debt_out = value.(model_out[:debt])
        gearing = debt_out/ (debt_out+equity_out)
        eq_return = mean(value.(model_out[:eq_distrib_yr]))/value.(model_out[:equity])
        con_price_out = value.(model_out[:con_price])
        vol_out = value.(model_out[:vol])
        fair_value = sum(contract_dict[con][!,string(gen[g,:avail_index])] .* gen_avail_f[!,price_choice]) / sum(contract_dict[con][!,string(gen[g,:avail_index])])
        #println(con_price_out)
        min_ppa_res_zsw[g,:con_price] = con_price_out
        min_ppa_res_zsw[g,:fair_value] = fair_value
        min_ppa_res_zsw[g,:gearing] = gearing
        min_ppa_res_zsw[g,:eq_return] = eq_return
        min_ppa_res_zsw[g,:vol] = vol_out

    end

    println(min_ppa_res_zsw)
    min_ppa_file = "min_ppa_res_zsw_vol.csv"
    CSV.write("$results_dir$min_ppa_file",min_ppa_res_zsw)
}

# Firm contracts-for-difference
include("load_data.jl")
include("load_dicts_vre_firm.jl")

zpf=1
push!(pm_dict, "zpf" => zpf)
zsw=1
push!(pm_dict, "zsw" => zsw)

# solar firming
{
    g = 4
    min_ppa_res_firm_solar = DataFrame()
    con = "firm_ppa"
    sizing_freq = "qtr"

    min_ppa_res_firm_solar.con_price =  zeros(10)
    min_ppa_res_firm_solar.fair_value =  zeros(10)
    min_ppa_res_firm_solar.gearing =  zeros(10)
    min_ppa_res_firm_solar.eq_return =  zeros(10)
    avail_profile = zeros(48,10)

    for f in 1:10
        model_out = gen_min_price(pm_dict,contract_dict,g,con,f,sizing_freq)
        equity_out = value.(model_out[:equity])
        debt_out = value.(model_out[:debt])
        gearing = debt_out/ (debt_out+equity_out)
        eq_return = mean(value.(model_out[:eq_distrib_yr]))/value.(model_out[:equity])
        con_price_out = value.(model_out[:con_price])
        avail_profile[:,f]= contract_dict[con][f][!,string(gen[g,:avail_index])][1:48]
        fair_value = sum(contract_dict[con][f][!,string(gen[g,:avail_index])] .* gen_avail_f[!,"SA1 Price"]) / sum(contract_dict[con][f][!,string(gen[g,:avail_index])])
        min_ppa_res_firm_solar[f,:con_price] = con_price_out
        min_ppa_res_firm_solar[f,:fair_value] = fair_value
        min_ppa_res_firm_solar[f,:gearing] = gearing
        min_ppa_res_firm_solar[f,:eq_return] = eq_return
    end
    min_ppa_firm_solar_file = "min_firm_ppa_res_solar.csv"
    CSV.write("$results_dir$min_ppa_firm_solar_file",min_ppa_res_firm_solar)

    avail_profile_file = "avail_profile_s.csv"
    CSV.write("$results_dir$avail_profile_file",DataFrame(avail_profile))

}

# wind firming
{

    g = 1
    min_ppa_res_firm_wind = DataFrame()
    con = "firm_ppa"
    sizing_freq = "qtr"

    min_ppa_res_firm_wind.con_price =  zeros(10)
    min_ppa_res_firm_wind.fair_value =  zeros(10)
    min_ppa_res_firm_wind.gearing =  zeros(10)
    min_ppa_res_firm_wind.eq_return =  zeros(10)
    avail_profile = zeros(48,10)

    for f in 1:10
        model_out = gen_min_price(pm_dict,contract_dict,g,con,f,sizing_freq)
        equity_out = value.(model_out[:equity])
        debt_out = value.(model_out[:debt])
        gearing = debt_out/ (debt_out+equity_out)
        eq_return = mean(value.(model_out[:eq_distrib_yr]))/value.(model_out[:equity])
        con_price_out = value.(model_out[:con_price])
        avail_profile[:,f]= contract_dict[con][f][!,string(gen[g,:avail_index])][1:48]
        fair_value = sum(contract_dict[con][f][!,string(gen[g,:avail_index])] .* gen_avail_f[!,"SA1 Price"]) / sum(contract_dict[con][f][!,string(gen[g,:avail_index])])
        min_ppa_res_firm_wind[f,:con_price] = con_price_out
        min_ppa_res_firm_wind[f,:fair_value] = fair_value
        min_ppa_res_firm_wind[f,:gearing] = gearing
        min_ppa_res_firm_wind[f,:eq_return] = eq_return
    end
    min_ppa_firm_wind_file = "min_firm_ppa_res_wind.csv"
    CSV.write("$results_dir$min_ppa_firm_wind_file",min_ppa_res_firm_wind)
    avail_profile_file = "avail_profile_w.csv"
    CSV.write("$results_dir$avail_profile_file",DataFrame(avail_profile))


}

# hybrid firming
{

    g = 33
    min_ppa_res_firm_wind = DataFrame()
    con = "firm_ppa"
    sizing_freq = "qtr"

    min_ppa_res_firm_wind.con_price =  zeros(10)
    min_ppa_res_firm_wind.fair_value =  zeros(10)
    min_ppa_res_firm_wind.gearing =  zeros(10)
    min_ppa_res_firm_wind.eq_return =  zeros(10)
    avail_profile = zeros(48,10)

    for f in 1:10
        model_out = gen_min_price(pm_dict,contract_dict,g,con,f,sizing_freq)
        equity_out = value.(model_out[:equity])
        debt_out = value.(model_out[:debt])
        gearing = debt_out/ (debt_out+equity_out)
        eq_return = mean(value.(model_out[:eq_distrib_yr]))/value.(model_out[:equity])
        con_price_out = value.(model_out[:con_price])
        avail_profile[:,f]= contract_dict[con][f][!,string(gen[g,:avail_index])][1:48]
        fair_value = sum(contract_dict[con][f][!,string(gen[g,:avail_index])] .* gen_avail_f[!,"SA1 Price"]) / sum(contract_dict[con][f][!,string(gen[g,:avail_index])])
        min_ppa_res_firm_wind[f,:con_price] = con_price_out
        min_ppa_res_firm_wind[f,:fair_value] = fair_value
        min_ppa_res_firm_wind[f,:gearing] = gearing
        min_ppa_res_firm_wind[f,:eq_return] = eq_return
    end
    min_ppa_firm_wind_file = "min_firm_ppa_res_hybrid.csv"
    CSV.write("$results_dir$min_ppa_firm_wind_file",min_ppa_res_firm_wind)
}


# Simple Firm - Flat and Bucket contracts
include("load_data.jl")
include("load_dicts_vre_firm.jl")


zpf=1
push!(pm_dict, "zpf" => zpf)
zsw=1
push!(pm_dict, "zsw" => zsw)

# solar bucket
{

    g = 16
    min_ppa_res_bucket_solar = DataFrame()
    con = "inv_bucket"
    sizing_freq = "qtr"
    set_vol = 1

    min_ppa_res_bucket_solar.con_price =  zeros(10)
    min_ppa_res_bucket_solar.fair_value =  zeros(10)
    min_ppa_res_bucket_solar.gearing =  zeros(10)
    min_ppa_res_bucket_solar.eq_return =  zeros(10)
    avail_profile = zeros(48,10)

    for f in 1:10
        vol_val = f/10
        model_out = gen_min_price_vol(pm_dict,contract_dict,g,con,f,sizing_freq,set_vol,vol_val)
        equity_out = value.(model_out[:equity])
        debt_out = value.(model_out[:debt])
        gearing = debt_out/ (debt_out+equity_out)
        eq_return = mean(value.(model_out[:eq_distrib_yr]))/value.(model_out[:equity])
        con_price_out = value.(model_out[:con_price])
        avail_profile[:,f]= contract_dict[con][:,string(gen[g,:avail_index])][1:48]
        fair_value = sum(contract_dict[con][:,string(gen[g,:avail_index])] .* gen_avail_f[:,price_choice]) / sum(contract_dict[con][:,string(gen[g,:avail_index])])
        min_ppa_res_bucket_solar[f,:con_price] = con_price_out
        min_ppa_res_bucket_solar[f,:fair_value] = fair_value
        min_ppa_res_bucket_solar[f,:gearing] = gearing
        min_ppa_res_bucket_solar[f,:eq_return] = eq_return
    end
    min_ppa_bucket_solar_file = "min_bucket_ppa_res_solar.csv"
    CSV.write("$results_dir$min_ppa_bucket_solar_file",min_ppa_res_bucket_solar)
}


# wind flat
{

    g = 1
    min_ppa_res_flat_wind = DataFrame()
    con = "flat"
    sizing_freq = "qtr"

    min_ppa_res_flat_wind.con_price =  zeros(10)
    min_ppa_res_flat_wind.fair_value =  zeros(10)
    min_ppa_res_flat_wind.gearing =  zeros(10)
    min_ppa_res_flat_wind.eq_return =  zeros(10)
    avail_profile = zeros(48,10)

    model_out = gen_min_price_vol(pm_dict,contract_dict,g,con,8,sizing_freq,1,8)
    for f in 1:10
        vol_val = f/10
        model_out = gen_min_price_vol(pm_dict,contract_dict,g,con,f,sizing_freq,set_vol,vol_val)
        equity_out = value.(model_out[:equity])
        debt_out = value.(model_out[:debt])
        gearing = debt_out/ (debt_out+equity_out)
        eq_return = mean(value.(model_out[:eq_distrib_yr]))/value.(model_out[:equity])
        con_price_out = value.(model_out[:con_price])
        avail_profile[:,f]= contract_dict[con][!,string(gen[g,:avail_index])][1:48]
        fair_value = sum(contract_dict[con][!,string(gen[g,:avail_index])] .* gen_avail_f[!,price_choice]) / sum(contract_dict[con][!,string(gen[g,:avail_index])])
        min_ppa_res_flat_wind[f,:con_price] = con_price_out
        min_ppa_res_flat_wind[f,:fair_value] = fair_value
        min_ppa_res_flat_wind[f,:gearing] = gearing
        min_ppa_res_flat_wind[f,:eq_return] = eq_return
        #print(min_ppa_res_flat_wind)
        min_ppa_flat_wind_file = "min_flat_ppa_res_wind.csv"
        CSV.write("$results_dir$min_ppa_flat_wind_file",min_ppa_res_flat_wind)
    end

    min_ppa_flat_wind_file = "min_flat_ppa_res_wind.csv"
    CSV.write("$results_dir$min_ppa_flat_wind_file",min_ppa_res_flat_wind)
}

# hybrid flat
{

    g = 33
    min_ppa_res_flat_wind = DataFrame()
    con = "flat"
    sizing_freq = "qtr"

    min_ppa_res_flat_wind.con_price =  zeros(10)
    min_ppa_res_flat_wind.fair_value =  zeros(10)
    min_ppa_res_flat_wind.gearing =  zeros(10)
    min_ppa_res_flat_wind.eq_return =  zeros(10)
    avail_profile = zeros(48,10)

    model_out = gen_min_price_vol(pm_dict,contract_dict,g,con,8,sizing_freq,1,8)
    for f in 1:10
        vol_val = f/10
        model_out = gen_min_price_vol(pm_dict,contract_dict,g,con,f,sizing_freq,set_vol,vol_val)
        equity_out = value.(model_out[:equity])
        debt_out = value.(model_out[:debt])
        gearing = debt_out/ (debt_out+equity_out)
        eq_return = mean(value.(model_out[:eq_distrib_yr]))/value.(model_out[:equity])
        con_price_out = value.(model_out[:con_price])
        avail_profile[:,f]= contract_dict[con][!,string(gen[g,:avail_index])][1:48]
        fair_value = sum(contract_dict[con][!,string(gen[g,:avail_index])] .* gen_avail_f[!,price_choice]) / sum(contract_dict[con][!,string(gen[g,:avail_index])])
        min_ppa_res_flat_wind[f,:con_price] = con_price_out
        min_ppa_res_flat_wind[f,:fair_value] = fair_value
        min_ppa_res_flat_wind[f,:gearing] = gearing
        min_ppa_res_flat_wind[f,:eq_return] = eq_return
    end
    min_ppa_flat_wind_file = "min_flat_ppa_res_hybrid.csv"
    CSV.write("$results_dir$min_ppa_flat_wind_file",min_ppa_res_flat_wind)
    #print(min_ppa_res_flat_wind)
}

# storage dispatch
stor_out = stor_dispatch(pm_dict,1,0)

{
    stor_disp_out = DataFrame()
    stor_disp_out.scen_qtr_out = gen_avail_f.scen_qtr
    stor_disp_out.scen_yr_out = gen_avail_f.scen_yr
    stor_disp_out.month = (gen_avail_f.month)
    stor_disp_out.yr_out = Dates.value.(gen_avail_f.year)
    stor_disp_out.net_rev_di_out = value.(stor_out[:net_rev_di])
    stor_disp_out.net_prof_di_out = value.(stor_out[:net_prof_di])
    stor_disp_out.soc_out = value.(stor_out[:soc])
    stor_disp_out.p_d_out = value.(stor_out[:p_d])
    stor_disp_out.p_c_out = value.(stor_out[:p_c])
    stor_disp_out.spot_cost_di_out  = value.(stor_out[:spot_cost_di])
    stor_disp_out.spot_rev_di_out  = value.(stor_out[:spot_rev_di])
    stor_disp_out.energy_price  = (value.((gen_avail_f."SA1 Price")))
    stor_disp_out.datetime  = gen_avail_f.datetime

    fcas_rev_di_out = value.(stor_out[:fcas_rev_di])
    for n in 1:8
        stor_disp_out[:,"fcas_$n"] = zeros(nrow(gen_avail_f))
        stor_disp_out[:,"fcas_$n"] = fcas_rev_di_out[n,:]
        #stor_disp_out[:,"fcas_$n"] =
    end

    stor_disp_out
    stor_disp_file = "stor_disp.csv"
    CSV.write("$results_dir$stor_disp_file",stor_disp_out)
}


#contract(pm_dict,g,disp,disp_res,contract_dict,con,firm_poe,sizing_freq,
#    price_con,call_strike,floor_thres,deg_cost_inc,set_vol,vol_val,set_price,price_val)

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
    stor_out = stor_dispatch(pm_dict,2,u)
    con_out = contract(pm_dict,1,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "net_annuity",300,500000,0,1,1,1,2.75e6)
    merch_out = contract(pm_dict,1,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "net_annuity",300,500000,0,1,0,1,2.75e6)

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

ann_risk_gen_file = "ann_risk_gen.csv"
CSV.write("$results_dir$ann_risk_gen_file",DataFrame(net_gen_n))

ann_risk_merch_file = "ann_risk_merch.csv"
CSV.write("$results_dir$ann_risk_merch_file",DataFrame(net_merch_n))

ann_risk_buy_file = "ann_risk_buy.csv"
CSV.write("$results_dir$ann_risk_buy_file",DataFrame(net_buy_n))

ann_risk_ret_file = "ann_risk_ret.csv"
CSV.write("$results_dir$ann_risk_ret_file",DataFrame(net_ret_n))



# Floors
include("functions.jl")
include("load_data.jl")
include("load_dicts_vre.jl")

#contract(pm_dict,g,disp,disp_res,contract_dict,con,firm_poe,sizing_freq,
#    price_con,call_strike,floor_thres,deg_cost_inc,set_vol,vol_val,set_price,price_val)

stor_out = stor_dispatch(pm_dict,1,10)
floor_val_vec = 40000:40000:3200000

N_vec = length(floor_val_vec)

fair_val_vec = zeros(N_vec)
mean_eq_vec = zeros(N_vec)
gearing_vec = zeros(N_vec)

merch_out = contract(pm_dict,1,"stor",stor_out,contract_dict,"flat",9,"qtr",
    "floor",300,floor_val,0,1,0,1,2.75e6)

for x in 1:N_vec
    floor_val = floor_val_vec[x]
    con_out = contract(pm_dict,1,"stor",stor_out,contract_dict,"flat",9,"qtr",
        "floor",300,floor_val,1,1,1,1,0)
    con_debt = value.(con_out[:debt])
    con_equity = value.(con_out[:equity])
    con_gearing = con_debt/(con_debt+con_equity)
    fair_value = mean(value.(con_out[:contract_in_qtr]))
    eq_dist = value.(con_out[:eq_distrib_yr])
    mean_eq_ret = mean(eq_dist)/con_equity
    fair_val_vec[x] = fair_value
    mean_eq_vec[x] = mean_eq_ret
    gearing_vec[x] = con_gearing
end

fair_val_vec
mean_eq_vec
gearing_vec

floor_vals = Array(floor_val_vec)
floor_risk_df = DataFrame()
floor_risk_df.floor_vals = floor_vals
floor_risk_df.fair_val = fair_val_vec
floor_risk_df.eq_ret = mean_eq_vec
floor_risk_df.gearing = gearing_vec

floor_risk_df
floor_risk_file = "floor_risk.csv"
CSV.write("$results_dir$floor_risk_file",floor_risk_df)


plot(fair_val_vec)
plot(gearing_vec)
plot(mean_eq_vec)

floor_val = 2900000
con_out = contract(pm_dict,1,"stor",stor_out,contract_dict,"flat",9,"qtr",
    "floor",300,floor_val,1,1,1,1,0)
con_debt = value.(con_out[:debt])
con_equity = value.(con_out[:equity])
con_gearing = con_debt/(con_debt+con_equity)
fair_value = mean(value.(con_out[:contract_in_qtr]))
eq_dist = value.(con_out[:eq_distrib_yr])
mean_eq_ret = mean(eq_dist)/con_equity
cfads_qtr = value.(con_out[:eq_distrib_qtr])

merch_qtr = value.(merch_out[:cfads_qtr])
plot(merch_qtr)
plot(cfads_qtr)

#con_qtr = value.(con_out[:net_rev_qtr])
#merch_qtr = value.(merch_out[:net_rev_qtr])

#con_net_qtr = value.(con_out[:contract_net_qtr])
plot(con_net_qtr)

plot(con_qtr,label="con")
plot!(plot!(ones(40)*floor_val))
plot!(merch_qtr,label="merch")

eq_distrib_qtr_out = value.(con_out[:eq_distrib_qtr])
plot(eq_distrib_qtr_out)


println(value.(con_out[:contract_in_qtr]))



merch_eq = value.(merch_out[:debt])
plot(merch_qtr)
plot!(ones(40)*1e6)




net_gen_n
net_merch_n

swap_disp_dict
gen_con_dict
merch_con_dict
buy_con_dict
ret_con_dict


stor.c_deg


ann_val = value.(con_out[:con_price])
debt_out = value.(con_out[:debt])
equity_out =value.(con_out[:equity])
gearing = debt_out/(debt_out+equity_out)

stor_out_1 = stor_dispatch(pm_dict,1,10)
stor_out_100 = stor_dispatch(pm_dict,1,100)


act_1 = stor_out_1["act_net_prof_di"]
act_100 =  stor_out_100["act_net_prof_di"]

deg_1 =  stor_out_1["act_c_deg_di"]
deg_100 =  stor_out_100["act_c_deg_di"]
plot(deg_1)
plot(deg_100)

plot(deg_1[2000:2100])
plot!(deg_100[2000:2100])

#contract(pm_dict,g,disp,disp_res,contract_dict,con,firm_poe,sizing_freq,
#    price_con,call_strike,floor_thres,deg_cost_inc,set_vol,vol_val,set_price,price_val)

con_out_1 = contract(pm_dict,1,"stor",stor_out_1,contract_dict,"flat",9,"qtr",
    "net_annuity",300,5000000,0,1,1,1,2.75e6)
con_out_100 = contract(pm_dict,1,"stor",stor_out_100,contract_dict,"flat",9,"qtr",
        "net_annuity",300,5000000,0,1,1,1,2.75e6)
ann_val_1 = value.(con_out_1[:con_price])
ann_val_100 = value.(con_out_100[:con_price])



ann_val_1 = value.(con_out_1[:cfads_qtr])
ann_val_100 = value.(con_out_100[:cfads_qtr])
ann_val_1.-ann_val_100


witout_deg = value.(con_out_1[:a_net_spot_rev_di])
wit_deg = value.(con_out_1[:net_spot_rev_di])
c_deg = value.(con_out_1[:c_deg_month])
c_deg = value.(con_out_100[:c_deg_month])

plot(ann_val_1)
plot!(ann_val_100)



100*(ann_val_1-ann_val_100)/ann_val_1

gen_contract_out_month1 = value.(con_out_1[:contract_out_month])
gen_contract_out_month100 = value.(con_out_100[:contract_out_month])

distr_n = Normal(0.0,50)
price_dev = rand(distr_n, 8760)
fcas_dev = rand(distr_n,(8760,8))

percentile(gen_contract_out_month1,10)
percentile(gen_contract_out_month100,10)

percentile(gen_contract_out_month1,25)
percentile(gen_contract_out_month100,25)



plot(gen_contract_out_month1)
plot!(gen_contract_out_month100)
