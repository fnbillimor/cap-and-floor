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
using XLSX

include("functions_mod.jl")
include("load_data_benchmark.jl")
include("load_dicts_stor.jl")

#t_index = 1
horizon = "week"
stor_S = 1# 
x_factor = 1.0
scaling_factor_cost = 1e6

base_ops_dir = "./recontract/ops/"

perf_res = full_storage_dispatch_perfect(pm_dict, stor_S, horizon)

monthly_fcas_reg_disp = perf_res["monthly_agg_fcas_reg"]
monthly_fcas_cont_disp = perf_res["monthly_agg_fcas_cont_disp"]



imperf_qtr_cf = imperf_res["quarterly_agg"]
perf_qtr_cf = perf_res["quarterly_agg"]

imperf_qtr_cf_csv = "imperf_qtr_cf.csv"
CSV.write("$base_ops_dir$imperf_qtr_cf_csv",imperf_qtr_cf)

perf_qtr_cf_csv = "perf_qtr_cf.csv"
CSV.write("$base_ops_dir$perf_qtr_cf_csv",perf_qtr_cf)

imperf_mth_cf = imperf_res["monthly_agg"]
perf_mth_cf = perf_res["monthly_agg"]   

imperf_mth_cf_csv = "imperf_mth_cf.csv"
CSV.write("$base_ops_dir$imperf_mth_cf_csv",imperf_mth_cf)

perf_mth_cf_csv = "perf_mth_cf.csv"
CSV.write("$base_ops_dir$perf_mth_cf_csv",perf_mth_cf)

imperf_qtr_cf_csv = "imperf_qtr_cf.csv"
imperf_qtr_cf = CSV.read("$base_ops_dir$imperf_qtr_cf_csv",DataFrame)
perf_qtr_cf_csv = "perf_qtr_cf.csv"
perf_qtr_cf = CSV.read("$base_ops_dir$perf_qtr_cf_csv",DataFrame)

imperf_mth_cf_csv = "imperf_mth_cf.csv"
imperf_mth_cf = CSV.read("$base_ops_dir$imperf_mth_cf_csv",DataFrame)
perf_mth_cf_csv = "perf_mth_cf.csv"
perf_mth_cf = CSV.read("$base_ops_dir$perf_mth_cf_csv",DataFrame)




price_choice


#t_index = 1
horizon = "week"
stor_S = 3# 
x_factor = 1.0
scaling_factor_cost = 1e6
junk_bid_pct = Dict{Any, Any}()
junk_bid_pct["ch"] = 0.7
junk_bid_pct["dch"] = 0.7
junk_bid_pct["reg"] = 0.3
junk_bid_pct["cont"] = 0.3


imperf_res = full_storage_dispatch_imperfect(pm_dict, stor_S, horizon, junk_bid_pct,x_factor)
perf_res = full_storage_dispatch_perfect(pm_dict, stor_S, horizon)

tesla_qtr = CSV.read("tesla_qtr.csv",DataFrame)[:,1]


imperf_qtr_cf = imperf_res["quarterly_agg"]
perf_qtr_cf = perf_res["quarterly_agg"]

imperf_qtr_cf_csv = "imperf_qtr_cf.csv"
CSV.write("$base_ops_dir$imperf_qtr_cf_csv",imperf_qtr_cf)

perf_qtr_cf_csv = "perf_qtr_cf.csv"
CSV.write("$base_ops_dir$perf_qtr_cf_csv",perf_qtr_cf)

imperf_mth_cf = imperf_res["monthly_agg"]
perf_mth_cf = perf_res["monthly_agg"]   

imperf_mth_cf_csv = "imperf_mth_cf.csv"
CSV.write("$base_ops_dir$imperf_mth_cf_csv",imperf_mth_cf)

perf_mth_cf_csv = "perf_mth_cf.csv"
CSV.write("$base_ops_dir$perf_mth_cf_csv",perf_mth_cf)

imperf_qtr_cf_csv = "imperf_qtr_cf.csv"
imperf_qtr_cf = CSV.read("$base_ops_dir$imperf_qtr_cf_csv",DataFrame)
perf_qtr_cf_csv = "perf_qtr_cf.csv"
perf_qtr_cf = CSV.read("$base_ops_dir$perf_qtr_cf_csv",DataFrame)

imperf_mth_cf_csv = "imperf_mth_cf.csv"
imperf_mth_cf = CSV.read("$base_ops_dir$imperf_mth_cf_csv",DataFrame)
perf_mth_cf_csv = "perf_mth_cf.csv"
perf_mth_cf = CSV.read("$base_ops_dir$perf_mth_cf_csv",DataFrame)


# Convert to cashflow
imperf_mth_cf = imperf_mth_cf[:,2]
perf_mth_cf = perf_mth_cf[:,2]

imperf_qtr_cf = imperf_qtr_cf[:,2]
perf_qtr_cf = perf_qtr_cf[:,2]

mean_imperf_qtr_cf = mean(imperf_qtr_cf)
mean_perf_qtr_cf = mean(perf_qtr_cf)

plot(perf_qtr_cf)
plot!(imperf_qtr_cf)
plot!(tesla_qtr)

plot!(imperf_qtr_cf/1000)
plot!(perf_qtr_cf)

quarterly_pop = imperf_qtr_cf ./ perf_qtr_cf
plot(quarterly_pop, label="Quarterly Population", title="Quarterly Population", xlabel="Quarter", ylabel="Population", legend=:topright)
ave_quarterly_pop = mean(quarterly_pop)

ave_pop = mean_imperf_qtr_cf / mean_perf_qtr_cf
sum_pop = sum(imperf_qtr_cf) / sum(perf_qtr_cf)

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
#max_value = 800000 #quantile(samples, 0.99)  # or pick a specific value
#samples = samples[samples .< max_value]
#min_value = 0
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
histogram!(imperf_qtr_cf,bins=500, label="Imperfect Storage", title="Quarterly Cashflow Distribution", xlabel="Cashflow", ylabel="Frequency", legend=:topright,normalize=:probability)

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
    @constraint(model,cofftaker_cf_ave, offtaker_cf_ave >= 0 )
    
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


function fv_toll(perf_cashflow)
    fv = mean(perf_cashflow)
    return fv
end

function fv_TB(pm_dict,g,horizon)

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

    price_matrix = gen_avail_f[:, [:scen_day, :scen_month, :scen_qtr]]
    price_matrix.prices = round.(gen_avail_f[!,price_choice],digits=0)

    X = horizon  # example value

    # Step 1: Group by scen_day and compute top X and bottom X averages and their difference
    grouped = groupby(price_matrix, :scen_day)

    daily_diff_df = combine(grouped) do df
        sorted_prices = sort(df.prices)
        n = length(sorted_prices)
        top_avg = mean(sorted_prices[end-X+1:end])
        bottom_avg = mean(sorted_prices[1:X])
        diff = top_avg - bottom_avg
        (; scen_day = df.scen_day[1],
        scen_month = df.scen_month[1],
        scen_qtr = df.scen_qtr[1],
        top_bottom_diff = diff)
    end

    # Step 2a: Aggregate and sum by scen_month and multiply by X
    month_agg = combine(groupby(daily_diff_df, :scen_month), :top_bottom_diff => sum => :sum_diff)
    month_agg.sum_diff .*= X

    # Step 2b: Aggregate and sum by scen_qtr and multiply by X
    qtr_agg = combine(groupby(daily_diff_df, :scen_qtr), :top_bottom_diff => sum => :sum_diff)
    qtr_agg.sum_diff .*= X

    fv_qtr = mean(qtr_agg.sum_diff)
    fv_month = mean(month_agg.sum_diff)    
    return fv_qtr, fv_month, qtr_agg, month_agg
end


function toll_fixed_price_gearing(pm_dict,g,imperf_cashflow,floating_cashflow,vol,price,perf_flag)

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

    @expression(model,wh_gross_margin[q in 1:Nqtr],imperf_cashflow[q])
    @expression(model,deriv_in[q in 1:Nqtr],price)   
    
    if perf_flag
        deriv_out_cf = floating_cashflow
    else
        deriv_out_cf = imperf_cashflow
    end

    @expression(model,deriv_out[q in 1:Nqtr],deriv_out_cf[q])
    @expression(model,deriv_net[q in 1:Nqtr],vol*(deriv_in[q]-deriv_out[q]))   
    @expression(model,net_margin[q in 1:Nqtr],wh_gross_margin[q]+deriv_net[q])
 
    @expression(model,net_cf[q in 1:Nqtr],net_margin[q] )
    @expression(model,ebitda_qtr[q in 1:Nqtr],net_cf[q] - c_f_qtr )

    @variable(model, debt >= 0)
    @variable(model, equity >= 0)

    @expression(model,total_cap,c_i*pmax*(1.0+finance_costs)/scaling_factor_cost )

    @expression(model,debt_service_qtr[m in 1:Nqtr],k_d_qtr*debt)
    @expression(model,int_qtr[m in 1:Nqtr], NPFinancial.ipmt.(Real(k_d_q), m, d_t_q, -1)*debt)
    @expression(model,ppmt_qtr[m in 1:Nqtr],debt_service_qtr[m] - int_qtr[m])
    #@expression(model,ppmt_qtr_test[m in 1:Nqtr],NPFinancial.ppmt.(Real(k_d_q), m, d_t_q,-1)* debt)
    @expression(model,debt_out_qtr[m in 1:Nqtr],debt - sum(ppmt_qtr[n] for n in 1:m))

    @expression(model,depn_qtr[m in 1:Nqtr],c_i*pmax/(tax_life*4)/scaling_factor_cost)
    @expression(model,tax_qtr[q in 1:Nqtr],(ebitda_qtr[q]-depn_qtr[q])*tax_rate )

    @expression(model,cfads_qtr[q in 1:Nqtr],ebitda_qtr[q] - tax_qtr[q])
    @expression(model,eq_distrib_qtr[q in 1:Nqtr],cfads_qtr[q] - debt_service_qtr[q])
    @constraint(model,ctotal_cap, debt + equity  == total_cap)
    @constraint(model,max_gearing, debt <= (debt + equity)*max_gearing )

    @constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
    @constraint(model,dscr_ave, sum(cfads_qtr[q] for q in 1:Nqtr) >= k_d_qtr*debt*ave_dscr*Nqtr )

    @constraint(model,min_eq_distrib_qtr[q in 1:Nqtr], eq_distrib_qtr[q] >= 0*min_k_e_qtr*equity )
    #@constraint(model,eq_dist_ave, sum(eq_distrib_qtr[q] for q in 1:Nqtr) >= k_e_qtr*equity*Nqtr )

    Nyear = Int(Nqtr ÷ 4)
    
    @variable(model, inv_equity >= 0)
    @constraint(model, inv_equity_con, inv_equity * equity == 1)
    @objective(model, Max, sum(eq_distrib_qtr[q] for q in 1:Nqtr) * inv_equity / Nyear)
    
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

function downside_deviation_mean(returns::Vector{<:Real})
    μ = mean(returns)
    negative_deviations = min.(0, returns .- μ)
    return sqrt(mean(negative_deviations .^ 2))
end

# Assuming roic is your vector and p is the quantile
function cvar(x, p)
    threshold = quantile(x, p)
    tail = x[x .<= threshold]
    isempty(tail) ? NaN : mean(tail)
end

function upside_deviation_mean(returns::Vector{<:Real})
    μ = mean(returns)
    negative_deviations = max.(0, returns .- μ)
    return sqrt(mean(negative_deviations .^ 2))
end

function toll_fixed_price_ratios(pm_dict,g,imperf_cashflow,floating_cashflow,vol,price,perf_flag)

    DI_pd = 48
    DI_ph = 2

    scaling_factor_cost = 1e6 # $ to $000s
    Big_M = 10e8/scaling_factor_cost

    #cashflow = cashflow ./ scaling_factor_cost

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

    Nqtr = length(imperf_cashflow)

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

    c_f_yr = c_f .* pmax 
    c_f_qtr = c_f_yr / 4 
    c_f_mth = c_f_yr / 12 

    if perf_flag == 1
        deriv_out_cf = floating_cashflow
    else
        deriv_out_cf = imperf_cashflow
    end

    wh_gross_margin = imperf_cashflow
    deriv_in = price
    deriv_out = deriv_out_cf
    deriv_net_unit = deriv_in .- deriv_out
    deriv_net = deriv_net_unit .* vol
    net_margin = wh_gross_margin .+ deriv_net
    net_cf = net_margin
    ebitda_qtr =  net_cf .- c_f_qtr
    ebitda_ann_qtr = ebitda_qtr .* 4 

    total_cap = c_i*pmax*(1.0+finance_costs)

    roic = ebitda_ann_qtr ./ total_cap
    mean_roic = mean(roic) 
    stdev_roic = std(roic)
    down_dev_roic = downside_deviation_mean(roic)
    up_dev_roic = upside_deviation_mean(roic)
    
    sharpe_r = (mean_roic - r_f)/stdev_roic
    sortino_r = (mean_roic - r_f)/down_dev_roic
    sortino_r_upside = (mean_roic - r_f)/up_dev_roic

    Var_5 = quantile(roic,0.05)
    Var_10 = quantile(roic,0.1)
    Var_15 = quantile(roic,0.15)
    Var_20 = quantile(roic,0.20)
    Var_25 = quantile(roic,0.25)

    mean_Var_5 = (mean_roic - r_f) / Var_5
    mean_Var_10 = (mean_roic - r_f) / Var_10
    mean_Var_15 = (mean_roic - r_f) / Var_15
    mean_Var_20 = (mean_roic - r_f) / Var_20
    mean_Var_25 = (mean_roic - r_f) / Var_25  

    CVaR_5 = cvar(roic, 0.05)
    CVaR_10 = cvar(roic, 0.10)
    CVaR_15 = cvar(roic, 0.15)
    CVaR_20 = cvar(roic, 0.20)
    CVaR_25 = cvar(roic, 0.25)

    mean_CVar_5 = (mean_roic - r_f) / CVaR_5
    mean_CVar_10 = (mean_roic - r_f) / CVaR_10
    mean_CVar_15 = (mean_roic - r_f) / CVaR_15
    mean_CVar_20 = (mean_roic - r_f) / CVaR_20
    mean_CVar_25 = (mean_roic - r_f) / CVaR_25  

    result_dict = Dict{Any,Any}()
    push!(result_dict, "roic" => roic)
    push!(result_dict, "mean_roic" => mean_roic)
        
    push!(result_dict, "sharpe_r" => sharpe_r)
    push!(result_dict, "sortino_r" => sortino_r)
    push!(result_dict, "mean_CVar_5" => mean_CVar_5)
    
    push!(result_dict, "mean_Var_5" => mean_Var_5)
    
    push!(result_dict, "mean_Var_10" => mean_Var_10)
    
    push!(result_dict, "mean_CVar_10" => mean_CVar_10)

    push!(result_dict, "Var_10" => Var_10)

    return result_dict
end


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
