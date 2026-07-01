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
    using XLSX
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
## OCGT and Storage
    results_dir = "./recontract/results/SA/"

    base_ops_dir = "./recontract/ops/base/SA/2_hr_base/"
    
    results_dir_2_hr = "./recontract/results/SA/2_hr_base/"
    results_dir_4_hr = "./recontract/results/SA/4_hr_base/"
    results_dir_8_hr = "./recontract/results/SA/8_hr_base/"
    results_dir_12_hr = "./recontract/results/SA/12_hr_base/"
    
    # Ensure the results directory exists
    isdir(base_ops_dir) || mkpath(base_ops_dir)
    isdir(results_dir_2_hr) || mkpath(results_dir_2_hr)
    isdir(results_dir_4_hr) || mkpath(results_dir_4_hr)
    isdir(results_dir_8_hr) || mkpath(results_dir_8_hr)

        
    stor_roic_2hr = CSV.read(joinpath(results_dir_2_hr, "stor_roic_combined.csv"), DataFrame)
    stor_roic_4hr = CSV.read(joinpath(results_dir_4_hr, "stor_roic_combined.csv"), DataFrame)
    stor_roic_8hr = CSV.read(joinpath(results_dir_8_hr, "stor_roic_combined.csv"), DataFrame)
    stor_roic_12hr = CSV.read(joinpath(results_dir_12_hr, "stor_roic_combined.csv"), DataFrame)
    gen_roic_2hr = CSV.read(joinpath(results_dir_2_hr, "gen_roic_combined.csv"), DataFrame)

    p = density(stor_roic_4hr.ann_imperfect_qtr_sample_roic, 
        label = "BESS_4_hr",
        xlabel="Gross profit (annualised, as pct of inv_cost)", 
        ylabel="Estimated Density", 
        legend=:topright, 
        alpha=0.7, 
        fontfamily="Computer Modern",
        color = :blue,
        size = (650, 400),
        #bottom_margin = 60
        )

        # density!(stor_roic_4hr.ann_imperfect_qtr_sample_roic, 
        # label = "BESS_4_hr")
         
        density!(stor_roic_8hr.ann_imperfect_qtr_sample_roic,
         label = "BESS_8_hr")


        density!(stor_roic_12hr.ann_imperfect_qtr_sample_roic,
         label = "BESS_12_hr")

        density!(gen_roic_2hr.ann_gen_imperfect_qtr_sample_roic,
         label = "OCGT")


    #display(p)

    # Save the plot to a PNG file in results_dir_2_hr for example
    savefig(p, joinpath(results_dir, "roic_density_plot_comp.png"))


    using CSV, DataFrames, Plots

    stor_cf_2hr = CSV.read(joinpath(results_dir_2_hr, "qtr_cf_basis_annualised.csv"), DataFrame)
    stor_cf_4hr = CSV.read(joinpath(results_dir_4_hr, "qtr_cf_basis_annualised.csv"), DataFrame)
    stor_cf_8hr = CSV.read(joinpath(results_dir_8_hr, "qtr_cf_basis_annualised.csv"), DataFrame)
    gen_roic_2hr = CSV.read(joinpath(results_dir_2_hr, "gen_qtr_cf_basis_annualised.csv"), DataFrame)

    p = density(
        stor_cf_2hr.imperf_cf,
        label = "BESS_2_hr",
        xlabel = "Capacity factor (annualised)",
        ylabel = "Estimated Density",
        legend = :topright,
        alpha = 0.7,
        fontfamily = "Computer Modern",
        color = :blue,
        size = (650, 400),
    )

    density!(
        gen_roic_2hr.imperf_cf,
        label = "OCGT"
    )

    density!(
        stor_cf_4hr.imperf_cf,
        label = "BESS_4_hr"
    )

    
    density!(
        stor_cf_8hr.imperf_cf,
        label = "BESS_8_hr"
    )

    savefig(p, joinpath(results_dir, "cf_density_plot_comp.png"))

    mean(stor_roic_2hr[:,1])
    std(stor_roic_2hr[:,1])
    skewness(stor_roic_2hr[:,1])
    kurtosis(stor_roic_2hr[:,1])

    
    mean(stor_roic_4hr[:,1])
    std(stor_roic_4hr[:,1])
    skewness(stor_roic_4hr[:,1])
    kurtosis(stor_roic_4hr[:,1])

    mean(stor_roic_8hr[:,1])
    std(stor_roic_8hr[:,1])
    skewness(stor_roic_8hr[:,1])
    kurtosis(stor_roic_8hr[:,1])

    
    mean(stor_roic_12hr[:,1])
    std(stor_roic_12hr[:,1])
    skewness(stor_roic_12hr[:,1])
    kurtosis(stor_roic_12hr[:,1])



    mean(gen_roic_2hr[:,1])
    std(gen_roic_2hr[:,1])
    skewness(gen_roic_2hr[:,1])
    kurtosis(gen_roic_2hr[:,1])

    downside_deviation_mean(stor_roic_2hr[:,1])
    downside_deviation_mean(stor_roic_4hr[:,1])
    downside_deviation_mean(stor_roic_8hr[:,1])
    downside_deviation_mean(stor_roic_12hr[:,1])
    downside_deviation_mean(gen_roic_2hr[:,1])

    histogram(stor_roic_4hr[:,1])

## Cap and TB basis 

    results_dir_2_hr = "./recontract/results/SA/2_hr_base/"
    results_dir_100_strike = "./recontract/results/SA/2_hr_base/100_cap/"
    results_dir_200_strike = "./recontract/results/SA/2_hr_base/200_cap/"
    results_dir_300_strike = "./recontract/results/SA/2_hr_base/300_cap/"

    stor_roic_2hr_imperf = CSV.read(joinpath(results_dir_2_hr, "qtr_cf_basis_annualised.csv"), DataFrame).basis_imperf_toll_roic
    stor_roic_2hr_tb = CSV.read(joinpath(results_dir_2_hr, "qtr_cf_basis_annualised.csv"), DataFrame).basis_tb_roic

    gen_basis_cap_roic_imperf = CSV.read(joinpath(results_dir_100_strike, "gen_qtr_cf_annualised.csv"), DataFrame).gen_basis_imperf_toll_roic
    gen_basis_cap_roic_100 = CSV.read(joinpath(results_dir_100_strike, "gen_qtr_cf_annualised.csv"), DataFrame).gen_basis_cap_roic
    gen_basis_cap_roic_200 = CSV.read(joinpath(results_dir_200_strike, "gen_qtr_cf_annualised.csv"), DataFrame).gen_basis_cap_roic
    gen_basis_cap_roic_300 = CSV.read(joinpath(results_dir_300_strike, "gen_qtr_cf_annualised.csv"), DataFrame).gen_basis_cap_roic

    skewness(gen_basis_cap_roic_100)
    skewness(gen_basis_cap_roic_200)
    skewness(gen_basis_cap_roic_300)
    skewness(stor_roic_2hr_tb)


    pq1 = density(
            gen_basis_cap_roic_100, 
            label="basis - \$100 cap", 
            xlabel="Basis (annualised, as pct of inv_cost)", 
            ylabel="Estimated Density", 
            legend=:topleft, 
            alpha=0.7, 
            fontfamily="Computer Modern",
            color = :brown,
            ylim =[0,0.25],
            xlim = [-50,40] 
        )  

        density!(
            gen_basis_cap_roic_200,
            label="basis - \$200 cap",
            alpha=0.7,
            color = :red    
        )

        density!(
            gen_basis_cap_roic_300,
            label="basis - \$300 cap",
            alpha=0.7,
            color = :blue    
        )

        
                density!(
            gen_basis_cap_roic_imperf,
            label="basis - imperfect foresight toll",
            alpha=0.7,
            color = :purple    
        )

    # Save the plot to the results_dir folder as PNG    

    savefig(pq1, joinpath(results_dir_2_hr, "gen_basis_annualised_density_plot_caps.png"))


    pq2 = density(
            stor_roic_2hr_tb, 
            label="basis - TB2 spread contract", 
            xlabel="Basis (annualised, as pct of inv_cost)", 
            ylabel="Estimated Density", 
            legend=:topright, 
            alpha=0.7, 
            fontfamily="Computer Modern",
            color = :green,
            ylim =[0,0.25],
                        xlim = [-50,40] 
        )  

        density!(
            stor_roic_2hr_imperf,
            label="basis - imperfect foresight toll",
            alpha=0.7,
            color = :purple    
        )

    savefig(pq2, joinpath(results_dir_2_hr, "stor_basis_annualised_density_plot_tb.png"))





    calibration_dir = "./recontract/results/SA/"
    calib_file = XLSX.readtable(joinpath(calibration_dir, "Results.xlsx"), "perfect_calibration", first_row=1)
    df = DataFrame(calib_file)

    series = [Vector{Float64}(df[!, col]) for col in names(df)[1:6]]
    labels = names(df)[1:6]
        cols = names(df)  # use only the first 6 if you want: names(df)[1:6]
    mat = Matrix(df[:, 1:6])  # Convert columns to a matrix

    density(ylim = [0,0.3])
    for i in 1:length(series)
        p = density!(series[i];
            label = labels[i],
            xlabel = "Basis (annualised, as pct of inv_cost)",
            ylabel = "Estimated Density",
            alpha = 0.7,
            fontfamily = "Computer Modern",
            legend = :topleft,
            
            color = :auto  # or specify desired colors here
        )
        
    end
    
    display(p)  # displays the plot in interactive environment or Jupyter
    savefig(p, joinpath(results_dir, "calibration_plots.png"))

    
## Alternative dispatch forecast uncertainty

    base_res_dir = "./recontract/results/SA/2_hr_base/"

    # Load storage and generation results from base directory
    stor_base = CSV.read(joinpath(base_res_dir, "qtr_cf_basis_annualised.csv"), DataFrame)
    gen_base = CSV.read(joinpath(base_res_dir, "gen_qtr_cf_annualised.csv"), DataFrame)

    # Define the file path to the fair_values.csv
    fair_values_file = joinpath(base_res_dir, "fair_value_qtr.csv")

    # Read the CSV file
    if isfile(fair_values_file)
        fair_values_df = CSV.read(fair_values_file, DataFrame)
        println("Fair values loaded successfully:")
        println(fair_values_df)
    else
        println("Error: fair_values.csv not found in directory: $base_res_dir")
    end

    # Read the CSV file
    if isfile(fair_values_file)
        fair_values_df = CSV.read(fair_values_file, DataFrame)
        println("Fair values loaded successfully:")
        println(fair_values_df)

        # Extract values directly from DataFrame
        fair_val_toll_imperfect      = fair_values_df[fair_values_df.:Metric .== "fair_val_toll_imperfect", :FairValue][1]
        fair_val_toll_perfect        = fair_values_df[fair_values_df.:Metric .== "fair_val_toll_perfect", :FairValue][1]
        fair_val_toll_tb             = fair_values_df[fair_values_df.:Metric .== "fair_val_toll_tb", :FairValue][1]
        fair_val_gen_toll_imperfect  = fair_values_df[fair_values_df.:Metric .== "fair_val_gen_toll_imperfect", :FairValue][1]
        fair_val_gen_cap_imperfect   = fair_values_df[fair_values_df.:Metric .== "fair_val_gen_cap_imperfect", :FairValue][1]

        # Optional: print to confirm
        println("fair_val_toll_imperfect = ", fair_val_toll_imperfect)
        println("fair_val_toll_perfect = ", fair_val_toll_perfect)
        println("fair_val_toll_tb = ", fair_val_toll_tb)
        println("fair_val_gen_toll_imperfect = ", fair_val_gen_toll_imperfect)
        println("fair_val_gen_cap_imperfect = ", fair_val_gen_cap_imperfect)

    else
        println("Error: fair_value_qtr.csv not found in directory: $base_res_dir")
    end



    # Divide by 4
    stor_base .= stor_base ./ 4
    gen_base .= gen_base ./ 4

    # Extract vectors for storage
    imperfect_qtr_sample_x_fac_base = stor_base[!, "imperf_cf"]
    perfect_qtr_sample_x_fac_base = stor_base[!, "perf_cf"]
    tb_qtr_sample_x_fac_base = stor_base[!, "tb_cf"]
    imperfect_qtr_sample_x_fac_base_x = stor_base[!, "imperf_cf_x"]

    # Extract vectors for generation
    gen_imperfect_qtr_sample_x_fac_base = gen_base[!, "imperf_cf"]
    gen_perfect_qtr_sample_x_fac_base = gen_base[!, "perf_cf"]
    gen_cap_qtr_sample_x_fac_base = gen_base[!, "cap_cf"]
    gen_imperfect_qtr_sample_x_fac_base_x = gen_base[!, "imperf_cf_x"]

    # === STORAGE CONTRACTS (base) ===
    no_contract_res_base = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_base, imperfect_qtr_sample_x_fac_base_x, 0.0, fair_val_toll_imperfect, 1, "stor")
    full_con_toll_imperfect_res_base = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_base, imperfect_qtr_sample_x_fac_base_x, 1.0, fair_val_toll_imperfect, 1, "stor")
    full_con_toll_perfect_res_base = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_base, perfect_qtr_sample_x_fac_base, 1.0, fair_val_toll_perfect, 1, "stor")
    full_con_tb_perfect_res_base = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_base, tb_qtr_sample_x_fac_base, 1.0, fair_val_toll_tb, 1, "stor")
    full_con_collar_res_base = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_base, collar_fv_cf, 1.0, collar_fv_value, 1, "stor")

    # === GENERATION CONTRACTS (base) ===
    gen_no_contract_res_base = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_base, gen_imperfect_qtr_sample_x_fac_base_x, 0.0, fair_val_gen_toll_imperfect, 1, "gen")
    gen_full_con_toll_imperfect_res_base = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_base, gen_imperfect_qtr_sample_x_fac_base_x, 1.0, fair_val_gen_toll_imperfect, 1, "gen")
    gen_full_con_cap_imperfect_res_base = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_base, gen_cap_qtr_sample_x_fac_base, 1.0, fair_val_gen_cap_imperfect, 1, "gen")
    gen_full_con_collar_res_base = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_base, gen_collar_fv_cf, 1.0, gen_collar_fv_value, 1, "gen")

    # STORAGE ROICs (base)
    roic_no_contract_base = no_contract_res_base["roic"]
    roic_toll_imperfect_base = full_con_toll_imperfect_res_base["roic"]
    roic_toll_perfect_base = full_con_toll_perfect_res_base["roic"]
    roic_tb_perfect_base = full_con_tb_perfect_res_base["roic"]
    roic_collar_base = full_con_collar_res_base["roic"]

    # GENERATION ROICs (base)
    roic_gen_no_contract_base = gen_no_contract_res_base["roic"]
    roic_gen_toll_imperfect_base = gen_full_con_toll_imperfect_res_base["roic"]
    roic_gen_cap_base = gen_full_con_cap_imperfect_res_base["roic"]
    roic_gen_collar_base = gen_full_con_collar_res_base["roic"]

    # STORAGE downside deviations (base)
    dd_no_contract_base = downside_deviation_mean(roic_no_contract_base)
    dd_toll_imperfect_base = downside_deviation_mean(roic_toll_imperfect_base)
    dd_toll_perfect_base = downside_deviation_mean(roic_toll_perfect_base)
    dd_tb_perfect_base = downside_deviation_mean(roic_tb_perfect_base)
    dd_collar_base = downside_deviation_mean(roic_collar_base)

    # GENERATION downside deviations (base)
    dd_gen_no_contract_base = downside_deviation_mean(roic_gen_no_contract_base)
    dd_gen_toll_imperfect_base = downside_deviation_mean(roic_gen_toll_imperfect_base)
    dd_gen_cap_base = downside_deviation_mean(roic_gen_cap_base)
    dd_gen_collar_base = downside_deviation_mean(roic_gen_collar_base)

    # Define the directories
    dir_0   = "./recontract/results/SA/2_hr_base/x_fac_0/"
    dir_50  = "./recontract/results/SA/2_hr_base/x_fac_50/"
    dir_150 = "./recontract/results/SA/2_hr_base/x_fac_150/"

    dir_high_cyc   = "./recontract/results/SA/2_hr_base/high_cyc/"
    dir_merch_fuel = "./recontract/results/SA/2_hr_base/merch_fuel/"


    # Load storage results
    stor_0   = CSV.read(joinpath(dir_0, "qtr_cf_basis_annualised.csv"), DataFrame)
    stor_50  = CSV.read(joinpath(dir_50, "qtr_cf_basis_annualised.csv"), DataFrame)
    stor_150 = CSV.read(joinpath(dir_150, "qtr_cf_basis_annualised.csv"), DataFrame)

    # Load generation results
    gen_0   = CSV.read(joinpath(dir_0, "gen_qtr_cf_annualised.csv"), DataFrame)
    gen_50  = CSV.read(joinpath(dir_50, "gen_qtr_cf_annualised.csv"), DataFrame)
    gen_150 = CSV.read(joinpath(dir_150, "gen_qtr_cf_annualised.csv"), DataFrame)

    stor_0 .= stor_0 ./ 4
    stor_50 .= stor_50 ./ 4
    stor_150 .= stor_150 ./ 4

    gen_0 .= gen_0 ./ 4
    gen_50 .= gen_50 ./ 4
    gen_150 .= gen_150 ./ 4

    imperfect_qtr_sample_x_fac_0   = stor_0[!, "imperf_cf"]
    imperfect_qtr_sample_x_fac_050 = stor_50[!, "imperf_cf"]
    imperfect_qtr_sample_x_fac_150 = stor_150[!, "imperf_cf"]

    perfect_qtr_sample_x_fac_0      = stor_0[!, "perf_cf"]
    perfect_qtr_sample_x_fac_050    = stor_50[!, "perf_cf"]
    perfect_qtr_sample_x_fac_150    = stor_150[!, "perf_cf"]

    # For generation:

    gen_imperfect_qtr_sample_x_fac_0   = gen_0[!, "imperf_cf"]
    gen_imperfect_qtr_sample_x_fac_050 = gen_50[!, "imperf_cf"]
    gen_imperfect_qtr_sample_x_fac_150 = gen_150[!, "imperf_cf"]

    gen_perfect_qtr_sample_x_fac_0      = gen_0[!, "perf_cf"]
    gen_perfect_qtr_sample_x_fac_050    = gen_50[!, "perf_cf"]
    gen_perfect_qtr_sample_x_fac_150    = gen_150[!, "perf_cf"]

    # === STORAGE _x cashflows for different x_fac cases ===
    imperfect_qtr_sample_x_fac_0_x   = stor_0[!, "imperf_cf_x"]
    imperfect_qtr_sample_x_fac_050_x = stor_50[!, "imperf_cf_x"]
    imperfect_qtr_sample_x_fac_150_x = stor_150[!, "imperf_cf_x"]

    # === GENERATION _x cashflows for different x_fac cases ===
    gen_imperfect_qtr_sample_x_fac_0_x   = gen_0[!, "imperf_cf_x"]
    gen_imperfect_qtr_sample_x_fac_050_x = gen_50[!, "imperf_cf_x"]
    gen_imperfect_qtr_sample_x_fac_150_x = gen_150[!, "imperf_cf_x"]

    # ===========================
    # === STORAGE CONTRACTS ====
    # ===========================

    # x_fac_0
    no_contract_res_0 = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_0, imperfect_qtr_sample_x_fac_0_x, 0.0, fair_val_toll_imperfect, 1, "stor")
    full_con_toll_imperfect_res_0 = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_0, imperfect_qtr_sample_x_fac_0_x, 1.0, fair_val_toll_imperfect, 1, "stor")
    full_con_toll_perfect_res_0 = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_0, perfect_qtr_sample_x_fac_base, 1.0, fair_val_toll_perfect, 1, "stor")
    full_con_tb_perfect_res_0 = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_0, tb_qtr_sample_x_fac_base, 1.0, fair_val_toll_tb, 1, "stor")
    full_con_collar_res_0 = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_0, collar_fv_cf, 1.0, collar_fv_value, 1, "stor")

    # x_fac_050
    no_contract_res_050 = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_050, imperfect_qtr_sample_x_fac_050_x, 0.0, fair_val_toll_imperfect, 1, "stor")
    full_con_toll_imperfect_res_050 = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_050, imperfect_qtr_sample_x_fac_050_x, 1.0, fair_val_toll_imperfect, 1, "stor")
    full_con_toll_perfect_res_050 = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_050, perfect_qtr_sample_x_fac_base, 1.0, fair_val_toll_perfect, 1, "stor")
    full_con_tb_perfect_res_050 = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_050, tb_qtr_sample_x_fac_base, 1.0, fair_val_toll_tb, 1, "stor")
    full_con_collar_res_050 = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_050, collar_fv_cf, 1.0, collar_fv_value, 1, "stor")

    # x_fac_150
    no_contract_res_150 = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_150, imperfect_qtr_sample_x_fac_150_x, 0.0, fair_val_toll_imperfect, 1, "stor")
    full_con_toll_imperfect_res_150 = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_150, imperfect_qtr_sample_x_fac_150_x, 1.0, fair_val_toll_imperfect, 1, "stor")
    full_con_toll_perfect_res_150 = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_150, perfect_qtr_sample_x_fac_base, 1.0, fair_val_toll_perfect, 1, "stor")
    full_con_tb_perfect_res_150 = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_150, tb_qtr_sample_x_fac_base, 1.0, fair_val_toll_tb, 1, "stor")
    full_con_collar_res_150 = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_x_fac_150, collar_fv_cf, 1.0, collar_fv_value, 1, "stor")



    # ===========================
    # === GENERATION CONTRACTS =
    # ===========================

    # x_fac_0
    gen_no_contract_res_0 = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_0, gen_imperfect_qtr_sample_x_fac_0_x, 0.0, fair_val_gen_toll_imperfect, 1, "gen")
    gen_full_con_toll_imperfect_res_0 = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_0, gen_imperfect_qtr_sample_x_fac_0_x, 1.0, fair_val_gen_toll_imperfect, 1, "gen")
    gen_full_con_cap_imperfect_res_0 = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_0, gen_cap_qtr_sample_x_fac_base, 1.0, fair_val_gen_cap_imperfect, 1, "gen")
    gen_full_con_collar_res_0 = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_0, gen_collar_fv_cf, 1.0, gen_collar_fv_value, 1, "gen")

    # x_fac_050
    gen_no_contract_res_050 = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_050, gen_imperfect_qtr_sample_x_fac_050_x, 0.0, fair_val_gen_toll_imperfect, 1, "gen")
    gen_full_con_toll_imperfect_res_050 = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_050, gen_imperfect_qtr_sample_x_fac_050_x, 1.0, fair_val_gen_toll_imperfect, 1, "gen")
    gen_full_con_cap_imperfect_res_050 = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_050, gen_cap_qtr_sample_x_fac_base, 1.0, fair_val_gen_cap_imperfect, 1, "gen")
    gen_full_con_collar_res_050 = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_050, gen_collar_fv_cf, 1.0, gen_collar_fv_value, 1, "gen")

    # x_fac_150
    gen_no_contract_res_150 = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_150, gen_imperfect_qtr_sample_x_fac_150_x, 0.0, fair_val_gen_toll_imperfect, 1, "gen")
    gen_full_con_toll_imperfect_res_150 = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_150, gen_imperfect_qtr_sample_x_fac_150_x, 1.0, fair_val_gen_toll_imperfect, 1, "gen")
    gen_full_con_cap_imperfect_res_150 = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_150, gen_cap_qtr_sample_x_fac_base, 1.0, fair_val_gen_cap_imperfect, 1, "gen")
    gen_full_con_collar_res_150 = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_x_fac_150, gen_collar_fv_cf, 1.0, gen_collar_fv_value, 1, "gen")

    # === STORAGE ROICs ===
    roic_no_contract_0   = no_contract_res_0["roic"]
    roic_no_contract_050 = no_contract_res_050["roic"]
    roic_no_contract_150 = no_contract_res_150["roic"]

    roic_toll_imperfect_0   = full_con_toll_imperfect_res_0["roic"]
    roic_toll_imperfect_050 = full_con_toll_imperfect_res_050["roic"]
    roic_toll_imperfect_150 = full_con_toll_imperfect_res_150["roic"]

    roic_toll_perfect_0   = full_con_toll_perfect_res_0["roic"]
    roic_toll_perfect_050 = full_con_toll_perfect_res_050["roic"]
    roic_toll_perfect_150 = full_con_toll_perfect_res_150["roic"]

    roic_tb_perfect_0   = full_con_tb_perfect_res_0["roic"]
    roic_tb_perfect_050 = full_con_tb_perfect_res_050["roic"]
    roic_tb_perfect_150 = full_con_tb_perfect_res_150["roic"]

    roic_collar_0   = full_con_collar_res_0["roic"]
    roic_collar_050 = full_con_collar_res_050["roic"]
    roic_collar_150 = full_con_collar_res_150["roic"]

    # === GENERATION ROICs ===
    roic_gen_no_contract_0   = gen_no_contract_res_0["roic"]
    roic_gen_no_contract_050 = gen_no_contract_res_050["roic"]
    roic_gen_no_contract_150 = gen_no_contract_res_150["roic"]

    roic_gen_toll_imperfect_0   = gen_full_con_toll_imperfect_res_0["roic"]
    roic_gen_toll_imperfect_050 = gen_full_con_toll_imperfect_res_050["roic"]
    roic_gen_toll_imperfect_150 = gen_full_con_toll_imperfect_res_150["roic"]

    roic_gen_cap_0   = gen_full_con_cap_imperfect_res_0["roic"]
    roic_gen_cap_050 = gen_full_con_cap_imperfect_res_050["roic"]
    roic_gen_cap_150 = gen_full_con_cap_imperfect_res_150["roic"]

    roic_gen_collar_0   = gen_full_con_collar_res_0["roic"]
    roic_gen_collar_050 = gen_full_con_collar_res_050["roic"]
    roic_gen_collar_150 = gen_full_con_collar_res_150["roic"]


    density(roic_no_contract_0)
    density!(roic_no_contract_050)
    density!(roic_no_contract_base)
    density!(roic_no_contract_150)
    
    density(roic_toll_imperfect_0)
    density!(roic_toll_imperfect_050)
    density!(roic_toll_imperfect_base)


    density!(roic_toll_perfect_base)    

    density(roic_tb_perfect_0)
    density!(roic_tb_perfect_050)
    density!(roic_tb_perfect_base)
    density!(roic_tb_perfect_150)

    
    density(roic_gen_cap_0)
    density!(roic_gen_cap_050)
    density!(roic_gen_cap_base)
    density!(roic_gen_cap_150)

    sqrt(sum((min.(roic_no_contract_0 .- 0.14, 0)).^2))
    sqrt(sum((min.(roic_no_contract_050 .- 0.14, 0)).^2))
    sqrt(sum((min.(roic_no_contract_base .- 0.14, 0)).^2))
    
    sqrt(sum((min.(roic_toll_imperfect_0 .- 0.14, 0)).^2))
    sqrt(sum((min.(roic_toll_imperfect_050 .- 0.14, 0)).^2))
    sqrt(sum((min.(roic_toll_imperfect_base .- 0.14, 0)).^2))

    sqrt(sum((min.(roic_toll_perfect_0 .- 0.14, 0)).^2))
    sqrt(sum((min.(roic_toll_perfect_050 .- 0.14, 0)).^2))
    sqrt(sum((min.(roic_toll_perfect_base .- 0.14, 0)).^2))


    # STORAGE
    dd_no_contract_0   = downside_deviation_mean(roic_no_contract_0)
    dd_no_contract_050 = downside_deviation_mean(roic_no_contract_050)
    dd_no_contract_150 = downside_deviation_mean(roic_no_contract_150)

    dd_toll_imperfect_0   = downside_deviation_mean(roic_toll_imperfect_0)
    dd_toll_imperfect_050 = downside_deviation_mean(roic_toll_imperfect_050)
    dd_toll_imperfect_150 = downside_deviation_mean(roic_toll_imperfect_150)

    dd_toll_perfect_0   = downside_deviation_mean(roic_toll_perfect_0)
    dd_toll_perfect_050 = downside_deviation_mean(roic_toll_perfect_050)
    dd_toll_perfect_150 = downside_deviation_mean(roic_toll_perfect_150)

    dd_tb_perfect_0   = downside_deviation_mean(roic_tb_perfect_0)
    dd_tb_perfect_050 = downside_deviation_mean(roic_tb_perfect_050)
    dd_tb_perfect_150 = downside_deviation_mean(roic_tb_perfect_150)

    dd_collar_0   = downside_deviation_mean(roic_collar_0)
    dd_collar_050 = downside_deviation_mean(roic_collar_050)
    dd_collar_150 = downside_deviation_mean(roic_collar_150)

    # GENERATION
    dd_gen_no_contract_0   = downside_deviation_mean(roic_gen_no_contract_0)
    dd_gen_no_contract_050 = downside_deviation_mean(roic_gen_no_contract_050)
    dd_gen_no_contract_150 = downside_deviation_mean(roic_gen_no_contract_150)

    dd_gen_toll_imperfect_0   = downside_deviation_mean(roic_gen_toll_imperfect_0)
    dd_gen_toll_imperfect_050 = downside_deviation_mean(roic_gen_toll_imperfect_050)
    dd_gen_toll_imperfect_150 = downside_deviation_mean(roic_gen_toll_imperfect_150)

    dd_gen_cap_0   = downside_deviation_mean(roic_gen_cap_0)
    dd_gen_cap_050 = downside_deviation_mean(roic_gen_cap_050)
    dd_gen_cap_150 = downside_deviation_mean(roic_gen_cap_150)

    dd_gen_collar_0   = downside_deviation_mean(roic_gen_collar_0)
    dd_gen_collar_050 = downside_deviation_mean(roic_gen_collar_050)
    dd_gen_collar_150 = downside_deviation_mean(roic_gen_collar_150)


    ## Storage - high cylcing case

    stor_high_cyc = CSV.read(joinpath(dir_high_cyc, "qtr_cf_basis_annualised.csv"), DataFrame)
    stor_high_cyc .= stor_high_cyc ./ 4

    # Extract
    imperfect_qtr_sample_high_cyc   = stor_high_cyc[!, "imperf_cf"]
    perfect_qtr_sample_high_cyc     = stor_high_cyc[!, "perf_cf"]
    tb_qtr_sample_high_cyc          = stor_high_cyc[!, "tb_cf"]
    imperfect_qtr_sample_high_cyc_x = stor_high_cyc[!, "imperf_cf_x"]

    ## Gas merchant fuel case

    gen_merch_fuel = CSV.read(joinpath(dir_merch_fuel, "gen_qtr_cf_annualised.csv"), DataFrame)
    gen_merch_fuel .= gen_merch_fuel ./ 4

    # Extract
    gen_imperfect_qtr_sample_merch_fuel   = gen_merch_fuel[!, "imperf_cf"]
    gen_perfect_qtr_sample_merch_fuel     = gen_merch_fuel[!, "perf_cf"]
    gen_imperfect_qtr_sample_merch_fuel_x = gen_merch_fuel[!, "imperf_cf_x"]


    no_contract_res_high_cyc = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_high_cyc, imperfect_qtr_sample_high_cyc_x, 0.0, fair_val_toll_imperfect, 1, "stor")
    full_con_toll_imperfect_res_high_cyc = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_high_cyc, imperfect_qtr_sample_high_cyc_x, 1.0, fair_val_toll_imperfect, 1, "stor")
    full_con_toll_perfect_res_high_cyc = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_high_cyc, perfect_qtr_sample_high_cyc, 1.0, fair_val_toll_perfect, 1, "stor")
    full_con_tb_perfect_res_high_cyc = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_high_cyc, tb_qtr_sample_high_cyc, 1.0, fair_val_toll_tb, 1, "stor")
    full_con_collar_res_high_cyc = toll_fixed_price_ratios(pm_dict, stor_S, imperfect_qtr_sample_high_cyc, collar_fv_cf, 1.0, collar_fv_value, 1, "stor")

    gen_no_contract_res_merch_fuel = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_merch_fuel, gen_imperfect_qtr_sample_merch_fuel_x, 0.0, fair_val_gen_toll_imperfect, 1, "gen")
    gen_full_con_toll_imperfect_res_merch_fuel = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_merch_fuel, gen_imperfect_qtr_sample_merch_fuel_x, 1.0, fair_val_gen_toll_imperfect, 1, "gen")
    gen_full_con_cap_imperfect_res_merch_fuel = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_merch_fuel, gen_cap_qtr_sample_x_fac_base, 1.0, fair_val_gen_cap_imperfect, 1, "gen")
    gen_full_con_collar_res_merch_fuel = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample_merch_fuel, gen_collar_fv_cf, 1.0, gen_collar_fv_value, 1, "gen")

    roic_no_contract_high_cyc = no_contract_res_high_cyc["roic"]
    roic_toll_imperfect_high_cyc = full_con_toll_imperfect_res_high_cyc["roic"]
    roic_toll_perfect_high_cyc = full_con_toll_perfect_res_high_cyc["roic"]
    roic_tb_perfect_high_cyc = full_con_tb_perfect_res_high_cyc["roic"]
    roic_collar_high_cyc = full_con_collar_res_high_cyc["roic"]

    roic_gen_no_contract_merch_fuel = gen_no_contract_res_merch_fuel["roic"]
    roic_gen_toll_imperfect_merch_fuel = gen_full_con_toll_imperfect_res_merch_fuel["roic"]
    roic_gen_cap_merch_fuel = gen_full_con_cap_imperfect_res_merch_fuel["roic"]
    roic_gen_collar_merch_fuel = gen_full_con_collar_res_merch_fuel["roic"]


    mean_no_contract_high_cyc = mean(roic_no_contract_high_cyc)
    dd_no_contract_high_cyc = downside_deviation_mean(roic_no_contract_high_cyc)

    mean_toll_imperfect_high_cyc = mean(roic_toll_imperfect_high_cyc)
    dd_toll_imperfect_high_cyc = downside_deviation_mean(roic_toll_imperfect_high_cyc)

    mean_toll_perfect_high_cyc = mean(roic_toll_perfect_high_cyc)
    dd_toll_perfect_high_cyc = downside_deviation_mean(roic_toll_perfect_high_cyc)

    mean_tb_perfect_high_cyc = mean(roic_tb_perfect_high_cyc)
    dd_tb_perfect_high_cyc = downside_deviation_mean(roic_tb_perfect_high_cyc)

    mean_collar_high_cyc = mean(roic_collar_high_cyc)
    dd_collar_high_cyc = downside_deviation_mean(roic_collar_high_cyc)

    mean_gen_no_contract_merch_fuel = mean(roic_gen_no_contract_merch_fuel)
    dd_gen_no_contract_merch_fuel = downside_deviation_mean(roic_gen_no_contract_merch_fuel)

    mean_gen_toll_imperfect_merch_fuel = mean(roic_gen_toll_imperfect_merch_fuel)
    dd_gen_toll_imperfect_merch_fuel = downside_deviation_mean(roic_gen_toll_imperfect_merch_fuel)

    mean_gen_cap_merch_fuel = mean(roic_gen_cap_merch_fuel)
    dd_gen_cap_merch_fuel = downside_deviation_mean(roic_gen_cap_merch_fuel)

    mean_gen_collar_merch_fuel = mean(roic_gen_collar_merch_fuel)
    dd_gen_collar_merch_fuel = downside_deviation_mean(roic_gen_collar_merch_fuel)

    # --- Prepare DataFrame with all results ---

    # Storage contract types and x_fac levels
    storage_contract_types = ["No Contract", "Toll Imperfect", "Toll Perfect", "TB Perfect", "Collar"]
    storage_x_fac_levels = ["0", "0.5", "1.5", "base"]

    # Generation contract types and x_fac levels
    generation_contract_types = ["No Contract", "Toll Imperfect", "Cap Imperfect", "Collar"]
    generation_x_fac_levels = ["0", "0.5", "1.5", "base"]


    # Storage downside deviations ordered by contract then x_fac
    storage_dds = [
        dd_no_contract_0, dd_no_contract_050, dd_no_contract_150, dd_no_contract_base,
        dd_toll_imperfect_0, dd_toll_imperfect_050, dd_toll_imperfect_150, dd_toll_imperfect_base,
        dd_toll_perfect_0, dd_toll_perfect_050, dd_toll_perfect_150, dd_toll_perfect_base,
        dd_tb_perfect_0, dd_tb_perfect_050, dd_tb_perfect_150, dd_tb_perfect_base,
        dd_collar_0, dd_collar_050, dd_collar_150, dd_collar_base
    ]

    # Generation downside deviations ordered by contract then x_fac
    generation_dds = [
        dd_gen_no_contract_0, dd_gen_no_contract_050, dd_gen_no_contract_150, dd_gen_no_contract_base,
        dd_gen_toll_imperfect_0, dd_gen_toll_imperfect_050, dd_gen_toll_imperfect_150, dd_gen_toll_imperfect_base,
        dd_gen_cap_0, dd_gen_cap_050, dd_gen_cap_150, dd_gen_cap_base,
        dd_gen_collar_0, dd_gen_collar_050, dd_gen_collar_150, dd_gen_collar_base
    ]
    # Replicate contract types and x_fac for storage and generation (fixed)

    storage_contracts = repeat(storage_contract_types, inner=4)
    storage_x_fac = repeat(["0", "0.5", "1.5", "base"], outer=length(storage_contract_types))
    storage_asset = fill("Storage", length(storage_dds))

    generation_contracts = repeat(generation_contract_types, inner=4)
    generation_x_fac = repeat(["0", "0.5", "1.5", "base"], outer=length(generation_contract_types))
    generation_asset = fill("Generation", length(generation_dds))

        
    # === STORAGE ROIC Means ===
    mean_no_contract_0   = mean(roic_no_contract_0)
    mean_no_contract_050 = mean(roic_no_contract_050)
    mean_no_contract_150 = mean(roic_no_contract_150)
    mean_no_contract_base = mean(roic_no_contract_base)

    mean_toll_imperfect_0   = mean(roic_toll_imperfect_0)
    mean_toll_imperfect_050 = mean(roic_toll_imperfect_050)
    mean_toll_imperfect_150 = mean(roic_toll_imperfect_150)
    mean_toll_imperfect_base = mean(roic_toll_imperfect_base)

    mean_toll_perfect_0   = mean(roic_toll_perfect_0)
    mean_toll_perfect_050 = mean(roic_toll_perfect_050)
    mean_toll_perfect_150 = mean(roic_toll_perfect_150)
    mean_toll_perfect_base = mean(roic_toll_perfect_base)

    mean_tb_perfect_0   = mean(roic_tb_perfect_0)
    mean_tb_perfect_050 = mean(roic_tb_perfect_050)
    mean_tb_perfect_150 = mean(roic_tb_perfect_150)
    mean_tb_perfect_base = mean(roic_tb_perfect_base)

    mean_collar_0   = mean(roic_collar_0)
    mean_collar_050 = mean(roic_collar_050)
    mean_collar_150 = mean(roic_collar_150)
    mean_collar_base = mean(roic_collar_base)

    # === GENERATION ROIC Means ===
    mean_gen_no_contract_0   = mean(roic_gen_no_contract_0)
    mean_gen_no_contract_050 = mean(roic_gen_no_contract_050)
    mean_gen_no_contract_150 = mean(roic_gen_no_contract_150)
    mean_gen_no_contract_base = mean(roic_gen_no_contract_base)

    mean_gen_toll_imperfect_0   = mean(roic_gen_toll_imperfect_0)
    mean_gen_toll_imperfect_050 = mean(roic_gen_toll_imperfect_050)
    mean_gen_toll_imperfect_150 = mean(roic_gen_toll_imperfect_150)
    mean_gen_toll_imperfect_base = mean(roic_gen_toll_imperfect_base)

    mean_gen_cap_0   = mean(roic_gen_cap_0)
    mean_gen_cap_050 = mean(roic_gen_cap_050)
    mean_gen_cap_150 = mean(roic_gen_cap_150)
    mean_gen_cap_base = mean(roic_gen_cap_base)

    mean_gen_collar_0   = mean(roic_gen_collar_0)
    mean_gen_collar_050 = mean(roic_gen_collar_050)
    mean_gen_collar_150 = mean(roic_gen_collar_150)
    mean_gen_collar_base = mean(roic_gen_collar_base)

    # Storage mean ROICs (same order as dd)
    storage_means = [
        mean_no_contract_0, mean_no_contract_050, mean_no_contract_150, mean_no_contract_base,
        mean_toll_imperfect_0, mean_toll_imperfect_050, mean_toll_imperfect_150, mean_toll_imperfect_base,
        mean_toll_perfect_0, mean_toll_perfect_050, mean_toll_perfect_150, mean_toll_perfect_base,
        mean_tb_perfect_0, mean_tb_perfect_050, mean_tb_perfect_150, mean_tb_perfect_base,
        mean_collar_0, mean_collar_050, mean_collar_150, mean_collar_base
    ]

    # Generation mean ROICs (same order as dd)
    generation_means = [
        mean_gen_no_contract_0, mean_gen_no_contract_050, mean_gen_no_contract_150, mean_gen_no_contract_base,
        mean_gen_toll_imperfect_0, mean_gen_toll_imperfect_050, mean_gen_toll_imperfect_150, mean_gen_toll_imperfect_base,
        mean_gen_cap_0, mean_gen_cap_050, mean_gen_cap_150, mean_gen_cap_base,
        mean_gen_collar_0, mean_gen_collar_050, mean_gen_collar_150, mean_gen_collar_base
    ]
    # Combine into one DataFrame with Mean and DownsideDeviation
    incentive_dd_df = DataFrame(
        ContractType = vcat(storage_contracts, generation_contracts),
        x_fac = vcat(storage_x_fac, generation_x_fac),
        AssetType = vcat(storage_asset, generation_asset),
        DownsideDeviation = vcat(storage_dds, generation_dds),
        MeanROIC = vcat(storage_means, generation_means)
    )


    all_means = vcat(storage_means, generation_means)

    # === Calculate Sortino Ratios ===
    all_sortino = (all_means .- r_f) ./ vcat(storage_dds, generation_dds)

    # === Add to incentive_dd_df DataFrame ===
    incentive_dd_df[!, :MeanROIC] = all_means
    incentive_dd_df[!, :SortinoRatio] = all_sortino

    append!(incentive_dd_df, DataFrame(
        ContractType = repeat(["No Contract", "Toll Imperfect", "Toll Perfect", "TB Perfect", "Collar"], inner=1),
        x_fac = fill("high_cyc", 5),
        AssetType = fill("Storage", 5),
        DownsideDeviation = [
            dd_no_contract_high_cyc,
            dd_toll_imperfect_high_cyc,
            dd_toll_perfect_high_cyc,
            dd_tb_perfect_high_cyc,
            dd_collar_high_cyc
        ],
        MeanROIC = [
            mean_no_contract_high_cyc,
            mean_toll_imperfect_high_cyc,
            mean_toll_perfect_high_cyc,
            mean_tb_perfect_high_cyc,
            mean_collar_high_cyc
        ],
        SortinoRatio = [
            (mean_no_contract_high_cyc - r_f) / dd_no_contract_high_cyc,
            (mean_toll_imperfect_high_cyc - r_f) / dd_toll_imperfect_high_cyc,
            (mean_toll_perfect_high_cyc - r_f) / dd_toll_perfect_high_cyc,
            (mean_tb_perfect_high_cyc - r_f) / dd_tb_perfect_high_cyc,
            (mean_collar_high_cyc - r_f) / dd_collar_high_cyc
        ]
    ))

    # Create a DataFrame for the current scenario
    current_results_df = DataFrame(
        ContractType = repeat(["No Contract", "Toll Imperfect", "Toll Perfect", "TB Perfect", "Collar"], inner=1),
        x_fac = fill("high_cyc", 5),
        AssetType = fill("Storage", 5),
        DownsideDeviation = [
            dd_no_contract_high_cyc,
            dd_toll_imperfect_high_cyc,
            dd_toll_perfect_high_cyc,
            dd_tb_perfect_high_cyc,
            dd_collar_high_cyc
        ],
        MeanROIC = [
            mean_no_contract_high_cyc,
            mean_toll_imperfect_high_cyc,
            mean_toll_perfect_high_cyc,
            mean_tb_perfect_high_cyc,
            mean_collar_high_cyc
        ],
        SortinoRatio = [
            (mean_no_contract_high_cyc - r_f) / dd_no_contract_high_cyc,
            (mean_toll_imperfect_high_cyc - r_f) / dd_toll_imperfect_high_cyc,
            (mean_toll_perfect_high_cyc - r_f) / dd_toll_perfect_high_cyc,
            (mean_tb_perfect_high_cyc - r_f) / dd_tb_perfect_high_cyc,
            (mean_collar_high_cyc - r_f) / dd_collar_high_cyc
        ]
    )

    # Append to incentive_dd_df (or create it if it doesn't exist)
    if @isdefined incentive_dd_df
        append!(incentive_dd_df, current_results_df)
    else
        incentive_dd_df = deepcopy(current_results_df)
    end

    mean_gen_no_contract_merch_fuel = mean(roic_gen_no_contract_merch_fuel)
    dd_gen_no_contract_merch_fuel = downside_deviation_mean(roic_gen_no_contract_merch_fuel)

    mean_gen_toll_imperfect_merch_fuel = mean(roic_gen_toll_imperfect_merch_fuel)
    dd_gen_toll_imperfect_merch_fuel = downside_deviation_mean(roic_gen_toll_imperfect_merch_fuel)

    mean_gen_cap_merch_fuel = mean(roic_gen_cap_merch_fuel)
    dd_gen_cap_merch_fuel = downside_deviation_mean(roic_gen_cap_merch_fuel)

    mean_gen_collar_merch_fuel = mean(roic_gen_collar_merch_fuel)
    dd_gen_collar_merch_fuel = downside_deviation_mean(roic_gen_collar_merch_fuel)

    # Create DataFrame for merch_fuel using correct variable names and 4 contract types
    merch_fuel_df = DataFrame(
        ContractType = ["No Contract", "Toll Imperfect", "Toll Perfect", "Collar"],
        x_fac = fill("merch_fuel", 4),
        AssetType = fill("Generation", 4),
        DownsideDeviation = [
            dd_gen_no_contract_merch_fuel,
            dd_gen_toll_imperfect_merch_fuel,
            dd_gen_cap_merch_fuel,
            dd_gen_collar_merch_fuel
        ],
        MeanROIC = [
            mean_gen_no_contract_merch_fuel,
            mean_gen_toll_imperfect_merch_fuel,
            mean_gen_cap_merch_fuel,
            mean_gen_collar_merch_fuel
        ],
        SortinoRatio = [
            (mean_gen_no_contract_merch_fuel - r_f) / dd_gen_no_contract_merch_fuel,
            (mean_gen_toll_imperfect_merch_fuel - r_f) / dd_gen_toll_imperfect_merch_fuel,
            (mean_gen_cap_merch_fuel - r_f) / dd_gen_cap_merch_fuel,
            (mean_gen_collar_merch_fuel - r_f) / dd_gen_collar_merch_fuel
        ]
    )

    # Append to main DataFrame (create it if it doesn't exist)
    if @isdefined incentive_dd_df
        append!(incentive_dd_df, merch_fuel_df)
    else
        incentive_dd_df = deepcopy(merch_fuel_df)
    end

    CSV.write(joinpath(results_dir, "downside_deviation_with_sortino.csv"), incentive_dd_df)


    println("Downside deviation summary saved to downside_deviation_summary.csv")