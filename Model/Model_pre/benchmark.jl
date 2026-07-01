solver = "HiGHS"

## General parameters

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

## General parameters

    base_ops_dir = "./recontract/ops/base_test/"
    results_dir = "./recontract/results/benchmark_test/"
    #price_choice
    mkpath(results_dir)

    #t_index = 1
    horizon = "week"
    scaling_factor_cost = 1e6

    if solver == "Gurobi"
        include("functions_mod.jl")
    elseif solver == "HiGHS"
        include("functions_mod_highs.jl")
    end
    include("load_data_benchmark.jl")
    include("load_dicts_benchmark.jl")

    base_ops_dir = "./recontract/ops/base_test/"
    results_dir = "./recontract/results/benchmark_test/"

## Storage parameters

    x_factor = 1.0
    x_factor_perfect = 0.0

    junk_bid_pct = Dict{Any, Any}()
    junk_bid_pct["ch"] = 0.0
    junk_bid_pct["dch"] = 0.0
    junk_bid_pct["reg"] = 0.95   # was 0.95
    junk_bid_pct["cont"] = 0.95  # was 0.95

    junk_bid_perf_pct = Dict{Any, Any}()
    junk_bid_perf_pct["ch"] = 0.0
    junk_bid_perf_pct["dch"] = 0.0
    junk_bid_perf_pct["reg"] = 0.0
    junk_bid_perf_pct["cont"] = 0.0

## Load benchmark files

    # energy, contingency, regulation, total
    bench_file = CSV.read("full_db_csv_22_23.csv",DataFrame)[:,2:end]

    # Make a copy to avoid modifying original (optional)
    bench_file_new = copy(bench_file)

    # Define the mapping from original suffix to new suffix
    suffix_map = Dict(
        ""    => "_energy",
        "_1"  => "_cont",
        "_2"  => "_reg",
        "_3"  => "_total"
    )

    newnames = Symbol[]
    for old in names(bench_file_new)
        # Match the site name and suffix, e.g. "Hornsdale_2"
        m = match(r"^(\w+?)(|_1|_2|_3)$", String(old))
        if m !== nothing
            site, suffix = m.captures
            push!(newnames, Symbol(site * suffix_map[suffix]))
        else
            push!(newnames, old) # if not matching, keep name unchanged
        end
    end

    rename!(bench_file_new, Pair.(names(bench_file_new), newnames))

    energy = bench_file_new[:,1:4:end]
    cont = bench_file_new[:,2:4:end]
    reg = bench_file_new[:,3:4:end]
    totals = bench_file_new[:,4:4:end]

    monthly = totals 
    print(monthly)

## Benchmark calcs

N = 6
imperf_mth_cf = zeros(24, N)
imperf_qtr_cf = zeros(8, N)
imperf_yr_cf = zeros(2, N)

perf_mth_cf = zeros(24, N)
perf_qtr_cf = zeros(8, N)
perf_yr_cf = zeros(2, N)

for n in 1:N
    stor_S_bench = n 
    price_choice_bench = stor.region[stor_S_bench]
    push!(pm_dict, "price_choice" => price_choice_bench)
    imperf_res = full_storage_dispatch_imperfect(pm_dict, stor_S_bench, horizon, junk_bid_pct, x_factor)
    imperf_mth_cf[:, n] = imperf_res["monthly_agg"][:, 2]
    imperf_qtr_cf[:, n] = imperf_res["quarterly_agg"][:, 2]
    imperf_yr_cf[:, n]  = imperf_res["yearly_agg"][:, 2]
    perf_res = full_storage_dispatch_imperfect(pm_dict, stor_S_bench, horizon, junk_bid_pct, 0)
    perf_mth_cf[:, n] = perf_res["monthly_agg"][:, 2]
    perf_qtr_cf[:, n] = perf_res["quarterly_agg"][:, 2]
    perf_yr_cf[:, n]  = perf_res["yearly_agg"][:, 2]
end


stor_names = string.(stor.name)

df_imperf_mth = DataFrame(imperf_mth_cf, Symbol.(stor_names))
df_imperf_qtr = DataFrame(imperf_qtr_cf, Symbol.(stor_names))
df_imperf_yr  = DataFrame(imperf_yr_cf,  Symbol.(stor_names))

df_perf_mth = DataFrame(perf_mth_cf, Symbol.(stor_names))
df_perf_qtr = DataFrame(perf_qtr_cf, Symbol.(stor_names))
df_perf_yr  = DataFrame(perf_yr_cf,  Symbol.(stor_names))

CSV.write(joinpath(results_dir, "benchm_imperf_mth_cf.csv"), df_imperf_mth)
CSV.write(joinpath(results_dir, "benchm_imperf_qtr_cf.csv"), df_imperf_qtr)
CSV.write(joinpath(results_dir, "benchm_imperf_yr_cf.csv"),  df_imperf_yr)
CSV.write(joinpath(results_dir, "benchm_perf_mth_cf.csv"),   df_perf_mth)
CSV.write(joinpath(results_dir, "benchm_perf_qtr_cf.csv"),   df_perf_qtr)
CSV.write(joinpath(results_dir, "benchm_perf_yr_cf.csv"),    df_perf_yr)

df_imperf_mth = DataFrame(CSV.File(joinpath(results_dir, "benchm_imperf_mth_cf.csv")))
df_imperf_qtr = DataFrame(CSV.File(joinpath(results_dir, "benchm_imperf_qtr_cf.csv")))
df_imperf_yr  = DataFrame(CSV.File(joinpath(results_dir, "benchm_imperf_yr_cf.csv")))

df_perf_mth   = DataFrame(CSV.File(joinpath(results_dir, "benchm_perf_mth_cf.csv")))
df_perf_qtr   = DataFrame(CSV.File(joinpath(results_dir, "benchm_perf_qtr_cf.csv")))
df_perf_yr    = DataFrame(CSV.File(joinpath(results_dir, "benchm_perf_yr_cf.csv")))



## Print graphs
using Plots

    # X axis
    xvals = 1:size(df_imperf_mth, 1)
    labels = names(df_imperf_mth)

    plot_list = []
    for i in 1:6
        y1 = df_imperf_mth[!, i] ./ 1000
        y2 = monthly[!, i] ./ 1000

        xlabel_i = i <= 3 ? "" : "Month"
        ylabel_i = (i % 3 == 1) ? "Gross profit per MW (\$000s)" : ""
        legend_i = (i == 6) ? :topright : false

        p = plot(
            xvals, y1,
            label="estimate",
            title=replace(string(labels[i]), "_" => " "),
            xlabel=xlabel_i,
            ylabel=ylabel_i,
            ylim=(0,100),

            legend=legend_i,

            fontfamily="Computer Modern",
            titlefontsize=8,
            guidefontsize=8,
            tickfontsize=7,
            legendfontsize=7
        )

        plot!(p, xvals, y2, label="actuals", linestyle=:dash)

        push!(plot_list, p)
    end

    panel_monthly = plot(
        plot_list...,
        layout=(2,3),
        fontfamily="Computer Modern"
    )

    display(panel_monthly)


    savefig(panel_monthly, joinpath(results_dir, "panel_monthly.png"))

    using Plots

    # X-axis: quarter index (1 through 8, assuming two years of 4 quarters)
    xvals = 1:size(df_imperf_qtr, 1)
    labels = names(df_imperf_qtr)  # Should correspond to your battery/site names

    plot_list = []

    for i in 1:6
        y1 = df_imperf_qtr[!, i]
        y2 = quarterly[!, i]   # assumes same column order and battery correspondence
        p = plot(xvals, y1, label="estimate", title=string(labels[i]), xlabel="Quarter", ylabel="Value")
        plot!(xvals, y2, label="actuals", linestyle=:dash)
        push!(plot_list, p)
    end

    # Arrange in a 2x3 grid
    panel_qtrly = plot(plot_list..., layout=(2, 3), size=(1200, 600), legend=:bottomright)

    display(panel_qtrly)

    using Plots

    # X-axis: year index (1, 2) assuming two years of data
    xvals = 1:size(df_imperf_yr, 1)
    labels = names(df_imperf_yr)  # Should match your battery/site names

    plot_list = []

    for i in 1:6
        y1 = df_imperf_yr[!, i]
        y2 = yearly[!, i]   # assumes column correspondence/order
        p = plot(xvals, y1,
                label = "estimate",
                title = string(labels[i]),
                xlabel = "Year",
                ylabel = "Value",
                lw = 2)
        plot!(xvals, y2,
            label = "actuals",
            linestyle = :dash,
            lw = 2)
        push!(plot_list, p)
    end

    # Arrange in a 2x3 grid panel
    panel_yrly = plot(plot_list..., layout = (2, 3), size = (1200, 600), legend = :best)

    display(panel_yrly)




## Percentage of perfects
# Monthly percentage of perfect (as fraction)
df_pop_mth = df_imperf_mth ./ df_perf_mth
# Quarterly
df_pop_qtr = df_imperf_qtr ./ df_perf_qtr
# Yearly
df_pop_yr = df_imperf_yr ./ df_perf_yr

# If you want percent:
df_pop_mth_percent = df_pop_mth .* 100
df_pop_qtr_percent = df_pop_qtr .* 100
df_pop_yr_percent  = df_pop_yr .* 100

df_pop_mth = DataFrame(df_pop_mth, names(df_imperf_mth))
df_pop_qtr = DataFrame(df_pop_qtr, names(df_imperf_qtr))
df_pop_yr  = DataFrame(df_pop_yr,  names(df_imperf_yr))

pop_mth = imperf_mth_cf ./ perf_mth_cf .* 100
pop_qtr = imperf_qtr_cf ./ perf_qtr_cf .* 100
pop_yr  = imperf_yr_cf  ./ perf_yr_cf .* 100

df_pop_mth = DataFrame(pop_mth, Symbol.(stor_names))
df_pop_qtr = DataFrame(pop_qtr, Symbol.(stor_names))
df_pop_yr = DataFrame(pop_yr, Symbol.(stor_names))
# ...repeating for qtr and yr

CSV.write(joinpath(results_dir, "benchm_pop_mth.csv"), df_pop_mth)
CSV.write(joinpath(results_dir, "benchm_pop_qtr.csv"), df_pop_qtr)
CSV.write(joinpath(results_dir, "benchm_pop_yr.csv"),  df_pop_yr)

# Calculate percent of perfect (actuals/perfect × 100) for benchmark
df_pop_mth_benchm = Matrix(monthly[:,1:6]) ./ df_perf_mth .* 100
df_pop_qtr_benchm = Matrix(quarterly[:,1:6]) ./ df_perf_qtr .* 100
df_pop_yr_benchm  = Matrix(yearly[:,1:6]) ./ df_perf_yr .* 100

CSV.write(joinpath(results_dir, "benchm_pop_mth_benchm.csv"), df_pop_mth_benchm)
CSV.write(joinpath(results_dir, "benchm_pop_qtr_benchm.csv"), df_pop_qtr_benchm)
CSV.write(joinpath(results_dir, "benchm_pop_yr_benchm.csv"),  df_pop_yr_benchm)


results_dir = "./recontract/results/benchmark/"

df_pop_mth = DataFrame(CSV.File(joinpath(results_dir, "benchm_pop_mth.csv")))
df_pop_qtr = DataFrame(CSV.File(joinpath(results_dir, "benchm_pop_qtr.csv")))
df_pop_yr  = DataFrame(CSV.File(joinpath(results_dir, "benchm_pop_yr.csv")))

df_pop_mth_benchm = DataFrame(CSV.File(joinpath(results_dir, "benchm_pop_mth_benchm.csv")))
df_pop_qtr_benchm = DataFrame(CSV.File(joinpath(results_dir, "benchm_pop_qtr_benchm.csv")))
df_pop_yr_benchm  = DataFrame(CSV.File(joinpath(results_dir, "benchm_pop_yr_benchm.csv")))


using Plots

xvals = 1:size(df_pop_mth_benchm, 1)      # E.g., 1:24
labels = names(df_pop_mth_benchm)

plot_list = []

for i in 1:6
    y_actual_pop  = df_pop_mth[!, i]
    y_estimate_pop = df_pop_mth_benchm[!, i]
    p = plot(
        xvals, y_actual_pop,
        label="actuals/perfect (%)", lw=2, color=:blue,
        title=string(labels[i]),
        xlabel="Month",
        ylabel="Percent of perfect",
        ylim=(0, 110),
        legend=:bottomright
    )
    plot!(
        xvals, y_estimate_pop,
        label="estimate/perfect (%)", lw=2, linestyle=:dash, color=:red
    )
    push!(plot_list, p)
end

panel_pop = plot(plot_list..., layout=(2, 3), size=(1200, 600), legend=:bottomright)
display(panel_pop)


using Plots

# --- MONTHLY PANEL OF POP ---

xvals = 1:size(df_pop_mth, 1)
labels = names(df_pop_mth)

plot_list = []

for i in 1:6
    y_pop = df_pop_mth[!, i] .* 100  # percent scale
    p = plot(
        xvals, y_pop,
        label = "pop (%)",
        title = string(labels[i]),
        xlabel = "Month",
        ylabel = "Percent of perfect",
        legend = :bottomright,
        ylim = (0, 110) # 0-100% plus a bit of headroom
    )
    push!(plot_list, p)
end

panel_pop_monthly = plot(plot_list..., layout = (2, 3), size = (1200, 600))
display(panel_pop_monthly)

# --- QUARTERLY PANEL OF POP ---

xvals_q = 1:size(df_pop_qtr, 1)
plot_list = []

for i in 1:6
    y_pop = df_pop_qtr[!, i] .* 100
    p = plot(
        xvals_q, y_pop,
        label = "pop (%)",
        title = string(labels[i]),
        xlabel = "Quarter",
        ylabel = "Percent of perfect",
        legend = :bottomright,
        ylim = (0, 110)
    )
    push!(plot_list, p)
end

panel_pop_quarterly = plot(plot_list..., layout = (2, 3), size = (1200, 600))
display(panel_pop_quarterly)

# --- YEARLY PANEL OF POP ---

xvals_y = 1:size(df_pop_yr, 1)
plot_list = []

for i in 1:6
    y_pop = df_pop_yr[!, i] .* 100
    p = plot(
        xvals_y, y_pop,
        label = "pop (%)",
        title = string(labels[i]),
        xlabel = "Year",
        ylabel = "Percent of perfect",
        legend = :bottomright,
        ylim = (0, 110)
    )
    push!(plot_list, p)
end

panel_pop_yearly = plot(plot_list..., layout = (2, 3), size = (1200, 600))
display(panel_pop_yearly)


## STOP


    N = 6
    imperf_mth_cf = zeros(24,N)
    imperf_qtr_cf = zeros(8,N)
    imperf_yr_cf = zeros(2,N)

    for n in 1:N
        stor_S_bench = n 
        price_choice_bench = stor.region[stor_S_bench]
        push!(pm_dict, "price_choice" => price_choice_bench)
        imperf_res = full_storage_dispatch_imperfect(pm_dict, stor_S_bench, horizon, junk_bid_pct,x_factor)
        imperf_mth_cf[:,n] = imperf_res["monthly_agg"][:,2]
        imperf_qtr_cf[:,n] = imperf_res["quarterly_agg"][:,2]
        imperf_yr_cf[:,n] = imperf_res["yearly_agg"][:,2]
        perf_res = full_storage_dispatch_imperfect(pm_dict, stor_S_bench, horizon, junk_bid_pct,0)
    end
    
    # Save DataFrames
    CSV.write(joinpath(results_dir, "benchm_monthly.csv"), monthly)
    CSV.write(joinpath(results_dir, "benchm_quarterly.csv"), quarterly)
    CSV.write(joinpath(results_dir, "benchm_yearly.csv"), yearly)

    # Convert result arrays to DataFrames and use sensible column names
    stor_names = string.(stor.name)  # Use your site names as column headers

    df_imperf_mth = DataFrame(imperf_mth_cf, Symbol.(stor_names))
    df_imperf_qtr = DataFrame(imperf_qtr_cf, Symbol.(stor_names))
    df_imperf_yr  = DataFrame(imperf_yr_cf,  Symbol.(stor_names))

    CSV.write(joinpath(results_dir, "benchm_imperf_mth_cf.csv"), df_imperf_mth)
    CSV.write(joinpath(results_dir, "benchm_imperf_qtr_cf.csv"), df_imperf_qtr)
    CSV.write(joinpath(results_dir, "benchm_imperf_yr_cf.csv"),  df_imperf_yr)
## Load saved benchmark files

    results_dir = "./recontract/results/benchmark/"

    # Load DataFrames
    monthly   = DataFrame(CSV.File(joinpath(results_dir, "benchm_monthly.csv")))
    quarterly = DataFrame(CSV.File(joinpath(results_dir, "benchm_quarterly.csv")))
    yearly    = DataFrame(CSV.File(joinpath(results_dir, "benchm_yearly.csv")))

    # Load imperfect counterfactual matrices back as DataFrames
    df_imperf_mth = DataFrame(CSV.File(joinpath(results_dir, "benchm_imperf_mth_cf.csv")))
    df_imperf_qtr = DataFrame(CSV.File(joinpath(results_dir, "benchm_imperf_qtr_cf.csv")))
    df_imperf_yr  = DataFrame(CSV.File(joinpath(results_dir, "benchm_imperf_yr_cf.csv")))








## Gen parameters

    gen_x_factor = 0.5
    gen_x_factor_perfect = 0.0

    gen_junk_bid_pct = Dict{Any, Any}()
    gen_junk_bid_pct["ch"] = 0.0
    gen_junk_bid_pct["dch"] = 0.0
    gen_junk_bid_pct["reg"] = 0.8
    gen_junk_bid_pct["cont"] = 0.8

    gen_junk_bid_perf_pct = Dict{Any, Any}()
    gen_junk_bid_perf_pct["ch"] = 0.0
    gen_junk_bid_perf_pct["dch"] = 0.0
    gen_junk_bid_perf_pct["reg"] = 0.8
    gen_junk_bid_perf_pct["cont"] = 0.8

## Resource selection

    stor_S = 3 

    gen_S = 1

## Storage dispatch imperfect and perfect

    imperf_res = full_storage_dispatch_imperfect(pm_dict, stor_S, horizon, junk_bid_pct,x_factor)
    perf_res = full_storage_dispatch_imperfect(pm_dict, stor_S, horizon, junk_bid_perf_pct,x_factor_perfect)

    imperf_qtr_cf = imperf_res["quarterly_agg"]
    perf_qtr_cf = perf_res["quarterly_agg"]

    imperf_mth_cf = imperf_res["monthly_agg"]
    perf_mth_cf = perf_res["monthly_agg"]   
    
## Save Storage dispatch as CSV    
    imperf_qtr_cf_csv = "imperf_qtr_cf.csv"
    CSV.write("$base_ops_dir$imperf_qtr_cf_csv",imperf_qtr_cf)

    perf_qtr_cf_csv = "perf_qtr_cf.csv"
    CSV.write("$base_ops_dir$perf_qtr_cf_csv",perf_qtr_cf)

    imperf_mth_cf_csv = "imperf_mth_cf.csv"
    CSV.write("$base_ops_dir$imperf_mth_cf_csv",imperf_mth_cf)

    perf_mth_cf_csv = "perf_mth_cf.csv"
    CSV.write("$base_ops_dir$perf_mth_cf_csv",perf_mth_cf)

## Generation dispatch imperfect and perfect

    imperf_res_gen = full_gen_dispatch_imperfect(pm_dict, gen_S, horizon, gen_junk_bid_pct,gen_x_factor) 
    perf_res_gen =   full_gen_dispatch_imperfect(pm_dict, gen_S, horizon, gen_junk_bid_perf_pct,gen_x_factor_perfect)

    gen_imperf_qtr_cf = imperf_res_gen["quarterly_agg"]
    gen_perf_qtr_cf = perf_res_gen["quarterly_agg"]

    gen_imperf_mth_cf = imperf_res_gen["monthly_agg"]
    gen_perf_mth_cf = perf_res_gen["monthly_agg"]

## Save Generation dispatch as CSV
    gen_imperf_qtr_cf_csv = "gen_imperf_qtr_cf.csv"
    CSV.write("$base_ops_dir$gen_imperf_qtr_cf_csv",gen_imperf_qtr_cf)

    gen_perf_qtr_cf_csv = "gen_perf_qtr_cf.csv"
    CSV.write("$base_ops_dir$gen_perf_qtr_cf_csv",gen_perf_qtr_cf)

    gen_imperf_mth_cf_csv = "gen_imperf_mth_cf.csv"
    CSV.write("$base_ops_dir$gen_imperf_mth_cf_csv",gen_imperf_mth_cf)

    gen_perf_mth_cf_csv = "gen_perf_mth_cf.csv"
    CSV.write("$base_ops_dir$gen_perf_mth_cf_csv",gen_perf_mth_cf)

## Read the Storage cashflow data from the CSV files

    imperf_qtr_cf_csv = "imperf_qtr_cf.csv"
    imperf_qtr_cf = CSV.read("$base_ops_dir$imperf_qtr_cf_csv",DataFrame)
    perf_qtr_cf_csv = "perf_qtr_cf.csv"
    perf_qtr_cf = CSV.read("$base_ops_dir$perf_qtr_cf_csv",DataFrame)

    imperf_mth_cf_csv = "imperf_mth_cf.csv"
    imperf_mth_cf = CSV.read("$base_ops_dir$imperf_mth_cf_csv",DataFrame)
    perf_mth_cf_csv = "perf_mth_cf.csv"
    perf_mth_cf = CSV.read("$base_ops_dir$perf_mth_cf_csv",DataFrame)

## Read the Generation cashflow data from the gen CSV files

    gen_imperf_qtr_cf_csv = "gen_imperf_qtr_cf.csv"
    gen_imperf_qtr_cf = CSV.read("$base_ops_dir$gen_imperf_qtr_cf_csv", DataFrame)
    gen_perf_qtr_cf_csv = "gen_perf_qtr_cf.csv"
    gen_perf_qtr_cf = CSV.read("$base_ops_dir$gen_perf_qtr_cf_csv", DataFrame)

    gen_imperf_mth_cf_csv = "gen_imperf_mth_cf.csv"
    gen_imperf_mth_cf = CSV.read("$base_ops_dir$gen_imperf_mth_cf_csv", DataFrame)
    gen_perf_mth_cf_csv = "gen_perf_mth_cf.csv"
    gen_perf_mth_cf = CSV.read("$base_ops_dir$gen_perf_mth_cf_csv", DataFrame)

## Convert to cashflow
    imperf_mth_cf = imperf_mth_cf[:,2]
    perf_mth_cf = perf_mth_cf[:,2]

    imperf_qtr_cf = imperf_qtr_cf[:,2]
    perf_qtr_cf = perf_qtr_cf[:,2]

    gen_imperf_mth_cf = gen_imperf_mth_cf[:,2]
    gen_perf_mth_cf = gen_perf_mth_cf[:,2]

    gen_imperf_qtr_cf = gen_imperf_qtr_cf[:,2]
    gen_perf_qtr_cf = gen_perf_qtr_cf[:,2]

## Calcualte TB Spread contract value 

    horizon = 4
    fairval_tb = fv_TB(pm_dict,stor_S,horizon)

    fair_val_tb_qtr = fairval_tb[1]
    perf_qtr_cf_tb = fairval_tb[3].sum_diff

    fair_val_tb_mth = fairval_tb[2]
    perf_mth_cf_tb = fairval_tb[4].sum_diff

## Calculate Cap contract value

    strike = 300
    fairval_cap = fv_cap(pm_dict,strike)

    fair_val_cap_qtr = fairval_cap[1]
    perf_qtr_cf_cap = fairval_cap[3].cap_cf

    fair_val_cap_mth = fairval_cap[2]
    perf_mth_cf_cap = fairval_cap[4].cap_cf

## Create stochastic simulations for Storage and Generation
    # create a vector which goes from 1:12 and then resets again, for 5 times.
    # This is used to plot the cashflow by month

    months = repeat(1:12, outer=6)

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

    # Generator scenarios
    gen_scenarios = zeros(Float64, num_months, num_scenarios)
    gen_scenarios_perfect = zeros(Float64, num_months, num_scenarios)
    gen_scenarios_cap = zeros(Float64, num_months, num_scenarios)

    for s in 1:num_scenarios
        for m in 1:num_months
            # Randomly pick one index from the indices for month m
            idx = sample(month_indices[m], 1; replace=true)[1]
            
            # Storage scenarios
            scenarios[m, s] = imperf_mth_cf[idx]
            scenarios_perfect[m, s] = perf_mth_cf[idx]
            scenarios_tb[m, s] = perf_mth_cf_tb[idx]

            # Generator scenarios
            gen_scenarios[m, s] = gen_imperf_mth_cf[idx]
            gen_scenarios_perfect[m, s] = gen_perf_mth_cf[idx]
            gen_scenarios_cap[m, s] = perf_mth_cf_cap[idx]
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

    for s in 1:100
        # Imperfect generator scenarios
        gen_quarters[1, s] = sum(gen_scenarios[1:3, s])    # Q1: Jan, Feb, Mar
        gen_quarters[2, s] = sum(gen_scenarios[4:6, s])    # Q2: Apr, May, Jun
        gen_quarters[3, s] = sum(gen_scenarios[7:9, s])    # Q3: Jul, Aug, Sep
        gen_quarters[4, s] = sum(gen_scenarios[10:12, s])  # Q4: Oct, Nov, Dec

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


## Assign variables to the stochastic samples

    imperfect_qtr_sample = df_long.value
    perfect_qtr_sample = df_long_perfect.value
    tb_qtr_sample = df_long_tb.value


    gen_imperfect_qtr_sample = df_long_gen.value
    gen_perfect_qtr_sample = df_long_gen_perfect.value
    gen_cap_qtr_sample = df_long_gen_cap.value


## Storage - Histograms of different forms of cashflows
    histogram(df_long.value,label="Quarterly Cashflow", title="Quarterly Cashflow Distribution", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability, alpha=0.1)
    histogram!(df_long_perfect.value, label="Perfect Quarterly Cashflow", title="Perfect Quarterly Cashflow Distribution", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability,alpha = 0.1)
    histogram!(df_long_tb.value, label="TB Quarterly Cashflow", title="TB Quarterly Cashflow Distribution", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability,alpha = 0.1)

## Generation - Histograms of different forms of cashflows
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


## Save merchant storage cashflows as CSV

    # Combine the DataFrames as before
    df_combined = DataFrame(imperf_cf = df_long.value .* 4)
    df_combined.perf_cf = df_long_perfect.value .* 4
    df_combined.tb_cf = df_long_tb.value .* 4
    df_combined

    # Set results directory
    results_dir = "./recontract/results/"
    csv_path = joinpath(results_dir, "qtr_cf_annualised.csv")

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

    # Ensure the results directory exists
    results_dir = "./recontract/results/"
    isdir(results_dir) || mkpath(results_dir)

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

    price_multiple = 1.0 #0.8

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
    no_contract_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,imperfect_qtr_sample,0.0,fair_val_toll_imperfect,1)

    # Imperfect Toll - Storage
    part_con_toll_imperfect_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,imperfect_qtr_sample,0.5,fair_val_toll_imperfect,1)
    full_con_toll_imperfect_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,imperfect_qtr_sample,1.0,fair_val_toll_imperfect,1)

    # Perfect Toll (Proxy) - Storage
    part_con_toll_perfect_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,perfect_qtr_sample,0.5,fair_val_toll_perfect,1)
    full_con_toll_perfect_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,perfect_qtr_sample,1.0,fair_val_toll_perfect,1)

    # TB 4 Contract - Storage
    part_con_tb_perfect_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,0.5,fair_val_toll_tb,1)
    full_con_tb_perfect_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,1.0,fair_val_toll_tb,1)

    # Collar - storage
    full_con_collar_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,collar_fv_cf,1.0,collar_fv_value,1)
    
    # Post collar contract cashflows 
    post_collar_imperf = full_con_collar_res["net_margin"]

    res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,1.0,fair_val_toll_tb,1)
    roic = res["roic"]
    mean_roic = mean(roic)  

## Generation - Contracted and uncontracted - Single point calculations
    # Uncontracted - Generation
    gen_no_contract_res = toll_fixed_price_ratios(pm_dict,gen_S,gen_imperfect_qtr_sample,gen_imperfect_qtr_sample,0.0,fair_val_gen_toll_imperfect,1)

    # Imperfect Toll - Generation
    gen_part_con_toll_imperfect_res = toll_fixed_price_ratios(pm_dict,gen_S,gen_imperfect_qtr_sample,gen_imperfect_qtr_sample,0.5,fair_val_gen_toll_imperfect,1)
    gen_full_con_toll_imperfect_res = toll_fixed_price_ratios(pm_dict,gen_S,gen_imperfect_qtr_sample,gen_imperfect_qtr_sample,1.0,fair_val_gen_toll_imperfect,1)

    # Cap Contract - Generation
    gen_part_con_cap_imperfect_res = toll_fixed_price_ratios(pm_dict,gen_S,gen_imperfect_qtr_sample,gen_cap_qtr_sample,0.5,fair_val_gen_cap_imperfect,1)
    gen_full_con_cap_imperfect_res = toll_fixed_price_ratios(pm_dict,gen_S,gen_imperfect_qtr_sample,gen_cap_qtr_sample,1.0,fair_val_gen_cap_imperfect,1)

    # Collar contract - generation 
    gen_full_con_collar_res = toll_fixed_price_ratios(pm_dict,stor_S,gen_imperfect_qtr_sample,gen_collar_fv_cf,1.0,gen_collar_fv_value,1)

    # Post collar contract cashflows 
    gen_post_collar_imperf = gen_full_con_collar_res["net_margin"]

    res = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample, gen_imperfect_qtr_sample, 0, fair_val_gen_toll_imperfect, 1)
        
    roic = res["roic"]
    mean_roic = mean(roic)    
    
    

## ROIC - Histogram comparison
    roic_no_con = no_contract_res["roic"]
    roic_perf_toll_con = full_con_toll_perfect_res["roic"]
    roic_imperf_toll_con = full_con_toll_imperfect_res["roic"]
    roic_tb_con = full_con_tb_perfect_res["roic"]
    roic_collar_con = full_con_collar_res["roic"]

    mean(roic_no_con)    
    mean(roic_tb_con)
    mean_margin = mean(full_con_toll_perfect_res["net_margin"])
    mean_margin = mean(no_contract_res["net_margin"])


    histogram(roic_no_con)
    histogram!(roic_perf_toll_con)
    histogram!(roic_tb_con)
    histogram!(roic_collar_con)

    plot(roic_no_con)
    plot!(roic_collar_con)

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
        res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,perfect_qtr_sample,n/100,fair_val_toll_perfect,1)    
        sortino_table[n] = res["sortino_r"]
        sharpe_table[n] = res["sharpe_r"]

        mean_Var_10_table[n] = res["mean_Var_10"]
        mean_CVaR_10_table[n] = res["mean_CVar_10"]

        mean_table[n] = res["mean_roic"]
        Var_10_table[n] = res["Var_10"]

        res_gear = toll_fixed_price_gearing(pm_dict,stor_S,imperfect_qtr_sample,perfect_qtr_sample,n/100,fair_val_toll_perfect,1)
        ts = termination_status(res_gear)
        print(ts)

        if ts == MOI.OPTIMAL
            debt = value.(res_gear[:debt])
            equity = value.(res_gear[:equity])
            total_capital = debt + equity
            gearing = debt ./ (debt + equity)
            eq_dist = value.(res_gear[:eq_distrib_qtr]).* 4
            eq_ret = eq_dist ./ equity
            eq_ret_table[n] = mean(eq_ret)
            optimal_table[n] = 1
            gearing_table[n] = gearing
        else
            eq_ret_table[n] = res["mean_roic"]
            optimal_table[n] = 0
        end
        
    end

    plot(sortino_table,ylim=[-1,10], label="Sortino Ratio", title="Sortino Ratio vs Contract Size", xlabel="Contract Size (as % of fair value)", ylabel="Sortino Ratio", legend=:topright)
    plot!(sharpe_table)

    plot!(-mean_Var_10_table)
    plot!(mean_CVaR_10_table)

    plot(optimal_table)
    plot(eq_ret_table)
    plot(gearing_table)

    max_value_sort, idx_sort = findmax(sortino_table)  # returns (5, 5)
    max_value_sharpe, idx_sharpe = findmax(sharpe_table)  # returns (5, 5)  

## Storage - Optimal contracting - TB4 Contract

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
        res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,n/100,fair_val_tb_qtr,1) 
        tb_sortino_table[n] = res["sortino_r"]
        tb_sharpe_table[n] = res["sharpe_r"]

        tb_mean_Var_10_table[n] = res["mean_Var_10"]
        tb_mean_CVaR_10_table[n] = res["mean_CVar_10"]

        tb_mean_table[n] = res["mean_roic"]
        tb_Var_10_table[n] = res["Var_10"]
        
        res_gear = toll_fixed_price_gearing(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,n/100,fair_val_tb_qtr,1)
        ts = termination_status(res_gear)
        print(ts)
        print(" n = $n, ")
        if ts == MOI.OPTIMAL
            debt = value.(res_gear[:debt])
            equity = value.(res_gear[:equity])
            total_capital = debt + equity
            gearing = debt ./ (debt + equity)
            eq_dist = value.(res_gear[:eq_distrib_qtr]).* 4
            eq_ret = eq_dist ./ equity
            tb_eq_ret_table[n] = mean(eq_ret)
            tb_optimal_table[n] = 1
            tb_gearing_table[n] = gearing
        else
            tb_eq_ret_table[n] = res["mean_roic"]
            tb_optimal_table[n] = 0
        end
    end

    plot(tb_sortino_table)#,ylim=[-1,3])
    plot!(tb_sharpe_table)


    plot(tb_optimal_table)
    plot(tb_eq_ret_table)
    plot(tb_gearing_table)

    max_value_sort_tb, idx_sort_tb = findmax(tb_sortino_table)  # returns (5, 5)
    max_value_sharpe_tb, idx_sharpe_tb = findmax(tb_sharpe_table)  # returns (5, 5)

    plot(tb_sharpe_table)
    plot!(tb_mean_Var_10_table)
    plot!(tb_mean_CVaR_10_table)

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
        res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,collar_fv_cf,n/100,collar_fv_value,1) 
        collar_sortino_table[n] = res["sortino_r"]
        collar_sharpe_table[n] = res["sharpe_r"]

        collar_mean_Var_10_table[n] = res["mean_Var_10"]
        collar_mean_CVaR_10_table[n] = res["mean_CVar_10"]

        collar_mean_table[n] = res["mean_roic"]
        collar_Var_10_table[n] = res["Var_10"]
        
        res_gear = toll_fixed_price_gearing(pm_dict,stor_S,imperfect_qtr_sample,collar_fv_cf,n/100,collar_fv_value,1)
        ts = termination_status(res_gear)
        print(ts)
        print(" n = $n, ")
        if ts == MOI.OPTIMAL
            debt = value.(res_gear[:debt])
            equity = value.(res_gear[:equity])
            total_capital = debt + equity
            gearing = debt ./ (debt + equity)
            eq_dist = value.(res_gear[:eq_distrib_qtr]).* 4
            eq_ret = eq_dist ./ equity
            collar_eq_ret_table[n] = mean(eq_ret)
            collar_optimal_table[n] = 1
            collar_gearing_table[n] = gearing
        else
            collar_eq_ret_table[n] = res["mean_roic"]
            collar_optimal_table[n] = 0
        end
    end

    plot(collar_sortino_table, label="Sortino Ratio", title="Sortino Ratio vs Contract Size", xlabel="Contract Size (as % of fair value)", ylabel="Sortino Ratio", legend=:topright )
    plot!(collar_sharpe_table, label="Sharpe Ratio")

    plot(collar_optimal_table)
    plot(collar_eq_ret_table)
    plot(collar_gearing_table)

    max_value_sort_collar, idx_sort_collar = findmax(collar_sortino_table)  # returns (5, 5)
    max_value_sharpe_collar, idx_sharpe_collar = findmax(collar_sharpe_table)  # returns (5, 5)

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
        res = toll_fixed_price_ratios(pm_dict,stor_S,post_collar_imperf,tb_qtr_sample,n/100,fair_val_tb_qtr,1) 
        post_collar_sortino_table[n] = res["sortino_r"]
        post_collar_sharpe_table[n] = res["sharpe_r"]

        post_collar_mean_Var_10_table[n] = res["mean_Var_10"]
        post_collar_mean_CVaR_10_table[n] = res["mean_CVar_10"]

        post_collar_mean_table[n] = res["mean_roic"]
        post_collar_Var_10_table[n] = res["Var_10"]
        
        res_gear = toll_fixed_price_gearing(pm_dict,stor_S,post_collar_imperf,tb_qtr_sample,n/100,fair_val_tb_qtr,1)
        ts = termination_status(res_gear)
        print(ts)
        print(" n = $n, ")
        if ts == MOI.OPTIMAL
            debt = value.(res_gear[:debt])
            equity = value.(res_gear[:equity])
            total_capital = debt + equity
            gearing = debt ./ (debt + equity)
            eq_dist = value.(res_gear[:eq_distrib_qtr]).* 4
            eq_ret = eq_dist ./ equity
            post_collar_eq_ret_table[n] = mean(eq_ret)
            post_collar_optimal_table[n] = 1
            post_collar_gearing_table[n] = gearing
        else
            post_collar_eq_ret_table[n] = res["mean_roic"]
            post_collar_optimal_table[n] = 0
        end
    end

    plot(post_collar_sortino_table, label="Sortino Ratio", title="Sortino Ratio vs Contract Size", xlabel="Contract Size (as % of fair value)", ylabel="Sortino Ratio", legend=:topright )
    plot!(post_collar_sharpe_table, label="Sharpe Ratio")

    plot(post_collar_optimal_table)
    plot(post_collar_eq_ret_table)
    plot(post_collar_gearing_table)

    post_max_value_sort_collar, post_idx_sort_collar = findmax(post_collar_sortino_table)
    post_max_value_sharpe_collar, post_idx_sharpe_collar = findmax(post_collar_sharpe_table)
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
        res = toll_fixed_price_ratios(pm_dict, stor_S, post_collar_imperf, perfect_qtr_sample, n/100, fair_val_toll_perfect, 1) 
        toll_collar_sortino_table[n] = res["sortino_r"]
        toll_collar_sharpe_table[n] = res["sharpe_r"]

        toll_collar_mean_Var_10_table[n] = res["mean_Var_10"]
        toll_collar_mean_CVaR_10_table[n] = res["mean_CVar_10"]

        toll_collar_mean_table[n] = res["mean_roic"]
        toll_collar_Var_10_table[n] = res["Var_10"]
        
        res_gear = toll_fixed_price_gearing(pm_dict, stor_S, post_collar_imperf, perfect_qtr_sample, n/100, fair_val_toll_perfect, 1)
        ts = termination_status(res_gear)
        print(ts)
        print(" n = $n, ")
        if ts == MOI.OPTIMAL
            debt = value.(res_gear[:debt])
            equity = value.(res_gear[:equity])
            total_capital = debt + equity
            gearing = debt ./ (debt + equity)
            eq_dist = value.(res_gear[:eq_distrib_qtr]) .* 4
            eq_ret = eq_dist ./ equity
            toll_collar_eq_ret_table[n] = mean(eq_ret)
            toll_collar_optimal_table[n] = 1
            toll_collar_gearing_table[n] = gearing
        else
            toll_collar_eq_ret_table[n] = res["mean_roic"]
            toll_collar_optimal_table[n] = 0
        end
    end

    plot(toll_collar_sortino_table, label="Sortino Ratio", title="Sortino Ratio vs Contract Size", xlabel="Contract Size (as % of fair value)", ylabel="Sortino Ratio", legend=:topright )
    plot!(toll_collar_sharpe_table, label="Sharpe Ratio")

    plot(toll_collar_optimal_table)
    plot(toll_collar_eq_ret_table)
    plot(toll_collar_gearing_table)

    toll_max_value_sort_collar, toll_idx_sort_collar = findmax(toll_collar_sortino_table)
    toll_max_value_sharpe_collar, toll_idx_sharpe_collar = findmax(toll_collar_sharpe_table)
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
        res = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample, gen_imperfect_qtr_sample, n/100, fair_val_gen_toll_imperfect, 1)
        gen_imperfect_toll_sortino_table[n] = res["sortino_r"]
        gen_imperfect_toll_sharpe_table[n] = res["sharpe_r"]
        gen_imperfect_toll_mean_Var_10_table[n] = res["mean_Var_10"]
        gen_imperfect_toll_mean_CVaR_10_table[n] = res["mean_CVar_10"]
        gen_imperfect_toll_mean_table[n] = res["mean_roic"]
        gen_imperfect_toll_Var_10_table[n] = res["Var_10"]

        res_gear = toll_fixed_price_gearing(pm_dict, gen_S, gen_imperfect_qtr_sample, gen_imperfect_qtr_sample, n/100, fair_val_gen_toll_imperfect, 1)
        ts = termination_status(res_gear)
        if ts == MOI.OPTIMAL
            debt = value.(res_gear[:debt])
            equity = value.(res_gear[:equity])
            total_capital = debt + equity
            gearing = debt ./ (debt + equity)
            eq_dist = value.(res_gear[:eq_distrib_qtr]) .* 4
            eq_ret = eq_dist ./ equity
            gen_imperfect_toll_eq_ret_table[n] = mean(eq_ret)
            gen_imperfect_toll_optimal_table[n] = 1
            gen_imperfect_toll_gearing_table[n] = gearing
        else
            gen_imperfect_toll_eq_ret_table[n] = res["mean_roic"]
            gen_imperfect_toll_optimal_table[n] = 0
        end
    end

    plot(gen_imperfect_toll_sortino_table)
    plot!(gen_imperfect_toll_sharpe_table)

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
        res = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample, gen_cap_qtr_sample, n/100, fair_val_gen_cap_imperfect, 1)
        gen_cap_sortino_table[n] = res["sortino_r"]
        gen_cap_sharpe_table[n] = res["sharpe_r"]
        gen_cap_mean_Var_10_table[n] = res["mean_Var_10"]
        gen_cap_mean_CVaR_10_table[n] = res["mean_CVar_10"]
        gen_cap_mean_table[n] = res["mean_roic"]
        gen_cap_Var_10_table[n] = res["Var_10"]

        res_gear = toll_fixed_price_gearing(pm_dict, gen_S, gen_imperfect_qtr_sample, gen_cap_qtr_sample, n/100, fair_val_gen_cap_imperfect, 1)
        ts = termination_status(res_gear)
        if ts == MOI.OPTIMAL
            debt = value.(res_gear[:debt])
            equity = value.(res_gear[:equity])
            total_capital = debt + equity
            gearing = debt ./ (debt + equity)
            eq_dist = value.(res_gear[:eq_distrib_qtr]) .* 4
            eq_ret = eq_dist ./ equity
            gen_cap_eq_ret_table[n] = mean(eq_ret)
            gen_cap_optimal_table[n] = 1
            gen_cap_gearing_table[n] = gearing
        else
            gen_cap_eq_ret_table[n] = res["mean_roic"]
            gen_cap_optimal_table[n] = 0
        end
    end

    plot(gen_cap_sortino_table)
    plot!(gen_cap_sharpe_table)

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
        res = toll_fixed_price_ratios(pm_dict, gen_S, gen_imperfect_qtr_sample, gen_collar_fv_cf, n/100, gen_collar_fv_value, 1)
        gen_collar_sortino_table[n] = res["sortino_r"]
        gen_collar_sharpe_table[n] = res["sharpe_r"]
        gen_collar_mean_Var_10_table[n] = res["mean_Var_10"]
        gen_collar_mean_CVaR_10_table[n] = res["mean_CVar_10"]
        gen_collar_mean_table[n] = res["mean_roic"]
        gen_collar_Var_10_table[n] = res["Var_10"]

        res_gear = toll_fixed_price_gearing(pm_dict, gen_S, gen_imperfect_qtr_sample, gen_collar_fv_cf, n/100, gen_collar_fv_value, 1)
        ts = termination_status(res_gear)
        if ts == MOI.OPTIMAL
            debt = value.(res_gear[:debt])
            equity = value.(res_gear[:equity])
            total_capital = debt + equity
            gearing = debt ./ (debt + equity)
            eq_dist = value.(res_gear[:eq_distrib_qtr]) .* 4
            eq_ret = eq_dist ./ equity
            gen_collar_eq_ret_table[n] = mean(eq_ret)
            gen_collar_optimal_table[n] = 1
            gen_collar_gearing_table[n] = gearing
        else
            gen_collar_eq_ret_table[n] = res["mean_roic"]
            gen_collar_optimal_table[n] = 0
        end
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
        res = toll_fixed_price_ratios(pm_dict, gen_S, gen_post_collar_imperf, tb_qtr_sample, n/100, fair_val_tb_qtr, 1)
        post_gen_collar_sortino_table[n] = res["sortino_r"]
        post_gen_collar_sharpe_table[n] = res["sharpe_r"]
        post_gen_collar_mean_Var_10_table[n] = res["mean_Var_10"]
        post_gen_collar_mean_CVaR_10_table[n] = res["mean_CVar_10"]
        post_gen_collar_mean_table[n] = res["mean_roic"]
        post_gen_collar_Var_10_table[n] = res["Var_10"]

        res_gear = toll_fixed_price_gearing(pm_dict, gen_S, gen_post_collar_imperf, tb_qtr_sample, n/100, fair_val_tb_qtr, 1)
        ts = termination_status(res_gear)
        print(ts)
        print(" n = $n, ")
        if ts == MOI.OPTIMAL
            debt = value.(res_gear[:debt])
            equity = value.(res_gear[:equity])
            total_capital = debt + equity
            gearing = debt ./ (debt + equity)
            eq_dist = value.(res_gear[:eq_distrib_qtr]) .* 4
            eq_ret = eq_dist ./ equity
            post_gen_collar_eq_ret_table[n] = mean(eq_ret)
            post_gen_collar_optimal_table[n] = 1
            post_gen_collar_gearing_table[n] = gearing
        else
            post_gen_collar_eq_ret_table[n] = res["mean_roic"]
            post_gen_collar_optimal_table[n] = 0
        end
    end

    plot(post_gen_collar_sortino_table, label="Sortino Ratio", title="Post Collar Gen: Sortino Ratio vs Contract Size", xlabel="Contract Size (as % of fair value)", ylabel="Sortino Ratio", legend=:topright)
    plot!(post_gen_collar_sharpe_table, label="Sharpe Ratio")

    plot(post_gen_collar_optimal_table)
    plot(post_gen_collar_eq_ret_table)
    plot(post_gen_collar_gearing_table)























# GEARING APPROACH
# 
include("functions_mod.jl")
include("load_data.jl")
include("load_dicts_stor.jl")

imperf_qtr_cf
price = fairval_toll[1]
res = toll_fixed_price_gearing(pm_dict,stor_S,imperfect_qtr_sample,perfect_qtr_sample,0.5,price,1)
ebitda = value.(res[:ebitda_qtr]) .*4

plot(ebitda)
histogram(ebitda,bins=40)
debt = value.(res[:debt])
equity = value.(res[:equity])
total_capital = debt + equity
gearing = debt ./ (debt + equity)
eq_dist = value.(res[:eq_distrib_qtr]).* 4
eq_ret = eq_dist ./ equity
mean_eq_ret = mean(eq_ret)
histogram(eq_ret,bins=40)
dscr_ave = value.(res[:dscr_ave])
dscr_min = value.(res[:dscr_min])

depn_qtr = value.(res[:depn_qtr])
cfads = value.(res[:cfads_qtr]).* 4
wacc = cfads ./ total_capital
ave_wacc = mean(wacc)
plot(wacc)
histogram(wacc,bins=40)


# TB 4


plot(perf_qtr_cf_tb)
plot!(imperf_qtr_cf)
plot(perf_qtr)
imperf_qtr_cf

res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,1.0,fair_val_tb_qtr,1)
roic = res["roic"]
ave_roic = mean(roic)
sortino_r = res["sortino_r"]
sharpe_r = res["sharpe_r"]
plot(roic)
histogram(roic,bins=20)
no_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,0.0,fair_val_tb_qtr,1)
no_roic = no_res["roic"]
histogram!(no_roic,bins=20)


mean(tb_qtr_sample)
fair_val_tb_qtr 

tb_qtr_sample

df_cross = DataFrame(imperf_qtr_sample = imperfect_qtr_sample, perfect_qtr_sample = perfect_qtr_sample, tb_qtr_sample = tb_qtr_sample)
df_cross.diff = imperfect_qtr_sample .- tb_qtr_sample

print(df_cross[1:50,:])
histogram(df_cross.diff)

histogram(tb_qtr_sample)
plot(tb_qtr_sample[1:100])
plot!(imperfect_qtr_sample[1:100])
plot(imperfect_qtr_sample .- tb_qtr_sample)
price = mean(tb_qtr_sample)
res = toll_fixed_price_gearing(pm_dict,stor_S,imperfect_qtr_sample,tb_qtr_sample,1.0,fair_val_tb_qtr,1)
ebitda = value.(res[:ebitda_qtr]) .*4

debt = value.(res[:debt])
equity = value.(res[:equity])
total_capital = debt + equity
gearing = debt ./ (debt + equity)
eq_dist = value.(res[:eq_distrib_qtr]).* 4
eq_ret = eq_dist ./ equity
mean_eq_ret = mean(eq_ret)
plot(eq_ret)

depn_qtr = value.(res[:depn_qtr])
cfads = value.(res[:cfads_qtr]).* 4
wacc = cfads ./ total_capital
ave_wacc = mean(wacc)
plot(wacc)
histogram(wacc,bins=40)



res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,net_collar_payments,1.0,collar_price,1)
roic = res["roic"]
ave_roic = mean(roic)
sortino_r = res["sortino_r"]
sharpe_r = res["sharpe_r"]
plot(roic)
histogram(roic,bins=20)
no_res = toll_fixed_price_ratios(pm_dict,stor_S,imperfect_qtr_sample,net_collar_payments,0.0,collar_price,1)
no_roic = no_res["roic"]
histogram!(no_roic,bins=20,alpha=0.1)





function collar_size(pm_dict,g,cashflow,floor_share_proj,cap_share_proj)

    DI_pd = 48
    DI_ph = 2

    scaling_factor_cost = 1e6 # $ to $000s
    Big_M = 10e8/scaling_factor_cost

    cashflow = cashflow ./ scaling_factor_cost

    gen_avail_f = pm_dict[:"gen_avail_f"]
    
    gen_g = pm_dict[:"stor"][g,:]
    c_i = gen_g.inv_cost
    c_f = gen_g.c_f
    finance_costs = pm_dict[:"finance_costs"]
    econ_life = gen_g.econ_life
    tax_life = gen_g.tax_life
    pmax = gen_g.pmax
    aux = gen_g.aux
    dur = gen_g.dur

    r_f = pm_dict[:"r_f"]
    k_d_margin = pm_dict[:"k_d_margin"]
    k_e_margin = pm_dict[:"k_e_margin"]
    tax_rate = pm_dict[:"tax_rate"]

    # debt sizing
    min_dscr = pm_dict[:"min_dscr"]
    ave_dscr = pm_dict[:"ave_dscr"]
    min_k_e_qtr = pm_dict[:"min_k_e_qtr"]
    min_k_e_yr = pm_dict[:"min_k_e_yr"]

    max_gearing = pm_dict[:"max_gearing"]

    # region selection
    price_choice = pm_dict[:"price_choice"]
    #demand_choice = pm_dict[:"demand_choice"]

    Nqtr = length(cashflow)

    k_d = r_f + k_d_margin
    k_e = r_f + k_e_margin
    d_t = econ_life - 15
    e_t = econ_life

    k_d_q = k_d/4
    k_e_q = k_e/4
    d_t_q = d_t*4
    e_t_q = e_t*4

    k_d_qtr = k_d_q / (1- ((1+k_d_q)^(-d_t_q))  )
    k_e_qtr = k_e_q / (1- ((1+k_e_q)^(-e_t_q))  )

    k_e_yr = k_e / (1- ((1+k_e)^(-e_t))  )

    mth_to_qtr = unique(gen_avail_f[:,[:scen_month,:scen_qtr]])
    qtr_to_yr = unique(gen_avail_f[:,[:scen_qtr,:scen_yr]])

    c_f_yr = c_f .* pmax ./ scaling_factor_cost
    c_f_qtr = c_f_yr / 4 
    c_f_mth = c_f_yr / 12 



    
    model = Model()
    solver_mip = Gurobi.Optimizer
    set_optimizer(model,solver_mip)

    @variable(model,cap_cf[q in 1:Nqtr]>=0)
    @variable(model,cap_thres >= 0)
    @variable(model,cap_aux[q in 1:Nqtr],Bin)
   
    @variable(model,floor_cf[q in 1:Nqtr]>=0)
    @variable(model,floor_thres >= 0)
    @variable(model,floor_aux[q in 1:Nqtr],Bin)

    @constraint(model,cCapFloor, cap_thres >= floor_thres )
    #@constraint(model,cMaxFloor, floor_thres <= k_d_q*c_i*pmax*(1.0+finance_costs)/scaling_factor_cost )

    @constraint(model,cCap1[q in 1:Nqtr], cap_cf[q] >= 0 )
    @constraint(model,cCap2[q in 1:Nqtr], cap_cf[q] >= cashflow[q]-cap_thres )
    @constraint(model,cCap3[q in 1:Nqtr], cap_cf[q] <= 0 + Big_M*cap_aux[q] )
    @constraint(model,cCap4[q in 1:Nqtr], cap_cf[q] <= cashflow[q]-cap_thres + Big_M*(1-cap_aux[q]) )

    @constraint(model,cFloor1[q in 1:Nqtr], floor_cf[q] >= 0 )
    @constraint(model,cFloor2[q in 1:Nqtr], floor_cf[q] >= floor_thres - cashflow[q] )
    @constraint(model,cFloor3[q in 1:Nqtr], floor_cf[q] <= 0 + Big_M*floor_aux[q] )
    @constraint(model,cFloor4[q in 1:Nqtr], floor_cf[q] <= floor_thres - cashflow[q] + Big_M*(1-floor_aux[q]) )

    @expression(model,net_cf[q in 1:Nqtr],cashflow[q] + floor_cf[q]*floor_share_proj - cap_cf[q]*cap_share_proj )
    @expression(model,ebitda_qtr[q in 1:Nqtr],net_cf[q] - c_f_qtr )

    @variable(model, debt >= 0)
    @variable(model, equity >= 0)

    @expression(model,debt_service_qtr[m in 1:Nqtr],k_d_qtr*debt)
    @expression(model,int_qtr[m in 1:Nqtr], NPFinancial.ipmt.(Real(k_d_q), m, d_t_q, -1)*debt)
    @expression(model,ppmt_qtr[m in 1:Nqtr],debt_service_qtr[m] - int_qtr[m])
    #@expression(model,ppmt_qtr_test[m in 1:Nqtr],NPFinancial.ppmt.(Real(k_d_q), m, d_t_q,-1)* debt)
    @expression(model,debt_out_qtr[m in 1:Nqtr],debt - sum(ppmt_qtr[n] for n in 1:m))

    @expression(model,depn_qtr[m in 1:Nqtr],c_i*pmax/(tax_life*4)/scaling_factor_cost)
    @expression(model,tax_qtr[q in 1:Nqtr],(ebitda_qtr[q]-depn_qtr[q])*tax_rate )

    @expression(model,cfads_qtr[q in 1:Nqtr],ebitda_qtr[q] - tax_qtr[q])
    @expression(model,eq_distrib_qtr[q in 1:Nqtr],cfads_qtr[q] - debt_service_qtr[q])
    @constraint(model,total_cap, debt + equity  == c_i*pmax*(1.0+finance_costs)/scaling_factor_cost )
    @constraint(model,max_gearing, debt == (debt + equity)*max_gearing )

    @constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
    @constraint(model,dscr_ave, sum(cfads_qtr[q] for q in 1:Nqtr) >= k_d_qtr*debt*ave_dscr*Nqtr )

    @constraint(model,min_eq_distrib_qtr[q in 1:Nqtr], eq_distrib_qtr[q] >= 0*min_k_e_qtr*equity )
    @constraint(model,eq_dist_ave, sum(eq_distrib_qtr[q] for q in 1:Nqtr) >= k_e_qtr*equity*Nqtr )

    @expression(model,offtaker_cf[q in 1:Nqtr],-floor_cf[q]*(1-floor_share_proj) + cap_cf[q]*(1-cap_share_proj) )
    @expression(model,offtaker_cf_ave, sum(offtaker_cf[q] for q in 1:Nqtr) )
    @constraint(model,cofftaker_cf_ave, offtaker_cf_ave == 0 )
    
    Nyear = Int(Nqtr ÷ 4)
    
    #@objective(model,Min,cap_thres - floor_thres)
    @objective(model,Min,floor_thres)
    
    #@variable(model, inv_equity >= 0)
    #@constraint(model, inv_equity_con, inv_equity * equity == 1)
    #@objective(model, Max, sum(eq_distrib_qtr[q] for q in 1:Nqtr) * inv_equity / Nyear)
    
    set_optimizer_attribute(model, "NonConvex", 2)

    #set_silent(model)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    set_optimizer_attribute(model, "OptimalityTol", 0.0001)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end

outp = collar_size(pm_dict,stor_S,imperf_qtr_cf,0.9,0.5)


# GAS 
# Model unit availability for an OCGT using mean-time to failure (MTTF) and mean-time to repair (MTTR)  
Ntimes = 210241
DI_ph = 2

MTTF_full = 567 # hours    
MTTF_full_DI = MTTF_full * DI_ph # 2 DI per hour    
MTTR_full = 44 # hours
MTTR_full_DI = MTTR_full * DI_ph # 2 DI per hour

MTTF_partial = 9401
MTTF_partial_DI = MTTF_partial * DI_ph # 2 DI per hour
MTTR_partial = 106  # hours
MTTR_partial_DI = MTTR_partial * DI_ph # 2 DI per hour
partial_derating = 0.1

Random.seed!(100)           # Set the seed for reproducibility
# generate uniformly distibuted random numbers for MTTF and MTTR
Nrands = 10000
rand_mttf = rand(Nrands)  # Randomly select MTTF events
rand_mttr = rand(Nrands)  # Randomly select MTTR events
rand_mttf_part = rand(Nrands)  # Randomly select MTTF events
rand_mttr_part = rand(Nrands) 

unforced_avail = 0.98

avails_full = zeros(Ntimes)
avails_partial = zeros(Ntimes) # Initialize availability array

index_start = 0
index_end = 0
#x = 2
for x in 1:Nrands
    # Generate MTTF and MTTR for each iteration
    up_time_full = Int(round(-MTTF_full_DI * log(rand_mttf[x]),digits=0))
    down_time_full = Int(round(-MTTR_full_DI * log(rand_mttr[x]),digits=0))
    # MTTF in DI
    if up_time_full > Ntimes - index_start
        up_time_full = Ntimes - index_start
        avails_full[(index_start+1):(index_start+up_time_full)] = ones(up_time_full)
        return
    else
        avails_full[(index_start+1):(index_start+up_time_full)] = ones(up_time_full)
    end
  
    if down_time_full > Ntimes - index_start - up_time_full
        down_time_full = Ntimes - index_start - up_time_full
        avails_full[(index_start+up_time_full+1):(index_start+up_time_full+down_time_full)] = zeros(down_time_full)
        return
    else
        avails_full[(index_start+up_time_full+1):(index_start+up_time_full+down_time_full)] = zeros(down_time_full)        
    end

    index_start += up_time_full + down_time_full 
end

plot(avails_full)
mean(avails_full)

# Partial outages
index_start_partial = 0

#x = 2
for x in 1:Nrands
    # Generate MTTF and MTTR for each iteration
    up_time_part = Int(round(-MTTF_partial_DI * log(rand_mttf_part[x]),digits=0))
    down_time_part = Int(round(-MTTR_partial_DI * log(rand_mttr_part[x]),digits=0))
    # MTTF in DI
    if up_time_part > Ntimes - index_start_partial
        up_time_part = Ntimes - index_start_partial
        avails_partial[(index_start_partial+1):(index_start_partial+up_time_part)] = ones(up_time_part) .* 1.0
        return
    else
        avails_partial[(index_start_partial+1):(index_start_partial+up_time_part)] = ones(up_time_part) .* 1.0
    end
  
    if down_time_part > Ntimes - index_start_partial - up_time_part
        down_time_part = Ntimes - index_start_partial - up_time_part
        avails_partial[(index_start_partial+up_time_part+1):(index_start_partial+up_time_part+down_time_part)] = ones(down_time_part) .* (1 - partial_derating)    
        return
    else
        avails_partial[(index_start_partial+up_time_part+1):(index_start_partial+up_time_part+down_time_part)] = ones(down_time_part) .* (1 - partial_derating)
    end
    index_start_partial += up_time_part + down_time_part
end

plot(avails_partial)

avails_df = DataFrame(avail_full=avails_full, avail_partial=avails_partial)
avails_df.avail_all =   avails_df.avail_full .* avails_df.avail_partial .* unforced_avail
plot(avails_df.avail_all, label="Availability", title="Availability of OCGT", xlabel="Time", ylabel="Availability", legend=:topright    )
avails_df_csv = "avails_df.csv"
CSV.write("$base_ops_dir$avails_df_csv", avails_df)








tesla_qtr = CSV.read("tesla_qtr.csv",DataFrame)[:,1]
tesla_mth = CSV.read("full_db_csv.csv",DataFrame)[4:end,5]
lake_bonn_mth = CSV.read("full_db_csv.csv",DataFrame)[4:end,9]  
wand_mth = CSV.read("full_db_csv.csv",DataFrame)[4:end,13]  
gann_mth = CSV.read("full_db_csv.csv",DataFrame)[4:end,17]  
ball_mth = CSV.read("full_db_csv.csv",DataFrame)[4:end,21]  
wallg_mth = CSV.read("full_db_csv.csv",DataFrame)[4:end,25] 
tesla_mth_float = parse.(Float64, tesla_mth)
lake_bonn_mth_float = parse.(Float64, lake_bonn_mth)
wand_mth_float = parse.(Float64, wand_mth)  
gann_mth_float = parse.(Float64, gann_mth)
ball_mth_float = parse.(Float64, ball_mth)
wallg_mth_float = parse.(Float64, wallg_mth)



# Histograms for all mth cashflows
histogram(tesla_mth_float, bins=20, title="Tesla Monthly  Gross Margin Distribution", xlabel="Gross Margin", ylabel="Frequency", normalize=:probability)
histogram(lake_bonn_mth_float, bins=20, title="Lake Bonn Monthly Gross Margin Distribution", xlabel="Gross Margin", ylabel="Frequency",normalize=:probability)
histogram(wand_mth_float, bins=20, title="Wandoan Monthly Gross Margin Distribution", xlabel="Gross Margin", ylabel="Frequency",normalize=:probability)
histogram(gann_mth_float, bins=20, title="Gannawarra Monthly Gross Margin Distribution", xlabel="Gross Margin", ylabel="Frequency", normalize=:probability)
histogram(ball_mth_float, bins=20, title="Ballarat Monthly Gross Margin Distribution", xlabel="Gross Margin", ylabel="Frequency", normalize=:probability)
histogram(wallg_mth_float, bins=20,  title="Wallgrove Monthly Gross Margin Distribution", xlabel="Gross Margin", ylabel="Frequency", normalize=:probability)



mean_imperf_qtr_cf = mean(imperf_qtr_cf)
mean_perf_qtr_cf = mean(perf_qtr_cf)

plot(perf_qtr_cf)
plot!(imperf_qtr_cf)
plot!(tesla_qtr)

plot(imperf_mth_cf)
plot!(tesla_mth_float)
plot!(lake_bonn_mth_float)
plot!(wand_mth_float)
plot!(gann_mth_float)   
plot!(ball_mth_float)
plot!(wallg_mth_float)



plot!(imperf_qtr_cf/1000)
plot!(perf_qtr_cf)

histogram(tesla_mth_float, bins=20, label="Tesla Monthly Cashflow", title="Tesla Monthly Cashflow Distribution", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability)
histogram(imperf_mth_cf, bins=20, label="Imperfect Monthly Cashflow", title="Tesla Monthly Cashflow Distribution", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability)

# Fit a log-normal distribution to the data

# Sampling
# Create monte carlo distribution from 1000 samples of log-normal random walk distribution from imperf_qtr_cf
# log-normal distribution

mu = mean(log.(imperf_qtr_cf))#*1.0785#*1.0595
sigma = std(log.(imperf_qtr_cf))#*0.1#*0.5    
log_dist = LogNormal(mu, sigma)
N_samples = 10000
Random.seed!(11)
samples = rand(log_dist, N_samples)
# Example: keep only samples less than a certain value
max_value = maximum(imperf_qtr_cf)  # or pick a specific value
samples = min.(samples, max_value)
min_value = 0
samples = max.(samples, min_value)

#samples = samples[samples .> min_value]
average_sample = mean(samples)
Nyear
Nqtr = length(imperf_qtr_cf)
c_f_qtr = stor.c_f[stor_S]/4
c_i = stor.inv_cost[stor_S]
sample_ebitda_qtr = samples .- c_f_qtr
mean_sample_ebitda_qtr = mean(sample_ebitda_qtr)
mean_sample_ebitda_yr = mean_sample_ebitda_qtr * 4 
roic = mean_sample_ebitda_yr / c_i

histogram(samples, bins=500, label="Log-normal Distribution", title="Log-normal Distribution of Cashflow", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability,xlims=(0,500_000))
histogram!(imperf_qtr_cf,bins=50, label="Imperfect Storage", title="Quarterly Cashflow Distribution", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability)

# Create normal distribution from 1000 samples of normal distribution from imperf_qtr_cf
mu = mean(imperf_qtr_cf)    
sigma = std(imperf_qtr_cf)
normal_dist = Normal(mu, sigma)
N_samples = 10000

Random.seed!(11)
samples = rand(normal_dist, N_samples)
# Example: keep only samples less than a certain value
max_value = 800000 #quantile(samples, 0.99)  # or pick a specific value 
samples = samples[samples .< max_value]
min_value = 0
samples = samples[samples .> min_value]
average_sample = mean(samples)
histogram(samples, bins=500, label="Normal Distribution", title="Normal Distribution of Cashflow", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability)


p10_sample = quantile(samples, 0.1)
p25_sample = quantile(samples, 0.25)
p50_sample = quantile(samples, 0.5)
p90_sample = quantile(samples, 0.9)
p95_sample = quantile(samples, 0.95)
p99_sample = quantile(samples, 0.99)
max_sample = maximum(samples)

p10_actual = quantile(imperf_qtr_cf, 0.1)
p25_actual = quantile(imperf_qtr_cf, 0.25)
p50_actual = quantile(imperf_qtr_cf, 0.5)
p90_actual = quantile(imperf_qtr_cf, 0.9)
p95_actual = quantile(imperf_qtr_cf, 0.95)
p99_actual = quantile(imperf_qtr_cf, 0.99)
max_actual = maximum(imperf_qtr_cf)

samples = imperf_qtr_cf

include("functions_mod.jl")
include("load_data.jl")
include("load_dicts_stor.jl")

outp = collar_size(pm_dict,stor_S,samples,0.9,0.5)

floor_thres = value.(outp[:floor_thres])*scaling_factor_cost
cap_thres = value.(outp[:cap_thres])*scaling_factor_cost
gm_uncontract = samples
gm_contract = value.(outp[:net_cf]).*scaling_factor_cost

ebitda_qtr = value.(outp[:ebitda_qtr]).*scaling_factor_cost
eq_distrib_qtr = value.(outp[:eq_distrib_qtr]).*scaling_factor_cost
net_cf = value.(outp[:net_cf]).*scaling_factor_cost
cfads_qtr = value.(outp[:cfads_qtr]).*scaling_factor_cost

debt = value.(outp[:debt]).*scaling_factor_cost
equity = value.(outp[:equity]).*scaling_factor_cost
capital = debt + equity
gearing_ratio = debt / (debt + equity)

roe = eq_distrib_qtr .* 4 ./ equity
roa = gm_contract .* 4 ./ capital
roa_uncontracted = gm_uncontract .* 4 ./ capital

k_e_act = mean(eq_distrib_qtr) / equity *4
ave_roe = mean(roe)

min_gm_uncontract = minimum(roa_uncontracted)
min_gm_contract = minimum(roa)
ave_gm_uncontract = mean(roa_uncontracted)
ave_gm_contract = mean(roa)

cap_cf = value.(outp[:cap_cf])*scaling_factor_cost
plot(cap_cf, label="Cap CF", title="Cap CF", xlabel="Quarter", ylabel="Cashflow", legend=:topright)
plot!(samples)

plot(roa)
plot!(roa_uncontracted)

plot(roe)



stor_S
mean(imperf_qtr_cf)*4
stor.inv_cost[2]
wac = mean(imperf_qtr_cf)*4 / stor.inv_cost[2]

histogram(samples, bins=100, label="Uncontracted", title="Log-normal Distribution of Cashflow", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability)
histogram!(net_cf,bins=100, label="Contracted",normalize=:probability)

# after `using StatsPlots`
density(samples;
    label="Uncontracted",
    title="Distribution of Cashflow",
    xlabel="Cashflow",
    ylabel="Probability Density",
    legend=:topright,
    linewidth=2,
    xlims=(0,500_000)
)

density!(net_cf;
    label="Contracted",
    linewidth=2
)




# TOLL CONTRACTS

tesla_qtr = CSV.read("tesla_qtr.csv",DataFrame)[:,1]

perf_qtr_cf
imperf_qtr_cf = tesla_qtr
plot(perf_qtr_cf)
plot!(imperf_qtr_cf)
plot!(tesla_qtr/500)

histogram(tesla_qtr,bins=10)

fairval_toll = 1.0* fv_toll(perf_qtr_cf)

# No contract
res = toll_fixed_price_ratios(pm_dict,stor_S,imperf_qtr_cf,perf_qtr_cf,0.0,fairval_toll,1)
roic = res["roic"]
ave_roic = mean(roic)
sortino_r = res["sortino_r"]
sharpe_r = res["sharpe_r"]

ares = toll_fixed_price_ratios(pm_dict,stor_S,imperf_qtr_cf,perf_qtr_cf,1.0,fairval_toll,1)
aroic = res["roic"]


sd1 = downside_deviation_mean(roic)
sd2 = downside_deviation_mean(aroic)


plot(roic)
plot!(aroic)
histogram(roic)
histogram!(aroic)
histogram(roic,bins=20)

sortino_table = zeros(100)
sharpe_table = zeros(100)
mean_Var_10_table = zeros(100)
mean_CVaR_10_table = zeros(100)
mean_table = zeros(100)
Var_10_table = zeros(100)

#imperf_qtr_cf = samples

for n in 1:100
    res = toll_fixed_price_ratios(pm_dict,stor_S,tesla_qtr,perf_qtr_cf,n/100,fairval_toll,1)    
    sortino_table[n] = res["sortino_r"]
    sharpe_table[n] = res["sharpe_r"]

    mean_Var_10_table[n] = res["mean_Var_10"]
    mean_CVaR_10_table[n] = res["mean_CVar_10"]

    mean_table[n] = res["mean_roic"]
    Var_10_table[n] = res["Var_10"]
end

plot(sortino_table)
plot!(sharpe_table)
plot!(mean_Var_10_table)
plot!(mean_CVaR_10_table)

plot(Var_10_table ./ mean_table,ylim=[0,2])
plot(Var_10_table)

mean_Var_10_table[90:100]
Var_10_table

print(sortino_table[1:10])#87%
print(sharpe_table[90:100])#95%


# SPREAD CONTRACTS


gen_avail_f = pm_dict[:"gen_avail_f"]
price_choice = pm_dict[:"price_choice"]

price_matrix = gen_avail_f[:, [:scen_day, :scen_month, :scen_qtr]]
price_matrix.prices = round.(gen_avail_f[!,price_choice],digits=0)


pricfix = price_matrix[price_matrix.scen_day.==1,:prices]

g = stor_S

gen_avail_f = pm_dict[:"gen_avail_f"]

    gen_g = pm_dict[:"stor"][g,:]
    c_i = gen_g.inv_cost
    c_f = gen_g.c_f
    finance_costs = pm_dict[:"finance_costs"]
    econ_life = gen_g.econ_life
    tax_life = gen_g.tax_life
    pmax = gen_g.pmax
    aux = gen_g.aux
    dur = gen_g.dur

    price_choice = pm_dict[:"price_choice"]
    demand_choice = pm_dict[:"demand_choice"]

    price_matrix = gen_avail_f[:, [:scen_day, :scen_month, :scen_qtr, :scen_yr]]
    price_matrix.prices = round.(gen_avail_f[!,price_choice],digits=0)

    plot(price_matrix.prices)

    X = 4  # example value

    # Step 1: Group by scen_day and compute top X and bottom X averages and their difference
    grouped = groupby(price_matrix, :scen_day)

    daily_diff_df = combine(grouped) do df
        sorted_prices = sort(df.prices)
        n = length(sorted_prices)
        ave_all = mean(sorted_prices)
        top_avg = mean(sorted_prices[end-X+1:end])
        bottom_avg = mean(sorted_prices[1:X])
        diff = top_avg - bottom_avg
        (; scen_day = df.scen_day[1],
        scen_month = df.scen_month[1],
        scen_qtr = df.scen_qtr[1],
        scen_yr = df.scen_yr[1],
        top_bottom_diff = diff,
        top_av = top_avg,
        bot_av = bottom_avg,
        ave_al = ave_all)
    end

println(daily_diff_df[end-40:end,:])

quarterly_diff_df = combine(groupby(daily_diff_df, :scen_qtr)) do df
avg_diff = mean(df.top_bottom_diff)
total_ave = mean(df.ave_al)
return (; scen_qtr = df.scen_qtr[1], avg_top_bottom_diff = avg_diff, ave_all = total_ave)
end


# List of FCAS columns
fcas_cols = [:fcas1, :fcas2, :fcas3, :fcas4, :fcas5, :fcas6, :fcas7, :fcas8]

fcas_avg_by_qtr = combine(groupby(gen_avail_f, :scen_qtr)) do df
    avg_vals = map(c -> mean(skipmissing(df[!, c])), fcas_cols)
    NamedTuple{(:scen_qtr, fcas_cols...)}((df.scen_qtr[1], avg_vals...))
end

# Now add a new column with the sum of the averages for each quarter
fcas_avg_by_qtr.total_avg_fcas = sum.(eachrow(fcas_avg_by_qtr[:, fcas_cols]))


plot(quarterly_diff_df[:,2],label="TB4")
plot!(fcas_avg_by_qtr[:,:total_avg_fcas],label="FCAS")
plot!(tesla_qtr./90 ./24,label="Tesla Qtr")
plot!(imperf_qtr_cf./90 ./24, right_axis=true, label="Imperf Cashflow")

plot!(quarterly_diff_df[:,3],label="AvePrices")



print(daily_diff_df[1,:top_bottom_diff])
pricfix_sorted = sort(pricfix)
print(pricfix_sorted)

plo

(85+88+90+92)/4

plot(daily_diff_df.scen_day)

plot(daily_diff_df.top_av,ylim=[0,300])
plot!(daily_diff_df.bot_av)
plot!(daily_diff_df.ave_al)
plot!(daily_diff_df.top_bottom_diff)

histogram(daily_diff_df.top_bottom_diff,xlim=[0,1000])


    month_agg = combine(groupby(daily_diff_df, :scen_month), :top_bottom_diff => sum => :sum_diff)
    qtr_agg = combine(groupby(daily_diff_df, :scen_qtr), :top_bottom_diff => sum => :sum_diff)
    qtr_agg_mean = combine(groupby(daily_diff_df, :scen_qtr), :top_bottom_diff => mean => :mean_diff)
    
    plot(qtr_agg_mean.mean_diff)
 
histogram(qtr_agg_mean.mean_diff)

qtr_agg
    plot(qtr_agg.scen_qtr)
    plot(qtr_agg.sum_diff.* X )
    plot!(perf_qtr_cf)
    # Step 2a: Aggregate and sum by scen_month and multiply by X
    month_agg = combine(groupby(daily_diff_df, :scen_month), :top_bottom_diff => sum => :sum_diff)
    month_agg.sum_diff .*= X

    # Step 2b: Aggregate and sum by scen_qtr and multiply by X
    qtr_agg = combine(groupby(daily_diff_df, :scen_qtr), :top_bottom_diff => sum => :sum_diff)
    qtr_agg.sum_diff .*= X

    fv_qtr = mean(qtr_agg.sum_diff)
    fv_month = mean(month_agg.sum_diff)    


perf_qtr_cf
imperf_qtr_cf

horizon = 1
fairval_tb = fv_TB(pm_dict,stor_S,horizon)

fair_val_tb_qtr = fairval_tb[1]
perf_qtr_cf_tb = fairval_tb[3].sum_diff

plot(perf_qtr_cf_tb)
plot!(imperf_qtr_cf)
imperf_qtr_cf

res = toll_fixed_price_ratios(pm_dict,stor_S,imperf_qtr_cf,perf_qtr_cf_tb,0.50,fair_val_tb_qtr,1)
roic = res["roic"]
ave_roic = mean(roic)
sortino_r = res["sortino_r"]
sharpe_r = res["sharpe_r"]
plot(roic)
histogram(roic,bins=20)


plot(imperf_qtr_cf)

plot!(perf_qtr_cf_tb)


NTB = 300
tb_sortino_table = zeros(NTB)
tb_sharpe_table = zeros(NTB)
tb_mean_Var_10_table = zeros(NTB)
tb_mean_CVaR_10_table = zeros(NTB)
tb_mean_table = zeros(NTB)
tb_Var_10_table = zeros(NTB)

for n in 1:NTB
    res = toll_fixed_price_ratios(pm_dict,stor_S,imperf_qtr_cf,perf_qtr_cf_tb,n/NTB,fair_val_tb_qtr,1) 
    tb_sortino_table[n] = res["sortino_r"]
    tb_sharpe_table[n] = res["sharpe_r"]

    tb_mean_Var_10_table[n] = res["mean_Var_10"]
    tb_mean_CVaR_10_table[n] = res["mean_CVar_10"]

    tb_mean_table[n] = res["mean_roic"]
    tb_Var_10_table[n] = res["Var_10"]
end

plot(tb_sortino_table)#,ylim=[-1,3])
plot!(tb_sharpe_table)

plot(tb_sharpe_table)
plot!(tb_mean_Var_10_table)
plot!(tb_mean_CVaR_10_table)

plot(Var_10_table ./ mean_table,ylim=[0,2])
plot(Var_10_table)

mean_Var_10_table[90:100]
Var_10_table

print(sortino_table[80:90])#87%
print(sharpe_table[90:100])#95%
