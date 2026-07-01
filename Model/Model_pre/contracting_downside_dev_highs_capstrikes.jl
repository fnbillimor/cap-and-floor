solver = "HiGHS"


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

## Load files
    if solver == "Gurobi"
        include("functions_mod.jl")
    elseif solver == "HiGHS"
        include("functions_mod_highs.jl")
    end
    include("load_data.jl")
    include("load_dicts_stor.jl")


## General directories and parameters

    base_ops_dir = "./recontract/ops/base/SA/2_hr_base/"
    results_dir = "./recontract/results/SA/2_hr_base/100_cap/"
    
    # Ensure the results directory exists
    isdir(base_ops_dir) || mkpath(base_ops_dir)
    isdir(results_dir) || mkpath(results_dir)

    price_choice
    #t_index = 1
    horizon = "week"
    scaling_factor_cost = 1e6

## Storage parameters

    x_factor = 1.00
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

    gen_x_factor = 1.0
    gen_x_factor_perfect = 0.0

    gen_junk_bid_pct = Dict{Any, Any}()
    gen_junk_bid_pct["ch"] = 0.0
    gen_junk_bid_pct["dch"] = 0.0
    gen_junk_bid_pct["reg"] = 0.95
    gen_junk_bid_pct["cont"] = 0.95

    gen_junk_bid_perf_pct = Dict{Any, Any}()
    gen_junk_bid_perf_pct["ch"] = 0.0
    gen_junk_bid_perf_pct["dch"] = 0.0
    gen_junk_bid_perf_pct["reg"] = 0.95
    gen_junk_bid_perf_pct["cont"] = 0.95

## Resource selection

    stor_S = 2 

    gen_S = 1

## Storage dispatch imperfect and perfect

    imperf_res = full_storage_dispatch_imperfect(pm_dict, stor_S, horizon, junk_bid_pct,x_factor)
    perf_res = full_storage_dispatch_imperfect(pm_dict, stor_S, horizon, junk_bid_perf_pct,x_factor_perfect)

    imperf_qtr_cf = imperf_res["quarterly_agg"]
    perf_qtr_cf = perf_res["quarterly_agg"]

    imperf_mth_cf = imperf_res["monthly_agg"]
    perf_mth_cf = perf_res["monthly_agg"]   

    imperf_mth_cf_x = imperf_res["monthly_agg_x"]
    perf_mth_cf_x = perf_res["monthly_agg_x"]   


## Save Storage dispatch as CSV    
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

    
## Generation dispatch imperfect and perfect

    imperf_res_gen = full_gen_dispatch_imperfect(pm_dict, gen_S, horizon, gen_junk_bid_pct,gen_x_factor) 
    perf_res_gen =   full_gen_dispatch_imperfect(pm_dict, gen_S, horizon, gen_junk_bid_perf_pct,gen_x_factor_perfect)

    gen_imperf_qtr_cf = imperf_res_gen["quarterly_agg"]
    gen_perf_qtr_cf = perf_res_gen["quarterly_agg"]

    gen_imperf_mth_cf = imperf_res_gen["monthly_agg"]
    gen_perf_mth_cf = perf_res_gen["monthly_agg"]

    gen_imperf_mth_cf_x = imperf_res_gen["monthly_agg_x"]
    gen_perf_mth_cf_x = perf_res_gen["monthly_agg_x"]

    #plot(gen_imperf_qtr_cf)
    #plot!(gen_perf_qtr_cf)
    #plot!(perf_qtr_cf_cap)

## Save Generation dispatch as CSV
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


## Calcualte TB Spread contract value 

    horizon_hrs = 2
    fairval_tb = fv_TB(pm_dict,stor_S,horizon_hrs)

    fair_val_tb_qtr = fairval_tb[1]
    perf_qtr_cf_tb = fairval_tb[3].sum_diff

    fair_val_tb_mth = fairval_tb[2]
    perf_mth_cf_tb = fairval_tb[4].sum_diff

## Calculate Cap contract value

    strike = 100
    fairval_cap = fv_cap(pm_dict,strike)

    fair_val_cap_qtr = fairval_cap[1]
    perf_qtr_cf_cap = fairval_cap[3].cap_cf

    fair_val_cap_mth = fairval_cap[2]
    perf_mth_cf_cap = fairval_cap[4].cap_cf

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

    # Generator scenarios
    gen_scenarios = zeros(Float64, num_months, num_scenarios)
    gen_scenarios_perfect = zeros(Float64, num_months, num_scenarios)
    gen_scenarios_cap = zeros(Float64, num_months, num_scenarios)

    gen_scenarios_x = zeros(Float64, num_months, num_scenarios)

    for s in 1:num_scenarios
        for m in 1:num_months
            # Randomly pick one index from the indices for month m
            idx = sample(month_indices[m], 1; replace=true)[1]
            
            # Storage scenarios
            scenarios[m, s] = imperf_mth_cf[idx]
            scenarios_perfect[m, s] = perf_mth_cf[idx]
            scenarios_tb[m, s] = perf_mth_cf_tb[idx]

            scenarios_x[m, s] = imperf_mth_cf_x[idx]

            # Generator scenarios
            gen_scenarios[m, s] = gen_imperf_mth_cf[idx]
            gen_scenarios_perfect[m, s] = gen_perf_mth_cf[idx]
            gen_scenarios_cap[m, s] = perf_mth_cf_cap[idx]

            gen_scenarios_x[m, s] = gen_imperf_mth_cf_x[idx]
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

    # Generator quarterly scenario matrices
    gen_quarters = zeros(Float64, 4, 100)
    gen_quarters_perfect = zeros(Float64, 4, 100)
    gen_quarters_cap = zeros(Float64, 4, 100)

    gen_quarters_x = zeros(Float64, 4, 100)
    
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
    end

    quarters
    quarters_perfect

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


## Assign variables to the stochastic samples

    imperfect_qtr_sample = df_long.value
    perfect_qtr_sample = df_long_perfect.value
    tb_qtr_sample = df_long_tb.value
    imperfect_qtr_sample_x = df_long_x.value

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


    roic_df = DataFrame(
        ann_imperfect_qtr_sample_roic = ann_imperfect_qtr_sample_roic,
        ann_perfect_qtr_sample_roic = ann_perfect_qtr_sample_roic,
        ann_tb_qtr_sample_roic = ann_tb_qtr_sample_roic,
        ann_imperfect_qtr_sample_x_roic = ann_imperfect_qtr_sample_x_roic,
    )

    CSV.write(joinpath(results_dir, "stor_roic_combined.csv"), roic_df)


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

    basis_to_perf = ann_perfect_qtr_sample .- ann_tb_qtr_sample

    plot(basis_tb)
    plot!(basis_to_perf)

    q = density(basis_perf_toll_roic, label="basis - perfect foresight toll", 
        xlabel="Basis (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", legend=:topright, 
        alpha=0.7,
        fontfamily="Computer Modern",
        color = :orange,
        normalise = true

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

    mean(gen_basis_perf_toll_roic)
    mean(gen_basis_cap_roic)
    mean(gen_basis_imperf_toll_roic)

    
    percentile(basis_imperf_toll_roic,99)
    percentile(basis_imperf_toll_roic,1)
    basis_imperf_toll_roic

    percentile(gen_basis_imperf_toll_roic,99)
    percentile(gen_basis_imperf_toll_roic,1)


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
        color = :purple
    )   

        density!(
            gen_basis_cap_roic,
            label="basis - \$100 cap",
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
    


    
## Save merchant storage cashflows as CSV

    # Combine the DataFrames as before
    df_combined = DataFrame(imperf_cf = df_long.value .* 4)
    df_combined.perf_cf = df_long_perfect.value .* 4
    df_combined.tb_cf = df_long_tb.value .* 4
    df_combined.basis_perf_toll_roic = basis_perf_toll_roic
    df_combined.basis_tb_roic = basis_tb_roic
    df_combined.basis_imperf_toll_roic = basis_imperf_toll_roic
    print(df_combined[1:10,:])
    # Set results directory
    csv_path = joinpath(results_dir, "qtr_cf_basis_annualised.csv")

    # Ensure the directory exists
    isdir(results_dir) || mkpath(results_dir)

    # Save as CSV
    CSV.write(csv_path, df_combined)

    println("Combined DataFrame saved to: $csv_path")

## Save merchant generator cashflows as CSV

    # Create labeled DataFrames for each generator cashflow type
    # Combine the DataFrames as before
    df_gen_combined = DataFrame(imperf_cf = df_long_gen.value .* 4)
    df_gen_combined.perf_cf = df_long_gen_perfect.value .* 4
    df_gen_combined.cap_cf = df_long_gen_cap.value .* 4
    df_gen_combined.gen_basis_perf_toll_roic = gen_basis_perf_toll_roic
    df_gen_combined.gen_basis_cap_roic = gen_basis_cap_roic
    df_gen_combined.gen_basis_imperf_toll_roic = gen_basis_imperf_toll_roic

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
## Set fair values for all contracts 

    price_multiple =  1.0 #0.66#1.0#0.9

    fair_val_toll_imperfect = price_multiple*mean(df_long.value)
    fair_val_toll_perfect = price_multiple*mean(df_long_perfect.value)
    fair_val_toll_tb = price_multiple*mean(df_long_tb.value)

    fair_val_gen_toll_imperfect = price_multiple*mean(df_long_gen.value)
    fair_val_gen_cap_imperfect = price_multiple*mean(df_long_gen_cap.value)

## Revenue collar valuations
    # storage 
    floor_share_proj = 0.9
    floor_thres = p25_sample

    cap_share_proj =  0.5
    cap_thres = p85_sample

    floor_fv = fv_collar(imperfect_qtr_sample,floor_thres,floor_share_proj,"floor")
    floor_fv_value = price_multiple*floor_fv[1]
    floor_fv_cf = floor_fv[2]

    cap_fv = fv_collar(imperfect_qtr_sample,cap_thres,cap_share_proj,"cap")
    cap_fv_value = price_multiple*cap_fv[1]
    cap_fv_cf = cap_fv[2]

    collar_fv_value =  cap_fv_value .- floor_fv_value
    collar_fv_cf = cap_fv_cf .- floor_fv_cf

    # Generation

    gen_floor_share_proj = 0.9
    gen_floor_thres = gen_p25_sample  # Assuming you already calculated this

    gen_cap_share_proj = 0.5
    gen_cap_thres = gen_p90_sample  # Assuming you already calculated this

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

    stor_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,1.0,fair_val_toll_tb,1,"stor")
    stor_roic = stor_res["roic"]
    stor_total_cap = stor_res["total_cap"]
    stor_mean_roic = mean(stor_roic)  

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
    histogram!(gm_full_con_toll_perfect_uncalib.*4,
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

    plot!(-mean_Var_10_table)
    plot!(mean_CVaR_10_table)

    plot(optimal_table)
    plot(eq_ret_table)
    plot(gearing_table)

    max_value_sort, idx_sort = findmax(sortino_table)  # returns (5, 5)
    max_value_sharpe, idx_sharpe = findmax(sharpe_table)  # returns (5, 5)  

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
        print(" n = $n, ")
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
    max_value_lev_tb, idx_lev_tb = findmax(tb_eq_ret_table)  # returns (5, 5)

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

    plot(collar_sortino_table, label="Sortino Ratio", title="Sortino Ratio vs Contract Size", xlabel="Contract Size (as % of fair value)", ylabel="Sortino Ratio", legend=:topright )
    plot!(collar_sharpe_table, label="Sharpe Ratio")

    plot(collar_optimal_table)
    plot(collar_eq_ret_table)
    plot(collar_gearing_table)

    max_value_sort_collar, idx_sort_collar = findmax(collar_sortino_table)  # returns (5, 5)
    max_value_sharpe_collar, idx_sharpe_collar = findmax(collar_sharpe_table)  # returns (5, 5)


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

    plot(post_collar_sortino_table, label="Sortino Ratio", title="Sortino Ratio vs Contract Size", xlabel="Contract Size (as % of fair value)", ylabel="Sortino Ratio", legend=:topright )
    plot!(post_collar_sharpe_table, label="Sharpe Ratio")

    plot(post_collar_optimal_table)
    plot(post_collar_eq_ret_table)
    plot(post_collar_gearing_table)

    post_max_value_sort_collar, post_idx_sort_collar = findmax(post_collar_sortino_table)
    post_max_value_sharpe_collar, post_idx_sharpe_collar = findmax(post_collar_sharpe_table)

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

## Tables of contract optimals

    max_values_sort = [
        max_value_sort, max_value_sort_tb, max_value_sort_collar,
        post_max_value_sort_collar, toll_max_value_sort_collar, max_value_sort_imp
    ]

    # Collect max values and indices for Sortino ratios
    max_values_sort = [
        max_value_sort, max_value_sort_tb, max_value_sort_collar,
        post_max_value_sort_collar, toll_max_value_sort_collar, max_value_sort_imp
    ]

    idx_sort = [
        idx_sort, idx_sort_tb, idx_sort_collar,
        post_idx_sort_collar, toll_idx_sort_collar, idx_sort_imp
    ]

    # Collect max values and indices for Sharpe ratios
    max_values_sharpe = [
        max_value_sharpe, max_value_sharpe_tb, max_value_sharpe_collar,
        post_max_value_sharpe_collar, toll_max_value_sharpe_collar, max_value_sharpe_imp
    ]

    idx_sharpe = [
        idx_sharpe, idx_sharpe_tb, idx_sharpe_collar,
        post_idx_sharpe_collar, toll_idx_sharpe_collar, idx_sharpe_imp
    ]

    # Define contract names corresponding to your variable sets
    contract_names = [
        "Perfect Toll", "TB Contract", "Collar", "Post Collar TB", "Post Collar Toll", "Imperfect Toll"
    ]

    # Create DataFrame summarizing max Sortino and Sharpe ratios and their indices
    max_summary_df = DataFrame(
        Contract = contract_names,
        Max_Sortino = max_values_sort,
        Sortino_Index = idx_sort,
        Max_Sharpe = max_values_sharpe,
        Sharpe_Index = idx_sharpe
    )

    # Save the summary DataFrame to CSV
    CSV.write(joinpath(results_dir, "stor_max_ratio_summary.csv"), max_summary_df)


    # Collect max values and indices for Sortino ratios
    max_values_sort_gen = [
        max_value_gen_imperfect_toll_sortino,
        max_value_sort_cap,
        max_value_sort_collar,
        maximum(post_gen_collar_sortino_table),  # or post_gen_collar_sortino_max if stored
    ]

    idx_sort_gen = [
        idx_gen_imperfect_toll_sortino,
        idx_sort_cap,
        idx_sort_collar,
        argmax(post_gen_collar_sortino_table),  # or post_gen_collar_sortino_idx if stored
    ]

    # Collect max values and indices for Sharpe ratios
    max_values_sharpe_gen = [
        max_value_gen_imperfect_toll_sharpe,
        max_value_sharpe_cap,
        max_value_sharpe_collar,
        maximum(post_gen_collar_sharpe_table),  # or post_gen_collar_sharpe_max if stored
    ]

    idx_sharpe_gen = [
        idx_gen_imperfect_toll_sharpe,
        idx_sharpe_cap,
        idx_sharpe_collar,
        argmax(post_gen_collar_sharpe_table),  # or post_gen_collar_sharpe_idx if stored
    ]

    contract_names_gen = [
        "Imperfect Toll Gen",
        "Cap Contract",
        "Collar",
        "Post Collar Cap"
    ]

    # Create DataFrame summarizing max Sortino and Sharpe ratios and indices
    gen_max_summary_df = DataFrame(
        Contract = contract_names_gen,
        Max_Sortino = max_values_sort_gen,
        Sortino_Index = idx_sort_gen,
        Max_Sharpe = max_values_sharpe_gen,
        Sharpe_Index = idx_sharpe_gen
    )

    # Save the summary DataFrame to CSV
    CSV.write(joinpath(results_dir, "gen_max_ratio_summary.csv"), gen_max_summary_df)

## Graphs used in paper

    # Graph of histogram/density of storage and gas
    p_hist = density(ann_imperfect_qtr_sample_roic, label="gross margin - actual", 
            xlabel="gross margin or floating payments (annualised, as pct of inv_cost)", 
            ylabel="Estimated Density", legend=:topright, 
            alpha=0.7,
            fontfamily="Computer Modern",
            color = :blue
            )


    # Create the base density plot with the first dataset
        histogram!(
        ann_gen_imperfect_qtr_sample_roic, 
        label="Gross margin - actual", 
        xlabel="Gross margin or floating payments (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", 
        legend=:topright, 
        alpha=0.7, 
        fontfamily="Computer Modern",
        color = :blue
    )        
            
            
    #savefig(p, joinpath(results_dir, "stor_annualised_density_plot.png"))


## Individual cases of generation dispatch

gas_congracted_price = mean(gen_avail_f.vic_gas_contracted)
gen_SRMC = gen_disp.heat_rate*gas_congracted_price + gen_disp.vom

avail_index = gen_disp.avail_index[1]
availg = gen_avail_f[!,string(avail_index)]
plot(availg,ylim=[0,2])

#indiv_gen_dispatch_imperfect(pm_dict, stor_S, horizon, junk_bid_pct,x_factor,t_index)

#indiv_gen = indiv_gen_dispatch_imperfect(pm_dict, gen_S, "day", gen_junk_bid_pct,gen_x_factor,2006) 

gen_d = value.(indiv_gen[:p_d])
spot_rev = value.(indiv_gen[:spot_rev_di])
spot_cost = value.(indiv_gen[:spot_cost_di])
spot_price = value.(indiv_gen[:price_act_t])
spot_price_est = value.(indiv_gen[:price_est_t])

plot(gen_d.*1000)
plot!(spot_price,label="act")
plot!(spot_price_est,label="est")

plot(spot_rev)


stor_min_price_res = toll_fixed_vol_gearing(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,100/100,0,1,"stor")
price_min = value.(stor_min_price_res[:price])
debt_m = value.(stor_min_price_res[:debt])
eq_m = value.(stor_min_price_res[:equity])
gearing = debt_m / (debt_m+eq_m)

fair_val_toll_tb

pct_price = price_min/fair_val_toll_tb

# res_gear = toll_fixed_price_gearing(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,n/100,fair_val_tb_qtr,1,"stor")

gen_min_price_res = toll_fixed_vol_gearing(pm_dict, gen_S, gen_imperfect_qtr_sample, gen_cap_qtr_sample, 100/100, fair_val_gen_cap_imperfect, 1,"gen")
gen_price_min = value.(gen_min_price_res[:price])
g_debt_m = value.(gen_min_price_res[:debt])
g_eq_m = value.(gen_min_price_res[:equity])
g_gearing = g_debt_m / (g_debt_m+g_eq_m)

g_pct_price = gen_price_min/fair_val_gen_cap_imperfect

### end