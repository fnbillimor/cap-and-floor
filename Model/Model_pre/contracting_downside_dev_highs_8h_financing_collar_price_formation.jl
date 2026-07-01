solver = "HiGHS"
solver_mip = "Gurobi"

run_stor_dispatch = 0
run_gen_dispatch = 0

## Loading packages

    using JuMP
    using Gurobi
    using HiGHS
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
    using StatsPlots

## Load files
    if solver == "Gurobi"
        include("functions_mod.jl")
    elseif solver == "HiGHS"
        include("functions_mod_highs.jl")
    end
    include("load_data.jl")
    include("load_dicts_stor.jl")


## General directories and parameters

    base_ops_dir = "./recontract/ops/base/SA/8_hr_base/"
    results_dir = "./recontract/results/SA/8_hr_base_price_form/"
    
    # Ensure the results directory exists
    isdir(base_ops_dir) || mkpath(base_ops_dir)
    isdir(results_dir) || mkpath(results_dir)

    price_choice
    #t_index = 1
    horizon = "week"
    scaling_factor_cost = 1e6

## Storage parameters

    x_factor = 01.0
    x_factor_perfect = 0.0

    junk_bid_pct = Dict{Any, Any}()
    junk_bid_pct["ch"] = 0.0
    junk_bid_pct["dch"] = 0.0
    junk_bid_pct["reg"] = 0.95
    junk_bid_pct["cont"] = 0.95

    junk_bid_perf_pct = Dict{Any, Any}()
    junk_bid_perf_pct["ch"] = 0.0
    junk_bid_perf_pct["dch"] = 0.0
    junk_bid_perf_pct["reg"] = 0.95
    junk_bid_perf_pct["cont"] = 0.95

## Gen parameters

    gen_x_factor = 01.0
    gen_x_factor_perfect = 0.0

    gen_junk_bid_pct = Dict{Any, Any}()
    gen_junk_bid_pct["ch"] = 0.0
    gen_junk_bid_pct["dch"] = 0.0
    gen_junk_bid_pct["reg"] = 0.9#5
    gen_junk_bid_pct["cont"] = 0.9#5

    gen_junk_bid_perf_pct = Dict{Any, Any}()
    gen_junk_bid_perf_pct["ch"] = 0.0
    gen_junk_bid_perf_pct["dch"] = 0.0
    gen_junk_bid_perf_pct["reg"] = 0.9#5
    gen_junk_bid_perf_pct["cont"] = 0.9#5

## Resource selection

    stor_S = 4 

    gen_S = 1

## Storage dispatch imperfect and perfect

    if run_stor_dispatch == 1
        imperf_res = full_storage_dispatch_imperfect(pm_dict, stor_S, horizon, junk_bid_pct,x_factor)
        perf_res = full_storage_dispatch_imperfect(pm_dict, stor_S, horizon, junk_bid_perf_pct,x_factor_perfect)

        imperf_qtr_cf = imperf_res["quarterly_agg"]
        perf_qtr_cf = perf_res["quarterly_agg"]

        imperf_mth_cf = imperf_res["monthly_agg"]
        perf_mth_cf = perf_res["monthly_agg"]   

        imperf_mth_cf_x = imperf_res["monthly_agg_x"]
        perf_mth_cf_x = perf_res["monthly_agg_x"]   

        imperf_daily_cf = imperf_res["daily_agg"]
        perf_daily_cf = perf_res["daily_agg"]
        
        imperf_daily_cf_x = imperf_res["daily_agg_x"]
        perf_daily_cf_x = perf_res["daily_agg_x"]

        function daily_to_weekly(x::Vector{Float64})
            n_weeks = length(x) ÷ 7          # drop incomplete trailing days
            reshape(x[1:7*n_weeks], 7, n_weeks) |> 
                w -> vec(sum(w, dims=1))
        end

        imperf_weekly_cf = daily_to_weekly(imperf_daily_cf)
        perf_weekly_cf   = daily_to_weekly(perf_daily_cf)


        
        #Extract from imperfect results
        imperf_results_df = imperf_res["results_df"]
        imperf_act_spot_rev_di   = imperf_results_df.act_spot_rev_di
        imperf_act_spot_cost_di  = imperf_results_df.act_spot_cost_di
        imperf_act_net_rev_di    = imperf_results_df.act_net_rev_di
        imperf_act_net_rev_di_x  = imperf_results_df.act_net_rev_di_x
        imperf_total_fcas_rev_di = imperf_results_df.total_fcas_rev_di

        # Extract from perfect results
        perf_results_df = perf_res["results_df"]
        perf_act_spot_rev_di   = perf_results_df.act_spot_rev_di
        perf_act_spot_cost_di  = perf_results_df.act_spot_cost_di
        perf_act_net_rev_di    = perf_results_df.act_net_rev_di
        perf_act_net_rev_di_x  = perf_results_df.act_net_rev_di_x
        perf_total_fcas_rev_di = perf_results_df.total_fcas_rev_di

        # Extract from imperfect results
        imperf_results_df = imperf_res["results_df"]
        imperf_di_df = DataFrame(
            scen_day          = imperf_results_df.scen_day,
            scen_month        = imperf_results_df.scen_month,
            act_spot_rev_di   = imperf_results_df.act_spot_rev_di,
            act_spot_cost_di  = imperf_results_df.act_spot_cost_di,
            act_net_rev_di    = imperf_results_df.act_net_rev_di,
            act_net_rev_di_x  = imperf_results_df.act_net_rev_di_x,
            total_fcas_rev_di = imperf_results_df.total_fcas_rev_di,
        )

        # Extract from perfect results
        perf_results_df = perf_res["results_df"]
        perf_di_df = DataFrame(
            scen_day          = perf_results_df.scen_day,
            scen_month        = perf_results_df.scen_month,
            act_spot_rev_di   = perf_results_df.act_spot_rev_di,
            act_spot_cost_di  = perf_results_df.act_spot_cost_di,
            act_net_rev_di    = perf_results_df.act_net_rev_di,
            act_net_rev_di_x  = perf_results_df.act_net_rev_di_x,
            total_fcas_rev_di = perf_results_df.total_fcas_rev_di,
        )

    end

## Save Storage dispatch as CSV    
        
    if run_stor_dispatch == 1

        imperf_qtr_cf_csv = "imperf_qtr_cf.csv"
        CSV.write("$base_ops_dir$imperf_qtr_cf_csv",imperf_qtr_cf)

        perf_qtr_cf_csv = "perf_qtr_cf.csv"
        CSV.write("$base_ops_dir$perf_qtr_cf_csv",perf_qtr_cf)

        imperf_mth_cf_csv = "imperf_mth_cf.csv"
        CSV.write("$base_ops_dir$imperf_mth_cf_csv",imperf_mth_cf)

        perf_mth_cf_csv = "perf_mth_cf.csv"
        CSV.write("$base_ops_dir$perf_mth_cf_csv",perf_mth_cf)

        imperf_mth_cf_csv_x = "imperf_mth_cf_x.csv"
        CSV.write("$base_ops_dir$imperf_mth_cf_csv_x",imperf_mth_cf_x)

        # Save each DataFrame to CSV using your interpolation style
        imperf_daily_cf_csv   = "imperf_daily_cf.csv"
        CSV.write("$base_ops_dir$imperf_daily_cf_csv", imperf_daily_cf)

        perf_daily_cf_csv     = "perf_daily_cf.csv"
        CSV.write("$base_ops_dir$perf_daily_cf_csv", perf_daily_cf)

        imperf_daily_cf_x_csv = "imperf_daily_cf_x.csv"
        CSV.write("$base_ops_dir$imperf_daily_cf_x_csv", imperf_daily_cf_x)

        perf_daily_cf_x_csv   = "perf_daily_cf_x.csv"
        CSV.write("$base_ops_dir$perf_daily_cf_x_csv", perf_daily_cf_x)

        # Define output filenames
        imperf_di_df_csv = "imperf_di_df.csv"
        perf_di_df_csv   = "perf_di_df.csv"

        # Save to CSV using string interpolation
        CSV.write("$base_ops_dir$imperf_di_df_csv", imperf_di_df)
        CSV.write("$base_ops_dir$perf_di_df_csv", perf_di_df)

    end

## Generation dispatch imperfect and perfect

    if run_gen_dispatch == 1

        imperf_res_gen = full_gen_dispatch_imperfect(pm_dict, gen_S, horizon, gen_junk_bid_pct,gen_x_factor) 
        perf_res_gen =   full_gen_dispatch_imperfect(pm_dict, gen_S, horizon, gen_junk_bid_perf_pct,gen_x_factor_perfect)

        gen_imperf_qtr_cf = imperf_res_gen["quarterly_agg"]
        gen_perf_qtr_cf = perf_res_gen["quarterly_agg"]

        gen_imperf_mth_cf = imperf_res_gen["monthly_agg"]
        gen_perf_mth_cf = perf_res_gen["monthly_agg"]

        gen_imperf_mth_cf_x = imperf_res_gen["monthly_agg_x"]
        gen_perf_mth_cf_x = perf_res_gen["monthly_agg_x"]

        gen_imperf_daily_cf    = imperf_res_gen["daily_agg"]
        gen_perf_daily_cf      = perf_res_gen["daily_agg"]
        gen_imperf_daily_cf_x  = imperf_res_gen["daily_agg_x"]
        gen_perf_daily_cf_x    = perf_res_gen["daily_agg_x"]

        gen_imperf_results_df = imperf_res_gen["results_df"]
        gen_perf_results_df   = perf_res_gen["results_df"]

        # Extract from generation imperfect results
        gen_imperf_act_spot_rev_di   = gen_imperf_results_df.act_spot_rev_di
        gen_imperf_act_spot_cost_di  = gen_imperf_results_df.act_spot_cost_di
        gen_imperf_act_net_rev_di    = gen_imperf_results_df.act_net_rev_di
        gen_imperf_act_net_rev_di_x  = gen_imperf_results_df.act_net_rev_di_x
        gen_imperf_total_fcas_rev_di = gen_imperf_results_df.total_fcas_rev_di

        # Extract from generation perfect results
        gen_perf_act_spot_rev_di   = gen_perf_results_df.act_spot_rev_di
        gen_perf_act_spot_cost_di  = gen_perf_results_df.act_spot_cost_di
        gen_perf_act_net_rev_di    = gen_perf_results_df.act_net_rev_di
        gen_perf_act_net_rev_di_x  = gen_perf_results_df.act_net_rev_di_x
        gen_perf_total_fcas_rev_di = gen_perf_results_df.total_fcas_rev_di

        gen_imperf_di_df = DataFrame(
            scen_day          = gen_imperf_results_df.scen_day,
            scen_month        = gen_imperf_results_df.scen_month,
            act_spot_rev_di   = gen_imperf_results_df.act_spot_rev_di,
            act_spot_cost_di  = gen_imperf_results_df.act_spot_cost_di,
            act_net_rev_di    = gen_imperf_results_df.act_net_rev_di,
            act_net_rev_di_x  = gen_imperf_results_df.act_net_rev_di_x,
            total_fcas_rev_di = gen_imperf_results_df.total_fcas_rev_di,
        )

        gen_perf_di_df = DataFrame(
            scen_day          = gen_perf_results_df.scen_day,
            scen_month        = gen_perf_results_df.scen_month,
            act_spot_rev_di   = gen_perf_results_df.act_spot_rev_di,
            act_spot_cost_di  = gen_perf_results_df.act_spot_cost_di,
            act_net_rev_di    = gen_perf_results_df.act_net_rev_di,
            act_net_rev_di_x  = gen_perf_results_df.act_net_rev_di_x,
            total_fcas_rev_di = gen_perf_results_df.total_fcas_rev_di,
        )
        

        
        #plot(gen_imperf_qtr_cf)
        #plot!(gen_perf_qtr_cf)
        #plot!(perf_qtr_cf_cap)
    end

## Save Generation dispatch as CSV

    if run_gen_dispatch == 1
        gen_imperf_qtr_cf_csv = "gen_imperf_qtr_cf.csv"
        CSV.write("$base_ops_dir$gen_imperf_qtr_cf_csv",gen_imperf_qtr_cf)

        gen_perf_qtr_cf_csv = "gen_perf_qtr_cf.csv"
        CSV.write("$base_ops_dir$gen_perf_qtr_cf_csv",gen_perf_qtr_cf)

        gen_imperf_mth_cf_csv = "gen_imperf_mth_cf.csv"
        CSV.write("$base_ops_dir$gen_imperf_mth_cf_csv",gen_imperf_mth_cf)

        gen_perf_mth_cf_csv = "gen_perf_mth_cf.csv"
        CSV.write("$base_ops_dir$gen_perf_mth_cf_csv",gen_perf_mth_cf)

        gen_imperf_mth_cf_csv_x = "gen_imperf_mth_cf_x.csv"
        CSV.write("$base_ops_dir$gen_imperf_mth_cf_csv_x",gen_imperf_mth_cf_x)

        # Daily aggregations
        gen_imperf_daily_cf_csv   = "gen_imperf_daily_cf.csv"
        CSV.write("$base_ops_dir$gen_imperf_daily_cf_csv", gen_imperf_daily_cf)

        gen_perf_daily_cf_csv     = "gen_perf_daily_cf.csv"
        CSV.write("$base_ops_dir$gen_perf_daily_cf_csv", gen_perf_daily_cf)

        gen_imperf_daily_cf_x_csv = "gen_imperf_daily_cf_x.csv"
        CSV.write("$base_ops_dir$gen_imperf_daily_cf_x_csv", gen_imperf_daily_cf_x)

        gen_perf_daily_cf_x_csv   = "gen_perf_daily_cf_x.csv"
        CSV.write("$base_ops_dir$gen_perf_daily_cf_x_csv", gen_perf_daily_cf_x)

        # Daily individual records
        gen_imperf_di_df_csv = "gen_imperf_di_df.csv"
        CSV.write("$base_ops_dir$gen_imperf_di_df_csv", gen_imperf_di_df)

        gen_perf_di_df_csv = "gen_perf_di_df.csv"
        CSV.write("$base_ops_dir$gen_perf_di_df_csv", gen_perf_di_df)

    end

## Read the Storage cashflow data from the CSV files

    imperf_qtr_cf_csv = "imperf_qtr_cf.csv"
    imperf_qtr_cf = CSV.read("$base_ops_dir$imperf_qtr_cf_csv",DataFrame)
    perf_qtr_cf_csv = "perf_qtr_cf.csv"
    perf_qtr_cf = CSV.read("$base_ops_dir$perf_qtr_cf_csv",DataFrame)

    imperf_mth_cf_csv = "imperf_mth_cf.csv"
    imperf_mth_cf = CSV.read("$base_ops_dir$imperf_mth_cf_csv",DataFrame)
    perf_mth_cf_csv = "perf_mth_cf.csv"
    perf_mth_cf = CSV.read("$base_ops_dir$perf_mth_cf_csv",DataFrame)

    imperf_mth_cf_csv_x = "imperf_mth_cf_x.csv"
    imperf_mth_cf_x = CSV.read("$base_ops_dir$imperf_mth_cf_csv_x",DataFrame)

    # Daily cashflow
    imperf_daily_cf_csv = "imperf_daily_cf.csv"
    imperf_daily_cf = CSV.read("$base_ops_dir$imperf_daily_cf_csv", DataFrame)

    perf_daily_cf_csv = "perf_daily_cf.csv"
    perf_daily_cf = CSV.read("$base_ops_dir$perf_daily_cf_csv", DataFrame)

    imperf_daily_cf_x_csv = "imperf_daily_cf_x.csv"
    imperf_daily_cf_x = CSV.read("$base_ops_dir$imperf_daily_cf_x_csv", DataFrame)

    perf_daily_cf_x_csv = "perf_daily_cf_x.csv"
    perf_daily_cf_x = CSV.read("$base_ops_dir$perf_daily_cf_x_csv", DataFrame)

    # Daily raw DI data
    imperf_di_df_csv = "imperf_di_df.csv"
    imperf_di_df = CSV.read("$base_ops_dir$imperf_di_df_csv", DataFrame)

    perf_di_df_csv = "perf_di_df.csv"
    perf_di_df = CSV.read("$base_ops_dir$perf_di_df_csv", DataFrame)

## Read the Generation cashflow data from the gen CSV files

    gen_imperf_qtr_cf_csv = "gen_imperf_qtr_cf.csv"
    gen_imperf_qtr_cf = CSV.read("$base_ops_dir$gen_imperf_qtr_cf_csv", DataFrame)
    gen_perf_qtr_cf_csv = "gen_perf_qtr_cf.csv"
    gen_perf_qtr_cf = CSV.read("$base_ops_dir$gen_perf_qtr_cf_csv", DataFrame)

    gen_imperf_mth_cf_csv = "gen_imperf_mth_cf.csv"
    gen_imperf_mth_cf = CSV.read("$base_ops_dir$gen_imperf_mth_cf_csv", DataFrame)
    gen_perf_mth_cf_csv = "gen_perf_mth_cf.csv"
    gen_perf_mth_cf = CSV.read("$base_ops_dir$gen_perf_mth_cf_csv", DataFrame)

    gen_imperf_mth_cf_csv_x = "gen_imperf_mth_cf_x.csv"
    gen_imperf_mth_cf_x = CSV.read("$base_ops_dir$gen_imperf_mth_cf_csv_x", DataFrame)

    # Daily cashflow
    gen_imperf_daily_cf_csv = "gen_imperf_daily_cf.csv"
    gen_imperf_daily_cf = CSV.read("$base_ops_dir$gen_imperf_daily_cf_csv", DataFrame)

    gen_perf_daily_cf_csv = "gen_perf_daily_cf.csv"
    gen_perf_daily_cf = CSV.read("$base_ops_dir$gen_perf_daily_cf_csv", DataFrame)

    gen_imperf_daily_cf_x_csv = "gen_imperf_daily_cf_x.csv"
    gen_imperf_daily_cf_x = CSV.read("$base_ops_dir$gen_imperf_daily_cf_x_csv", DataFrame)

    gen_perf_daily_cf_x_csv = "gen_perf_daily_cf_x.csv"
    gen_perf_daily_cf_x = CSV.read("$base_ops_dir$gen_perf_daily_cf_x_csv", DataFrame)

    # Daily raw DI data
    gen_imperf_di_df_csv = "gen_imperf_di_df.csv"
    gen_imperf_di_df = CSV.read("$base_ops_dir$gen_imperf_di_df_csv", DataFrame)

    gen_perf_di_df_csv = "gen_perf_di_df.csv"
    gen_perf_di_df = CSV.read("$base_ops_dir$gen_perf_di_df_csv", DataFrame)


## Convert to cashflow
    imperf_mth_cf = imperf_mth_cf[:,2]
    imperf_mth_cf_x = imperf_mth_cf_x[:,2]
    perf_mth_cf = perf_mth_cf[:,2]
    
    imperf_qtr_cf = imperf_qtr_cf[:,2]
    perf_qtr_cf = perf_qtr_cf[:,2]

    gen_imperf_mth_cf = gen_imperf_mth_cf[:,2]
    gen_imperf_mth_cf_x = gen_imperf_mth_cf_x[:,2]
    gen_perf_mth_cf = gen_perf_mth_cf[:,2]

    gen_imperf_qtr_cf = gen_imperf_qtr_cf[:,2]
    gen_perf_qtr_cf = gen_perf_qtr_cf[:,2]

    # Storage daily cash flows (extracting second column)
    imperf_daily_cf = imperf_daily_cf[:, 2]
    perf_daily_cf   = perf_daily_cf[:, 2]

    imperf_daily_cf_x = imperf_daily_cf_x[:, 2]
    perf_daily_cf_x   = perf_daily_cf_x[:, 2]

    # storage DI cashflows 
    imperf_di_cf   = imperf_di_df.act_net_rev_di
    perf_di_cf     = imperf_di_df.act_net_rev_di


    # Generation daily cash flows (extracting second column)
    gen_imperf_daily_cf   = gen_imperf_daily_cf[:, 2]
    gen_perf_daily_cf     = gen_perf_daily_cf[:, 2]

    gen_imperf_daily_cf_x = gen_imperf_daily_cf_x[:, 2]
    gen_perf_daily_cf_x   = gen_perf_daily_cf_x[:, 2]

    # Generation DI cashflows 
    gen_imperf_di_cf   = gen_imperf_di_df.act_net_rev_di
    gen_perf_di_cf     = gen_perf_di_df.act_net_rev_di

## Attributions

    imperf_mth_cf_net      = imperf_mth_cf .- imperf_mth_cf_x
    imperf_mth_cf_surplus  = max.(imperf_mth_cf_net,0)
    imperf_mth_cf_deficit  = min.(imperf_mth_cf_net,0)

    imperf_total_net = sum(imperf_mth_cf_net)
    imperf_total_surplus = sum(imperf_mth_cf_surplus)
    imperf_total_deficit = sum(imperf_mth_cf_deficit)

    perf_mth_cf_net      = imperf_mth_cf .- perf_mth_cf
    perf_mth_cf_surplus  = max.(perf_mth_cf_net,0)
    perf_mth_cf_deficit  = min.(perf_mth_cf_net,0)

    perf_total_net = sum(perf_mth_cf_net)
    perf_total_surplus = sum(perf_mth_cf_surplus)
    perf_total_deficit = sum(perf_mth_cf_deficit)
       
    gen_imperf_mth_cf_net      = gen_imperf_mth_cf .- gen_imperf_mth_cf_x
    gen_imperf_mth_cf_surplus  = max.(gen_imperf_mth_cf_net,0)
    gen_imperf_mth_cf_deficit  = min.(gen_imperf_mth_cf_net,0)

    gen_imperf_total_net = sum(gen_imperf_mth_cf_net)
    gen_imperf_total_surplus = sum(gen_imperf_mth_cf_surplus)
    gen_imperf_total_deficit = sum(gen_imperf_mth_cf_deficit)

## Calcualte TB Spread contract value 

    horizon_hrs = 4
    fairval_tb = fv_TB(pm_dict,stor_S,horizon_hrs)

    fair_val_tb_qtr = fairval_tb[1]
    perf_qtr_cf_tb = fairval_tb[3].sum_diff

    fair_val_tb_mth = fairval_tb[2]
    perf_mth_cf_tb = fairval_tb[4].sum_diff

    perf_daily_cf_tb = fairval_tb[5]
    tb_payoff = perf_daily_cf_tb.top_bottom_diff

    # Attribution
    tb_net = imperf_daily_cf .- tb_payoff
    tb_surplus =  max.(tb_net,0)
    tb_deficit = min.(tb_net,0)
 
    perf_daily_cf_tb.tb_net = tb_net
    perf_daily_cf_tb.tb_surplus =tb_surplus
    perf_daily_cf_tb.tb_deficit = tb_deficit

    
    monthly_agg_tb_net_df = combine(groupby(perf_daily_cf_tb, :scen_month),
        :tb_net => sum => :monthly_pays
    )

    monthly_agg_tb_surplus_df = combine(groupby(perf_daily_cf_tb, :scen_month),
        :tb_surplus => sum => :monthly_pays
    )

    monthly_agg_tb_deficit_df = combine(groupby(perf_daily_cf_tb, :scen_month),
        :tb_deficit => sum => :monthly_pays
    )

    monthly_agg_tb_net = monthly_agg_tb_net_df.monthly_pays
    monthly_agg_tb_surplus = monthly_agg_tb_surplus_df.monthly_pays
    monthly_agg_tb_deficit = monthly_agg_tb_deficit_df.monthly_pays

    tb_mth_cf_net      = monthly_agg_tb_net
    tb_mth_cf_surplus  = monthly_agg_tb_surplus
    tb_mth_cf_deficit  = monthly_agg_tb_deficit

    tb_total_net = sum(tb_mth_cf_net)
    tb_total_surplus = sum(tb_mth_cf_surplus)
    tb_total_deficit = sum(tb_mth_cf_deficit)

    tb_total_fixed = 60*fair_val_tb_mth

    

## Calculate Cap contract value

    strike = 100
    fairval_cap = fv_cap(pm_dict,strike)

    fair_val_cap_qtr = fairval_cap[1]
    perf_qtr_cf_cap = fairval_cap[3].cap_cf

    fair_val_cap_mth = fairval_cap[2]
    perf_mth_cf_cap = fairval_cap[4].cap_cf


    perf_di_cf_cap_df = deepcopy(fairval_cap[5])
    stor_perf_di_cf_cap_df = deepcopy(fairval_cap[5])
    perf_di_cf_cap_payoff = perf_di_cf_cap_df.cap_cashflows

    perf_di_cf_cap_net = gen_imperf_di_cf .- perf_di_cf_cap_payoff
    perf_di_cf_cap_surplus = max.(perf_di_cf_cap_net,0)
    perf_di_cf_cap_deficit = min.(perf_di_cf_cap_net,0)

    stor_perf_di_cf_cap_net = imperf_di_cf .- perf_di_cf_cap_payoff
    stor_perf_di_cf_cap_surplus = max.(stor_perf_di_cf_cap_net,0)
    stor_perf_di_cf_cap_deficit = min.(stor_perf_di_cf_cap_net,0)

    # Attribution
    perf_di_cf_cap_df.cap_net = perf_di_cf_cap_net
    perf_di_cf_cap_df.cap_surplus = perf_di_cf_cap_surplus
    perf_di_cf_cap_df.cap_deficit = perf_di_cf_cap_deficit

    stor_perf_di_cf_cap_df.cap_net = stor_perf_di_cf_cap_net
    stor_perf_di_cf_cap_df.cap_surplus = stor_perf_di_cf_cap_surplus
    stor_perf_di_cf_cap_df.cap_deficit = stor_perf_di_cf_cap_deficit

    
    monthly_agg_cap_net = combine(groupby(perf_di_cf_cap_df, :scen_month),
    :cap_net => sum => :monthly_pays
    )

    monthly_agg_cap_surplus = combine(groupby(perf_di_cf_cap_df, :scen_month),
        :cap_surplus => sum => :monthly_pays
    )

    monthly_agg_cap_deficit = combine(groupby(perf_di_cf_cap_df, :scen_month),
        :cap_deficit => sum => :monthly_pays
    )

  
    stor_monthly_agg_cap_net = combine(groupby(stor_perf_di_cf_cap_df, :scen_month),
    :cap_net => sum => :monthly_pays
    )

    stor_monthly_agg_cap_surplus = combine(groupby(stor_perf_di_cf_cap_df, :scen_month),
        :cap_surplus => sum => :monthly_pays
    )

    stor_monthly_agg_cap_deficit = combine(groupby(stor_perf_di_cf_cap_df, :scen_month),
        :cap_deficit => sum => :monthly_pays
    )

    cap_mth_cf_net     = monthly_agg_cap_net.monthly_pays
    cap_mth_cf_surplus = monthly_agg_cap_surplus.monthly_pays
    cap_mth_cf_deficit = monthly_agg_cap_deficit.monthly_pays

    tot_cap_mth_cf_net = sum(cap_mth_cf_net)
    tot_cap_mth_cf_surplus = sum(cap_mth_cf_surplus)
    tot_cap_mth_cf_deficit = sum(cap_mth_cf_deficit)
    tot_cap_fixed = 60*fair_val_cap_mth


    stor_cap_mth_cf_net     = stor_monthly_agg_cap_net.monthly_pays
    stor_cap_mth_cf_surplus = stor_monthly_agg_cap_surplus.monthly_pays
    stor_cap_mth_cf_deficit = stor_monthly_agg_cap_deficit.monthly_pays

    tot_stor_cap_mth_cf_net     = sum(stor_cap_mth_cf_net)
    tot_stor_cap_mth_cf_surplus = sum(stor_cap_mth_cf_surplus)
    tot_stor_cap_mth_cf_deficit = sum(stor_cap_mth_cf_deficit)
    tot_stor_cap_fixed          = 60 * fair_val_cap_mth
    
    bar(cap_mth_cf_surplus,)
    bar!(cap_mth_cf_deficit)
    plot!(cap_mth_cf_net,color=:black)
    #plot!(ones(60).*perf_mth_cf_cap,color=:green)
    plot!(perf_mth_cf_cap)

    bar(stor_cap_mth_cf_surplus,)
    bar!(stor_cap_mth_cf_deficit)
    
    density(cap_mth_cf_surplus)


## Create stochastic simulations for Storage and Generation
    # create a vector which goes from 1:12 and then resets again, for 5 times.
    # This is used to plot the cashflow by month

    months = repeat(1:12, outer=5) #6 if 2018

    # Assume imperf_mth_cf and months are already defined as in your setup

    # 1. Find indices for each month
    month_indices = [findall(==(m), months) for m in 1:12]

    # 2. Generate scenarios
    num_scenarios = 100
    num_months = 12

    # Storage scenarios
    scenarios = zeros(Float64, num_months, num_scenarios)
    scenarios_perfect = zeros(Float64, num_months, num_scenarios)
    scenarios_tb = zeros(Float64, num_months, num_scenarios)

    scenarios_x = zeros(Float64, num_months, num_scenarios)

    tb_scenarios_net     = zeros(Float64, num_months, num_scenarios)
    tb_scenarios_surplus = zeros(Float64, num_months, num_scenarios)
    tb_scenarios_deficit = zeros(Float64, num_months, num_scenarios)

    stor_cap_scenarios_net     = zeros(Float64, num_months, num_scenarios)
    stor_cap_scenarios_surplus = zeros(Float64, num_months, num_scenarios)
    stor_cap_scenarios_deficit = zeros(Float64, num_months, num_scenarios)

    stor_imperf_scenarios_net     = zeros(Float64, num_months, num_scenarios)
    stor_imperf_scenarios_surplus = zeros(Float64, num_months, num_scenarios)
    stor_imperf_scenarios_deficit = zeros(Float64, num_months, num_scenarios)

    stor_perf_scenarios_net     = zeros(Float64, num_months, num_scenarios)
    stor_perf_scenarios_surplus = zeros(Float64, num_months, num_scenarios)
    stor_perf_scenarios_deficit = zeros(Float64, num_months, num_scenarios)


    # Generator scenarios
    gen_scenarios = zeros(Float64, num_months, num_scenarios)
    gen_scenarios_perfect = zeros(Float64, num_months, num_scenarios)
    gen_scenarios_cap = zeros(Float64, num_months, num_scenarios)

    gen_scenarios_x = zeros(Float64, num_months, num_scenarios)

    # Cap scenarios (monthly)
    cap_scenarios_net     = zeros(Float64, num_months, num_scenarios)
    cap_scenarios_surplus = zeros(Float64, num_months, num_scenarios)
    cap_scenarios_deficit = zeros(Float64, num_months, num_scenarios)

    # Cap scenarios (monthly)
    gen_imperf_scenarios_net     = zeros(Float64, num_months, num_scenarios)
    gen_imperf_scenarios_surplus = zeros(Float64, num_months, num_scenarios)
    gen_imperf_scenarios_deficit = zeros(Float64, num_months, num_scenarios)


    Random.seed!(1235)  # Set a fixed seed for reproducibility

    for s in 1:num_scenarios
        for m in 1:num_months
            # Randomly pick one index from the indices for month m
            idx = sample(month_indices[m], 1; replace=true)[1]
            
            # Storage scenarios
            scenarios[m, s] = imperf_mth_cf[idx]
            scenarios_perfect[m, s] = perf_mth_cf[idx]
            scenarios_tb[m, s] = perf_mth_cf_tb[idx]

            scenarios_x[m, s] = imperf_mth_cf_x[idx]

            # New: TB metrics
            tb_scenarios_net[m, s]     = tb_mth_cf_net[idx]
            tb_scenarios_surplus[m, s] = tb_mth_cf_surplus[idx]
            tb_scenarios_deficit[m, s] = tb_mth_cf_deficit[idx]


            # Storage CAP scenarios
            stor_cap_scenarios_net[m, s]     = stor_cap_mth_cf_net[idx]
            stor_cap_scenarios_surplus[m, s] = stor_cap_mth_cf_surplus[idx]
            stor_cap_scenarios_deficit[m, s] = stor_cap_mth_cf_deficit[idx]

            # Storage Imperfect scenarios
            stor_imperf_scenarios_net[m, s]     = imperf_mth_cf_net[idx]
            stor_imperf_scenarios_surplus[m, s] = imperf_mth_cf_surplus[idx]
            stor_imperf_scenarios_deficit[m, s] = imperf_mth_cf_deficit[idx]

            # Storage Perfect scenarios
            stor_perf_scenarios_net[m, s]     = perf_mth_cf_net[idx]
            stor_perf_scenarios_surplus[m, s] = perf_mth_cf_surplus[idx]
            stor_perf_scenarios_deficit[m, s] = perf_mth_cf_deficit[idx]
            
            # Generator scenarios
            gen_scenarios[m, s] = gen_imperf_mth_cf[idx]
            gen_scenarios_perfect[m, s] = gen_perf_mth_cf[idx]
            gen_scenarios_cap[m, s] = perf_mth_cf_cap[idx]

            gen_scenarios_x[m, s] = gen_imperf_mth_cf_x[idx]

            # New: Cap metrics
            cap_scenarios_net[m, s]     = cap_mth_cf_net[idx]
            cap_scenarios_surplus[m, s] = cap_mth_cf_surplus[idx]
            cap_scenarios_deficit[m, s] = cap_mth_cf_deficit[idx]

            # Gen Imperfect X scenarios
            gen_imperf_scenarios_net[m, s]     = gen_imperf_mth_cf_net[idx]
            gen_imperf_scenarios_surplus[m, s] = gen_imperf_mth_cf_surplus[idx]
            gen_imperf_scenarios_deficit[m, s] = gen_imperf_mth_cf_deficit[idx]

        end
    end
    scenarios
    scenarios_perfect
    scenarios_tb

    # scenarios is a 12 x 100 matrix
    quarters = zeros(Float64, 4, 100)

    for s in 1:100
        quarters[1, s] = sum(scenarios[1:3, s])   # Q1: Jan, Feb, Mar
        quarters[2, s] = sum(scenarios[4:6, s])   # Q2: Apr, May, Jun
        quarters[3, s] = sum(scenarios[7:9, s])   # Q3: Jul, Aug, Sep
        quarters[4, s] = sum(scenarios[10:12, s]) # Q4: Oct, Nov, Dec
    end

    # scenarios is a 12 x 100 matrix
    quarters_x = zeros(Float64, 4, 100)

    for s in 1:100
        quarters_x[1, s] = sum(scenarios_x[1:3, s])   # Q1: Jan, Feb, Mar
        quarters_x[2, s] = sum(scenarios_x[4:6, s])   # Q2: Apr, May, Jun
        quarters_x[3, s] = sum(scenarios_x[7:9, s])   # Q3: Jul, Aug, Sep
        quarters_x[4, s] = sum(scenarios_x[10:12, s]) # Q4: Oct, Nov, Dec
    end


    quarters_perfect = zeros(Float64, 4, 100)

    for s in 1:100
        quarters_perfect[1, s] = sum(scenarios_perfect[1:3, s])   # Q1: Jan, Feb, Mar
        quarters_perfect[2, s] = sum(scenarios_perfect[4:6, s])   # Q2: Apr, May, Jun
        quarters_perfect[3, s] = sum(scenarios_perfect[7:9, s])   # Q3: Jul, Aug, Sep
        quarters_perfect[4, s] = sum(scenarios_perfect[10:12, s]) # Q4: Oct, Nov, Dec
    end 

    quarters_tb = zeros(Float64, 4, 100)

    for s in 1:100
        quarters_tb[1, s] = sum(scenarios_tb[1:3, s])   # Q1: Jan, Feb, Mar
        quarters_tb[2, s] = sum(scenarios_tb[4:6, s])   # Q2: Apr, May, Jun
        quarters_tb[3, s] = sum(scenarios_tb[7:9, s])   # Q3: Jul, Aug, Sep
        quarters_tb[4, s] = sum(scenarios_tb[10:12, s]) # Q4: Oct, Nov, Dec
    end

    quarters_tb_net     = zeros(Float64, 4, num_scenarios)
    quarters_tb_surplus = zeros(Float64, 4, num_scenarios)
    quarters_tb_deficit = zeros(Float64, 4, num_scenarios)


    stor_cap_quarters_net = zeros(Float64, 4, num_scenarios)
    stor_cap_quarters_surplus = zeros(Float64, 4, num_scenarios)
    stor_cap_quarters_deficit = zeros(Float64, 4, num_scenarios)

    stor_imperf_quarters_net = zeros(Float64, 4, num_scenarios)
    stor_imperf_quarters_surplus = zeros(Float64, 4, num_scenarios)
    stor_imperf_quarters_deficit = zeros(Float64, 4, num_scenarios)

    stor_perf_quarters_net = zeros(Float64, 4, num_scenarios)
    stor_perf_quarters_surplus = zeros(Float64, 4, num_scenarios)
    stor_perf_quarters_deficit = zeros(Float64, 4, num_scenarios)


    for s in 1:num_scenarios
        quarters_tb_net[1, s]     = sum(tb_scenarios_net[1:3, s])
        quarters_tb_net[2, s]     = sum(tb_scenarios_net[4:6, s])
        quarters_tb_net[3, s]     = sum(tb_scenarios_net[7:9, s])
        quarters_tb_net[4, s]     = sum(tb_scenarios_net[10:12, s])

        quarters_tb_surplus[1, s] = sum(tb_scenarios_surplus[1:3, s])
        quarters_tb_surplus[2, s] = sum(tb_scenarios_surplus[4:6, s])
        quarters_tb_surplus[3, s] = sum(tb_scenarios_surplus[7:9, s])
        quarters_tb_surplus[4, s] = sum(tb_scenarios_surplus[10:12, s])

        quarters_tb_deficit[1, s] = sum(tb_scenarios_deficit[1:3, s])
        quarters_tb_deficit[2, s] = sum(tb_scenarios_deficit[4:6, s])
        quarters_tb_deficit[3, s] = sum(tb_scenarios_deficit[7:9, s])
        quarters_tb_deficit[4, s] = sum(tb_scenarios_deficit[10:12, s])

        stor_cap_quarters_net[1, s] = sum(stor_cap_scenarios_net[1:3, s])
        stor_cap_quarters_net[2, s] = sum(stor_cap_scenarios_net[4:6, s])
        stor_cap_quarters_net[3, s] = sum(stor_cap_scenarios_net[7:9, s])
        stor_cap_quarters_net[4, s] = sum(stor_cap_scenarios_net[10:12, s])

        stor_cap_quarters_surplus[1, s] = sum(stor_cap_scenarios_surplus[1:3, s])
        stor_cap_quarters_surplus[2, s] = sum(stor_cap_scenarios_surplus[4:6, s])
        stor_cap_quarters_surplus[3, s] = sum(stor_cap_scenarios_surplus[7:9, s])
        stor_cap_quarters_surplus[4, s] = sum(stor_cap_scenarios_surplus[10:12, s])

        stor_cap_quarters_deficit[1, s] = sum(stor_cap_scenarios_deficit[1:3, s])
        stor_cap_quarters_deficit[2, s] = sum(stor_cap_scenarios_deficit[4:6, s])
        stor_cap_quarters_deficit[3, s] = sum(stor_cap_scenarios_deficit[7:9, s])
        stor_cap_quarters_deficit[4, s] = sum(stor_cap_scenarios_deficit[10:12, s])

            
        stor_imperf_quarters_net[1, s] = sum(stor_imperf_scenarios_net[1:3, s])
        stor_imperf_quarters_net[2, s] = sum(stor_imperf_scenarios_net[4:6, s])
        stor_imperf_quarters_net[3, s] = sum(stor_imperf_scenarios_net[7:9, s])
        stor_imperf_quarters_net[4, s] = sum(stor_imperf_scenarios_net[10:12, s])

        stor_imperf_quarters_surplus[1, s] = sum(stor_imperf_scenarios_surplus[1:3, s])
        stor_imperf_quarters_surplus[2, s] = sum(stor_imperf_scenarios_surplus[4:6, s])
        stor_imperf_quarters_surplus[3, s] = sum(stor_imperf_scenarios_surplus[7:9, s])
        stor_imperf_quarters_surplus[4, s] = sum(stor_imperf_scenarios_surplus[10:12, s])

        stor_imperf_quarters_deficit[1, s] = sum(stor_imperf_scenarios_deficit[1:3, s])
        stor_imperf_quarters_deficit[2, s] = sum(stor_imperf_scenarios_deficit[4:6, s])
        stor_imperf_quarters_deficit[3, s] = sum(stor_imperf_scenarios_deficit[7:9, s])
        stor_imperf_quarters_deficit[4, s] = sum(stor_imperf_scenarios_deficit[10:12, s])

        stor_perf_quarters_net[1, s] = sum(stor_perf_scenarios_net[1:3, s])
        stor_perf_quarters_net[2, s] = sum(stor_perf_scenarios_net[4:6, s])
        stor_perf_quarters_net[3, s] = sum(stor_perf_scenarios_net[7:9, s])
        stor_perf_quarters_net[4, s] = sum(stor_perf_scenarios_net[10:12, s])

        stor_perf_quarters_surplus[1, s] = sum(stor_perf_scenarios_surplus[1:3, s])
        stor_perf_quarters_surplus[2, s] = sum(stor_perf_scenarios_surplus[4:6, s])
        stor_perf_quarters_surplus[3, s] = sum(stor_perf_scenarios_surplus[7:9, s])
        stor_perf_quarters_surplus[4, s] = sum(stor_perf_scenarios_surplus[10:12, s])

        stor_perf_quarters_deficit[1, s] = sum(stor_perf_scenarios_deficit[1:3, s])
        stor_perf_quarters_deficit[2, s] = sum(stor_perf_scenarios_deficit[4:6, s])
        stor_perf_quarters_deficit[3, s] = sum(stor_perf_scenarios_deficit[7:9, s])
        stor_perf_quarters_deficit[4, s] = sum(stor_perf_scenarios_deficit[10:12, s])
    end


    # Generator quarterly scenario matrices
    gen_quarters = zeros(Float64, 4, 100)
    gen_quarters_perfect = zeros(Float64, 4, 100)
    gen_quarters_cap = zeros(Float64, 4, 100)

    gen_quarters_x = zeros(Float64, 4, 100)
    

    gen_imperf_quarters_net = zeros(Float64, 4, num_scenarios)
    gen_imperf_quarters_surplus = zeros(Float64, 4, num_scenarios)
    gen_imperf_quarters_deficit = zeros(Float64, 4, num_scenarios)

    for s in 1:100
        # Imperfect generator scenarios
        gen_quarters[1, s] = sum(gen_scenarios[1:3, s])    # Q1: Jan, Feb, Mar
        gen_quarters[2, s] = sum(gen_scenarios[4:6, s])    # Q2: Apr, May, Jun
        gen_quarters[3, s] = sum(gen_scenarios[7:9, s])    # Q3: Jul, Aug, Sep
        gen_quarters[4, s] = sum(gen_scenarios[10:12, s])  # Q4: Oct, Nov, Dec

        # Imperfect generator scenarios
        gen_quarters_x[1, s] = sum(gen_scenarios_x[1:3, s])    # Q1: Jan, Feb, Mar
        gen_quarters_x[2, s] = sum(gen_scenarios_x[4:6, s])    # Q2: Apr, May, Jun
        gen_quarters_x[3, s] = sum(gen_scenarios_x[7:9, s])    # Q3: Jul, Aug, Sep
        gen_quarters_x[4, s] = sum(gen_scenarios_x[10:12, s])  # Q4: Oct, Nov, Dec

        # Perfect generator scenarios
        gen_quarters_perfect[1, s] = sum(gen_scenarios_perfect[1:3, s])
        gen_quarters_perfect[2, s] = sum(gen_scenarios_perfect[4:6, s])
        gen_quarters_perfect[3, s] = sum(gen_scenarios_perfect[7:9, s])
        gen_quarters_perfect[4, s] = sum(gen_scenarios_perfect[10:12, s])

        # Generator cap scenarios
        gen_quarters_cap[1, s] = sum(gen_scenarios_cap[1:3, s])
        gen_quarters_cap[2, s] = sum(gen_scenarios_cap[4:6, s])
        gen_quarters_cap[3, s] = sum(gen_scenarios_cap[7:9, s])
        gen_quarters_cap[4, s] = sum(gen_scenarios_cap[10:12, s])

            
        gen_imperf_quarters_net[1, s] = sum(gen_imperf_scenarios_net[1:3, s])
        gen_imperf_quarters_net[2, s] = sum(gen_imperf_scenarios_net[4:6, s])
        gen_imperf_quarters_net[3, s] = sum(gen_imperf_scenarios_net[7:9, s])
        gen_imperf_quarters_net[4, s] = sum(gen_imperf_scenarios_net[10:12, s])

        gen_imperf_quarters_surplus[1, s] = sum(gen_imperf_scenarios_surplus[1:3, s])
        gen_imperf_quarters_surplus[2, s] = sum(gen_imperf_scenarios_surplus[4:6, s])
        gen_imperf_quarters_surplus[3, s] = sum(gen_imperf_scenarios_surplus[7:9, s])
        gen_imperf_quarters_surplus[4, s] = sum(gen_imperf_scenarios_surplus[10:12, s])

        gen_imperf_quarters_deficit[1, s] = sum(gen_imperf_scenarios_deficit[1:3, s])
        gen_imperf_quarters_deficit[2, s] = sum(gen_imperf_scenarios_deficit[4:6, s])
        gen_imperf_quarters_deficit[3, s] = sum(gen_imperf_scenarios_deficit[7:9, s])
        gen_imperf_quarters_deficit[4, s] = sum(gen_imperf_scenarios_deficit[10:12, s])
    end

    quarters_cap_net     = zeros(Float64, 4, num_scenarios)
    quarters_cap_surplus = zeros(Float64, 4, num_scenarios)
    quarters_cap_deficit = zeros(Float64, 4, num_scenarios)

    for s in 1:num_scenarios
        quarters_cap_net[1, s]     = sum(cap_scenarios_net[1:3, s])
        quarters_cap_net[2, s]     = sum(cap_scenarios_net[4:6, s])
        quarters_cap_net[3, s]     = sum(cap_scenarios_net[7:9, s])
        quarters_cap_net[4, s]     = sum(cap_scenarios_net[10:12, s])

        quarters_cap_surplus[1, s] = sum(cap_scenarios_surplus[1:3, s])
        quarters_cap_surplus[2, s] = sum(cap_scenarios_surplus[4:6, s])
        quarters_cap_surplus[3, s] = sum(cap_scenarios_surplus[7:9, s])
        quarters_cap_surplus[4, s] = sum(cap_scenarios_surplus[10:12, s])

        quarters_cap_deficit[1, s] = sum(cap_scenarios_deficit[1:3, s])
        quarters_cap_deficit[2, s] = sum(cap_scenarios_deficit[4:6, s])
        quarters_cap_deficit[3, s] = sum(cap_scenarios_deficit[7:9, s])
        quarters_cap_deficit[4, s] = sum(cap_scenarios_deficit[10:12, s])
    end


    quarters
    quarters_perfect


    
    # quarters .- gen_quarters_cap .- stor_cap_quarters_net

    # df_long.value .- df_long_gen_cap.value .- df_long_stor_cap_net.value

    # df_long_stor_cap_net
    # stor_cap_quarters_net

    # df_long_gen_cap
    # gen_quarters_cap

    # df_long.value
    # quarters

    # Assume quarters is your 4 x 100 matrix
    n_quarters, n_scenarios = size(quarters)

    # Create the DataFrame in long format in order of the quarter number from 1:400

    df_long = DataFrame(
        quarter = repeat(1:n_quarters, n_scenarios),
        scenario = repeat(1:n_scenarios, inner=n_quarters),
        value = vec(quarters)
    )

    n_quarters_perfect, n_scenarios_perfect = size(quarters_perfect)    

    df_long_perfect = DataFrame(
        quarter = repeat(1:n_quarters_perfect, n_scenarios_perfect),
        scenario = repeat(1:n_scenarios_perfect, inner=n_quarters_perfect),
        value = vec(quarters_perfect)
    )

    df_long_tb = DataFrame(
        quarter = repeat(1:n_quarters, n_scenarios),
        scenario = repeat(1:n_scenarios, inner=n_quarters),
        value = vec(quarters_tb)
    )

    n_quarters_x, n_scenarios_x = size(quarters_x)

    df_long_x = DataFrame(
        quarter = repeat(1:n_quarters_x, n_scenarios_x),
        scenario = repeat(1:n_scenarios_x, inner=n_quarters_x),
        value = vec(quarters_x)
    )

    df_long_tb_net = DataFrame(
        quarter = repeat(1:4, num_scenarios),
        scenario = repeat(1:num_scenarios, inner=4),
        value = vec(quarters_tb_net)
        )

    df_long_tb_surplus = DataFrame(
        quarter = repeat(1:4, num_scenarios),
        scenario = repeat(1:num_scenarios, inner=4),
        value = vec(quarters_tb_surplus)
    )

    df_long_tb_deficit = DataFrame(
        quarter = repeat(1:4, num_scenarios),
        scenario = repeat(1:num_scenarios, inner=4),
        value = vec(quarters_tb_deficit)
    )


        
    # Extended for storage cap surplus, deficit, net
    df_long_stor_cap_net = DataFrame(
        quarter = repeat(1:4, num_scenarios),
        scenario = repeat(1:num_scenarios, inner=4),
        value = vec(stor_cap_quarters_net)
    )

    df_long_stor_cap_surplus = DataFrame(
        quarter = repeat(1:4, num_scenarios),
        scenario = repeat(1:num_scenarios, inner=4),
        value = vec(stor_cap_quarters_surplus)
    )

    df_long_stor_cap_deficit = DataFrame(
        quarter = repeat(1:4, num_scenarios),
        scenario = repeat(1:num_scenarios, inner=4),
        value = vec(stor_cap_quarters_deficit)
    )

    # Extended for storage imperfect surplus, deficit, net
    df_long_stor_imperf_net = DataFrame(
        quarter = repeat(1:4, num_scenarios),
        scenario = repeat(1:num_scenarios, inner=4),
        value = vec(stor_imperf_quarters_net)
    )

    df_long_stor_imperf_surplus = DataFrame(
        quarter = repeat(1:4, num_scenarios),
        scenario = repeat(1:num_scenarios, inner=4),
        value = vec(stor_imperf_quarters_surplus)
    )

    df_long_stor_imperf_deficit = DataFrame(
        quarter = repeat(1:4, num_scenarios),
        scenario = repeat(1:num_scenarios, inner=4),
        value = vec(stor_imperf_quarters_deficit)
    )

    # Extended for storage perfect surplus, deficit, net
    df_long_stor_perf_net = DataFrame(
        quarter = repeat(1:4, num_scenarios),
        scenario = repeat(1:num_scenarios, inner=4),
        value = vec(stor_perf_quarters_net)
    )

    df_long_stor_perf_surplus = DataFrame(
        quarter = repeat(1:4, num_scenarios),
        scenario = repeat(1:num_scenarios, inner=4),
        value = vec(stor_perf_quarters_surplus)
    )

    df_long_stor_perf_deficit = DataFrame(
        quarter = repeat(1:4, num_scenarios),
        scenario = repeat(1:num_scenarios, inner=4),
        value = vec(stor_perf_quarters_deficit)
    )

    # Get dimensions
    n_gen_quarters, n_gen_scenarios = size(gen_quarters)
    n_gen_quarters_perfect, n_gen_scenarios_perfect = size(gen_quarters_perfect)
    n_gen_quarters_cap, n_gen_scenarios_cap = size(gen_quarters_cap)

    # Imperfect generator quarterly scenarios (long format)
    df_long_gen = DataFrame(
        quarter = repeat(1:n_gen_quarters, n_gen_scenarios),
        scenario = repeat(1:n_gen_scenarios, inner=n_gen_quarters),
        value = vec(gen_quarters)
    )

    # Perfect generator quarterly scenarios (long format)
    df_long_gen_perfect = DataFrame(
        quarter = repeat(1:n_gen_quarters_perfect, n_gen_scenarios_perfect),
        scenario = repeat(1:n_gen_scenarios_perfect, inner=n_gen_quarters_perfect),
        value = vec(gen_quarters_perfect)
    )

    # Generator cap quarterly scenarios (long format)
    df_long_gen_cap = DataFrame(
        quarter = repeat(1:n_gen_quarters_cap, n_gen_scenarios_cap),
        scenario = repeat(1:n_gen_scenarios_cap, inner=n_gen_quarters_cap),
        value = vec(gen_quarters_cap)
    )

    n_gen_quarters_x, n_gen_scenarios_x = size(gen_quarters_x)

    df_long_gen_x = DataFrame(
        quarter = repeat(1:n_gen_quarters_x, n_gen_scenarios_x),
        scenario = repeat(1:n_gen_scenarios_x, inner=n_gen_quarters_x),
        value = vec(gen_quarters_x)
    )

    df_long_cap_net = DataFrame(
        quarter = repeat(1:4, num_scenarios),
        scenario = repeat(1:num_scenarios, inner=4),
        value = vec(quarters_cap_net)
    )

    df_long_cap_surplus = DataFrame(
        quarter = repeat(1:4, num_scenarios),
        scenario = repeat(1:num_scenarios, inner=4),
        value = vec(quarters_cap_surplus)
    )

    df_long_cap_deficit = DataFrame(
        quarter = repeat(1:4, num_scenarios),
        scenario = repeat(1:num_scenarios, inner=4),
        value = vec(quarters_cap_deficit)
    )

    n_gen_quarters_imperf, n_gen_scenarios_imperf = size(gen_imperf_quarters_net)

    df_long_gen_imperf_net = DataFrame(
        quarter = repeat(1:n_gen_quarters_imperf, n_gen_scenarios_imperf),
        scenario = repeat(1:n_gen_scenarios_imperf, inner=n_gen_quarters_imperf),
        value = vec(gen_imperf_quarters_net)
    )

    df_long_gen_imperf_surplus = DataFrame(
        quarter = repeat(1:n_gen_quarters_imperf, n_gen_scenarios_imperf),
        scenario = repeat(1:n_gen_scenarios_imperf, inner=n_gen_quarters_imperf),
        value = vec(gen_imperf_quarters_surplus)
    )

    df_long_gen_imperf_deficit = DataFrame(
        quarter = repeat(1:n_gen_quarters_imperf, n_gen_scenarios_imperf),
        scenario = repeat(1:n_gen_scenarios_imperf, inner=n_gen_quarters_imperf),
        value = vec(gen_imperf_quarters_deficit)
    )

    quarters .- gen_quarters_cap .- stor_cap_quarters_net

    df_long.value .- df_long_gen_cap.value .- df_long_stor_cap_net.value
## Assign variables to the stochastic samples

    imperfect_qtr_sample = df_long.value
    perfect_qtr_sample = df_long_perfect.value
    tb_qtr_sample = df_long_tb.value
    imperfect_qtr_sample_x = df_long_x.value
    
    mean_orig = mean(imperfect_qtr_sample)
    std_orig = std(imperfect_qtr_sample)
    
    mu = mean(log.(imperfect_qtr_sample))#*1.0785#*1.0595
    sigma = std(log.(imperfect_qtr_sample))#*0.1#*0.5    
    log_dist = LogNormal(mu, sigma)
    N_samples = 400
    Random.seed!(10)
    samples = rand(log_dist, N_samples)
    mean_samp = mean(samples)
    
    mean_scalar = 0.967
    sigma_scalar = 2.0
    mu_rescaled = mu * mean_scalar
    sigma_rescaled = sigma * sigma_scalar
    log_dist_rescaled = LogNormal(mu_rescaled,sigma_rescaled)
    Random.seed!(10)
    imperfect_qtr_sample_rescaled = rand(log_dist_rescaled, N_samples)
    rescaled_mean = mean(imperfect_qtr_sample_rescaled)


    mean_samp = mean(samples)
    rescaled_mean = mean(imperfect_qtr_sample_rescaled)

    std_samp = std(samples)
    rescaled_std = std(imperfect_qtr_sample_rescaled)

    skew_samp = skewness(samples)
    rescaled_skew = skewness(imperfect_qtr_sample_rescaled)

    kurt_samp = kurtosis(samples)
    rescaled_kurt = kurtosis(imperfect_qtr_sample_rescaled)


    common_bins = range(minimum(vcat(samples./1000, imperfect_qtr_sample_rescaled.*250 ./1000)),
                        maximum(vcat(samples./1000, imperfect_qtr_sample_rescaled.*250 ./1000)),
                        length=30)

    common_bins = range(minimum(vcat(samples./1e6, imperfect_qtr_sample_rescaled.*250 ./1e6)),
                        maximum(vcat(samples./1e6, imperfect_qtr_sample_rescaled.*250 ./1e6)),
                        length=30)

    price_form_p = histogram(samples.*250 ./1e6;
        bins=common_bins,
        #normalize=:pdf,
        alpha=0.35,
        label="Base case",
        colour= :blue,
        linewidth=1.5,
        fontfamily="Computer Modern",
       
    )

    histogram!(imperfect_qtr_sample_rescaled.*250 ./1e6;
        bins=common_bins,
        #normalize=:pdf,
        alpha=0.35,
        label="Rescaled",
        colour= :green,
        linewidth=1.5,
    )

    xlabel!("Gross profits, qtrly (\$m)")
    ylabel!("Frequency")
    #title!("Distribution of Quarterly Returns")
    savefig(price_form_p, joinpath(results_dir, "comparison_price_formation.png"))

    imperfect_qtr_sample = imperfect_qtr_sample_rescaled

    gen_imperfect_qtr_sample = df_long_gen.value
    gen_perfect_qtr_sample = df_long_gen_perfect.value
    gen_cap_qtr_sample = df_long_gen_cap.value
    gen_imperfect_qtr_sample_x = df_long_gen_x.value

    ann_imperfect_qtr_sample         = imperfect_qtr_sample * 4
    ann_perfect_qtr_sample           = perfect_qtr_sample * 4
    ann_tb_qtr_sample                = tb_qtr_sample * 4
    ann_imperfect_qtr_sample_x       = imperfect_qtr_sample_x * 4

    ann_gen_imperfect_qtr_sample     = gen_imperfect_qtr_sample * 4
    ann_gen_perfect_qtr_sample       = gen_perfect_qtr_sample * 4
    ann_gen_cap_qtr_sample           = gen_cap_qtr_sample * 4
    ann_gen_imperfect_qtr_sample_x   = gen_imperfect_qtr_sample_x * 4

    tb_qtr_sample_net     = df_long_tb_net.value 
    tb_qtr_sample_surplus = df_long_tb_surplus.value 
    tb_qtr_sample_deficit = df_long_tb_deficit.value 

    ann_tb_qtr_sample_net     = df_long_tb_net.value * 4
    ann_tb_qtr_sample_surplus = df_long_tb_surplus.value * 4
    ann_tb_qtr_sample_deficit = df_long_tb_deficit.value * 4

    # Cap quarterly stochastic samples
    cap_qtr_sample         = gen_cap_qtr_sample
    
    cap_qtr_net_sample = df_long_cap_surplus.value .+ df_long_cap_deficit.value
    cap_qtr_surplus_sample = df_long_cap_surplus.value
    cap_qtr_deficit_sample = df_long_cap_deficit.value

    density(cap_qtr_net_sample)

    
    # Annualised versions
    ann_cap_qtr_sample         = cap_qtr_sample * 4
    ann_cap_qtr_surplus_sample = cap_qtr_surplus_sample * 4
    ann_cap_qtr_deficit_sample = cap_qtr_deficit_sample * 4

        
    # Similarly for storage cap surplus, deficit, net
    stor_cap_qtr_net = df_long_stor_cap_net.value
    stor_cap_qtr_net = df_long_stor_cap_surplus.value .+ df_long_stor_cap_deficit.value
    stor_cap_qtr_surplus = df_long_stor_cap_surplus.value
    stor_cap_qtr_deficit = df_long_stor_cap_deficit.value

    density(stor_cap_qtr_net)

    ann_stor_cap_qtr_net = stor_cap_qtr_net .* 4
    ann_stor_cap_qtr_surplus = stor_cap_qtr_surplus .* 4
    ann_stor_cap_qtr_deficit = stor_cap_qtr_deficit .* 4

    # Similarly for storage imperfect surplus, deficit, net
    stor_imperf_qtr_net = df_long_stor_imperf_net.value
    stor_imperf_qtr_surplus = df_long_stor_imperf_surplus.value
    stor_imperf_qtr_deficit = df_long_stor_imperf_deficit.value

    

    ann_stor_imperf_qtr_net = stor_imperf_qtr_net .* 4
    ann_stor_imperf_qtr_surplus = stor_imperf_qtr_surplus .* 4
    ann_stor_imperf_qtr_deficit = stor_imperf_qtr_deficit .* 4

    # Similarly for storage perfect surplus, deficit, net
    stor_perf_qtr_net = df_long_stor_perf_net.value
    stor_perf_qtr_surplus = df_long_stor_perf_surplus.value
    stor_perf_qtr_deficit = df_long_stor_perf_deficit.value

    
    ann_stor_perf_qtr_net = stor_perf_qtr_net .* 4
    ann_stor_perf_qtr_surplus = stor_perf_qtr_surplus .* 4
    ann_stor_perf_qtr_deficit = stor_perf_qtr_deficit .* 4

    # Similarly for gen imperfect surplus, deficit, net
    gen_imperf_qtr_net = df_long_gen_imperf_net.value
    gen_imperf_qtr_surplus = df_long_gen_imperf_surplus.value
    gen_imperf_qtr_deficit = df_long_gen_imperf_deficit.value

    ann_gen_imperf_qtr_net = gen_imperf_qtr_net .* 4
    ann_gen_imperf_qtr_surplus = gen_imperf_qtr_surplus .* 4
    ann_gen_imperf_qtr_deficit = gen_imperf_qtr_deficit .* 4


    #imperfect_qtr_sample .- 

## Storage - Histograms, density of cashflows and basis
    histogram(df_long.value,label="Quarterly Cashflow", title="Quarterly Cashflow Distribution", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability, alpha=0.1)
    histogram!(df_long_perfect.value, label="Perfect Quarterly Cashflow", title="Perfect Quarterly Cashflow Distribution", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability,alpha = 0.1)
    histogram!(df_long_tb.value, label="TB Quarterly Cashflow", title="TB Quarterly Cashflow Distribution", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability,alpha = 0.1)

    st_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,0.0,0,1,"stor")
    stor_total_cap = st_res["total_cap"]

    ann_imperfect_qtr_sample_roic = ann_imperfect_qtr_sample ./ stor_total_cap * 100
    ann_perfect_qtr_sample_roic = ann_perfect_qtr_sample ./ stor_total_cap * 100
    ann_tb_qtr_sample_roic = ann_tb_qtr_sample ./ stor_total_cap * 100
    ann_imperfect_qtr_sample_x_roic = ann_imperfect_qtr_sample_x ./ stor_total_cap * 100

    ann_cap_qtr_sample_roic = ann_cap_qtr_sample ./ stor_total_cap * 100

    

    using StatsPlots
    
    p = density(ann_imperfect_qtr_sample_roic, label="gross margin - actual", 
        xlabel="gross margin or floating payments (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", legend=:topright, 
        alpha=0.7,
        fontfamily="Computer Modern",
        color = :blue
        )
    
    # Add annualised perfect quarterly sample density line
    density!(
        ann_perfect_qtr_sample_roic,
        label="floating payments - perfect foresight toll",
        alpha=0.7,
        color = :orange
    )

    # Add annualised TB quarterly sample density line
    density!(
        ann_tb_qtr_sample_roic,
        label="floating payments - TB2 spread contract",
        alpha=0.7,
        color = :green
    )

    # Add annualised imperfect quarterly sample x density line
    density!(
        ann_imperfect_qtr_sample_x_roic,
        label="floating payments - imperfect foresight toll",
        alpha=0.7,
        color = :purple
    )
        
    
    # Save the plot to the results_dir folder as PNG
    savefig(p, joinpath(results_dir, "stor_annualised_density_plot.png"))

    
    # Add annualised perfect quarterly sample density line



    p_c = density(ann_imperfect_qtr_sample_roic, label="gross margin - imperfect foresight", 
        xlabel="gross margin (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", legend=:topright, 
        alpha=0.7,
        fontfamily="Computer Modern",
        color = :blue,
        xlim=[-20,100]

        )
    
    # Add annualised perfect quarterly sample density line
    density!(
        ann_perfect_qtr_sample_roic,
        label="gross margin - perfect foresight",
        alpha=0.7,
        color = :orange
    )
    savefig(p_c, joinpath(results_dir, "stor_annualised_density_plot_base.png"))

    basis_perf_toll = ann_imperfect_qtr_sample .- ann_perfect_qtr_sample 
    basis_tb = ann_imperfect_qtr_sample .- ann_tb_qtr_sample  
    basis_imperf_toll = ann_imperfect_qtr_sample .- ann_imperfect_qtr_sample_x

    basis_perf_toll_roic = ann_imperfect_qtr_sample_roic .- ann_perfect_qtr_sample_roic
    basis_tb_roic = ann_imperfect_qtr_sample_roic .- ann_tb_qtr_sample_roic  
    basis_imperf_toll_roic = ann_imperfect_qtr_sample_roic .- ann_imperfect_qtr_sample_x_roic

    basis_cap_roic = ann_imperfect_qtr_sample_roic .- ann_cap_qtr_sample_roic  

    basis_to_perf = ann_perfect_qtr_sample .- ann_tb_qtr_sample

    

    plot(basis_tb)
    plot!(basis_to_perf)

    q = density(basis_perf_toll_roic, label="basis - perfect foresight toll", 
        xlabel="Basis (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", legend=:topright, 
        alpha=0.7,
        fontfamily="Computer Modern",
        color = :orange,
        normalise = true,
        xlim = [-15,15]
        )
        
        density!(
            basis_tb_roic,
            label="basis - TB2 spread contract",
            alpha=0.7,
            color = :green,
        normalise = true
        )

        density!(
            basis_imperf_toll_roic,
            label="basis - imperfect foresight toll",
            alpha=0.7,
            color = :purple
        )


        
        # density!(
        #     basis_cap_roic,
        #     label="basis - \$300 cap contract",
        #     alpha=0.7,
        #     color = :black
        # )

    # Save the plot to the results_dir folder as PNG
    savefig(q, joinpath(results_dir, "stor_basis_annualised_density_plot.png"))
    
    
    q_tb_o = density(basis_tb_roic, label="basis - perfect foresight toll", 
        xlabel="Basis (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", legend=:topright, 
        alpha=0.7,
        fontfamily="Computer Modern",
        color = :green,
        normalise = true,
        ylim = [0,0.3]

        )



    savefig(q_tb_o, joinpath(results_dir, "stor_basis_annualised_density_plot_zoom.png"))

    mean(basis_perf_toll_roic)
    mean(basis_tb_roic)
    mean(basis_imperf_toll_roic)

    #mean(gen_basis_perf_toll_roic)
    #mean(gen_basis_cap_roic)
    #mean(gen_basis_imperf_toll_roic)

    
    percentile(basis_imperf_toll_roic,99)
    percentile(basis_imperf_toll_roic,1)
    basis_imperf_toll_roic

    #percentile(gen_basis_imperf_toll_roic,99)
    #percentile(gen_basis_imperf_toll_roic,1)


    q2 = density(basis_tb_roic, label="basis - TB2 spread contract", 
        xlabel="Basis (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", legend=:topright, 
        alpha=0.7,
        fontfamily="Computer Modern",
        color = :green,
        normalise = true
        )
        
    # Save the plot to the results_dir folder as PNG
    savefig(q2, joinpath(results_dir, "stor_basis_annualised_density_plot_tb.png"))




    
## Generation - Histograms of cashflows and basis
    # Overlay generator imperfect quarterly cashflow
    histogram(
        df_long_gen.value,
        label="Generator Quarterly Cashflow",
        normalize=:probability,
        alpha=0.1
    )

    # Overlay generator perfect quarterly cashflow
    histogram!(
        df_long_gen_perfect.value,
        label="Perfect Generator Quarterly Cashflow",
        normalize=:probability,
        alpha=0.1
    )

    # Overlay generator cap quarterly cashflow
    histogram!(
        df_long_gen_cap.value,
        label="Generator Cap Quarterly Cashflow",
        normalize=:probability,
        alpha=0.1
    )

    gen_res = toll_fixed_price_ratios(pm_dict,gen_S,gen_imperfect_qtr_sample,gen_cap_qtr_sample,0.0,0,1,"gen")
    gen_total_cap = gen_res["total_cap"]

    ann_gen_imperfect_qtr_sample_roic = ann_gen_imperfect_qtr_sample ./ gen_total_cap .* 100
    ann_gen_perfect_qtr_sample_roic = ann_gen_perfect_qtr_sample ./ gen_total_cap .* 100
    ann_gen_cap_qtr_sample_roic = ann_gen_cap_qtr_sample  ./ gen_total_cap .* 100
    ann_gen_imperfect_qtr_sample_x_roic = ann_gen_imperfect_qtr_sample_x ./ gen_total_cap .* 100
    
    gen_roic_df = DataFrame(
    ann_gen_imperfect_qtr_sample_roic = ann_gen_imperfect_qtr_sample ./ gen_total_cap .* 100,
    ann_gen_perfect_qtr_sample_roic = ann_gen_perfect_qtr_sample ./ gen_total_cap .* 100,
    ann_gen_cap_qtr_sample_roic = ann_gen_cap_qtr_sample ./ gen_total_cap .* 100,
    ann_gen_imperfect_qtr_sample_x_roic = ann_gen_imperfect_qtr_sample_x ./ gen_total_cap .* 100,   
    )

    CSV.write(joinpath(results_dir, "gen_roic_combined.csv"), gen_roic_df)

    # Create the base density plot with the first dataset
    pg = density(
        ann_gen_imperfect_qtr_sample_roic, 
        label="Gross margin - actual", 
        xlabel="Gross margin or floating payments (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", 
        legend=:topright, 
        alpha=0.7, 
        fontfamily="Computer Modern",
        color = :blue
    )

    bb = ann_gen_imperfect_qtr_sample .- ann_gen_cap_qtr_sample
    density(bb)
    # Overlay the other generated annualised density lines
    density!(
        ann_gen_perfect_qtr_sample_roic,
        label="floating payments - perfect foresight toll",
        alpha=0.7,
        plot=p,
        color = :orange
    )

    density!(
        ann_gen_cap_qtr_sample_roic,
        label="floating payments - cap",
        alpha=0.7,
        plot=p,
        color = :green
    )

    density!(
        ann_gen_imperfect_qtr_sample_x_roic,
        label="floating payments - imperfect foresight toll",
        alpha=0.7,
        plot=p,
        color = :purple
    )

    # Ensure the results directory exists
    isdir(results_dir) || mkdir(results_dir)

    # Save the plot to the results directory as PNG
    savefig(pg, joinpath(results_dir, "generation_annualised_density_plot.png"))

    # Create the base density plot with the first dataset
    pg_c = density(
        ann_gen_imperfect_qtr_sample_roic, 
        label="Gross margin - imperfect foresight", 
        xlabel="Gross margin or floating payments (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", 
        legend=:topright, 
        alpha=0.7, 
        fontfamily="Computer Modern",
        color = :blue,
        xlim=[-20,100]
    )

    # Overlay the other generated annualised density lines
    density!(
        ann_gen_perfect_qtr_sample_roic,
        label="Gross margin - perfect foresight",
        alpha=0.7,
        plot=p,
        color = :orange
    )

    savefig(pg_c, joinpath(results_dir, "generation_annualised_density_plot_base.png"))


    gen_basis_perf_toll = ann_gen_imperfect_qtr_sample .- ann_gen_perfect_qtr_sample 
    gen_basis_cap =  ann_gen_imperfect_qtr_sample .- ann_gen_cap_qtr_sample
    gen_basis_imperf_toll = ann_gen_imperfect_qtr_sample .- ann_gen_imperfect_qtr_sample_x 

    gen_basis_perf_toll_roic = ann_gen_imperfect_qtr_sample_roic .- ann_gen_perfect_qtr_sample_roic 
    gen_basis_cap_roic =  ann_gen_imperfect_qtr_sample_roic .- ann_gen_cap_qtr_sample_roic
    gen_basis_imperf_toll_roic = ann_gen_imperfect_qtr_sample_roic .- ann_gen_imperfect_qtr_sample_x_roic 

    gen_basis_to_perf = ann_gen_perfect_qtr_sample .- ann_gen_cap_qtr_sample
    plot(gen_basis_cap)
    plot!(gen_basis_to_perf)

    pq = density(
        gen_basis_imperf_toll_roic, 
        label="basis - imperfect foresight toll", 
        xlabel="Basis (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", 
        legend=:topright, 
        alpha=0.7, 
        fontfamily="Computer Modern",
        color = :purple,
        xlim= [-20,20]
    )   

        density!(
            gen_basis_cap_roic,
            label="basis - \$300 cap",
            alpha=0.7,
            color = :green    
        )
        # density!(
        #     gen_basis_perf_toll_roic,
        #     label="basis - perfect foresight toll",
        #     alpha=0.7,
        #     color = :orange
        # )

    savefig(pq, joinpath(results_dir, "gen_basis_annualised_density_plot.png"))
    



## Storage - Histograms, density of cashflows and basis
    histogram(df_long.value,label="Quarterly Cashflow", title="Quarterly Cashflow Distribution", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability, alpha=0.1)
    histogram!(df_long_perfect.value, label="Perfect Quarterly Cashflow", title="Perfect Quarterly Cashflow Distribution", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability,alpha = 0.1)
    histogram!(df_long_tb.value, label="TB Quarterly Cashflow", title="TB Quarterly Cashflow Distribution", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability,alpha = 0.1)

    st_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,0.0,0,1,"stor")
    stor_total_cap = st_res["total_cap"]

    ann_imperfect_qtr_sample_roic = ann_imperfect_qtr_sample ./ stor_total_cap * 100
    ann_perfect_qtr_sample_roic = ann_perfect_qtr_sample ./ stor_total_cap * 100
    ann_tb_qtr_sample_roic = ann_tb_qtr_sample ./ stor_total_cap * 100
    ann_imperfect_qtr_sample_x_roic = ann_imperfect_qtr_sample_x ./ stor_total_cap * 100

    ann_gen_cap_qtr_sample_roic = ann_gen_cap_qtr_sample  ./ gen_total_cap .* 100

    ann_cap_qtr_sample_roic = ann_cap_qtr_sample ./ stor_total_cap * 100


    ann_stor_cap_qtr_net
    compo = ann_imperfect_qtr_sample .-   ann_cap_qtr_sample

    using StatsPlots
    
    p = density(ann_imperfect_qtr_sample_roic, label="gross margin - actual", 
        xlabel="gross margin or floating payments (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", legend=:topright, 
        alpha=0.7,
        fontfamily="Computer Modern",
        color = :blue
        )
    
    # Add annualised perfect quarterly sample density line
    density!(
        ann_perfect_qtr_sample_roic,
        label="floating payments - perfect foresight toll",
        alpha=0.7,
        color = :orange
    )

    # Add annualised TB quarterly sample density line
    density!(
        ann_tb_qtr_sample_roic,
        label="floating payments - TB2 spread contract",
        alpha=0.7,
        color = :green
    )

    # Add annualised imperfect quarterly sample x density line
    density!(
        ann_imperfect_qtr_sample_x_roic,
        label="floating payments - imperfect foresight toll",
        alpha=0.7,
        color = :purple
    )
        
    
    # Save the plot to the results_dir folder as PNG
    savefig(p, joinpath(results_dir, "stor_annualised_density_plot.png"))

    
    # Add annualised perfect quarterly sample density line



    p_c = density(ann_imperfect_qtr_sample_roic, label="gross margin - imperfect foresight", 
        xlabel="gross margin (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", legend=:topright, 
        alpha=0.7,
        fontfamily="Computer Modern",
        color = :blue,
        xlim=[-20,100]

        )
    
    # Add annualised perfect quarterly sample density line
    density!(
        ann_perfect_qtr_sample_roic,
        label="gross margin - perfect foresight",
        alpha=0.7,
        color = :orange
    )
    savefig(p_c, joinpath(results_dir, "stor_annualised_density_plot_base.png"))

    basis_perf_toll = ann_imperfect_qtr_sample .- ann_perfect_qtr_sample 
    basis_tb = ann_imperfect_qtr_sample .- ann_tb_qtr_sample  
    basis_imperf_toll = ann_imperfect_qtr_sample .- ann_imperfect_qtr_sample_x

    basis_cap = ann_imperfect_qtr_sample .- ann_cap_qtr_sample


    basis_perf_toll_roic = ann_imperfect_qtr_sample_roic .- ann_perfect_qtr_sample_roic
    basis_tb_roic = ann_imperfect_qtr_sample_roic .- ann_tb_qtr_sample_roic  
    basis_imperf_toll_roic = ann_imperfect_qtr_sample_roic .- ann_imperfect_qtr_sample_x_roic

    basis_cap_roic = ann_imperfect_qtr_sample_roic .- ann_cap_qtr_sample_roic  

    basis_to_perf = ann_perfect_qtr_sample .- ann_tb_qtr_sample

    

    plot(basis_tb)
    plot!(basis_to_perf)

    q = density(basis_perf_toll_roic, label="basis - perfect foresight toll", 
        xlabel="Basis (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", legend=:topright, 
        alpha=0.7,
        fontfamily="Computer Modern",
        color = :orange,
        normalise = true,
        xlim = [-50,40],
        ylim = [0,0.25]
        )
        
        density!(
            basis_tb_roic,
            label="basis - TB2 spread contract",
            alpha=0.7,
            color = :green,
        normalise = true
        )

        density!(
            basis_imperf_toll_roic,
            label="basis - imperfect foresight toll",
            alpha=0.7,
            color = :purple
        )

        
        density!(
            basis_cap_roic,
            label="basis - \$300 cap contract",
            alpha=0.7,
            color = :black,
            linestyle = :dash # Add this line to make the line dotted

        )

    # Save the plot to the results_dir folder as PNG
    savefig(q, joinpath(results_dir, "stor_basis_annualised_density_plot.png"))
    
    
    q_tb_o = density(basis_tb_roic, label="basis - TB2 spread contract", 
        xlabel="Basis (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", legend=:topright, 
        alpha=0.7,
        fontfamily="Computer Modern",
        color = :green,
        normalise = true,
        ylim = [0,0.2]

        )

        density!(
            basis_cap_roic,
            label="basis - \$300 cap contract",
            alpha=0.7,
            color = :black
        )
        
    savefig(q_tb_o, joinpath(results_dir, "stor_basis_annualised_density_plot_caps.png"))

    mean(basis_perf_toll_roic)
    mean(basis_tb_roic)
    mean(basis_imperf_toll_roic)

    #mean(gen_basis_perf_toll_roic)
    #mean(gen_basis_cap_roic)
    #mean(gen_basis_imperf_toll_roic)

    
    percentile(basis_imperf_toll_roic,99)
    percentile(basis_imperf_toll_roic,1)
    basis_imperf_toll_roic

    #percentile(gen_basis_imperf_toll_roic,99)
    #percentile(gen_basis_imperf_toll_roic,1)


    q2 = density(basis_tb_roic, label="basis - TB2 spread contract", 
        xlabel="Basis (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", legend=:topright, 
        alpha=0.7,
        fontfamily="Computer Modern",
        color = :green,
        normalise = true
        )
        
    # Save the plot to the results_dir folder as PNG
    savefig(q2, joinpath(results_dir, "stor_basis_annualised_density_plot_tb.png"))




    
## Save merchant storage cashflows as CSV

    # Combine the DataFrames as before
    df_combined = DataFrame(imperf_cf = ann_imperfect_qtr_sample)
    df_combined.perf_cf = ann_perfect_qtr_sample
    df_combined.tb_cf = ann_tb_qtr_sample
    df_combined.imperf_cf_x = ann_imperfect_qtr_sample_x
    df_combined.basis_perf_toll_roic = basis_perf_toll_roic
    df_combined.basis_tb_roic = basis_tb_roic
    df_combined.basis_imperf_toll_roic = basis_imperf_toll_roic
    df_combined.ann_tb_qtr_sample_surplus = ann_tb_qtr_sample_surplus
    df_combined.ann_tb_qtr_sample_deficit = ann_tb_qtr_sample_deficit
    print(df_combined[1:10,:])
    # Set results directory
    csv_path = joinpath(results_dir, "qtr_cf_basis_annualised.csv")

    # Ensure the directory exists
    isdir(results_dir) || mkpath(results_dir)

    # Save as CSV
    CSV.write(csv_path, df_combined)

    println("Combined DataFrame saved to: $csv_path")

    plot(ann_tb_qtr_sample_surplus)
    plot!(ann_tb_qtr_sample_deficit)

## Save merchant generator cashflows as CSV

    # Create labeled DataFrames for each generator cashflow type
    # Combine the DataFrames as before
    df_gen_combined = DataFrame(imperf_cf = ann_gen_imperfect_qtr_sample)
    df_gen_combined.perf_cf = ann_gen_perfect_qtr_sample
    df_gen_combined.cap_cf = ann_gen_cap_qtr_sample
    df_gen_combined.imperf_cf_x = ann_gen_imperfect_qtr_sample_x
    df_gen_combined.ann_cap_qtr_surplus_sample = ann_cap_qtr_surplus_sample
    df_gen_combined.ann_cap_qtr_deficit_sample = ann_cap_qtr_deficit_sample

    print(df_gen_combined[1:10,:])
    # Write the combined DataFrame to CSV
    csv_path = joinpath(results_dir, "gen_qtr_cf_annualised.csv")
    CSV.write(csv_path, df_gen_combined)

    println("Generator cashflow data saved to: $csv_path")

## Plot time-series of sample cashflows
    plot(imperfect_qtr_sample)
    plot!(perfect_qtr_sample)
    plot!(tb_qtr_sample)


    plot(gen_imperfect_qtr_sample)
    plot!(gen_perfect_qtr_sample)
    plot!(gen_cap_qtr_sample)


## Percent of perfect
    pop = imperfect_qtr_sample ./ perfect_qtr_sample
    gen_pop = gen_imperfect_qtr_sample ./ gen_perfect_qtr_sample

    mean_pop = mean(pop)
    mean_gen_pop = mean(gen_pop)
 
## Percentiles 
    # storage - imperfect

    min_sample = minimum(imperfect_qtr_sample)
    p5_sample  = quantile(imperfect_qtr_sample, 0.05)
    p10_sample = quantile(imperfect_qtr_sample, 0.10)
    p15_sample = quantile(imperfect_qtr_sample, 0.15)
    p20_sample = quantile(imperfect_qtr_sample, 0.20)
    p25_sample = quantile(imperfect_qtr_sample, 0.25)
    p30_sample = quantile(imperfect_qtr_sample, 0.30)
    p35_sample = quantile(imperfect_qtr_sample, 0.35)
    p40_sample = quantile(imperfect_qtr_sample, 0.40)
    p45_sample = quantile(imperfect_qtr_sample, 0.45)
    p50_sample = quantile(imperfect_qtr_sample, 0.50)
    p55_sample = quantile(imperfect_qtr_sample, 0.55)
    p60_sample = quantile(imperfect_qtr_sample, 0.60)
    p65_sample = quantile(imperfect_qtr_sample, 0.65)
    p70_sample = quantile(imperfect_qtr_sample, 0.70)
    p75_sample = quantile(imperfect_qtr_sample, 0.75)
    p80_sample = quantile(imperfect_qtr_sample, 0.80)
    p85_sample = quantile(imperfect_qtr_sample, 0.85)
    p90_sample = quantile(imperfect_qtr_sample, 0.90)
    p95_sample = quantile(imperfect_qtr_sample, 0.95)
    p99_sample = quantile(imperfect_qtr_sample, 0.99)
    max_sample = maximum(imperfect_qtr_sample)

    # Percentiles for generation - imperfect
    gen_p5_sample  = quantile(gen_imperfect_qtr_sample, 0.05)
    gen_p10_sample = quantile(gen_imperfect_qtr_sample, 0.10)
    gen_p15_sample = quantile(gen_imperfect_qtr_sample, 0.15)
    gen_p20_sample = quantile(gen_imperfect_qtr_sample, 0.20)
    gen_p25_sample = quantile(gen_imperfect_qtr_sample, 0.25)
    gen_p30_sample = quantile(gen_imperfect_qtr_sample, 0.30)
    gen_p35_sample = quantile(gen_imperfect_qtr_sample, 0.35)
    gen_p40_sample = quantile(gen_imperfect_qtr_sample, 0.40)
    gen_p45_sample = quantile(gen_imperfect_qtr_sample, 0.45)
    gen_p50_sample = quantile(gen_imperfect_qtr_sample, 0.50)
    gen_p55_sample = quantile(gen_imperfect_qtr_sample, 0.55)
    gen_p60_sample = quantile(gen_imperfect_qtr_sample, 0.60)
    gen_p65_sample = quantile(gen_imperfect_qtr_sample, 0.65)
    gen_p70_sample = quantile(gen_imperfect_qtr_sample, 0.70)
    gen_p75_sample = quantile(gen_imperfect_qtr_sample, 0.75)
    gen_p80_sample = quantile(gen_imperfect_qtr_sample, 0.80)
    gen_p85_sample = quantile(gen_imperfect_qtr_sample, 0.85)
    gen_p90_sample = quantile(gen_imperfect_qtr_sample, 0.90)
    gen_p95_sample = quantile(gen_imperfect_qtr_sample, 0.95)
    gen_p99_sample = quantile(gen_imperfect_qtr_sample, 0.99)
    gen_max_sample = maximum(gen_imperfect_qtr_sample)

    using Statistics

    percentiles = 1:100

    # ---- Storage (imperfect) ----
    stor_min_sample = minimum(imperfect_qtr_sample)
    stor_max_sample = maximum(imperfect_qtr_sample)

    stor_p_sample = SortedDict(
        p => quantile(imperfect_qtr_sample, p / 100)
        for p in percentiles
    )

    # access examples:
    # stor_p_sample[1]   -> p1
    # stor_p_sample[50]  -> p50
    # stor_p_sample[99]  -> p99


    # ---- Generation (imperfect) ----
    gen_min_sample = minimum(gen_imperfect_qtr_sample)
    gen_max_sample = maximum(gen_imperfect_qtr_sample)

    gen_p_sample = SortedDict(
        p => quantile(gen_imperfect_qtr_sample, p / 100)
        for p in percentiles
    )

    # access examples:
    # gen_p_sample[10] -> gen_p10
    # gen_p_sample[95] -> gen_p95


## Floor calibration via debt service    

    k_d = r_f + k_d_margin
    k_e = r_f + k_e_margin
    d_t = 20 - 5
    e_t = 20

    k_d_q = k_d/4
    k_e_q = k_e/4
    d_t_q = d_t*4
    e_t_q = e_t*4

    k_d_qtr = k_d_q / (1- ((1+k_d_q)^(-d_t_q))  )
    print("k_d_qtr: ", k_d_qtr, "\n")
    k_e_qtr = k_e_q / (1- ((1+k_e_q)^(-e_t_q))  )
    k_e_yr = k_e / (1- ((1+k_e)^(-e_t))  )

    stor_total_cap
    gearing_est = 0.6
    debt_capital =  stor_total_cap * gearing_est
    debt_service_qtr =k_d_qtr*debt_capital
    min_dscr 
    cf_qtr_min_dscr = min_dscr*debt_service_qtr

    p_merch = p10_sample
    p_col = p35_sample
    share = 0.9

    weighted_floor = (p_col*share) + (p_merch = p10_sample*(1-share))

## Set fair values for all contracts 

    price_multiple =  1.0#0.8 #0.66#1.0#0.9

    fair_val_toll_imperfect = price_multiple*mean(df_long_x.value)
    fair_val_toll_perfect = price_multiple*mean(df_long_perfect.value)
    fair_val_toll_tb = price_multiple*mean(df_long_tb.value)

    

    fair_val_gen_toll_imperfect = price_multiple*mean(df_long_gen_x.value)
    fair_val_gen_cap_imperfect = price_multiple*mean(df_long_gen_cap.value)


    # Create a DataFrame with fair values
    fair_values = DataFrame(
        Metric = [
            "fair_val_toll_imperfect",
            "fair_val_toll_perfect",
            "fair_val_toll_tb",
            "fair_val_gen_toll_imperfect",
            "fair_val_gen_cap_imperfect"
        ],
        FairValue = [
            fair_val_toll_imperfect,
            fair_val_toll_perfect,
            fair_val_toll_tb,
            fair_val_gen_toll_imperfect,
            fair_val_gen_cap_imperfect
        ]
    )

    # Save to CSV
    CSV.write(joinpath(results_dir,"fair_value_qtr.csv"), fair_values)

    println("Fair values saved to fair_values.csv")

## Fair value calibration
    
    fair_val_toll_tb*8
    mean(ann_tb_qtr_sample)
    mean(ann_tb_qtr_sample_surplus)
    mean(ann_tb_qtr_sample_deficit)
    
    a = fair_val_toll_tb*4    + mean(ann_tb_qtr_sample_surplus)     + mean(ann_tb_qtr_sample_deficit)
    mean(ann_imperfect_qtr_sample)

    

    fair_val_gen_cap_imperfect*4
    mean(ann_cap_qtr_surplus_sample)
    mean(ann_cap_qtr_deficit_sample)
    mean(ann_gen_imperfect_qtr_sample)
    
    
    fair_val_gen_cap_imperfect*4 +   mean(ann_cap_qtr_surplus_sample)+    mean(ann_cap_qtr_deficit_sample)
    mean(gen_imperfect_qtr_sample*4)

    

    disc=0.06606
    stor_cost_ann = stor_total_cap*disc
    gen_cost_ann = gen_total_cap*disc


## Revenue collar valuations

    cap_percentiles = 1:100

    # Floor is fixed
    floor_thres = stor_p_sample[42]
    floor_share_proj = 0.9

    floor_fv = fv_collar(imperfect_qtr_sample, floor_thres, floor_share_proj, "floor")
    floor_fv_value = price_multiple * floor_fv[1]

    # Search over cap percentiles
    stor_results = Dict()

    for p in cap_percentiles
        cap_thres = stor_p_sample[p]
        cap_share_proj = 0.5

        cap_fv = fv_collar(imperfect_qtr_sample, cap_thres, cap_share_proj, "cap")
        cap_fv_value = price_multiple * cap_fv[1]

        collar_val = cap_fv_value - floor_fv_value
        stor_results[p] = collar_val
    end

    # Find percentile closest to zero
    stor_best_p = argmin(p -> abs(stor_results[p]), keys(stor_results))
    stor_best_value = stor_results[stor_best_p]
    stor_cap_thres_set = stor_p_sample[stor_best_p]
    println("Storage cap percentile: p$stor_best_p")
    println("Storage collar FV ≈ ", stor_best_value)


    # Floor is fixed
    gen_floor_thres = gen_p_sample[10]
    gen_floor_share_proj = 0.9

    gen_floor_fv = fv_collar(
        gen_imperfect_qtr_sample,
        gen_floor_thres,
        gen_floor_share_proj,
        "floor"
    )

    gen_floor_fv_value = price_multiple * gen_floor_fv[1]

    # Search over cap percentiles
    gen_results = Dict()

    for p in cap_percentiles
        gen_cap_thres = gen_p_sample[p]
        gen_cap_share_proj = 0.5

        gen_cap_fv = fv_collar(
            gen_imperfect_qtr_sample,
            gen_cap_thres,
            gen_cap_share_proj,
            "cap"
        )

        gen_cap_fv_value = price_multiple * gen_cap_fv[1]

        gen_collar_val = gen_cap_fv_value - gen_floor_fv_value
        gen_results[p] = gen_collar_val
    end

    # Find percentile closest to zero
    gen_best_p = argmin(p -> abs(gen_results[p]), keys(gen_results))
    gen_best_value = gen_results[gen_best_p]

    println("Generation cap percentile: p$gen_best_p")
    println("Generation collar FV ≈ ", gen_best_value)

     # storage 
    floor_share_proj = 0.9
    floor_thres = stor_p_sample[25]

    cap_share_proj =  0.5
    cap_thres = stor_p_sample[100]

    floor_fv = fv_collar(imperfect_qtr_sample,floor_thres,floor_share_proj,"floor")
    floor_fv_value = price_multiple*floor_fv[1]
    floor_fv_cf = floor_fv[2]

    cap_fv = fv_collar(imperfect_qtr_sample,cap_thres,cap_share_proj,"cap")
    cap_fv_value = price_multiple*cap_fv[1]
    cap_fv_cf = cap_fv[2]

    collar_fv_value =  cap_fv_value .- floor_fv_value
    collar_fv_cf = cap_fv_cf .- floor_fv_cf

    collar_fv_value_MW_qtr = collar_fv_value 
    collar_fv_value_cap_qtr = collar_fv_value_MW_qtr *250 
    disc_r = 0.05
    per_ann = 10
    per_qtr = per_ann*4  
    collar_fv_value_MW = collar_fv_value_MW_qtr / disc_r * (1- ((1+disc_r)^(-per_qtr))  )
    collar_fv_value_cap = collar_fv_value_MW *250
    # Generation

    gen_floor_share_proj = 0.9
    gen_floor_thres = gen_p_sample[10]   # Assuming you already calculated this

    gen_cap_share_proj = 0.5
    gen_cap_thres = gen_p_sample[gen_best_p]  # Assuming you already calculated this

    gen_floor_fv = fv_collar(gen_imperfect_qtr_sample, gen_floor_thres, gen_floor_share_proj, "floor")
    gen_floor_fv_value = price_multiple*gen_floor_fv[1]
    gen_floor_fv_cf = gen_floor_fv[2]

    gen_cap_fv = fv_collar(gen_imperfect_qtr_sample, gen_cap_thres, gen_cap_share_proj, "cap")
    gen_cap_fv_value = price_multiple*gen_cap_fv[1]
    gen_cap_fv_cf = gen_cap_fv[2]

    # Collar value and cashflow for generation
    gen_collar_fv_value = gen_cap_fv_value .- gen_floor_fv_value
    gen_collar_fv_cf = gen_cap_fv_cf .- gen_floor_fv_cf

## Storage - Contracted and uncontracted - Single point calculations 
    # Uncontracted - Storage
    no_contract_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,imperfect_qtr_sample_x,0.0,fair_val_toll_imperfect,1,"stor")

    # Imperfect Toll - Storage
    part_con_toll_imperfect_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,imperfect_qtr_sample_x,0.5,fair_val_toll_imperfect,1,"stor")
    full_con_toll_imperfect_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,imperfect_qtr_sample_x,1.0,fair_val_toll_imperfect,1,"stor")

    # Perfect Toll (Proxy) - Storage
    part_con_toll_perfect_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,perfect_qtr_sample,0.5,fair_val_toll_perfect,1,"stor")
    full_con_toll_perfect_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,perfect_qtr_sample,1.0,fair_val_toll_perfect,1,"stor")

    # TB 4 Contract - Storage
    part_con_tb_perfect_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,0.5,fair_val_toll_tb,1,"stor")
    full_con_tb_perfect_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,1.0,fair_val_toll_tb,1,"stor")

    # Collar - storage
    full_con_collar_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,collar_fv_cf,1.0,collar_fv_value,1,"stor")
    
    # Post collar contract cashflows 
    post_collar_imperf = full_con_collar_res["net_margin"]


    no_contract_res["sortino_r"]
    mean(ann_imperfect_qtr_sample_roic)
    mean(ann_perfect_qtr_sample_roic)

    downside_deviation_mean(imperfect_qtr_sample)
    
    downside_deviation_mean(perfect_qtr_sample)

    mean(imperfect_qtr_sample)
    mean(perfect_qtr_sample)

    roic_df = DataFrame(
        ann_imperfect_qtr_sample_roic = ann_imperfect_qtr_sample_roic,
        ann_perfect_qtr_sample_roic = ann_perfect_qtr_sample_roic,
        ann_tb_qtr_sample_roic = ann_tb_qtr_sample_roic,
        ann_imperfect_qtr_sample_x_roic = ann_imperfect_qtr_sample_x_roic,
    )

    CSV.write(joinpath(results_dir, "stor_roic_combined.csv"), roic_df)



    stor_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,1.0,fair_val_toll_tb,1,"stor")
    stor_roic = stor_res["roic"]
    stor_total_cap = stor_res["total_cap"]
    stor_mean_roic = mean(stor_roic)  

    density(stor_roic)
    # Uncontracted - Storage
    gm_no_contract = no_contract_res["net_margin"]

    # Imperfect Toll - Storage
    gm_part_con_toll_imperfect = part_con_toll_imperfect_res["net_margin"]
    gm_full_con_toll_imperfect = full_con_toll_imperfect_res["net_margin"]

    # Perfect Toll (Proxy) - Storage
    gm_part_con_toll_perfect = part_con_toll_perfect_res["net_margin"]
    gm_full_con_toll_perfect = full_con_toll_perfect_res["net_margin"]

    # TB 4 Contract - Storage
    gm_part_con_tb_perfect = part_con_tb_perfect_res["net_margin"]
    gm_full_con_tb_perfect = full_con_tb_perfect_res["net_margin"]

    # Collar - storage
    gm_full_con_collar = full_con_collar_res["net_margin"]

            
    df = DataFrame(
        gm_no_contract = gm_no_contract,
        gm_part_con_toll_imperfect = gm_part_con_toll_imperfect,
        gm_full_con_toll_imperfect = gm_full_con_toll_imperfect,
        gm_part_con_toll_perfect = gm_part_con_toll_perfect,
        gm_full_con_toll_perfect = gm_full_con_toll_perfect,
        gm_part_con_tb_perfect = gm_part_con_tb_perfect,
        gm_full_con_tb_perfect = gm_full_con_tb_perfect,
        gm_full_con_collar = gm_full_con_collar
    )
    # Save as CSV in the results_dir
    CSV.write(joinpath(results_dir, "stor_contract_net_margins.csv"), df)

    strategies = Dict(
    "no_contract" => no_contract_res,
    "part_con_toll_imperfect" => part_con_toll_imperfect_res,
    "full_con_toll_imperfect" => full_con_toll_imperfect_res,
    "part_con_toll_perfect" => part_con_toll_perfect_res,
    "full_con_toll_perfect" => full_con_toll_perfect_res,
    "part_con_tb_perfect" => part_con_tb_perfect_res,
    "full_con_tb_perfect" => full_con_tb_perfect_res,
    "full_con_collar" => full_con_collar_res,
    )

        
    # Store ROICs and downside deviations
    roic_df = DataFrame()
    dd_df = DataFrame()

    for (name, result) in strategies
        roic = result["roic"]
        roic_df[!, name] = roic
        dd = downside_deviation_mean(roic)
        dd_df[!, name] = [dd]  # single-row DataFrame
    end

    # Save to CSV in results_dir
    CSV.write(joinpath(results_dir, "roic_values.csv"), roic_df)
    CSV.write(joinpath(results_dir, "downside_deviations.csv"), dd_df)


## Storage -  histograms plots

    p_toll = histogram(
        gm_no_contract.*4,
        bins=0:10000:800000,
        label="Gross margin - actual",
        xlabel="Gross margin or contract payoffs per MW (annualised, \$000)",
        ylabel="Frequency",
        legend=:topright,
        normalize=:probability,
        alpha=0.1,
        fontfamily="Computer Modern",
    )
    

    histogram!(gm_full_con_toll_imperfect.*4,
            label="Toll - imperfect foresight", 
            normalize=:probability,
            bins=0:10000:800000,
            alpha = 0.4)
    histogram!(gm_full_con_toll_perfect.*4,
             label="Toll - perfect foresight - calibrated",
             normalize=:probability,
             bins=0:10000:800000,
             alpha = 0.1)
    histogram!(gm_full_con_toll_perfect.*4,
             label="Toll - perfect foresight - uncalibrated",
             normalize=:probability,
             bins=0:10000:800000,
             alpha = 0.1)

    # Ensure results_dir exists
    isdir(results_dir) || mkdir(results_dir)

    # Save the plot into results_dir
    savefig(p_toll, joinpath(results_dir, "toll_annualised_histogram_plot.png"))

    
    p_tb = histogram(
        gm_no_contract.*4,
        bins=0:20000:800000,
        label="Gross margin - actual",
        xlabel="Gross margin or contract payoffs per MW (annualised, \$000)",
        ylabel="Frequency",
        legend=:topright,
        normalize=:probability,
        alpha=0.1,
        fontfamily="Computer Modern",
    )

    histogram!(gm_full_con_tb_perfect.*4,
            label="TB2 spread contract",
            bins=0:20000:800000,
            normalize=:probability,
            alpha = 0.1)


    # Save the plot into results_dir
    savefig(p_tb, joinpath(results_dir, "tb_annualised_histogram_plot.png"))


    p_collar = histogram(
        gm_no_contract.*4,
        bins=0:20000:800000,
        label="Gross margin - actual",
        xlabel="Gross margin or contract payoffs per MW (annualised, \$000)",
        ylabel="Frequency",
        legend=:topright,
        normalize=:probability,
        alpha=0.1,
        fontfamily="Computer Modern",
    )

    histogram!(gm_full_con_collar.*4,
            label="TB4 spread contract",
            bins=0:20000:800000,
            normalize=:probability,
            alpha = 0.1)


    # Save the plot into results_dir
    savefig(p_collar, joinpath(results_dir, "collar_annualised_histogram_plot.png"))


    p_collar_plot = plot(
        gm_no_contract.*4,
        #bins=0:20000:800000,
        label="Merchant",
        xlabel="stochastic samples",
        ylabel="Net margins per MW (annualised, \$000)",
        legend=:topright,
        #normalize=:probability,
        #alpha=0.1,
        fontfamily="Computer Modern",
    )

    plot!(gm_full_con_collar.*4,
            label="Revenue collar",
            #bins=0:20000:800000,
            #normalize=:probability,
            #alpha = 0.1
            )


    # Save the plot into results_dir
    savefig(p_collar_plot, joinpath(results_dir, "collar_annualised_line_plot.png"))




## Generation - Contracted and uncontracted - Single point calculations
    # Uncontracted - Generation
    gen_no_contract_res = toll_fixed_price_ratios(pm_dict,gen_S,gen_imperfect_qtr_sample,gen_imperfect_qtr_sample_x,0.0,fair_val_gen_toll_imperfect,1,"gen")

    # Imperfect Toll - Generation
    gen_part_con_toll_imperfect_res = toll_fixed_price_ratios(pm_dict,gen_S,gen_imperfect_qtr_sample,gen_imperfect_qtr_sample_x,0.5,fair_val_gen_toll_imperfect,1,"gen")
    gen_full_con_toll_imperfect_res = toll_fixed_price_ratios(pm_dict,gen_S,gen_imperfect_qtr_sample,gen_imperfect_qtr_sample_x,1.0,fair_val_gen_toll_imperfect,1,"gen")

    # Cap Contract - Generation
    gen_part_con_cap_imperfect_res = toll_fixed_price_ratios(pm_dict,gen_S,gen_imperfect_qtr_sample,gen_cap_qtr_sample,0.5,fair_val_gen_cap_imperfect,1,"gen")
    gen_full_con_cap_imperfect_res = toll_fixed_price_ratios(pm_dict,gen_S,gen_imperfect_qtr_sample,gen_cap_qtr_sample,1.0,fair_val_gen_cap_imperfect,1,"gen")

    # Collar contract - generation 
    gen_full_con_collar_res = toll_fixed_price_ratios(pm_dict,gen_S,gen_imperfect_qtr_sample,gen_collar_fv_cf,1.0,gen_collar_fv_value,1,"gen")

    # Post collar contract cashflows 
    gen_post_collar_imperf = gen_full_con_collar_res["net_margin"]

    gen_res = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample, gen_imperfect_qtr_sample, 0, fair_val_gen_toll_imperfect, 1,"gen")
        
    gen_roic = gen_res["roic"]
    gen_mean_roic = mean(gen_roic)   
    
    gm_gen_no_contract = gen_no_contract_res["net_margin"]
    gm_gen_part_con_toll_imperfect = gen_part_con_toll_imperfect_res["net_margin"]
    gm_gen_full_con_toll_imperfect = gen_full_con_toll_imperfect_res["net_margin"]
    gm_gen_part_con_cap_imperfect = gen_part_con_cap_imperfect_res["net_margin"]
    gm_gen_full_con_cap_imperfect = gen_full_con_cap_imperfect_res["net_margin"]
    gm_gen_full_con_collar = gen_full_con_collar_res["net_margin"]
    gm_gen_post_collar_imperf = gen_post_collar_imperf

    gen_full_con_cap_perfect_res = toll_fixed_price_ratios(pm_dict,gen_S,gen_perfect_qtr_sample,gen_cap_qtr_sample,1.0,fair_val_gen_cap_imperfect,1,"gen")
    gm_gen_full_con_cap_perfect = gen_full_con_cap_perfect_res["net_margin"]

    gen_df = DataFrame(
        gm_gen_no_contract = gm_gen_no_contract,
        gm_gen_part_con_toll_imperfect = gm_gen_part_con_toll_imperfect,
        gm_gen_full_con_toll_imperfect = gm_gen_full_con_toll_imperfect,
        gm_gen_part_con_cap_imperfect = gm_gen_part_con_cap_imperfect,
        gm_gen_full_con_cap_imperfect = gm_gen_full_con_cap_imperfect,
        gm_gen_full_con_collar = gm_gen_full_con_collar,
        gm_gen_post_collar_imperf = gm_gen_post_collar_imperf,
    )

    CSV.write(joinpath(results_dir, "gen_contract_net_margins.csv"), gen_df)


    # Dictionary of generation strategy results
    gen_strategies = Dict(
        "gen_no_contract" => gen_no_contract_res,
        "gen_part_con_toll_imperfect" => gen_part_con_toll_imperfect_res,
        "gen_full_con_toll_imperfect" => gen_full_con_toll_imperfect_res,
        "gen_part_con_cap_imperfect" => gen_part_con_cap_imperfect_res,
        "gen_full_con_cap_imperfect" => gen_full_con_cap_imperfect_res,
        "gen_full_con_collar" => gen_full_con_collar_res,
    )

    # Prepare DataFrames for ROICs and downside deviations
    gen_roic_df = DataFrame()
    gen_dd_df = DataFrame()

    for (name, result) in gen_strategies
        roic = result["roic"]
        gen_roic_df[!, name] = roic
        gen_dd_df[!, name] = [downside_deviation_mean(roic)]  # single-row DataFrame
    end

    # Write to CSV in results_dir
    CSV.write(joinpath(results_dir, "gen_roic_values.csv"), gen_roic_df)
    CSV.write(joinpath(results_dir, "gen_downside_deviations.csv"), gen_dd_df)


## Generation - histograms plots
    
    p_cap = histogram(
        gm_gen_no_contract.*4,
        bins=0:20000:800000,
        label="Gross margin - actual",
        xlabel="Gross margin or contract payoffs per MW (annualised, \$000)",
        ylabel="Frequency",
        legend=:topright,
        normalize=:probability,
        alpha=0.1,
        fontfamily="Computer Modern",
    )

    histogram!(gm_gen_full_con_cap_imperfect .*4,
            label="Cap contract",
            bins=0:20000:800000,
            normalize=:probability,
            alpha = 0.1)


    # Save the plot into results_dir
    savefig(p_cap, joinpath(results_dir, "gen_cap_annualised_histogram_plot.png"))

    histogram!(gm_gen_full_con_cap_perfect .*4,
            label="Cap contract",
            bins=0:20000:800000,
            normalize=:probability,
            alpha = 0.1)



    
    p_gen_collar = histogram(
        gm_gen_no_contract.*4,
        bins=0:20000:800000,
        label="Gross margin - actual",
        xlabel="Gross margin or contract payoffs per MW (annualised, \$000)",
        ylabel="Frequency",
        legend=:topright,
        normalize=:probability,
        alpha=0.1,
        fontfamily="Computer Modern",
    )

    histogram!(gm_gen_full_con_collar.*4,
            label="Collar contract",
            bins=0:20000:800000,
            normalize=:probability,
            alpha = 0.1)


    # Save the plot into results_dir
    savefig(p_gen_collar, joinpath(results_dir, "gen_collar_annualised_histogram_plot.png"))


    
    p_collar_plot_gen = plot(
        gm_gen_no_contract.*4,
        #bins=0:20000:800000,
        label="Merchant",
        xlabel="stochastic samples",
        ylabel="Net margins per MW (annualised, \$000)",
        legend=:topright,
        #normalize=:probability,
        #alpha=0.1,
        fontfamily="Computer Modern",
    )

    plot!(gm_gen_full_con_collar.*4,
            label="Revenue collar",
            #bins=0:20000:800000,
            #normalize=:probability,
            #alpha = 0.1
            )


    # Save the plot into results_dir
    savefig(p_collar_plot_gen, joinpath(results_dir, "gen_collar_annualised_line_plot.png"))

### Optimal contracting - mean-semideviation and gearing approach
## Storage - Optimal contracting - Perfect Toll
    sortino_table = zeros(100)
    sharpe_table = zeros(100)
    mean_Var_10_table = zeros(100)
    mean_CVaR_10_table = zeros(100)
    mean_table = zeros(100)
    Var_10_table = zeros(100)
    eq_ret_table = zeros(100)
    optimal_table = zeros(100)
    gearing_table = zeros(100)

    for n in 1:100
        res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,perfect_qtr_sample,n/100,fair_val_toll_perfect,1,"stor")    
        sortino_table[n] = res["sortino_r"]
        sharpe_table[n] = res["sharpe_r"]

        mean_Var_10_table[n] = res["mean_Var_10"]
        mean_CVaR_10_table[n] = res["mean_CVar_10"]

        mean_table[n] = res["mean_roic"]
        Var_10_table[n] = res["Var_10"]

        #res_gear = toll_fixed_price_gearing(pm_dict,stor_S,imperfect_qtr_sample,perfect_qtr_sample,n/100,fair_val_toll_perfect,1,"stor")
        #ts = termination_status(res_gear)
        #print(ts)

        # if ts == MOI.OPTIMAL
        #     debt = value.(res_gear[:debt])
        #     equity = value.(res_gear[:equity])
        #     total_capital = debt + equity
        #     gearing = debt ./ (debt + equity)
        #     eq_dist = value.(res_gear[:eq_distrib_qtr]).* 4
        #     eq_ret = eq_dist ./ equity
        #     eq_ret_table[n] = mean(eq_ret)
        #     optimal_table[n] = 1
        #     gearing_table[n] = gearing
        # else
        #     eq_ret_table[n] = 0
        #     optimal_table[n] = 0
        # end
        
    end

        
    plot(sortino_table,ylim=[-1,100], label="Sortino Ratio", title="Sortino Ratio vs Contract Size", xlabel="Contract Size (as % of fair value)", ylabel="Sortino Ratio", legend=:topright)
    plot!(sharpe_table)
    plot(mean_Var_10_table)

    #plot!(mean_CVaR_10_table)
    

    plot(optimal_table)
    plot(eq_ret_table)
    plot(gearing_table)

    max_value_sort, idx_sort = findmax(sortino_table)  # returns (5, 5)
    max_value_sharpe, idx_sharpe = findmax(sharpe_table)  # returns (5, 5)  
    max_value_sharpe_mod, idx_sharpe_mod = findmin(mean_Var_10_table)  # returns (5, 5)  


    perf_toll_df = DataFrame(
        Sortino_Ratio = sortino_table,
        Sharpe_Ratio = sharpe_table,
        Negative_Mean_VaR_10 = -mean_Var_10_table,
        Mean_CVaR_10 = mean_CVaR_10_table,
        Optimal = optimal_table,
        Equi_Return = eq_ret_table,
        Gearing = gearing_table
    )

    CSV.write(joinpath(results_dir, "perf_toll_df_contracts.csv"), perf_toll_df)

## Storage - Optimal contracting - TB Contract

    NTB = 100
    tb_sortino_table = zeros(NTB)
    tb_sharpe_table = zeros(NTB)
    tb_mean_Var_10_table = zeros(NTB)
    tb_mean_CVaR_10_table = zeros(NTB)
    tb_mean_table = zeros(NTB)
    tb_Var_10_table = zeros(NTB)
    tb_eq_ret_table = zeros(NTB)
    tb_optimal_table = zeros(NTB)
    tb_gearing_table = zeros(NTB)
    #imperf_qtr_cf = samples


    for n in 1:NTB
        res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,n/100,fair_val_toll_tb,1,"stor") 
        tb_sortino_table[n] = res["sortino_r"]
        tb_sharpe_table[n] = res["sharpe_r"]

        tb_mean_Var_10_table[n] = res["mean_Var_10"]
        tb_mean_CVaR_10_table[n] = res["mean_CVar_10"]

        tb_mean_table[n] = res["mean_roic"]
        tb_Var_10_table[n] = res["Var_10"]
        
        # res_gear = toll_fixed_price_gearing(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,n/100,fair_val_tb_qtr,1,"stor")
        # ts = termination_status(res_gear)
        # print(ts)
        #print(" n = $n, ")
        # if ts == MOI.OPTIMAL
        #     debt = value.(res_gear[:debt])
        #     equity = value.(res_gear[:equity])
        #     total_capital = debt + equity
        #     gearing = debt ./ (debt + equity)
        #     eq_dist = value.(res_gear[:eq_distrib_qtr]).* 4
        #     eq_ret = eq_dist ./ equity
        #     tb_eq_ret_table[n] = mean(eq_ret)
        #     tb_optimal_table[n] = 1
        #     tb_gearing_table[n] = gearing
        # else
        #     tb_eq_ret_table[n] = 0
        #     tb_optimal_table[n] = 0
        # end
    end

    plot(tb_sortino_table)#,ylim=[-1,3])
    plot!(tb_sharpe_table)
    

    plot(tb_optimal_table)
    plot(tb_eq_ret_table)
    plot(tb_gearing_table)

    max_value_sort_tb, idx_sort_tb = findmax(tb_sortino_table)  # returns (5, 5)
    max_value_sharpe_tb, idx_sharpe_tb = findmax(tb_sharpe_table)  # returns (5, 5)
    max_value_sharpe_tb_mod, idx_sharpe_tb_mod = findmin(tb_mean_Var_10_table)  # returns (5, 5)  

    plot(tb_sharpe_table)
    plot!(tb_mean_Var_10_table)
    plot!(tb_mean_CVaR_10_table)

    # Assuming all tb_* variables are vectors/arrays of the same length
    tb_df = DataFrame(
        Sortino_Ratio = tb_sortino_table,
        Sharpe_Ratio = tb_sharpe_table,
        Optimal = tb_optimal_table,
        Equi_Return = tb_eq_ret_table,
        Gearing = tb_gearing_table
    )

    CSV.write(joinpath(results_dir, "tb_df_contracts.csv"), tb_df)


## Storage - Optimal contracting - Collar 

    Ncollar = 100
    collar_sortino_table = zeros(Ncollar)
    collar_sharpe_table = zeros(Ncollar)
    collar_mean_Var_10_table = zeros(Ncollar)
    collar_mean_CVaR_10_table = zeros(Ncollar)
    collar_mean_table = zeros(Ncollar)
    collar_Var_10_table = zeros(Ncollar)
    collar_eq_ret_table = zeros(Ncollar)
    collar_optimal_table = zeros(Ncollar)
    collar_gearing_table = zeros(Ncollar)   

    for n in 1:Ncollar
        res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,collar_fv_cf,n/100,collar_fv_value,1,"stor") 
        collar_sortino_table[n] = res["sortino_r"]
        collar_sharpe_table[n] = res["sharpe_r"]

        collar_mean_Var_10_table[n] = res["mean_Var_10"]
        collar_mean_CVaR_10_table[n] = res["mean_CVar_10"]

        collar_mean_table[n] = res["mean_roic"]
        collar_Var_10_table[n] = res["Var_10"]
        
        # res_gear = toll_fixed_price_gearing(pm_dict,stor_S,imperfect_qtr_sample,collar_fv_cf,n/100,collar_fv_value,1,"stor")
        # ts = termination_status(res_gear)
        # print(ts)
        # print(" n = $n, ")
        # if ts == MOI.OPTIMAL
        #     debt = value.(res_gear[:debt])
        #     equity = value.(res_gear[:equity])
        #     total_capital = debt + equity
        #     gearing = debt ./ (debt + equity)
        #     eq_dist = value.(res_gear[:eq_distrib_qtr]).* 4
        #     eq_ret = eq_dist ./ equity
        #     collar_eq_ret_table[n] = mean(eq_ret)
        #     collar_optimal_table[n] = 1
        #     collar_gearing_table[n] = gearing
        # else
        #     collar_eq_ret_table[n] = res["mean_roic"]
        #     collar_optimal_table[n] = 0
        # end
    end

    plot(collar_sortino_table, label="Sortino Ratio",
     title="Risk-reward tradeoff ", 
     xlabel="Contract Size (as % of fair value)", 
     ylabel="Sortino Ratio", legend=:topright,
     fontfamily="Computer Modern" )
    plot!(collar_sharpe_table, label="Sharpe Ratio")

    plot(collar_optimal_table)
    plot(collar_eq_ret_table)
    plot(collar_gearing_table)

    max_value_sort_collar, idx_sort_collar = findmax(collar_sortino_table)  # returns (5, 5)
    max_value_sharpe_collar, idx_sharpe_collar = findmax(collar_sharpe_table)  # returns (5, 5)
    max_value_sharpe_collar_mod, idx_sharpe_collar_mod = findmin(collar_mean_Var_10_table)  # returns (5, 5)  


    # Create DataFrame of variables (assuming they are vectors/arrays of same length)
    collar_df = DataFrame(
        Sortino_Ratio = collar_sortino_table,
        Sharpe_Ratio = collar_sharpe_table,
        Optimal = collar_optimal_table,
        Equi_Return = collar_eq_ret_table,
        Gearing = collar_gearing_table
    )

    # Save to CSV
    CSV.write(joinpath(results_dir, "collar_df_contracts.csv"), collar_df)


## Storage - Optimal contracting - Post Collar - TB re-contract

    post_Ncollar = 100
    post_collar_sortino_table = zeros(post_Ncollar)
    post_collar_sharpe_table = zeros(post_Ncollar)
    post_collar_mean_Var_10_table = zeros(post_Ncollar)
    post_collar_mean_CVaR_10_table = zeros(post_Ncollar)
    post_collar_mean_table = zeros(post_Ncollar)
    post_collar_Var_10_table = zeros(post_Ncollar)
    post_collar_eq_ret_table = zeros(post_Ncollar)
    post_collar_optimal_table = zeros(post_Ncollar)
    post_collar_gearing_table = zeros(post_Ncollar)   

        
    for n in 1:post_Ncollar
        res = toll_fixed_price_ratios(pm_dict,stor_S,post_collar_imperf,tb_qtr_sample,n/100,fair_val_toll_tb,1,"stor") 
        post_collar_sortino_table[n] = res["sortino_r"]
        post_collar_sharpe_table[n] = res["sharpe_r"]

        post_collar_mean_Var_10_table[n] = res["mean_Var_10"]
        post_collar_mean_CVaR_10_table[n] = res["mean_CVar_10"]

        post_collar_mean_table[n] = res["mean_roic"]
        post_collar_Var_10_table[n] = res["Var_10"]
        
        # res_gear = toll_fixed_price_gearing(pm_dict,stor_S,post_collar_imperf,tb_qtr_sample,n/100,fair_val_tb_qtr,1,"stor")
        # ts = termination_status(res_gear)
        # print(ts)
        # print(" n = $n, ")
        # if ts == MOI.OPTIMAL
        #     debt = value.(res_gear[:debt])
        #     equity = value.(res_gear[:equity])
        #     total_capital = debt + equity
        #     gearing = debt ./ (debt + equity)
        #     eq_dist = value.(res_gear[:eq_distrib_qtr]).* 4
        #     eq_ret = eq_dist ./ equity
        #     post_collar_eq_ret_table[n] = mean(eq_ret)
        #     post_collar_optimal_table[n] = 1
        #     post_collar_gearing_table[n] = gearing
        # else
        #     post_collar_eq_ret_table[n] = res["mean_roic"]
        #     post_collar_optimal_table[n] = 0
        # end
    end

    plot(tb_sortino_table)#,ylim=[-1,3])
    plot!(tb_sharpe_table)
    
    plot(post_collar_sortino_table, label="Sortino Ratio", title="Sortino Ratio vs Contract Size", xlabel="Contract Size (as % of fair value)", ylabel="Sortino Ratio", legend=:topright )
    plot!(post_collar_sharpe_table, label="Sharpe Ratio")

    plot(post_collar_optimal_table)
    plot(post_collar_eq_ret_table)
    plot(post_collar_gearing_table)

    post_max_value_sort_collar, post_idx_sort_collar = findmax(post_collar_sortino_table)
    post_max_value_sharpe_collar, post_idx_sharpe_collar = findmax(post_collar_sharpe_table)
    post_max_value_sharpe_collar_mod, post_idx_sharpe_collar_mod = findmin(post_collar_mean_Var_10_table)

    # Create DataFrame from post_collar variables
    post_collar_df = DataFrame(
        Sortino_Ratio = post_collar_sortino_table,
        Sharpe_Ratio = post_collar_sharpe_table,
        Optimal = post_collar_optimal_table,
        Equi_Return = post_collar_eq_ret_table,
        Gearing = post_collar_gearing_table
    )

    # Save to CSV file
    CSV.write(joinpath(results_dir, "post_collar_tb_df_contracts.csv"), post_collar_df)
    
## Storage - Optimal contracting - Post Collar - Toll re-contract
    toll_Ncollar = 100
    toll_collar_sortino_table = zeros(toll_Ncollar)
    toll_collar_sharpe_table = zeros(toll_Ncollar)
    toll_collar_mean_Var_10_table = zeros(toll_Ncollar)
    toll_collar_mean_CVaR_10_table = zeros(toll_Ncollar)
    toll_collar_mean_table = zeros(toll_Ncollar)
    toll_collar_Var_10_table = zeros(toll_Ncollar)
    toll_collar_eq_ret_table = zeros(toll_Ncollar)
    toll_collar_optimal_table = zeros(toll_Ncollar)
    toll_collar_gearing_table = zeros(toll_Ncollar)   

    for n in 1:toll_Ncollar
        res = toll_fixed_price_ratios(pm_dict, stor_S, post_collar_imperf, perfect_qtr_sample, n/100, fair_val_toll_perfect, 1,"stor") 
        toll_collar_sortino_table[n] = res["sortino_r"]
        toll_collar_sharpe_table[n] = res["sharpe_r"]

        toll_collar_mean_Var_10_table[n] = res["mean_Var_10"]
        toll_collar_mean_CVaR_10_table[n] = res["mean_CVar_10"]

        toll_collar_mean_table[n] = res["mean_roic"]
        toll_collar_Var_10_table[n] = res["Var_10"]
        
        # res_gear = toll_fixed_price_gearing(pm_dict, stor_S, post_collar_imperf, perfect_qtr_sample, n/100, fair_val_toll_perfect, 1,"stor")
        # ts = termination_status(res_gear)
        # print(ts)
        # print(" n = $n, ")
        # if ts == MOI.OPTIMAL
        #     debt = value.(res_gear[:debt])
        #     equity = value.(res_gear[:equity])
        #     total_capital = debt + equity
        #     gearing = debt ./ (debt + equity)
        #     eq_dist = value.(res_gear[:eq_distrib_qtr]) .* 4
        #     eq_ret = eq_dist ./ equity
        #     toll_collar_eq_ret_table[n] = mean(eq_ret)
        #     toll_collar_optimal_table[n] = 1
        #     toll_collar_gearing_table[n] = gearing
        # else
        #     toll_collar_eq_ret_table[n] = res["mean_roic"]
        #     toll_collar_optimal_table[n] = 0
        # end
    end

    plot(toll_collar_sortino_table, label="Sortino Ratio", title="Sortino Ratio vs Contract Size", xlabel="Contract Size (as % of fair value)", ylabel="Sortino Ratio", legend=:topright )
    plot!(toll_collar_sharpe_table, label="Sharpe Ratio")

    plot(toll_collar_optimal_table)
    plot(toll_collar_eq_ret_table)
    plot(toll_collar_gearing_table)

    toll_max_value_sort_collar, toll_idx_sort_collar = findmax(toll_collar_sortino_table)
    toll_max_value_sharpe_collar, toll_idx_sharpe_collar = findmax(toll_collar_sharpe_table)
    toll_max_value_sharpe_collar_mod, toll_idx_sharpe_collar_mod = findmin(toll_collar_mean_Var_10_table)


    # Create DataFrame from toll_collar variables (assuming all vectors have the same length)
    post_collar_toll_df = DataFrame(
        Sortino_Ratio = toll_collar_sortino_table,
        Sharpe_Ratio = toll_collar_sharpe_table,
        Optimal = toll_collar_optimal_table,
        Equi_Return = toll_collar_eq_ret_table,
        Gearing = toll_collar_gearing_table
    )

    # Save DataFrame to CSV file
    CSV.write(joinpath(results_dir, "post_collar_toll_df_contracts.csv"), post_collar_toll_df)
    
## Storage - Optimal contracting - Imperfect Toll

    sortino_table_imp = zeros(100)
    sharpe_table_imp = zeros(100)
    mean_Var_10_table_imp = zeros(100)
    mean_CVaR_10_table_imp = zeros(100)
    mean_table_imp = zeros(100)
    Var_10_table_imp = zeros(100)
    eq_ret_table_imp = zeros(100)
    optimal_table_imp = zeros(100)
    gearing_table_imp = zeros(100)

    for n in 1:100
        res = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample, imperfect_qtr_sample_x, n/100, fair_val_toll_imperfect, 1,"stor")
        sortino_table_imp[n] = res["sortino_r"]
        sharpe_table_imp[n] = res["sharpe_r"]
        mean_Var_10_table_imp[n] = res["mean_Var_10"]
        mean_CVaR_10_table_imp[n] = res["mean_CVar_10"]
        mean_table_imp[n] = res["mean_roic"]
        Var_10_table_imp[n] = res["Var_10"]

        # res_gear = toll_fixed_price_gearing(pm_dict, stor_S, imperfect_qtr_sample, imperfect_qtr_sample_x, n/100, fair_val_toll_imperfect, 1,"stor")
        # ts = termination_status(res_gear)
        # print(ts)

        # if ts == MOI.OPTIMAL
        #     debt = value.(res_gear[:debt])
        #     equity = value.(res_gear[:equity])
        #     total_capital = debt + equity
        #     gearing = debt ./ (debt + equity)
        #     eq_dist = value.(res_gear[:eq_distrib_qtr]) .* 4
        #     eq_ret = eq_dist ./ equity
        #     eq_ret_table_imp[n] = mean(eq_ret)
        #     optimal_table_imp[n] = 1
        #     gearing_table_imp[n] = gearing
        # else
        #     eq_ret_table_imp[n] = res["mean_roic"]
        #     optimal_table_imp[n] = 0
        # end
    end

    # Plotting (replace or append as desired)
    plot(sortino_table_imp, ylim=[-1,10], label="Sortino Ratio (Imperfect)", title="Sortino Ratio vs Contract Size (Imperfect)", xlabel="Contract Size (as % of fair value)", ylabel="Sortino Ratio", legend=:topright)
    plot!(sharpe_table_imp)

    plot!(-mean_Var_10_table_imp)
    plot!(mean_CVaR_10_table_imp)

    plot(optimal_table_imp)
    plot(eq_ret_table_imp)
    plot(gearing_table_imp)

    max_value_sort_imp, idx_sort_imp = findmax(sortino_table_imp)
    max_value_sharpe_imp, idx_sharpe_imp = findmax(sharpe_table_imp)
    max_value_sharpe_imp_mod, idx_sharpe_imp_mod = findmin(mean_Var_10_table_imp)

    # Create DataFrame from imperfect data variables (assuming all are vectors of the same length)
    imperf_toll_df = DataFrame(
        Sortino_Ratio_Imperfect = sortino_table_imp,
        Sharpe_Ratio_Imperfect = sharpe_table_imp,
        Negative_Mean_VaR_10_Imperfect = -mean_Var_10_table_imp,
        Mean_CVaR_10_Imperfect = mean_CVaR_10_table_imp,
        Optimal_Imperfect = optimal_table_imp,
        Equi_Return_Imperfect = eq_ret_table_imp,
        Gearing_Imperfect = gearing_table_imp
    )

    # Save DataFrame to CSV file
    CSV.write(joinpath(results_dir, "imperf_toll_df_contracts.csv"), imperf_toll_df)


## Storage - Optimal contracting - Cap Contract

    stor_Ncap = 100
    stor_cap_sortino_table = zeros(stor_Ncap)
    stor_cap_sharpe_table = zeros(stor_Ncap)
    stor_cap_mean_Var_10_table = zeros(stor_Ncap)
    stor_cap_mean_CVaR_10_table = zeros(stor_Ncap)
    stor_cap_mean_table = zeros(stor_Ncap)
    stor_cap_Var_10_table = zeros(stor_Ncap)
    stor_cap_eq_ret_table = zeros(stor_Ncap)
    stor_cap_optimal_table = zeros(stor_Ncap)
    stor_cap_gearing_table = zeros(stor_Ncap)

    for n in 1:stor_Ncap
        res = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample, gen_cap_qtr_sample, n/100, fair_val_gen_cap_imperfect, 1, "stor")
        stor_cap_sortino_table[n] = res["sortino_r"]
        stor_cap_sharpe_table[n] = res["sharpe_r"]
        stor_cap_mean_Var_10_table[n] = res["mean_Var_10"]
        stor_cap_mean_CVaR_10_table[n] = res["mean_CVar_10"]
        stor_cap_mean_table[n] = res["mean_roic"]
        stor_cap_Var_10_table[n] = res["Var_10"]

        # Optional gearing logic (commented out until activated)
        # res_gear = toll_fixed_price_gearing(pm_dict, stor_S, imperfect_qtr_sample, cap_qtr_sample, n/100, fair_val_storage_cap, 1, "stor")
        # ts = termination_status(res_gear)
        # if ts == MOI.OPTIMAL
        #     debt = value.(res_gear[:debt])
        #     equity = value.(res_gear[:equity])
        #     total_capital = debt + equity
        #     gearing = debt ./ (debt + equity)
        #     eq_dist = value.(res_gear[:eq_distrib_qtr]) .* 4
        #     eq_ret = eq_dist ./ equity
        #     stor_cap_eq_ret_table[n] = mean(eq_ret)
        #     stor_cap_optimal_table[n] = 1
        #     stor_cap_gearing_table[n] = gearing
        # else
        #     stor_cap_eq_ret_table[n] = 0
        #     stor_cap_optimal_table[n] = 0
        # end
    end

    # Plot performance metrics
    plot(stor_cap_sortino_table, label="Sortino Ratio",
     title="2-hr BESS defending \$300/MWh cap contract", 
     xlabel="Contract Volume (MW)", 
     ylabel="Sortino Ratio", legend=:topright,
     fontfamily="Computer Modern")
    plot!(stor_cap_sharpe_table, label="Sharpe Ratio")

    plot(stor_cap_optimal_table)
    plot(stor_cap_eq_ret_table)
    plot(stor_cap_gearing_table)

    # Get index and value of max Sortino/Sharpe
    max_value_sort_cap_storage, idx_sort_cap_storage = findmax(stor_cap_sortino_table)
    max_value_sharpe_cap_storage, idx_sharpe_cap_storage = findmax(stor_cap_sharpe_table)
    max_value_sharpe_cap_storage_mod, idx_sharpe_cap_storage_mod = findmin(stor_cap_mean_Var_10_table)

    # Create DataFrame and export to CSV
    stor_cap_df = DataFrame(
        Sortino_Ratio = stor_cap_sortino_table,
        Sharpe_Ratio = stor_cap_sharpe_table,
        Optimal = stor_cap_optimal_table,
        Equi_Return = stor_cap_eq_ret_table,
        Gearing = stor_cap_gearing_table
    )

    CSV.write(joinpath(results_dir, "storage_cap_df_contracts.csv"), stor_cap_df)




## Generation - Optimal contracting - Imperfect Toll
    gen_Ncontract = 100
    gen_imperfect_toll_sortino_table = zeros(gen_Ncontract)
    gen_imperfect_toll_sharpe_table = zeros(gen_Ncontract)
    gen_imperfect_toll_mean_Var_10_table = zeros(gen_Ncontract)
    gen_imperfect_toll_mean_CVaR_10_table = zeros(gen_Ncontract)
    gen_imperfect_toll_mean_table = zeros(gen_Ncontract)
    gen_imperfect_toll_Var_10_table = zeros(gen_Ncontract)
    gen_imperfect_toll_eq_ret_table = zeros(gen_Ncontract)
    gen_imperfect_toll_optimal_table = zeros(gen_Ncontract)
    gen_imperfect_toll_gearing_table = zeros(gen_Ncontract)

    for n in 1:gen_Ncontract
        res = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample, gen_imperfect_qtr_sample_x, n/100, fair_val_gen_toll_imperfect, 1,"gen")
        gen_imperfect_toll_sortino_table[n] = res["sortino_r"]
        gen_imperfect_toll_sharpe_table[n] = res["sharpe_r"]
        gen_imperfect_toll_mean_Var_10_table[n] = res["mean_Var_10"]
        gen_imperfect_toll_mean_CVaR_10_table[n] = res["mean_CVar_10"]
        gen_imperfect_toll_mean_table[n] = res["mean_roic"]
        gen_imperfect_toll_Var_10_table[n] = res["Var_10"]

        # res_gear = toll_fixed_price_gearing(pm_dict, gen_S, gen_imperfect_qtr_sample, gen_imperfect_qtr_sample_x, n/100, fair_val_gen_toll_imperfect, 1,"gen")
        # ts = termination_status(res_gear)
        # if ts == MOI.OPTIMAL
        #     debt = value.(res_gear[:debt])
        #     equity = value.(res_gear[:equity])
        #     total_capital = debt + equity
        #     gearing = debt ./ (debt + equity)
        #     eq_dist = value.(res_gear[:eq_distrib_qtr]) .* 4
        #     eq_ret = eq_dist ./ equity
        #     gen_imperfect_toll_eq_ret_table[n] = mean(eq_ret)
        #     gen_imperfect_toll_optimal_table[n] = 1
        #     gen_imperfect_toll_gearing_table[n] = gearing
        # else
        #     gen_imperfect_toll_eq_ret_table[n] = res["mean_roic"]
        #     gen_imperfect_toll_optimal_table[n] = 0
        # end
    end

    plot(gen_imperfect_toll_sortino_table)
    plot!(gen_imperfect_toll_sharpe_table)

    max_value_gen_imperfect_toll_sortino, idx_gen_imperfect_toll_sortino = findmax(gen_imperfect_toll_sortino_table)
    max_value_gen_imperfect_toll_sharpe, idx_gen_imperfect_toll_sharpe = findmax(gen_imperfect_toll_sharpe_table)
    max_value_gen_imperfect_toll_sharpe_mod, idx_gen_imperfect_toll_sharpe_mod = findmin(gen_imperfect_toll_mean_Var_10_table)


    plot(gen_imperfect_toll_eq_ret_table)
    plot(gen_imperfect_toll_gearing_table)

## Generation - Optimal contracting - Cap Contract
    gen_Ncap = 100
    gen_cap_sortino_table = zeros(gen_Ncap)
    gen_cap_sharpe_table = zeros(gen_Ncap)
    gen_cap_mean_Var_10_table = zeros(gen_Ncap)
    gen_cap_mean_CVaR_10_table = zeros(gen_Ncap)
    gen_cap_mean_table = zeros(gen_Ncap)
    gen_cap_Var_10_table = zeros(gen_Ncap)
    gen_cap_eq_ret_table = zeros(gen_Ncap)
    gen_cap_optimal_table = zeros(gen_Ncap)
    gen_cap_gearing_table = zeros(gen_Ncap)

    for n in 1:gen_Ncap
        res = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample, gen_cap_qtr_sample, n/100, fair_val_gen_cap_imperfect, 1,"gen")
        gen_cap_sortino_table[n] = res["sortino_r"]
        gen_cap_sharpe_table[n] = res["sharpe_r"]
        gen_cap_mean_Var_10_table[n] = res["mean_Var_10"]
        gen_cap_mean_CVaR_10_table[n] = res["mean_CVar_10"]
        gen_cap_mean_table[n] = res["mean_roic"]
        gen_cap_Var_10_table[n] = res["Var_10"]

        # res_gear = toll_fixed_price_gearing(pm_dict, gen_S, gen_imperfect_qtr_sample, gen_cap_qtr_sample, n/100, fair_val_gen_cap_imperfect, 1,"gen")
        # ts = termination_status(res_gear)
        # if ts == MOI.OPTIMAL
        #     debt = value.(res_gear[:debt])
        #     equity = value.(res_gear[:equity])
        #     total_capital = debt + equity
        #     gearing = debt ./ (debt + equity)
        #     eq_dist = value.(res_gear[:eq_distrib_qtr]) .* 4
        #     eq_ret = eq_dist ./ equity
        #     gen_cap_eq_ret_table[n] = mean(eq_ret)
        #     gen_cap_optimal_table[n] = 1
        #     gen_cap_gearing_table[n] = gearing
        # else
        #     gen_cap_eq_ret_table[n] = 0
        #     gen_cap_optimal_table[n] = 0
        # end
    end

    plot(gen_imperfect_qtr_sample)
    plot!(gen_imperfect_qtr_sample)
    plot!(gen_cap_qtr_sample)

    max_value_sort_cap, idx_sort_cap = findmax(gen_cap_sortino_table)  # returns (5, 5)
    max_value_sharpe_cap, idx_sharpe_cap = findmax(gen_cap_sharpe_table)  # returns (5, 5)
    max_value_sharpe_cap_mod, idx_sharpe_cap_mod = findmin(gen_cap_mean_Var_10_table)  # returns (5, 5)
   

    plot(gen_cap_sortino_table)
    plot!(gen_cap_sharpe_table)

    plot(gen_cap_eq_ret_table)
    plot(gen_cap_gearing_table)

    

## Generation - Optimal contracting - Collar
    gen_Ncollar = 100
    gen_collar_sortino_table = zeros(gen_Ncollar)
    gen_collar_sharpe_table = zeros(gen_Ncollar)
    gen_collar_mean_Var_10_table = zeros(gen_Ncollar)
    gen_collar_mean_CVaR_10_table = zeros(gen_Ncollar)
    gen_collar_mean_table = zeros(gen_Ncollar)
    gen_collar_Var_10_table = zeros(gen_Ncollar)
    gen_collar_eq_ret_table = zeros(gen_Ncollar)
    gen_collar_optimal_table = zeros(gen_Ncollar)
    gen_collar_gearing_table = zeros(gen_Ncollar)

    for n in 1:gen_Ncollar
        res = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample, gen_collar_fv_cf, n/100, gen_collar_fv_value, 1,"gen")
        gen_collar_sortino_table[n] = res["sortino_r"]
        gen_collar_sharpe_table[n] = res["sharpe_r"]
        gen_collar_mean_Var_10_table[n] = res["mean_Var_10"]
        gen_collar_mean_CVaR_10_table[n] = res["mean_CVar_10"]
        gen_collar_mean_table[n] = res["mean_roic"]
        gen_collar_Var_10_table[n] = res["Var_10"]

        # res_gear = toll_fixed_price_gearing(pm_dict, gen_S, gen_imperfect_qtr_sample, gen_collar_fv_cf, n/100, gen_collar_fv_value, 1,"gen")
        # ts = termination_status(res_gear)
        # if ts == MOI.OPTIMAL
        #     debt = value.(res_gear[:debt])
        #     equity = value.(res_gear[:equity])
        #     total_capital = debt + equity
        #     gearing = debt ./ (debt + equity)
        #     eq_dist = value.(res_gear[:eq_distrib_qtr]) .* 4
        #     eq_ret = eq_dist ./ equity
        #     gen_collar_eq_ret_table[n] = mean(eq_ret)
        #     gen_collar_optimal_table[n] = 1
        #     gen_collar_gearing_table[n] = gearing
        # else
        #     gen_collar_eq_ret_table[n] = res["mean_roic"]
        #     gen_collar_optimal_table[n] = 0
        # end
    end

    max_value_gen_collar_sortino, idx_gen_collar_sortino = findmax(gen_collar_sortino_table)
    max_value_gen_collar_sharpe, idx_gen_collar_sharpe = findmax(gen_collar_sharpe_table)
    max_value_gen_collar_sharpe_mod, idx_gen_collar_sharpe_mod = findmin(gen_collar_mean_Var_10_table)

    
    plot(gen_collar_sortino_table)
    plot!(gen_collar_sharpe_table)

    plot(gen_collar_optimal_table)
    plot(gen_collar_eq_ret_table)
    plot(gen_collar_gearing_table)
## Generation - Optimal contracting - Post Collar - Cap re-contract

    post_Ncollar = 100
    post_gen_collar_sortino_table = zeros(post_Ncollar)
    post_gen_collar_sharpe_table = zeros(post_Ncollar)
    post_gen_collar_mean_Var_10_table = zeros(post_Ncollar)
    post_gen_collar_mean_CVaR_10_table = zeros(post_Ncollar)
    post_gen_collar_mean_table = zeros(post_Ncollar)
    post_gen_collar_Var_10_table = zeros(post_Ncollar)
    post_gen_collar_eq_ret_table = zeros(post_Ncollar)
    post_gen_collar_optimal_table = zeros(post_Ncollar)
    post_gen_collar_gearing_table = zeros(post_Ncollar)

    for n in 1:post_Ncollar
        res = toll_fixed_price_ratios(pm_dict, gen_S, gen_post_collar_imperf, gen_cap_qtr_sample, n/100, fair_val_cap_qtr, 1,"gen")
        post_gen_collar_sortino_table[n] = res["sortino_r"]
        post_gen_collar_sharpe_table[n] = res["sharpe_r"]
        post_gen_collar_mean_Var_10_table[n] = res["mean_Var_10"]
        post_gen_collar_mean_CVaR_10_table[n] = res["mean_CVar_10"]
        post_gen_collar_mean_table[n] = res["mean_roic"]
        post_gen_collar_Var_10_table[n] = res["Var_10"]

        # res_gear = toll_fixed_price_gearing(pm_dict, gen_S, gen_post_collar_imperf, gen_cap_qtr_sample, n/100, fair_val_cap_qtr, 1,"gen")
        # ts = termination_status(res_gear)
        # print(ts)
        # print(" n = $n, ")
        # if ts == MOI.OPTIMAL
        #     debt = value.(res_gear[:debt])
        #     equity = value.(res_gear[:equity])
        #     total_capital = debt + equity
        #     gearing = debt ./ (debt + equity)
        #     eq_dist = value.(res_gear[:eq_distrib_qtr]) .* 4
        #     eq_ret = eq_dist ./ equity
        #     post_gen_collar_eq_ret_table[n] = mean(eq_ret)
        #     post_gen_collar_optimal_table[n] = 1
        #     post_gen_collar_gearing_table[n] = gearing
        # else
        #     post_gen_collar_eq_ret_table[n] = res["mean_roic"]
        #     post_gen_collar_optimal_table[n] = 0
        # end
    end

    
    plot(post_gen_collar_sortino_table, label="Sortino Ratio", title="Post Collar Gen: Sortino Ratio vs Contract Size", xlabel="Contract Size (as % of fair value)", ylabel="Sortino Ratio", legend=:topright)
    plot!(post_gen_collar_sharpe_table, label="Sharpe Ratio")

    plot(post_gen_collar_optimal_table)
    plot(post_gen_collar_eq_ret_table)
    plot(post_gen_collar_gearing_table)

    post_max_value_gen_collar_sortino, post_idx_gen_collar_sortino = findmax(post_gen_collar_sortino_table)
    post_max_value_gen_collar_sharpe, post_idx_gen_collar_sharpe = findmax(post_gen_collar_sharpe_table)
    post_max_value_gen_collar_sharpe_mod, post_idx_gen_collar_sharpe_mod = findmin(post_gen_collar_mean_Var_10_table)


## Save all Generation contracts to CSV

    # Generation - Optimal contracting - Imperfect Toll
    imperf_gen_df = DataFrame(
        Sortino_Ratio_Imperf = gen_imperfect_toll_sortino_table,
        Sharpe_Ratio_Imperf = gen_imperfect_toll_sharpe_table,
        Mean_VaR_10_Imperf = gen_imperfect_toll_mean_Var_10_table,
        Mean_CVaR_10_Imperf = gen_imperfect_toll_mean_CVaR_10_table,
        Mean_ROIC_Imperf = gen_imperfect_toll_mean_table,
        VaR_10_Imperf = gen_imperfect_toll_Var_10_table,
        Equi_Return_Imperf = gen_imperfect_toll_eq_ret_table,
        Optimal_Imperf = gen_imperfect_toll_optimal_table,
        Gearing_Imperf = gen_imperfect_toll_gearing_table
    )
    CSV.write(joinpath(results_dir, "gen_imperfect_toll_df_contracts.csv"), imperf_gen_df)

    # Generation - Optimal contracting - Cap Contract
    cap_gen_df = DataFrame(
        Sortino_Ratio_Cap = gen_cap_sortino_table,
        Sharpe_Ratio_Cap = gen_cap_sharpe_table,
        Mean_VaR_10_Cap = gen_cap_mean_Var_10_table,
        Mean_CVaR_10_Cap = gen_cap_mean_CVaR_10_table,
        Mean_ROIC_Cap = gen_cap_mean_table,
        VaR_10_Cap = gen_cap_Var_10_table,
        Equi_Return_Cap = gen_cap_eq_ret_table,
        Optimal_Cap = gen_cap_optimal_table,
        Gearing_Cap = gen_cap_gearing_table
    )
    CSV.write(joinpath(results_dir, "gen_cap_df_contracts.csv"), cap_gen_df)

    # Generation - Optimal contracting - Collar
    collar_gen_df = DataFrame(
        Sortino_Ratio_Collar = gen_collar_sortino_table,
        Sharpe_Ratio_Collar = gen_collar_sharpe_table,
        Mean_VaR_10_Collar = gen_collar_mean_Var_10_table,
        Mean_CVaR_10_Collar = gen_collar_mean_CVaR_10_table,
        Mean_ROIC_Collar = gen_collar_mean_table,
        VaR_10_Collar = gen_collar_Var_10_table,
        Equi_Return_Collar = gen_collar_eq_ret_table,
        Optimal_Collar = gen_collar_optimal_table,
        Gearing_Collar = gen_collar_gearing_table
    )
    CSV.write(joinpath(results_dir, "gen_collar_df_contracts.csv"), collar_gen_df)

    # Generation - Optimal contracting - Post Collar - Cap re-contract
    post_collar_gen_df = DataFrame(
        Sortino_Ratio_Post_Collar = post_gen_collar_sortino_table,
        Sharpe_Ratio_Post_Collar = post_gen_collar_sharpe_table,
        Mean_VaR_10_Post_Collar = post_gen_collar_mean_Var_10_table,
        Mean_CVaR_10_Post_Collar = post_gen_collar_mean_CVaR_10_table,
        Mean_ROIC_Post_Collar = post_gen_collar_mean_table,
        VaR_10_Post_Collar = post_gen_collar_Var_10_table,
        Equi_Return_Post_Collar = post_gen_collar_eq_ret_table,
        Optimal_Post_Collar = post_gen_collar_optimal_table,
        Gearing_Post_Collar = post_gen_collar_gearing_table
    )
    CSV.write(joinpath(results_dir, "post_gen_collar_df_contracts.csv"), post_collar_gen_df)


## Create DataFrame with max values and indices of Sortino and Sharpe ratios
    max_summary_df = DataFrame(
        Contract = [
            "Storage_Perfect_Toll",
            "Storage_TB_Contract",
            "Storage_Collar",
            "Storage_Post_Collar_TB",
            "Storage_Post_Collar_Toll",
            "Storage_Imperfect_Toll",
            "Storage_Cap_Contract",
            "Generation_Imperfect_Toll",
            "Generation_Cap_Contract",
            "Generation_Collar",
            "Generation_Post_Collar_Cap"
        ],
        Max_Sortino_Value = [
            max_value_sort,
            max_value_sort_tb,
            max_value_sort_collar,
            post_max_value_sort_collar,
            toll_max_value_sort_collar,
            max_value_sort_imp,
            max_value_sort_cap_storage,
            max_value_gen_imperfect_toll_sortino,
            max_value_sort_cap,
            max_value_gen_collar_sortino,
            post_max_value_gen_collar_sortino
        ],
        Max_Sortino_Idx = [
            idx_sort,
            idx_sort_tb,
            idx_sort_collar,
            post_idx_sort_collar,
            toll_idx_sort_collar,
            idx_sort_imp,
            idx_sort_cap_storage,
            idx_gen_imperfect_toll_sortino,
            idx_sort_cap,
            idx_gen_collar_sortino,
            post_idx_gen_collar_sortino
        ],
        Max_Sharpe_Value = [
            max_value_sharpe,
            max_value_sharpe_tb,
            max_value_sharpe_collar,
            post_max_value_sharpe_collar,
            toll_max_value_sharpe_collar,
            max_value_sharpe_imp,
            max_value_sharpe_cap_storage,
            max_value_gen_imperfect_toll_sharpe,
            max_value_sharpe_cap,
            max_value_gen_collar_sharpe,
            post_max_value_gen_collar_sharpe
        ],
        Max_Sharpe_Idx = [
            idx_sharpe,
            idx_sharpe_tb,
            idx_sharpe_collar,
            post_idx_sharpe_collar,
            toll_idx_sharpe_collar,
            idx_sharpe_imp,
            idx_sharpe_cap_storage,
            idx_gen_imperfect_toll_sharpe,
            idx_sharpe_cap,
            idx_gen_collar_sharpe,
            post_idx_gen_collar_sharpe
        ]
    )

    # Save DataFrame to CSV
    CSV.write(joinpath(results_dir, "max_sortino_sharpe_summary.csv"), max_summary_df)

    using DataFrames, CSV

    # Define contract names
    contract_names = [
        "Storage_Perfect_Toll",
        "Storage_TB_Contract",
        "Storage_Collar",
        "Storage_Post_Collar_TB",
        "Storage_Post_Collar_Toll",
        "Storage_Imperfect_Toll",
        "Storage_Cap_Contract",
        "Generation_Imperfect_Toll",
        "Generation_Cap_Contract",
        "Generation_Collar",
        "Generation_Post_Collar_Cap"
    ]

    # Calculate all metrics (ensure these variables are populated previously)
    max_sortino_values = [
        max_value_sort,
        max_value_sort_tb,
        max_value_sort_collar,
        post_max_value_sort_collar,
        toll_max_value_sort_collar,
        max_value_sort_imp,
        max_value_sort_cap_storage,
        max_value_gen_imperfect_toll_sortino,
        max_value_sort_cap,
        max_value_gen_collar_sortino,
        post_max_value_gen_collar_sortino
    ]

    idx_sortino = [
        idx_sort,
        idx_sort_tb,
        idx_sort_collar,
        post_idx_sort_collar,
        toll_idx_sort_collar,
        idx_sort_imp,
        idx_sort_cap_storage,
        idx_gen_imperfect_toll_sortino,
        idx_sort_cap,
        idx_gen_collar_sortino,
        post_idx_gen_collar_sortino
    ]

    max_sharpe_values = [
        max_value_sharpe,
        max_value_sharpe_tb,
        max_value_sharpe_collar,
        post_max_value_sharpe_collar,
        toll_max_value_sharpe_collar,
        max_value_sharpe_imp,
        max_value_sharpe_cap_storage,
        max_value_gen_imperfect_toll_sharpe,
        max_value_sharpe_cap,
        max_value_gen_collar_sharpe,
        post_max_value_gen_collar_sharpe
    ]

    idx_sharpe = [
        idx_sharpe,
        idx_sharpe_tb,
        idx_sharpe_collar,
        post_idx_sharpe_collar,
        toll_idx_sharpe_collar,
        idx_sharpe_imp,
        idx_sharpe_cap_storage,
        idx_gen_imperfect_toll_sharpe,
        idx_sharpe_cap,
        idx_gen_collar_sharpe,
        post_idx_gen_collar_sharpe
    ]

    # _sharpe_mod metrics: min(mean_Var_10) and index
    sharpe_mod_values = [
        max_value_sharpe_mod,
        max_value_sharpe_tb_mod,
        max_value_sharpe_collar_mod,
        post_max_value_sharpe_collar_mod,
        toll_max_value_sharpe_collar_mod,
        max_value_sharpe_imp_mod,
        max_value_sharpe_cap_storage_mod,
        max_value_gen_imperfect_toll_sharpe_mod,
        max_value_sharpe_cap_mod,
        max_value_gen_collar_sharpe_mod,
        post_max_value_gen_collar_sharpe_mod
    ]

    idx_sharpe_mod = [
        idx_sharpe_mod,
        idx_sharpe_tb_mod,
        idx_sharpe_collar_mod,
        post_idx_sharpe_collar_mod,
        toll_idx_sharpe_collar_mod,
        idx_sharpe_imp_mod,
        idx_sharpe_cap_storage_mod,
        idx_gen_imperfect_toll_sharpe_mod,
        idx_sharpe_cap_mod,
        idx_gen_collar_sharpe_mod,
        post_idx_gen_collar_sharpe_mod
    ]

    # Assemble DataFrame
    max_summary_df = DataFrame(
        Contract = contract_names,
        Max_Sortino_Value = max_sortino_values,
        Max_Sortino_Idx = idx_sortino,
        Max_Sharpe_Value = max_sharpe_values,
        Max_Sharpe_Idx = idx_sharpe,
        Sharpe_Mod_Value = sharpe_mod_values,
        Sharpe_Mod_Idx = idx_sharpe_mod
    )

    CSV.write(joinpath(results_dir, "max_sortino_sharpe_mod_summary.csv"), max_summary_df)

## Financing a storage with a TB contract
    stor_base_cfs = imperfect_qtr_sample
    stor_base_deficit_cfs = tb_qtr_sample_deficit
    fair_val_toll_tb

    merch_disc = 0.5
    merch_cashflows_undisc = tb_qtr_sample_surplus
    merch_cashflows_disc = merch_cashflows_undisc .* merch_disc
    merch_cashflows_zero = merch_cashflows_undisc .* 0
    merch_cahflows_all = tb_qtr_sample_surplus .+ tb_qtr_sample_deficit

    surp_contract = toll_fixed_vol_gearing_merch(pm_dict,stor_S,stor_base_deficit_cfs .* 0 ,tb_qtr_sample .* 0 ,1.0,merch_cashflows_zero,1,"stor")
    surp_merch_full = toll_fixed_vol_gearing_merch(pm_dict,stor_S,stor_base_deficit_cfs,tb_qtr_sample .*0 ,1.0,merch_cashflows_undisc,1,"stor")
    surp_merch_part = toll_fixed_vol_gearing_merch(pm_dict,stor_S,stor_base_deficit_cfs,tb_qtr_sample .*0,1.0,merch_cashflows_disc,1,"stor")
    surp_merch_zero = toll_fixed_vol_gearing_merch(pm_dict,stor_S,stor_base_deficit_cfs,tb_qtr_sample .*0,1.0,merch_cashflows_zero,1,"stor")
 
    price_surp_contract = value.(surp_contract[:price])
    price_surp_contract_relative = price_surp_contract/fair_val_toll_tb
    debt_surp_contract = value.(surp_contract[:debt])
    equity_surp_contract = value.(surp_contract[:equity])
    gearing_surp_contract = debt_surp_contract/(debt_surp_contract+equity_surp_contract)

    price_surp_merch_full = value.(surp_merch_full[:price])
    price_surp_merch_full_relative = price_surp_merch_full/fair_val_toll_tb
    debt_contracted_full = value.(surp_merch_full[:debt])
    equity_contracted_full = value.(surp_merch_full[:equity])
    gearing_contracted_full = debt_contracted_full/(debt_contracted_full+equity_contracted_full)
    debt_merch_full = value.(surp_merch_full[:debt_merch])
    equity_merch_full = value.(surp_merch_full[:equity_merch])
    gearing_merch_full = debt_merch_full/(debt_merch_full+equity_merch_full)
    gearing_total = (debt_merch_full+debt_contracted_full)/(debt_merch_full+debt_contracted_full+equity_merch_full+equity_contracted_full)

    # Prices and gearing for _part
    price_surp_merch_part = value.(surp_merch_part[:price])
    price_surp_merch_part_relative = price_surp_merch_part / fair_val_toll_tb
    debt_contracted_part = value.(surp_merch_part[:debt])
    equity_contracted_part = value.(surp_merch_part[:equity])
    gearing_contracted_part = debt_contracted_part / (debt_contracted_part + equity_contracted_part)
    debt_merch_part = value.(surp_merch_part[:debt_merch])
    equity_merch_part = value.(surp_merch_part[:equity_merch])
    gearing_merch_part = debt_merch_part / (debt_merch_part + equity_merch_part)
    gearing_total_part = (debt_merch_part + debt_contracted_part) /
        (debt_merch_part + debt_contracted_part + equity_merch_part + equity_contracted_part)

    # Prices and gearing for _zero
    price_surp_merch_zero = value.(surp_merch_zero[:price])
    price_surp_merch_zero_relative = price_surp_merch_zero / fair_val_toll_tb
    debt_contracted_zero = value.(surp_merch_zero[:debt])
    equity_contracted_zero = value.(surp_merch_zero[:equity])
    gearing_contracted_zero = debt_contracted_zero / (debt_contracted_zero + equity_contracted_zero)
    debt_merch_zero = value.(surp_merch_zero[:debt_merch])
    equity_merch_zero = value.(surp_merch_zero[:equity_merch])
    gearing_merch_zero = debt_merch_zero / (debt_merch_zero + equity_merch_zero)
    gearing_total_zero = (debt_merch_zero + debt_contracted_zero) /
        (debt_merch_zero + debt_contracted_zero + equity_merch_zero + equity_contracted_zero)



    surp_merch_con = toll_fixed_vol_gearing_merch(pm_dict,stor_S,0.0 .* stor_base_deficit_cfs,0.0 .* tb_qtr_sample,1.0,0.1*merch_cahflows_all,1,"stor")
    termination_status(surp_merch_con)
    
    # Prices and gearing for _con (combined case)
    price_surp_merch_con = value.(surp_merch_con[:price])
    price_surp_merch_con_relative = price_surp_merch_con / fair_val_toll_tb

    debt_contracted_con = value.(surp_merch_con[:debt])
    equity_contracted_con = value.(surp_merch_con[:equity])
    gearing_contracted_con = debt_contracted_con / (debt_contracted_con + equity_contracted_con)
    
    debt_merch_con = value.(surp_merch_con[:debt_merch])
    equity_merch_con = value.(surp_merch_con[:equity_merch])
    gearing_merch_con = debt_merch_con / (debt_merch_con + equity_merch_con)

    gearing_total_con = (debt_merch_con + debt_contracted_con) /
        (debt_merch_con + debt_contracted_con + equity_merch_con + equity_contracted_con)

    # Print outcome summaries
    println("Relative contract price:     $(price_surp_contract_relative)")
    println("Relative merch price (full): $(price_surp_merch_full_relative)")
    println("Relative merch price (part): $(price_surp_merch_part_relative)")
    println("Relative merch price (zero): $(price_surp_merch_zero_relative)")
    println("Relative merch price (con):  $(price_surp_merch_con_relative)")
    println()
    println("Total gearing contract:      $(gearing_surp_contract)")
    println("Total gearing merch full:    $(gearing_total)")
    println("Total gearing merch part:    $(gearing_total_part)")
    println("Total gearing merch zero:    $(gearing_total_zero)")
    println("Total gearing merch con:     $(gearing_total_con)")


## Financing a storage with an virtual imperfect toll


    virt_imperf_stor_base_cfs = imperfect_qtr_sample
    virt_imperf_stor_base_deficit_cfs = stor_imperf_qtr_deficit
    virt_imperf_fair_val_toll_imperf = fair_val_toll_imperfect   

    virt_imperf_merch_disc = 0.5
    virt_imperf_merch_cashflows_undisc = stor_imperf_qtr_surplus
    virt_imperf_merch_cashflows_disc = virt_imperf_merch_cashflows_undisc .* virt_imperf_merch_disc
    virt_imperf_merch_cashflows_zero = virt_imperf_merch_cashflows_undisc .* 0
    virt_imperf_merch_cahflows_all = tb_qtr_sample_surplus .+ tb_qtr_sample_deficit

    virt_imperf_surp_contract = toll_fixed_vol_gearing_merch(
        pm_dict, stor_S,
        virt_imperf_stor_base_deficit_cfs .* 0,
        tb_qtr_sample .* 0,
        1.0, virt_imperf_merch_cashflows_zero .* 0, 1, "stor"
    )

    virt_imperf_surp_merch_full = toll_fixed_vol_gearing_merch(
        pm_dict, stor_S,
        virt_imperf_stor_base_deficit_cfs,
        tb_qtr_sample,
        1.0, virt_imperf_merch_cashflows_undisc, 1, "stor"
    )

    virt_imperf_surp_merch_part = toll_fixed_vol_gearing_merch(
        pm_dict, stor_S,
        virt_imperf_stor_base_deficit_cfs,
        tb_qtr_sample,
        1.0, virt_imperf_merch_cashflows_disc, 1, "stor"
    )

    virt_imperf_surp_merch_zero = toll_fixed_vol_gearing_merch(
        pm_dict, stor_S,
        virt_imperf_stor_base_deficit_cfs,
        tb_qtr_sample,
        1.0, virt_imperf_merch_cashflows_zero, 1, "stor"
    )

    # Contract results
    virt_imperf_price_surp_contract = value.(virt_imperf_surp_contract[:price])
    virt_imperf_price_surp_contract_relative = virt_imperf_price_surp_contract / virt_imperf_fair_val_toll_imperf
    virt_imperf_debt_surp_contract = value.(virt_imperf_surp_contract[:debt])
    virt_imperf_equity_surp_contract = value.(virt_imperf_surp_contract[:equity])
    virt_imperf_gearing_surp_contract = virt_imperf_debt_surp_contract / (virt_imperf_debt_surp_contract + virt_imperf_equity_surp_contract)

    # Merch full results
    virt_imperf_price_surp_merch_full = value.(virt_imperf_surp_merch_full[:price])
    virt_imperf_price_surp_merch_full_relative = virt_imperf_price_surp_merch_full / virt_imperf_fair_val_toll_imperf
    virt_imperf_debt_contracted_full = value.(virt_imperf_surp_merch_full[:debt])
    virt_imperf_equity_contracted_full = value.(virt_imperf_surp_merch_full[:equity])
    virt_imperf_gearing_contracted_full = virt_imperf_debt_contracted_full / (virt_imperf_debt_contracted_full + virt_imperf_equity_contracted_full)
    virt_imperf_debt_merch_full = value.(virt_imperf_surp_merch_full[:debt_merch])
    virt_imperf_equity_merch_full = value.(virt_imperf_surp_merch_full[:equity_merch])
    virt_imperf_gearing_merch_full = virt_imperf_debt_merch_full / (virt_imperf_debt_merch_full + virt_imperf_equity_merch_full)
    virt_imperf_gearing_total = (virt_imperf_debt_merch_full + virt_imperf_debt_contracted_full) /
        (virt_imperf_debt_merch_full + virt_imperf_debt_contracted_full + virt_imperf_equity_merch_full + virt_imperf_equity_contracted_full)

    # Merch part results
    virt_imperf_price_surp_merch_part = value.(virt_imperf_surp_merch_part[:price])
    virt_imperf_price_surp_merch_part_relative = virt_imperf_price_surp_merch_part / virt_imperf_fair_val_toll_imperf
    virt_imperf_debt_contracted_part = value.(virt_imperf_surp_merch_part[:debt])
    virt_imperf_equity_contracted_part = value.(virt_imperf_surp_merch_part[:equity])
    virt_imperf_gearing_contracted_part = virt_imperf_debt_contracted_part / (virt_imperf_debt_contracted_part + virt_imperf_equity_contracted_part)
    virt_imperf_debt_merch_part = value.(virt_imperf_surp_merch_part[:debt_merch])
    virt_imperf_equity_merch_part = value.(virt_imperf_surp_merch_part[:equity_merch])
    virt_imperf_gearing_merch_part = virt_imperf_debt_merch_part / (virt_imperf_debt_merch_part + virt_imperf_equity_merch_part)
    virt_imperf_gearing_total_part = (virt_imperf_debt_merch_part + virt_imperf_debt_contracted_part) /
        (virt_imperf_debt_merch_part + virt_imperf_debt_contracted_part + virt_imperf_equity_merch_part + virt_imperf_equity_contracted_part)

    # Merch zero results
    virt_imperf_price_surp_merch_zero = value.(virt_imperf_surp_merch_zero[:price])
    virt_imperf_price_surp_merch_zero_relative = virt_imperf_price_surp_merch_zero / virt_imperf_fair_val_toll_imperf
    virt_imperf_debt_contracted_zero = value.(virt_imperf_surp_merch_zero[:debt])
    virt_imperf_equity_contracted_zero = value.(virt_imperf_surp_merch_zero[:equity])
    virt_imperf_gearing_contracted_zero = virt_imperf_debt_contracted_zero / (virt_imperf_debt_contracted_zero + virt_imperf_equity_contracted_zero)
    virt_imperf_debt_merch_zero = value.(virt_imperf_surp_merch_zero[:debt_merch])
    virt_imperf_equity_merch_zero = value.(virt_imperf_surp_merch_zero[:equity_merch])
    virt_imperf_gearing_merch_zero = virt_imperf_debt_merch_zero / (virt_imperf_debt_merch_zero + virt_imperf_equity_merch_zero)
    virt_imperf_gearing_total_zero = (virt_imperf_debt_merch_zero + virt_imperf_debt_contracted_zero) /
        (virt_imperf_debt_merch_zero + virt_imperf_debt_contracted_zero + virt_imperf_equity_merch_zero + virt_imperf_equity_contracted_zero)

    # Merch combined case
    virt_imperf_surp_merch_con = toll_fixed_vol_gearing_merch(
        pm_dict, stor_S,
        0.0 .* virt_imperf_stor_base_deficit_cfs,
        0.0 .* tb_qtr_sample,
        1.0, 0.1 * virt_imperf_merch_cahflows_all, 1, "stor"
    )
    termination_status(virt_imperf_surp_merch_con)

    virt_imperf_price_surp_merch_con = value.(virt_imperf_surp_merch_con[:price])
    virt_imperf_price_surp_merch_con_relative = virt_imperf_price_surp_merch_con / virt_imperf_fair_val_toll_imperf

    virt_imperf_debt_contracted_con = value.(virt_imperf_surp_merch_con[:debt])
    virt_imperf_equity_contracted_con = value.(virt_imperf_surp_merch_con[:equity])
    virt_imperf_gearing_contracted_con = virt_imperf_debt_contracted_con / (virt_imperf_debt_contracted_con + virt_imperf_equity_contracted_con)

    virt_imperf_debt_merch_con = value.(virt_imperf_surp_merch_con[:debt_merch])
    virt_imperf_equity_merch_con = value.(virt_imperf_surp_merch_con[:equity_merch])
    virt_imperf_gearing_merch_con = virt_imperf_debt_merch_con / (virt_imperf_debt_merch_con + virt_imperf_equity_merch_con)
    virt_imperf_gearing_total_con = (virt_imperf_debt_merch_con + virt_imperf_debt_contracted_con) /
        (virt_imperf_debt_merch_con + virt_imperf_debt_contracted_con + virt_imperf_equity_merch_con + virt_imperf_equity_contracted_con)

    # Print outcome summaries
    println("Relative contract price:     $(virt_imperf_price_surp_contract_relative)")
    println("Relative merch price (full): $(virt_imperf_price_surp_merch_full_relative)")
    println("Relative merch price (part): $(virt_imperf_price_surp_merch_part_relative)")
    println("Relative merch price (zero): $(virt_imperf_price_surp_merch_zero_relative)")
    println("Relative merch price (con):  $(virt_imperf_price_surp_merch_con_relative)")
    println()
    println("Total gearing contract:      $(virt_imperf_gearing_surp_contract)")
    println("Total gearing merch full:    $(virt_imperf_gearing_total)")
    println("Total gearing merch part:    $(virt_imperf_gearing_total_part)")
    println("Total gearing merch zero:    $(virt_imperf_gearing_total_zero)")
    println("Total gearing merch con:     $(virt_imperf_gearing_total_con)")


## Financing a storage with a virtual perfect toll

    virt_perf_stor_base_cfs = imperfect_qtr_sample
    virt_perf_stor_base_deficit_cfs = stor_perf_qtr_deficit
    virt_perf_fair_val_toll_perf = fair_val_toll_perfect   

    virt_perf_merch_disc = 0.5
    virt_perf_merch_cashflows_undisc = stor_perf_qtr_surplus
    virt_perf_merch_cashflows_disc = virt_perf_merch_cashflows_undisc .* virt_perf_merch_disc
    virt_perf_merch_cashflows_zero = virt_perf_merch_cashflows_undisc .* 0
    virt_perf_merch_cahflows_all = tb_qtr_sample_surplus .+ tb_qtr_sample_deficit

    virt_perf_surp_contract = toll_fixed_vol_gearing_merch(
        pm_dict, stor_S,
        virt_perf_stor_base_deficit_cfs .* 0,
        tb_qtr_sample .* 0,
        1.0, virt_perf_merch_cashflows_zero .* 0, 1, "stor"
    )

    virt_perf_surp_merch_full = toll_fixed_vol_gearing_merch(
        pm_dict, stor_S,
        virt_perf_stor_base_deficit_cfs,
        tb_qtr_sample,
        1.0, virt_perf_merch_cashflows_undisc, 1, "stor"
    )

    virt_perf_surp_merch_part = toll_fixed_vol_gearing_merch(
        pm_dict, stor_S,
        virt_perf_stor_base_deficit_cfs,
        tb_qtr_sample,
        1.0, virt_perf_merch_cashflows_disc, 1, "stor"
    )

    virt_perf_surp_merch_zero = toll_fixed_vol_gearing_merch(
        pm_dict, stor_S,
        virt_perf_stor_base_deficit_cfs,
        tb_qtr_sample,
        1.0, virt_perf_merch_cashflows_zero, 1, "stor"
    )

    # Contract results
    virt_perf_price_surp_contract = value.(virt_perf_surp_contract[:price])
    virt_perf_price_surp_contract_relative = virt_perf_price_surp_contract / virt_perf_fair_val_toll_perf
    virt_perf_debt_surp_contract = value.(virt_perf_surp_contract[:debt])
    virt_perf_equity_surp_contract = value.(virt_perf_surp_contract[:equity])
    virt_perf_gearing_surp_contract = virt_perf_debt_surp_contract / (virt_perf_debt_surp_contract + virt_perf_equity_surp_contract)

    # Merch full results
    virt_perf_price_surp_merch_full = value.(virt_perf_surp_merch_full[:price])
    virt_perf_price_surp_merch_full_relative = virt_perf_price_surp_merch_full / virt_perf_fair_val_toll_perf
    virt_perf_debt_contracted_full = value.(virt_perf_surp_merch_full[:debt])
    virt_perf_equity_contracted_full = value.(virt_perf_surp_merch_full[:equity])
    virt_perf_gearing_contracted_full = virt_perf_debt_contracted_full / (virt_perf_debt_contracted_full + virt_perf_equity_contracted_full)
    virt_perf_debt_merch_full = value.(virt_perf_surp_merch_full[:debt_merch])
    virt_perf_equity_merch_full = value.(virt_perf_surp_merch_full[:equity_merch])
    virt_perf_gearing_merch_full = virt_perf_debt_merch_full / (virt_perf_debt_merch_full + virt_perf_equity_merch_full)
    virt_perf_gearing_total = (virt_perf_debt_merch_full + virt_perf_debt_contracted_full) /
        (virt_perf_debt_merch_full + virt_perf_debt_contracted_full + virt_perf_equity_merch_full + virt_perf_equity_contracted_full)

    # Merch part results
    virt_perf_price_surp_merch_part = value.(virt_perf_surp_merch_part[:price])
    virt_perf_price_surp_merch_part_relative = virt_perf_price_surp_merch_part / virt_perf_fair_val_toll_perf
    virt_perf_debt_contracted_part = value.(virt_perf_surp_merch_part[:debt])
    virt_perf_equity_contracted_part = value.(virt_perf_surp_merch_part[:equity])
    virt_perf_gearing_contracted_part = virt_perf_debt_contracted_part / (virt_perf_debt_contracted_part + virt_perf_equity_contracted_part)
    virt_perf_debt_merch_part = value.(virt_perf_surp_merch_part[:debt_merch])
    virt_perf_equity_merch_part = value.(virt_perf_surp_merch_part[:equity_merch])
    virt_perf_gearing_merch_part = virt_perf_debt_merch_part / (virt_perf_debt_merch_part + virt_perf_equity_merch_part)
    virt_perf_gearing_total_part = (virt_perf_debt_merch_part + virt_perf_debt_contracted_part) /
        (virt_perf_debt_merch_part + virt_perf_debt_contracted_part + virt_perf_equity_merch_part + virt_perf_equity_contracted_part)

    # Merch zero results
    virt_perf_price_surp_merch_zero = value.(virt_perf_surp_merch_zero[:price])
    virt_perf_price_surp_merch_zero_relative = virt_perf_price_surp_merch_zero / virt_perf_fair_val_toll_perf
    virt_perf_debt_contracted_zero = value.(virt_perf_surp_merch_zero[:debt])
    virt_perf_equity_contracted_zero = value.(virt_perf_surp_merch_zero[:equity])
    virt_perf_gearing_contracted_zero = virt_perf_debt_contracted_zero / (virt_perf_debt_contracted_zero + virt_perf_equity_contracted_zero)
    virt_perf_debt_merch_zero = value.(virt_perf_surp_merch_zero[:debt_merch])
    virt_perf_equity_merch_zero = value.(virt_perf_surp_merch_zero[:equity_merch])
    virt_perf_gearing_merch_zero = virt_perf_debt_merch_zero / (virt_perf_debt_merch_zero + virt_perf_equity_merch_zero)
    virt_perf_gearing_total_zero = (virt_perf_debt_merch_zero + virt_perf_debt_contracted_zero) /
        (virt_perf_debt_merch_zero + virt_perf_debt_contracted_zero + virt_perf_equity_merch_zero + virt_perf_equity_contracted_zero)

    # Merch combined case
    virt_perf_surp_merch_con = toll_fixed_vol_gearing_merch(
        pm_dict, stor_S,
        0.0 .* virt_perf_stor_base_deficit_cfs,
        0.0 .* tb_qtr_sample,
        1.0, 0.1 * virt_perf_merch_cahflows_all, 1, "stor"
    )
    termination_status(virt_perf_surp_merch_con)

    virt_perf_price_surp_merch_con = value.(virt_perf_surp_merch_con[:price])
    virt_perf_price_surp_merch_con_relative = virt_perf_price_surp_merch_con / virt_perf_fair_val_toll_perf

    virt_perf_debt_contracted_con = value.(virt_perf_surp_merch_con[:debt])
    virt_perf_equity_contracted_con = value.(virt_perf_surp_merch_con[:equity])
    virt_perf_gearing_contracted_con = virt_perf_debt_contracted_con / (virt_perf_debt_contracted_con + virt_perf_equity_contracted_con)

    virt_perf_debt_merch_con = value.(virt_perf_surp_merch_con[:debt_merch])
    virt_perf_equity_merch_con = value.(virt_perf_surp_merch_con[:equity_merch])
    virt_perf_gearing_merch_con = virt_perf_debt_merch_con / (virt_perf_debt_merch_con + virt_perf_equity_merch_con)
    virt_perf_gearing_total_con = (virt_perf_debt_merch_con + virt_perf_debt_contracted_con) /
        (virt_perf_debt_merch_con + virt_perf_debt_contracted_con + virt_perf_equity_merch_con + virt_perf_equity_contracted_con)

    # Print outcome summaries
    println("Relative contract price:     $(virt_perf_price_surp_contract_relative)")
    println("Relative merch price (full): $(virt_perf_price_surp_merch_full_relative)")
    println("Relative merch price (part): $(virt_perf_price_surp_merch_part_relative)")
    println("Relative merch price (zero): $(virt_perf_price_surp_merch_zero_relative)")
    println("Relative merch price (con):  $(virt_perf_price_surp_merch_con_relative)")
    println()
    println("Total gearing contract:      $(virt_perf_gearing_surp_contract)")
    println("Total gearing merch full:    $(virt_perf_gearing_total)")
    println("Total gearing merch part:    $(virt_perf_gearing_total_part)")
    println("Total gearing merch zero:    $(virt_perf_gearing_total_zero)")
    println("Total gearing merch con:     $(virt_perf_gearing_total_con)")

## Financing storage with a cap

    fair_val_cap_qtr
    fair_val_gen_cap_imperfect

    caps_stor_base_cfs = imperfect_qtr_sample
    caps_stor_base_deficit_cfs = stor_cap_qtr_deficit
    
    
    caps_merch_disc = 0.5
    caps_merch_cashflows_undisc = stor_cap_qtr_surplus
    caps_merch_cashflows_disc = caps_merch_cashflows_undisc .* caps_merch_disc
    caps_merch_cashflows_zero = caps_merch_cashflows_undisc .* 0
    caps_merch_cahflows_all = stor_cap_qtr_deficit .+ stor_cap_qtr_surplus

    caps_surp_contract = toll_fixed_vol_gearing(
        pm_dict, stor_S,
        caps_stor_base_cfs, cap_qtr_sample,
        1.0, 1.0, 1, "stor"
    )

    caps_surp_merch_full = toll_fixed_vol_gearing_merch(
        pm_dict, stor_S,
        caps_stor_base_deficit_cfs, 0 .* cap_qtr_sample,
        1.0, caps_merch_cashflows_undisc, 1, "stor"
    )

    caps_surp_merch_part = toll_fixed_vol_gearing_merch(
        pm_dict, stor_S,
        caps_stor_base_deficit_cfs, 0 .* cap_qtr_sample,
        1.0, caps_merch_cashflows_disc, 1, "stor"
    )

    caps_surp_merch_zero = toll_fixed_vol_gearing_merch(
        pm_dict, stor_S,
        caps_stor_base_deficit_cfs, 0 .* cap_qtr_sample,
        1.0, caps_merch_cashflows_zero, 1, "stor"
    )

    # Contract results
    caps_price_surp_contract = value.(caps_surp_contract[:price])
    caps_price_surp_contract_relative = caps_price_surp_contract / fair_val_gen_cap_imperfect
    caps_debt_surp_contract = value.(caps_surp_contract[:debt])
    caps_equity_surp_contract = value.(caps_surp_contract[:equity])
    caps_gearing_surp_contract = caps_debt_surp_contract / (caps_debt_surp_contract + caps_equity_surp_contract)

    # Merch full results
    caps_price_surp_merch_full = value.(caps_surp_merch_full[:price])
    caps_price_surp_merch_full_relative = caps_price_surp_merch_full / fair_val_gen_cap_imperfect
    caps_debt_contracted_full = value.(caps_surp_merch_full[:debt])
    caps_equity_contracted_full = value.(caps_surp_merch_full[:equity])
    caps_gearing_contracted_full = caps_debt_contracted_full / (caps_debt_contracted_full + caps_equity_contracted_full)
    caps_debt_merch_full = value.(caps_surp_merch_full[:debt_merch])
    caps_equity_merch_full = value.(caps_surp_merch_full[:equity_merch])
    caps_gearing_merch_full = caps_debt_merch_full / (caps_debt_merch_full + caps_equity_merch_full)
    caps_gearing_total = (caps_debt_merch_full + caps_debt_contracted_full) /
        (caps_debt_merch_full + caps_debt_contracted_full + caps_equity_merch_full + caps_equity_contracted_full)

    # Merch part results
    caps_price_surp_merch_part = value.(caps_surp_merch_part[:price])
    caps_price_surp_merch_part_relative = caps_price_surp_merch_part / fair_val_gen_cap_imperfect
    caps_debt_contracted_part = value.(caps_surp_merch_part[:debt])
    caps_equity_contracted_part = value.(caps_surp_merch_part[:equity])
    caps_gearing_contracted_part = caps_debt_contracted_part / (caps_debt_contracted_part + caps_equity_contracted_part)
    caps_debt_merch_part = value.(caps_surp_merch_part[:debt_merch])
    caps_equity_merch_part = value.(caps_surp_merch_part[:equity_merch])
    caps_gearing_merch_part = caps_debt_merch_part / (caps_debt_merch_part + caps_equity_merch_part)
    caps_gearing_total_part = (caps_debt_merch_part + caps_debt_contracted_part) /
        (caps_debt_merch_part + caps_debt_contracted_part + caps_equity_merch_part + caps_equity_contracted_part)

    # Merch zero results
    caps_price_surp_merch_zero = value.(caps_surp_merch_zero[:price])
    caps_price_surp_merch_zero_relative = caps_price_surp_merch_zero / fair_val_gen_cap_imperfect
    caps_debt_contracted_zero = value.(caps_surp_merch_zero[:debt])
    caps_equity_contracted_zero = value.(caps_surp_merch_zero[:equity])
    caps_gearing_contracted_zero = caps_debt_contracted_zero / (caps_debt_contracted_zero + caps_equity_contracted_zero)
    caps_debt_merch_zero = value.(caps_surp_merch_zero[:debt_merch])
    caps_equity_merch_zero = value.(caps_surp_merch_zero[:equity_merch])
    caps_gearing_merch_zero = caps_debt_merch_zero / (caps_debt_merch_zero + caps_equity_merch_zero)
    caps_gearing_total_zero = (caps_debt_merch_zero + caps_debt_contracted_zero) /
        (caps_debt_merch_zero + caps_debt_contracted_zero + caps_equity_merch_zero + caps_equity_contracted_zero)

    # Print outcome summaries
    println("Relative contract price:     $(caps_price_surp_contract_relative)")
    println("Relative merch price (full): $(caps_price_surp_merch_full_relative)")
    println("Relative merch price (part): $(caps_price_surp_merch_part_relative)")
    println("Relative merch price (zero): $(caps_price_surp_merch_zero_relative)")

    println()
    println("Total gearing contract:      $(caps_gearing_surp_contract)")
    println("Total gearing merch full:    $(caps_gearing_total)")
    println("Total gearing merch part:    $(caps_gearing_total_part)")
    println("Total gearing merch zero:    $(caps_gearing_total_zero)")

## Financing a generator with a cap contract

    # Base generation cashflows and deficit adjusted
    gen_base_cfs = gen_imperfect_qtr_sample
    gen_base_basis = gen_imperfect_qtr_sample .- cap_qtr_sample
    gen_base_deficit_cfs = cap_qtr_deficit_sample
    cap_qtr_sample

    density(cap_qtr_deficit_sample .+ cap_qtr_surplus_sample)

    density(gen_base_basis)

    # Fair value for capacity toll
    fair_val_gen_cap_imperfect

    # Merchant discount factor and cashflow variants
    merch_disc = 0.5
    merch_cashflows_undisc = cap_qtr_surplus_sample
    merch_cashflows_disc = merch_cashflows_undisc .* merch_disc
    merch_cashflows_zero = merch_cashflows_undisc .* 0

    # Contract and merchant debt sizing calculations

    #surp_gen_contract = toll_fixed_vol_gearing(pm_dict, gen_S, gen_base_cfs, cap_qtr_sample, 1.0, 1.0, 1, "gen")
    surp_gen_contract = toll_fixed_vol_gearing_merch(pm_dict, gen_S, gen_base_cfs .* 0, cap_qtr_sample.*0, 1.0, merch_cashflows_undisc.*0, 1, "gen")
    surp_gen_merch_full = toll_fixed_vol_gearing_merch(pm_dict, gen_S, gen_base_deficit_cfs, cap_qtr_sample.*0, 1.0, merch_cashflows_undisc, 1, "gen")
    surp_gen_merch_part = toll_fixed_vol_gearing_merch(pm_dict, gen_S, gen_base_deficit_cfs, cap_qtr_sample, 1.0, merch_cashflows_disc, 1, "gen")
    surp_gen_merch_zero = toll_fixed_vol_gearing_merch(pm_dict, gen_S, gen_base_deficit_cfs, cap_qtr_sample, 1.0, merch_cashflows_zero, 1, "gen")

    # Extract prices and gearing for each scenario
    price_surp_gen_contract = value.(surp_gen_contract[:price])
    price_surp_gen_contract_relative = price_surp_gen_contract / fair_val_gen_cap_imperfect
    debt_surp_gen_contract = value.(surp_gen_contract[:debt])
    equity_surp_gen_contract = value.(surp_gen_contract[:equity])
    gearing_surp_gen_contract = debt_surp_gen_contract / (debt_surp_gen_contract + equity_surp_gen_contract)

    price_surp_gen_merch_full = value.(surp_gen_merch_full[:price])
    price_surp_gen_merch_full_relative = price_surp_gen_merch_full / fair_val_gen_cap_imperfect
    debt_contracted_gen_full = value.(surp_gen_merch_full[:debt])
    equity_contracted_gen_full = value.(surp_gen_merch_full[:equity])
    gearing_contracted_gen_full = debt_contracted_gen_full / (debt_contracted_gen_full + equity_contracted_gen_full)
    debt_merch_gen_full = value.(surp_gen_merch_full[:debt_merch])
    equity_merch_gen_full = value.(surp_gen_merch_full[:equity_merch])
    gearing_merch_gen_full = debt_merch_gen_full / (debt_merch_gen_full + equity_merch_gen_full)
    gearing_total_gen = (debt_merch_gen_full + debt_contracted_gen_full) / (debt_merch_gen_full + debt_contracted_gen_full + equity_merch_gen_full + equity_contracted_gen_full)

    price_surp_gen_merch_part = value.(surp_gen_merch_part[:price])
    price_surp_gen_merch_part_relative = price_surp_gen_merch_part / fair_val_gen_cap_imperfect
    debt_contracted_gen_part = value.(surp_gen_merch_part[:debt])
    equity_contracted_gen_part = value.(surp_gen_merch_part[:equity])
    gearing_contracted_gen_part = debt_contracted_gen_part / (debt_contracted_gen_part + equity_contracted_gen_part)
    debt_merch_gen_part = value.(surp_gen_merch_part[:debt_merch])
    equity_merch_gen_part = value.(surp_gen_merch_part[:equity_merch])
    gearing_merch_gen_part = debt_merch_gen_part / (debt_merch_gen_part + equity_merch_gen_part)
    gearing_total_gen_part = (debt_merch_gen_part + debt_contracted_gen_part) / (debt_merch_gen_part + debt_contracted_gen_part + equity_merch_gen_part + equity_contracted_gen_part)

    price_surp_gen_merch_zero = value.(surp_gen_merch_zero[:price])
    price_surp_gen_merch_zero_relative = price_surp_gen_merch_zero / fair_val_gen_cap_imperfect
    debt_contracted_gen_zero = value.(surp_gen_merch_zero[:debt])
    equity_contracted_gen_zero = value.(surp_gen_merch_zero[:equity])
    gearing_contracted_gen_zero = debt_contracted_gen_zero / (debt_contracted_gen_zero + equity_contracted_gen_zero)
    debt_merch_gen_zero = value.(surp_gen_merch_zero[:debt_merch])
    equity_merch_gen_zero = value.(surp_gen_merch_zero[:equity_merch])
    gearing_merch_gen_zero = debt_merch_gen_zero / (debt_merch_gen_zero + equity_merch_gen_zero)
    gearing_total_gen_zero = (debt_merch_gen_zero + debt_contracted_gen_zero) / (debt_merch_gen_zero + debt_contracted_gen_zero + equity_merch_gen_zero + equity_contracted_gen_zero)

    # Print outcome summaries for gen cap contract
    println("Relative gen cap contract price:      $(price_surp_gen_contract_relative)")
    println("Relative gen cap merch price (full): $(price_surp_gen_merch_full_relative)")
    println("Relative gen cap merch price (part): $(price_surp_gen_merch_part_relative)")
    println("Relative gen cap merch price (zero): $(price_surp_gen_merch_zero_relative)")
    println()
    println("Total gen cap gearing contract:       $(gearing_surp_gen_contract)")
    println("Total gen cap gearing merch full:     $(gearing_total_gen)")
    println("Total gen cap gearing merch part:     $(gearing_total_gen_part)")
    println("Total gen cap gearing merch zero:     $(gearing_total_gen_zero)")

    gen_results_df = DataFrame(
        scenario = [
            "contract",
            "merch_full",
            "merch_part",
            "merch_zero"
        ],
        relative_price = [
            price_surp_gen_contract_relative,
            price_surp_gen_merch_full_relative,
            price_surp_gen_merch_part_relative,
            price_surp_gen_merch_zero_relative
        ],
        total_gearing = [
            gearing_surp_gen_contract,
            gearing_total_gen,
            gearing_total_gen_part,
            gearing_total_gen_zero
        ]
    )


    CSV.write(joinpath(results_dir,"gen_financing_scenario_key_results.csv"), gen_results_df)


## Financing: finding minimum storage and gen collar floor## Finance generator with imperf virtual toll

    # Base generation cashflows and deficit adjusted
    virt_imperf_gen_base_cfs = gen_imperfect_qtr_sample
    virt_imperf_gen_base_basis = gen_imperf_qtr_surplus .+ gen_imperf_qtr_deficit  #gen_imperfect_qtr_sample .- cap_qtr_sample
    virt_imperf_gen_base_deficit_cfs = gen_imperf_qtr_deficit
    cap_qtr_sample


    # Fair value for imperfect toll
    virt_imperf_fair_val_gen_cap = fair_val_gen_toll_imperfect

    # Merchant discount factor and cashflow variants
    virt_imperf_merch_disc = 0.5
    virt_imperf_merch_cashflows_undisc = gen_imperf_qtr_surplus
    virt_imperf_merch_cashflows_disc = virt_imperf_merch_cashflows_undisc .* virt_imperf_merch_disc
    virt_imperf_merch_cashflows_zero = virt_imperf_merch_cashflows_undisc .* 0

    # Contract and merchant debt sizing calculations
    virt_imperf_surp_gen_contract = toll_fixed_vol_gearing_merch(
        pm_dict, gen_S,
        virt_imperf_gen_base_basis .* 0,
        cap_qtr_sample,
        1.0, virt_imperf_merch_cashflows_zero, 1, "gen"
    )

    virt_imperf_surp_gen_merch_full = toll_fixed_vol_gearing_merch(
        pm_dict, gen_S,
        virt_imperf_gen_base_deficit_cfs,
        cap_qtr_sample,
        1.0, virt_imperf_merch_cashflows_undisc, 1, "gen"
    )

    virt_imperf_surp_gen_merch_part = toll_fixed_vol_gearing_merch(
        pm_dict, gen_S,
        virt_imperf_gen_base_deficit_cfs,
        cap_qtr_sample,
        1.0, virt_imperf_merch_cashflows_disc, 1, "gen"
    )

    virt_imperf_surp_gen_merch_zero = toll_fixed_vol_gearing_merch(
        pm_dict, gen_S,
        virt_imperf_gen_base_deficit_cfs,
        cap_qtr_sample,
        1.0, virt_imperf_merch_cashflows_zero, 1, "gen"
    )

    # Extract prices and gearing for each scenario
    virt_imperf_price_surp_gen_contract = value.(virt_imperf_surp_gen_contract[:price])
    virt_imperf_price_surp_gen_contract_relative = virt_imperf_price_surp_gen_contract / fair_val_gen_toll_imperfect
    virt_imperf_debt_surp_gen_contract = value.(virt_imperf_surp_gen_contract[:debt])
    virt_imperf_equity_surp_gen_contract = value.(virt_imperf_surp_gen_contract[:equity])
    virt_imperf_gearing_surp_gen_contract = virt_imperf_debt_surp_gen_contract / (virt_imperf_debt_surp_gen_contract + virt_imperf_equity_surp_gen_contract)

    # Merch full results
    virt_imperf_price_surp_gen_merch_full = value.(virt_imperf_surp_gen_merch_full[:price])
    virt_imperf_price_surp_gen_merch_full_relative = virt_imperf_price_surp_gen_merch_full / fair_val_gen_toll_imperfect
    virt_imperf_debt_contracted_gen_full = value.(virt_imperf_surp_gen_merch_full[:debt])
    virt_imperf_equity_contracted_gen_full = value.(virt_imperf_surp_gen_merch_full[:equity])
    virt_imperf_gearing_contracted_gen_full = virt_imperf_debt_contracted_gen_full / (virt_imperf_debt_contracted_gen_full + virt_imperf_equity_contracted_gen_full)
    virt_imperf_debt_merch_gen_full = value.(virt_imperf_surp_gen_merch_full[:debt_merch])
    virt_imperf_equity_merch_gen_full = value.(virt_imperf_surp_gen_merch_full[:equity_merch])
    virt_imperf_gearing_merch_gen_full = virt_imperf_debt_merch_gen_full / (virt_imperf_debt_merch_gen_full + virt_imperf_equity_merch_gen_full)
    virt_imperf_gearing_total_gen = (virt_imperf_debt_merch_gen_full + virt_imperf_debt_contracted_gen_full) /
        (virt_imperf_debt_merch_gen_full + virt_imperf_debt_contracted_gen_full + virt_imperf_equity_merch_gen_full + virt_imperf_equity_contracted_gen_full)

    # Merch part results
    virt_imperf_price_surp_gen_merch_part = value.(virt_imperf_surp_gen_merch_part[:price])
    virt_imperf_price_surp_gen_merch_part_relative = virt_imperf_price_surp_gen_merch_part / fair_val_gen_toll_imperfect
    virt_imperf_debt_contracted_gen_part = value.(virt_imperf_surp_gen_merch_part[:debt])
    virt_imperf_equity_contracted_gen_part = value.(virt_imperf_surp_gen_merch_part[:equity])
    virt_imperf_gearing_contracted_gen_part = virt_imperf_debt_contracted_gen_part / (virt_imperf_debt_contracted_gen_part + virt_imperf_equity_contracted_gen_part)
    virt_imperf_debt_merch_gen_part = value.(virt_imperf_surp_gen_merch_part[:debt_merch])
    virt_imperf_equity_merch_gen_part = value.(virt_imperf_surp_gen_merch_part[:equity_merch])
    virt_imperf_gearing_merch_gen_part = virt_imperf_debt_merch_gen_part / (virt_imperf_debt_merch_gen_part + virt_imperf_equity_merch_gen_part)
    virt_imperf_gearing_total_gen_part = (virt_imperf_debt_merch_gen_part + virt_imperf_debt_contracted_gen_part) /
        (virt_imperf_debt_merch_gen_part + virt_imperf_debt_contracted_gen_part + virt_imperf_equity_merch_gen_part + virt_imperf_equity_contracted_gen_part)

    # Merch zero results
    virt_imperf_price_surp_gen_merch_zero = value.(virt_imperf_surp_gen_merch_zero[:price])
    virt_imperf_price_surp_gen_merch_zero_relative = virt_imperf_price_surp_gen_merch_zero / fair_val_gen_toll_imperfect
    virt_imperf_debt_contracted_gen_zero = value.(virt_imperf_surp_gen_merch_zero[:debt])
    virt_imperf_equity_contracted_gen_zero = value.(virt_imperf_surp_gen_merch_zero[:equity])
    virt_imperf_gearing_contracted_gen_zero = virt_imperf_debt_contracted_gen_zero / (virt_imperf_debt_contracted_gen_zero + virt_imperf_equity_contracted_gen_zero)
    virt_imperf_debt_merch_gen_zero = value.(virt_imperf_surp_gen_merch_zero[:debt_merch])
    virt_imperf_equity_merch_gen_zero = value.(virt_imperf_surp_gen_merch_zero[:equity_merch])
    virt_imperf_gearing_merch_gen_zero = virt_imperf_debt_merch_gen_zero / (virt_imperf_debt_merch_gen_zero + virt_imperf_equity_merch_gen_zero)
    virt_imperf_gearing_total_gen_zero = (virt_imperf_debt_merch_gen_zero + virt_imperf_debt_contracted_gen_zero) /
        (virt_imperf_debt_merch_gen_zero + virt_imperf_debt_contracted_gen_zero + virt_imperf_equity_merch_gen_zero + virt_imperf_equity_contracted_gen_zero)

    # Print outcome summaries for imperfect gen cap toll
    println("Relative gen cap contract price:      $(virt_imperf_price_surp_gen_contract_relative)")
    println("Relative gen cap merch price (full): $(virt_imperf_price_surp_gen_merch_full_relative)")
    println("Relative gen cap merch price (part): $(virt_imperf_price_surp_gen_merch_part_relative)")
    println("Relative gen cap merch price (zero): $(virt_imperf_price_surp_gen_merch_zero_relative)")
    println()
    println("Total gen cap gearing contract:       $(virt_imperf_gearing_surp_gen_contract)")
    println("Total gen cap gearing merch full:     $(virt_imperf_gearing_total_gen)")
    println("Total gen cap gearing merch part:     $(virt_imperf_gearing_total_gen_part)")
    println("Total gen cap gearing merch zero:     $(virt_imperf_gearing_total_gen_zero)")

    # Results dataframe
    virt_imperf_gen_results_df = DataFrame(
        scenario = [
            "contract",
            "merch_full",
            "merch_part",
            "merch_zero"
        ],
        relative_price = [
            virt_imperf_price_surp_gen_contract_relative,
            virt_imperf_price_surp_gen_merch_full_relative,
            virt_imperf_price_surp_gen_merch_part_relative,
            virt_imperf_price_surp_gen_merch_zero_relative
        ],
        total_gearing = [
            virt_imperf_gearing_surp_gen_contract,
            virt_imperf_gearing_total_gen,
            virt_imperf_gearing_total_gen_part,
            virt_imperf_gearing_total_gen_zero
        ]
    )

    CSV.write(joinpath(results_dir,"virt_imperf_gen_financing_scenario_key_results.csv"), virt_imperf_gen_results_df)



## Financing a storage and gen with a collar

    gen_res_collar = toll_fixed_vol_gearing_collar(pm_dict,gen_S,gen_imperfect_qtr_sample,gen_collar_fv_cf,1.0,0.0,1,"gen")
    gen_price_col = value.(gen_res_collar[:price])
    gen_floor_thres
    gen_debt_coll = value.(gen_res_collar[:debt])
    gen_equity_coll = value.(gen_res_collar[:equity])
    gen_gear_coll = gen_debt_coll/(gen_debt_coll+gen_equity_coll) 

    gen_rel_price_col = gen_price_col/gen_floor_thres


    stor_res_collar = toll_fixed_vol_gearing_collar(pm_dict,stor_S,imperfect_qtr_sample,collar_fv_cf,1.0,0.0,1,"stor")
    stor_price_col = value.(stor_res_collar[:price])
    stor_debt_coll = value.(stor_res_collar[:debt])
    stor_equity_coll = value.(stor_res_collar[:equity])
    stor_gear_coll = stor_debt_coll/(stor_debt_coll+stor_equity_coll) 

    stor_rel_price_col = stor_price_col/floor_thres


## Save all in DB

    using DataFrames, CSV

    results_df = DataFrame(
        scenario = String[],
        contract_type = String[],
        relative_price = Float64[],
        total_gearing = Float64[]
    )

    # Storage with TB contract
    push!(results_df, (
        scenario="contract", contract_type="storage_tb", relative_price=price_surp_contract_relative, total_gearing=gearing_surp_contract
    ))
    push!(results_df, (
        scenario="merch_full", contract_type="storage_tb", relative_price=price_surp_merch_full_relative, total_gearing=gearing_total
    ))
    push!(results_df, (
        scenario="merch_part", contract_type="storage_tb", relative_price=price_surp_merch_part_relative, total_gearing=gearing_total_part
    ))
    push!(results_df, (
        scenario="merch_zero", contract_type="storage_tb", relative_price=price_surp_merch_zero_relative, total_gearing=gearing_total_zero
    ))
    push!(results_df, (
        scenario="merch_con", contract_type="storage_tb", relative_price=price_surp_merch_con_relative, total_gearing=gearing_total_con
    ))

    # Storage with virtual imperfect toll
    push!(results_df, (
        scenario="contract", contract_type="storage_virtual_imperfect", relative_price=virt_imperf_price_surp_contract_relative, total_gearing=virt_imperf_gearing_surp_contract
    ))
    push!(results_df, (
        scenario="merch_full", contract_type="storage_virtual_imperfect", relative_price=virt_imperf_price_surp_merch_full_relative, total_gearing=virt_imperf_gearing_total
    ))
    push!(results_df, (
        scenario="merch_part", contract_type="storage_virtual_imperfect", relative_price=virt_imperf_price_surp_merch_part_relative, total_gearing=virt_imperf_gearing_total_part
    ))
    push!(results_df, (
        scenario="merch_zero", contract_type="storage_virtual_imperfect", relative_price=virt_imperf_price_surp_merch_zero_relative, total_gearing=virt_imperf_gearing_total_zero
    ))
    push!(results_df, (
        scenario="merch_con", contract_type="storage_virtual_imperfect", relative_price=virt_imperf_price_surp_merch_con_relative, total_gearing=virt_imperf_gearing_total_con
    ))

    # Storage with virtual perfect toll
    push!(results_df, (
        scenario="contract", contract_type="storage_virtual_perfect", relative_price=virt_perf_price_surp_contract_relative, total_gearing=virt_perf_gearing_surp_contract
    ))
    push!(results_df, (
        scenario="merch_full", contract_type="storage_virtual_perfect", relative_price=virt_perf_price_surp_merch_full_relative, total_gearing=virt_perf_gearing_total
    ))
    push!(results_df, (
        scenario="merch_part", contract_type="storage_virtual_perfect", relative_price=virt_perf_price_surp_merch_part_relative, total_gearing=virt_perf_gearing_total_part
    ))
    push!(results_df, (
        scenario="merch_zero", contract_type="storage_virtual_perfect", relative_price=virt_perf_price_surp_merch_zero_relative, total_gearing=virt_perf_gearing_total_zero
    ))
    push!(results_df, (
        scenario="merch_con", contract_type="storage_virtual_perfect", relative_price=virt_perf_price_surp_merch_con_relative, total_gearing=virt_perf_gearing_total_con
    ))

    # Storage with cap contract
    push!(results_df, (
        scenario="contract", contract_type="storage_cap", relative_price=caps_price_surp_contract_relative, total_gearing=caps_gearing_surp_contract
    ))
    push!(results_df, (
        scenario="merch_full", contract_type="storage_cap", relative_price=caps_price_surp_merch_full_relative, total_gearing=caps_gearing_total
    ))
    push!(results_df, (
        scenario="merch_part", contract_type="storage_cap", relative_price=caps_price_surp_merch_part_relative, total_gearing=caps_gearing_total_part
    ))
    push!(results_df, (
        scenario="merch_zero", contract_type="storage_cap", relative_price=caps_price_surp_merch_zero_relative, total_gearing=caps_gearing_total_zero
    ))

    # Generator with cap contract
    push!(results_df, (
        scenario="contract", contract_type="generator_cap", relative_price=price_surp_gen_contract_relative, total_gearing=gearing_surp_gen_contract
    ))
    push!(results_df, (
        scenario="merch_full", contract_type="generator_cap", relative_price=price_surp_gen_merch_full_relative, total_gearing=gearing_total_gen
    ))
    push!(results_df, (
        scenario="merch_part", contract_type="generator_cap", relative_price=price_surp_gen_merch_part_relative, total_gearing=gearing_total_gen_part
    ))
    push!(results_df, (
        scenario="merch_zero", contract_type="generator_cap", relative_price=price_surp_gen_merch_zero_relative, total_gearing=gearing_total_gen_zero
    ))

    # Generator with virtual imperfect toll
    push!(results_df, (
        scenario="contract", contract_type="generator_virtual_imperfect", relative_price=virt_imperf_price_surp_gen_contract_relative, total_gearing=virt_imperf_gearing_surp_gen_contract
    ))
    push!(results_df, (
        scenario="merch_full", contract_type="generator_virtual_imperfect", relative_price=virt_imperf_price_surp_gen_merch_full_relative, total_gearing=virt_imperf_gearing_total_gen
    ))
    push!(results_df, (
        scenario="merch_part", contract_type="generator_virtual_imperfect", relative_price=virt_imperf_price_surp_gen_merch_part_relative, total_gearing=virt_imperf_gearing_total_gen_part
    ))
    push!(results_df, (
        scenario="merch_zero", contract_type="generator_virtual_imperfect", relative_price=virt_imperf_price_surp_gen_merch_zero_relative, total_gearing=virt_imperf_gearing_total_gen_zero
    ))

    # Save dataframe to CSV
    CSV.write(joinpath(results_dir,"all_financing_scenario_key_results.csv"), results_df)

### Recontract graph

    idx_sort_tb
    idx_sharpe_tb


## Financing: finding minimum storage collar floor

    floor_rev_share = 0.9
    cap_rev_share = 0.5

    min_coll_model = toll_fixed_vol_minprice_collar(pm_dict,stor_S,imperfect_qtr_sample,perfect_qtr_sample,floor_rev_share,cap_rev_share,0,"stor")
    
    cap_thres = value.(min_coll_model[:cap_thres])
    floor_thres = value.(min_coll_model[:floor_thres])
    gross_margin = value.(min_coll_model[:wh_gross_margin])
    deriv_net = value.(min_coll_model[:deriv_net])
    
    equity = value.(min_coll_model[:equity])
    debt = value.(min_coll_model[:debt])
    gearing = debt / (debt+equity)
   
    # extract keys and values
    keys_vec   = collect(keys(stor_p_sample))
    values_vec = collect(values(stor_p_sample))

    # index of closest cap and floor financing value
    idx_cap = argmin(abs.(values_vec .- cap_thres))
    idx_floor = argmin(abs.(values_vec .- floor_thres))

    closest_key_cap   = keys_vec[idx_cap]
    closest_value_cap = values_vec[idx_cap]

    closest_key_floor   = keys_vec[idx_floor]
    closest_value_floor = values_vec[idx_floor]

    # Floor is fixed, what is the cap risk neutral value
    
    floor_thres = stor_p_sample[closest_key_floor]
    floor_share_proj = floor_rev_share

    floor_fv = fv_collar(imperfect_qtr_sample, floor_thres, floor_share_proj, "floor")
    floor_fv_value = price_multiple * floor_fv[1]

    # Search over cap percentiles
    stor_results = SortedDict()

    for p in cap_percentiles
        cap_thres = stor_p_sample[p]
        cap_share_proj = 0.5

        cap_fv = fv_collar(imperfect_qtr_sample, cap_thres, cap_share_proj, "cap")
        cap_fv_value = price_multiple * cap_fv[1]

        collar_val = cap_fv_value - floor_fv_value
        stor_results[p] = collar_val
    end

    # Find percentile closest to zero
    stor_best_p = argmin(p -> abs(stor_results[p]), keys(stor_results))
    stor_best_value = stor_results[stor_best_p]
    stor_cap_thres_set = stor_p_sample[stor_best_p]
    cap_thres_rn = stor_cap_thres_set

    # Find valuation at financing percetile 
    stor_financing_val = stor_results[closest_key_cap]
    
    disc_r = 0.05
    disc_q = disc_r/4 
    per_ann = 10
    per_qtr = per_ann*4  
    collar_fv_value_MW = stor_financing_val / disc_q * (1- ((1+disc_q)^(-per_qtr))  )
    collar_fv_perq_cap = stor_financing_val *250
    collar_fv_value_cap = collar_fv_value_MW *250
    
    cap_thres_250 = cap_thres*250
    floor_thres_250 = floor_thres*250
    cap_thres_rn_250 = cap_thres_rn*250

    println("Gearing: $(round((gearing*100),digits=1)) %")

    println("Storage floor threshold: p$floor_thres_250")
    println("Storage cap threshold: p$cap_thres_250")
    println("Storage cap risk neutral threshold: p$cap_thres_rn_250")

    println("Storage floor percentile: p$closest_key_floor")
    println("Storage cap percentile: p$closest_key_cap")
    println("Storage cap percentile - risk netural: p$stor_best_p")

    println("Storage collar per MW per qtr (financing)≈ ", stor_financing_val)
    println("Storage collar per MW per qtr (risk-neutral)≈ ", stor_best_value)

    println("Storage collar per MW valuation (financing)≈ ", collar_fv_value_MW)
    println("Storage collar total valuation (financing)≈ ", collar_fv_value_cap)

    using DataFrames
    using CSV
    using Printf

    # Create a DataFrame with results
    results_df = DataFrame(
        Metric = [
            "Gearing (%)",
            "Storage floor threshold",
            "Storage cap threshold",
            "Storage cap risk neutral threshold",
            "Storage floor percentile",
            "Storage cap percentile",
            "Storage cap percentile - risk neutral",
            "Storage collar per MW per qtr (financing)",
            "Storage collar per MW per qtr (risk-neutral)",
            "Storage collar per MW valuation (financing)",
            "Storage collar total valuation (financing)"
        ],
        Value = [
            round(gearing * 100, digits=1),
            floor_thres_250,
            cap_thres_250,
            cap_thres_rn_250,
            closest_key_floor,
            closest_key_cap,
            stor_best_p,
            stor_financing_val,
            stor_best_value,
            collar_fv_value_MW,
            collar_fv_value_cap
        ]
    )

    # Save to CSV
    CSV.write(joinpath(results_dir, "storage_collar_results.csv"), results_df)

    println("Results saved to $(joinpath(results_dir, "storage_collar_results.csv"))")

    p_cap_floor = histogram(
            imperfect_qtr_sample./1e6.*250, 
            label="Gross profits", 
            xlabel="Gross profits, qtrly (\$m)", 
            ylabel="Frequency", 
            legend=:topright, 
            alpha=0.7, 
            fontfamily="Computer Modern",
            color = :lightblue,
            bins=20
            #alpha = 0.5,
            #ylim =[0,0.25],
            #xlim = [-50,40] 
        )  


            
    # Vertical line at 33.3
    vline!(
        [floor_thres_250/1e6],
        color = :black,
        linewidth = 2,
        label = "min floor threshold (financing) – P$closest_key_floor"
    )

      
    # Vertical line at 33.3
    vline!(
        [cap_thres_250/1e6],
        color = :green,
        linewidth = 2,
        label = "min cap threshold (financing) - P100"
    )


          
    # Vertical line at 33.3
    vline!(
        [cap_thres_rn_250/1e6],
        color = :red,
        linewidth = 2,
        label = "risk-neutral cap threshold - P$stor_best_p"
    )

    
    savefig(p_cap_floor, joinpath(results_dir, "histogram_with_thresholds_8hr.png"))


    p_cap_floor_counterparty = histogram(
            -deriv_net./1e6.*250, 
            label="Counterparty cashflows", 
            xlabel="Counterparty cashflows, qtrly (\$m)", 
            ylabel="Frequency", 
            legend=:topleft, 
            alpha=0.2, 
            fontfamily="Computer Modern",
            #color = :lightgreen,
            bins=20
            #alpha = 0.5,
            #ylim =[0,0.25],
            #xlim = [-50,40] 
        )  

        cap_fv = fv_collar(imperfect_qtr_sample, cap_thres_rn, cap_share_proj, "cap")
        cap_fv_flows = price_multiple * cap_fv[2]*250

        floor_fv = fv_collar(imperfect_qtr_sample, floor_thres, floor_share_proj, "floor")
        floor_fv_flows = floor_fv[2]*250

        total_flows =  cap_fv_flows .- floor_fv_flows  

        histogram!(
            total_flows./1e6, 
            label="Counterparty cashflows", 
            xlabel="Counterparty cashflows, qtrly (\$m)", 
            ylabel="Frequency", 
            legend=:topleft, 
            alpha=0.8, 
            fontfamily="Computer Modern",
            #color = :lightblue,
            bins=40
            #alpha = 0.5,
            #ylim =[0,0.25],
            #xlim = [-50,40] 
        )

        savefig(p_cap_floor_counterparty, joinpath(results_dir, "counterparty_histogram_with_thresholds_8hr.png"))


## Financing: finding minimum gen FERM sharing

    floor_rev_share = 0.9
    cap_rev_share = 0.5

    min_coll_model = toll_fixed_vol_minprice_ferm(pm_dict,gen_S,gen_imperfect_qtr_sample,gen_perfect_qtr_sample,floor_rev_share,cap_rev_share,0,"gen")
    
    cap_thres = value.(min_coll_model[:cap_thres])
    floor_thres = value.(min_coll_model[:floor_thres])
    gross_margin = value.(min_coll_model[:wh_gross_margin])
    
    equity = value.(min_coll_model[:equity])
    debt = value.(min_coll_model[:debt])
    gearing = debt / (debt+equity)
   
    # extract keys and values
    keys_vec   = collect(keys(gen_p_sample))
    values_vec = collect(values(gen_p_sample))

    # index of closest cap and floor financing value
    idx_cap = argmin(abs.(values_vec .- cap_thres))
    idx_floor = argmin(abs.(values_vec .- floor_thres))

    closest_key_cap   = keys_vec[idx_cap]
    closest_value_cap = values_vec[idx_cap]

    closest_key_floor   = keys_vec[idx_floor]
    closest_value_floor = values_vec[idx_floor]

    # Floor and cap is fixed, what is the collar value
    
    floor_share_proj = floor_rev_share

    floor_fv = fv_collar(gen_imperfect_qtr_sample, floor_thres, floor_share_proj, "floor")
    floor_fv_value = price_multiple * floor_fv[1]

    cap_fv = fv_collar(gen_imperfect_qtr_sample, cap_thres, cap_share_proj, "cap")
    cap_fv_value = price_multiple * cap_fv[1]

    collar_val = cap_fv_value - floor_fv_value

    disc_r = 0.05
    disc_q = disc_r/4 
    per_ann = 10
    per_qtr = per_ann*4  
    collar_fv_value_MW = collar_val / disc_q * (1- ((1+disc_r)^(-per_qtr))  )
    collar_fv_value_cap = collar_fv_value_MW *250
    
    cap_thres_250 = cap_thres*250
    floor_thres_250 = floor_thres*250

    # Find risk-neutral value: Search over cap percentiles

    gen_results = SortedDict()

    for p in cap_percentiles
        floor_thres = gen_p_sample[p]
        cap_thres = gen_p_sample[p]
        cap_share_proj = 0.5

        cap_fv = fv_collar(gen_imperfect_qtr_sample, cap_thres, cap_share_proj, "cap")
        cap_fv_value = price_multiple * cap_fv[1]

        floor_fv = fv_collar(gen_imperfect_qtr_sample, floor_thres, floor_share_proj, "floor")
        floor_fv_value = price_multiple * floor_fv[1]

        collar_val = cap_fv_value - floor_fv_value
        gen_results[p] = collar_val
    end

    gen_best_p = argmin(p -> abs(gen_results[p]), keys(gen_results))
    gen_best_value = gen_results[gen_best_p]
    gen_cap_thres_set = gen_p_sample[gen_best_p]
    gen_cap_thres_rn_250 = gen_cap_thres_set * 250

    gen_risk_neutral = gen_best_value / disc_q * (1- ((1+disc_r)^(-per_qtr))  )
    gen_risk_neutral_250 = gen_risk_neutral *250

    println("Gearing: $(round((gearing*100),digits=1)) %")

    println("Gen floor threshold: p$floor_thres_250")
    println("Gen cap threshold: p$cap_thres_250")
    println("Gen threshold - risk neutral: p$gen_cap_thres_rn_250")
    
    println("Gen floor percentile: p$closest_key_floor")
    println("Gen cap percentile: p$closest_key_cap")
    println("Gen threshold percentile - risk neutral: p$gen_best_p")
    
    println("Gen collar per MW per qtr (financing)≈ ", collar_val)

    println("Gen collar per MW valuation (financing)≈ ", collar_fv_value_MW)
    println("Gen collar total valuation (financing)≈ ", collar_fv_value_cap)

    println("Gen collar total valuation (risk-neutral)≈ ", gen_risk_neutral_250)

    p_ferm = histogram(
            gen_imperfect_qtr_sample./1e6.*250, 
            label="Gross margin", 
            xlabel="Gross margin, qtrly (\$m)", 
            ylabel="Frequency", 
            legend=:topright, 
            alpha=0.7, 
            fontfamily="Computer Modern",
            color = :lightblue,
            bins=20
            #alpha = 0.5,
            #ylim =[0,0.25],
            #xlim = [-50,40] 
        )  


            
    # Vertical line at 33.3
    vline!(
        [floor_thres_250/1e6],
        color = :black,
        linewidth = 2,
        label = "min threshold (financing) – P66"
    )

          
    # Vertical line at 33.3
    vline!(
        [gen_cap_thres_rn_250/1e6],
        color = :red,
        linewidth = 2,
        label = "risk-neutral threshold - P51"
    )


    savefig(p_ferm, joinpath(results_dir, "gen_histogram_with_thresholds.png"))




    

    

### end