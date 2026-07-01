function extract_times(pm_dict,horizon,t_index)
    
    gen_avail_all = pm_dict[:"gen_avail_f"]
    # Extract the specified time index
    if horizon == "year"
        gen_avail_ft = gen_avail_all[gen_avail_all.scen_yr .== t_index,:]
    elseif horizon == "quarter"
        gen_avail_ft = gen_avail_all[gen_avail_all.scen_qtr .== t_index,:]
    elseif horizon == "month"
        gen_avail_ft = gen_avail_all[gen_avail_all.scen_month .== t_index,:]
    elseif horizon == "week"
        gen_avail_ft = gen_avail_all[gen_avail_all.scen_week .== t_index,:]
    elseif horizon == "day"
        gen_avail_ft = gen_avail_all[gen_avail_all.scen_day .== t_index,:]
    else
        error("Invalid horizon specified. Use 'year', 'quarter', 'month', 'week', or 'day'.")
    end

    return gen_avail_ft
end

function add_uncert(pm_dict,gen_avail_ft,t_index,x_factor)
    # region selection
    price_choice = pm_dict[:"price_choice"]
    demand_choice = pm_dict[:"demand_choice"]

    price_o = round.(gen_avail_ft[!,price_choice],digits=0)
    fcas_o = round.(gen_avail_ft[!,[:fcas1,:fcas2,:fcas3,:fcas4,:fcas5,:fcas6,:fcas7,:fcas8]],digits=0)

    # Get DI (1 to 48)
    DI = gen_avail_ft.DI

    # Get Cauchy distributions
    price_uncert = pm_dict[:"hh_price_uncert"]
    distr_n_vec = Cauchy.(price_uncert.loc, price_uncert.scale)

    # Seed for reproducibility
    Random.seed!(123+t_index)

    # Generate price deviation: 1 value per row
    price_dev = [rand(distr_n_vec[di]) for di in DI]

    # Generate FCAS deviations: each is a 1×8 row vector
    fcas_dev = [rand(distr_n_vec[di], 8) for di in DI]

    # Convert to a matrix: stack vertically into Ntime × 8 array
    fcas_dev_matrix = reduce(vcat, [f' for f in fcas_dev])  # transpose each to row vector before vcat
    price_o = round.(gen_avail_ft[!, price_choice], digits=2)
    fcas_o = round.(gen_avail_ft[!, [:fcas1, :fcas2, :fcas3, :fcas4, :fcas5, :fcas6, :fcas7, :fcas8]], digits=2)

    price = round.(clamp.(price_o .- (price_dev .* x_factor) , -1000, 17500),digits=2)
    fcas = round.(clamp.(fcas_o .- (fcas_dev_matrix .* x_factor), 0, 17500),digits=2)

    result_dict = Dict{Any,Any}()
    push!(result_dict, "price_act" => price_o)
    push!(result_dict, "fcas_act" => fcas_o)
    push!(result_dict, "price_est" => price)
    push!(result_dict, "fcas_est" => fcas)

    return result_dict
end


function gen_dispatch_imperfect(pm_dict,g,price_result_dict,gen_avail_ft,horizon,t_index,junk_bid_pct)

    DI_pd = 48
    DI_ph = 2

    stor_g = pm_dict[:"gen_disp"]
    c_i = stor_g.inv_cost[g]
    c_f = stor_g.c_f[g]
    c_v = stor_g.c_v[g]
    econ_life = stor_g.econ_life[g]
    tax_life = stor_g.tax_life[g]
    pmax = stor_g.pmax[g]
    ramp_up = stor_g.ramp_up[g]
    ramp_down = stor_g.ramp_down[g]
    min_load = stor_g.min_load[g]
    min_up = stor_g.min_up[g]
    min_down = stor_g.min_down[g]
    start_cost = stor_g.start_cost[g]
    shut_cost = stor_g.shut_cost[g]
    heat_rate = stor_g.heat_rate[g]
    vom = stor_g.vom[g]
    avail_index = stor_g.avail_index[g]
    aux = stor_g.aux[g]

    avail = gen_avail_ft[!,string(avail_index)]
    fuel_cost_index = pm_dict[:"fuel_cost_index"]
    fuel_cost = gen_avail_ft[!,fuel_cost_index]

    price_est = price_result_dict["price_est"] 
    fcas_est =  price_result_dict["fcas_est"]
    
    price_act = price_result_dict["price_act"] 
    fcas_act =  price_result_dict["fcas_act"]


    dch_mlf = pm_dict[:"dch_mlf"]

    cycles_per_day = 1
    if horizon == "day"
        maxper = 1
    elseif horizon == "week"
        maxper = 7
    elseif horizon == "month"
        maxper = 30
    elseif horizon == "quarter"
        maxper = 90
    elseif horizon == "year"
        maxper = 365
    else
        error("Invalid horizon specified. Use 'day', 'week', 'month', 'quarter', or 'year'.")
    end
    max_cycles = maxper*cycles_per_day

    result_dict = Dict{Any,Any}()
    model = Model()

    Ntime = nrow(gen_avail_ft)

    Nfcas = 8
    fcas_util = zeros(Nfcas)
    fcas_util[1:3].=0
    fcas_util[4]=0.2
    fcas_util[5:7].=0
    fcas_util[8]=-0.1
    degrad = 0.03

    Random.seed!(456+t_index+100)           # Set the seed for reproducibility
    d_en_dch = Uniform(0, 1)           # Uniform distribution on [0, 1]
    accepted_bids_dch = 1 .- junk_bid_pct[:"dch"] #(junk_bid_pct .* rand(d_en_dch, Ntime))

    Random.seed!(456+t_index+5)           # Set the seed for reproducibility
    d_fcas = Uniform(0, 1)           # Uniform distribution on [0, 1]
    accepted_bids_fcas_reg = 1 .- (junk_bid_pct[:"reg"]) #(junk_bid_pct .* rand(d_fcas, Ntime,Nfcas))

    Random.seed!(456+t_index+6)           # Set the seed for reproducibility
    d_fcas = Uniform(0, 1)           # Uniform distribution on [0, 1]
    accepted_bids_fcas_cont = 1 .- (junk_bid_pct[:"cont"]) #(junk_bid_pct .* rand(d_fcas, Ntime,Nfcas))

    @variable(model, p_d[t in 1:Ntime] >= 0)
    @variable(model, u_d[t in 1:Ntime], Bin)
    @variable(model, start_d[t in 1:Ntime], Bin)
    #@variable(model, shut_d[t in 1:Ntime], Bin) 
    @variable(model, fcas_d[t in 1:Ntime,n in 1:Nfcas] >= 0)

    # operational constraints
    @constraint(model,p_d_max[t in 1:Ntime],p_d[t] <= pmax*u_d[t]*avail[t])
    @constraint(model,p_d_max1[t in 1:Ntime],p_d[t] <= accepted_bids_dch*pmax*u_d[t])
    @constraint(model,p_d_min[t in 1:Ntime],p_d[t] >= pmax*u_d[t]*min_load*avail[t])

    @expression(model,price_est_t[t in 1:Ntime], price_est[t])
    @expression(model,price_act_t[t in 1:Ntime], price_act[t])
    @expression(model,fcas_act_t[t in 1:Ntime,n in 1:Nfcas] , fcas_act[t,n])
    @expression(model,fcas_est_t[t in 1:Ntime,n in 1:Nfcas] , fcas_est[t,n])
    @expression(model,tot_fcas_act_t[t in 1:Ntime] , sum(fcas_act[t,n] for n in 1:Nfcas) )
    @expression(model,tot_fcas_est_t[t in 1:Ntime] , sum(fcas_est[t,n] for n in 1:Nfcas) )
    @expression(model,avail_t[t in 1:Ntime],avail[t])
    @expression(model,srmc_t[t in 1:Ntime], (fuel_cost[t]*heat_rate) + vom)
    @expression(model,fuel_mwh[t in 1:Ntime], (fuel_cost[t]*heat_rate))
    @expression(model,fuel_gj[t in 1:Ntime], (fuel_cost[t]))
    @expression(model,vom_t[t in 1:Ntime],  vom)
    

    # constraint for defining a unit start from the change in the unit commitment variable u_d
    @constraint(model,start_con[t in 2:Ntime], start_d[t] >= u_d[t]-u_d[t-1])
    @constraint(model,start_con1[t in 1], start_d[t] >= u_d[t])   
    #@constraint(model,shut_con[t in 2:Ntime], shut_d[t] >= u_d[t-1]-u_d[t])
    #@constraint(model,shut_con1[t in 1], shut_d[t] == 0)
    
    @constraint(model,fcas_d_max_reg[t in 1:Ntime,n in [4 8]] , fcas_d[t,n] <= pmax*accepted_bids_fcas_reg)
    @constraint(model,fcas_d_max_cont1[t in 1:Ntime,n in 1:3], fcas_d[t,n] <= pmax*accepted_bids_fcas_cont)
    @constraint(model,fcas_d_max_cont2[t in 1:Ntime,n in 5:7] , fcas_d[t,n] <= pmax*accepted_bids_fcas_cont)
    @constraint(model,fcas_d_max_raise[t in 1:Ntime,n in 1:3] ,p_d[t] + fcas_d[t,n] + fcas_d[t,4] <= pmax)
    @constraint(model,fcas_d_max_lower[t in 1:Ntime,n in 5:7] ,fcas_d[t,n] + fcas_d[t,8] <= p_d[t])

    @expression(model,spot_rev_di[t in 1:Ntime], (price_est[t])*dch_mlf*p_d[t]*(1-aux)  / DI_ph )
    @expression(model,spot_cost_di[t in 1:Ntime], ((fuel_cost[t]*heat_rate) + vom)*p_d[t] / DI_ph )
    @expression(model,fcas_rev_di[t in 1:Ntime,n in 1:Nfcas],fcas_d[t,n]*(fcas_est[t,n] + price_est[t]*fcas_util[n])/ DI_ph )

    @expression(model,start_cost_di[t in 1:Ntime], start_d[t]*start_cost )  

    @expression(model,net_rev_di[t in 1:Ntime],
        spot_rev_di[t]
        -spot_cost_di[t]
        +sum(fcas_rev_di[t,n] for n in 1:Nfcas)
        - start_cost_di[t]  )
   
    @expression(model,net_prof_di[t in 1:Ntime],net_rev_di[t] )

    @expression(model,sum_prof_di,sum(net_prof_di[t] for t in 1:Ntime))
    @objective(model,Max,sum_prof_di)

    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)
    #set_silent(model)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 0.01)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end


function gen_dispatch_perfect(pm_dict,g,price_result_dict,gen_avail_ft,horizon)

    DI_pd = 48
    DI_ph = 2

    stor_g = pm_dict[:"gen_disp"]
    c_i = stor_g.inv_cost[g]
    c_f = stor_g.c_f[g]
    c_v = stor_g.c_v[g]
    econ_life = stor_g.econ_life[g]
    tax_life = stor_g.tax_life[g]
    pmax = stor_g.pmax[g]
    ramp_up = stor_g.ramp_up[g]
    ramp_down = stor_g.ramp_down[g]
    min_load = stor_g.min_load[g]
    min_up = stor_g.min_up[g]
    min_down = stor_g.min_down[g]
    start_cost = stor_g.start_cost[g]
    shut_cost = stor_g.shut_cost[g]
    heat_rate = stor_g.heat_rate[g]
    vom = stor_g.vom[g]
    avail_index = stor_g.avail_index[g]
    aux = stor_g.aux[g]

    avail = gen_avail_ft[!,string(avail_index)]
    fuel_cost_index = pm_dict[:"fuel_cost_index"]
    fuel_cost = gen_avail_ft[!,fuel_cost_index]

    price_est = price_result_dict["price_act`"] 
    fcas_est =  price_result_dict["fcas_act"]
    

    dch_mlf = pm_dict[:"dch_mlf"]

    cycles_per_day = 1
    if horizon == "day"
        maxper = 1
    elseif horizon == "week"
        maxper = 7
    elseif horizon == "month"
        maxper = 30
    elseif horizon == "quarter"
        maxper = 90
    elseif horizon == "year"
        maxper = 365
    else
        error("Invalid horizon specified. Use 'day', 'week', 'month', 'quarter', or 'year'.")
    end
    max_cycles = maxper*cycles_per_day

    result_dict = Dict{Any,Any}()
    model = Model()

    Ntime = nrow(gen_avail_ft)

    Nfcas = 8
    fcas_util = zeros(Nfcas)
    fcas_util[1:3].=0
    fcas_util[4]=0.2
    fcas_util[5:7].=0
    fcas_util[8]=-0.1
    degrad = 0.03

    @variable(model, p_d[t in 1:Ntime] >= 0)
    @variable(model, u_d[t in 1:Ntime], Bin)
    @variable(model, start_d[t in 1:Ntime], Bin)
    #@variable(model, shut_d[t in 1:Ntime], Bin) 
    @variable(model, fcas_d[t in 1:Ntime,n in 1:Nfcas] >= 0)

    # operational constraints
    @constraint(model,p_d_max[t in 1:Ntime],p_d[t] <= pmax*u_d[t]*avail[t])
    @constraint(model,p_d_max1[t in 1:Ntime],p_d[t] <= pmax)
    @constraint(model,p_d_min[t in 1:Ntime],p_d[t] >= pmax*u_d[t]*min_load[t]*avail[t])

    # constraint for defining a unit start from the change in the unit commitment variable u_d
    @constraint(model,start_con[t in 2:Ntime], start_d[t] >= u_d[t]-u_d[t-1])
    @constraint(model,start_con1[t in 1], start_d[t] >= u_d[t])   
    #@constraint(model,shut_con[t in 2:Ntime], shut_d[t] >= u_d[t-1]-u_d[t])
    #@constraint(model,shut_con1[t in 1], shut_d[t] == 0)
    
    @constraint(model,fcas_d_max_reg[t in 1:Ntime,n in [4 8]] , fcas_d[t,n] <= pmax)
    @constraint(model,fcas_d_max_cont1[t in 1:Ntime,n in 1:3], fcas_d[t,n] <= pmax)
    @constraint(model,fcas_d_max_cont2[t in 1:Ntime,n in 5:7] , fcas_d[t,n] <= pmax)
    @constraint(model,fcas_d_max_raise[t in 1:Ntime,n in 1:3] ,p_d[t] + fcas_d[t,n] + fcas_d[t,4] <= pmax)
    @constraint(model,fcas_d_max_lower[t in 1:Ntime,n in 5:7] ,fcas_d[t,n] + fcas_d[t,8] <= p_d[t])

    @expression(model,spot_rev_di[t in 1:Ntime], (price_est[t])*dch_mlf*p_d[t]*(1-aux)  / DI_ph )
    @expression(model,spot_cost_di[t in 1:Ntime], ((fuel_cost[t]*p_d[t]*heat_rate) + vom) / DI_ph )
    @expression(model,fcas_rev_di[t in 1:Ntime,n in 1:Nfcas],fcas_d[t,n]*(fcas_est[t,n] + price_est[t]*fcas_util[n])/ DI_ph )

    @expression(model,start_cost_di[t in 1:Ntime], start_d[t]*start_cost )  

    @expression(model,net_rev_di[t in 1:Ntime],spot_rev_di[t]-spot_cost_di[t]+sum(fcas_rev_di[t,n] for n in 1:Nfcas)
        - start_cost_di[t]  )
   
    @expression(model,net_prof_di[t in 1:Ntime],net_rev_di[t] )

    @expression(model,sum_prof_di,sum(net_prof_di[t] for t in 1:Ntime))
    @objective(model,Max,sum_prof_di)

    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)
    #set_silent(model)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 0.01)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end

function stor_dispatch_imperfect(pm_dict,g,price_result_dict,gen_avail_ft,horizon,t_index,junk_bid_pct)

    DI_pd = 48
    DI_ph = 2

    stor_g = pm_dict[:"stor"]
    c_i = stor_g.inv_cost[g]
    c_f = stor_g.c_f[g]
    c_deg = stor_g.c_deg[g]
    econ_life = stor_g.econ_life[g]
    tax_life = stor_g.tax_life[g]
    pmax = stor_g.pmax[g]
    dur = stor_g.dur[g]
    emax = pmax*dur
    
    q_d = stor_g.q_d[g]
    q_c = stor_g.q_c[g]
    avail_index = stor_g.avail_index[g]

    avail = gen_avail_ft[!,string(avail_index)]

    price_est = price_result_dict["price_est"] 
    fcas_est =  price_result_dict["fcas_est"]
    
    price_act = price_result_dict["price_act"] 
    fcas_act =  price_result_dict["fcas_act"]

    dch_mlf = pm_dict[:"dch_mlf"]
    ch_mlf = pm_dict[:"ch_mlf"]

    cycles_per_day = 1.0
    if horizon == "day"
        maxper = 1
    elseif horizon == "week"
        maxper = 7
    elseif horizon == "month"
        maxper = 30
    elseif horizon == "quarter"
        maxper = 90
    elseif horizon == "year"
        maxper = 365
    else
        error("Invalid horizon specified. Use 'day', 'week', 'month', 'quarter', or 'year'.")
    end
    max_cycles = maxper*cycles_per_day

    result_dict = Dict{Any,Any}()
    model = Model()

    Ntime = nrow(gen_avail_ft)

    Nfcas = 8
    fcas_util = zeros(Nfcas)
    fcas_util[1:3].=0
    fcas_util[4]=0.2
    fcas_util[5:7].=0
    fcas_util[8]=-0.1
    degrad = 0.03

    
    Random.seed!(456+t_index)           # Set the seed for reproducibility
    d_en_ch = Uniform(0, 1)           # Uniform distribution on [0, 1]
    accepted_bids_ch = 1 .- junk_bid_pct[:"ch"] #(junk_bid_pct .* rand(d_en_ch, Ntime))

    Random.seed!(456+t_index+100)           # Set the seed for reproducibility
    d_en_dch = Uniform(0, 1)           # Uniform distribution on [0, 1]
    accepted_bids_dch = 1 .- junk_bid_pct[:"dch"] #(junk_bid_pct .* rand(d_en_dch, Ntime))

    Random.seed!(456+t_index+5)           # Set the seed for reproducibility
    d_fcas = Uniform(0, 1)           # Uniform distribution on [0, 1]
    accepted_bids_fcas_reg = 1 .- (junk_bid_pct[:"reg"]) #(junk_bid_pct .* rand(d_fcas, Ntime,Nfcas))

    Random.seed!(456+t_index+6)           # Set the seed for reproducibility
    d_fcas = Uniform(0, 1)           # Uniform distribution on [0, 1]
    accepted_bids_fcas_cont = 1 .- (junk_bid_pct[:"cont"]) #(junk_bid_pct .* rand(d_fcas, Ntime,Nfcas))

    @variable(model, p_d[t in 1:Ntime] >= 0)
    @variable(model, p_c[t in 1:Ntime] >= 0)
    @variable(model, fcas_d[t in 1:Ntime,n in 1:Nfcas] >= 0)
    @variable(model, soc[t in 1:Ntime] >= 0)

    @expression(model,price_est_t[t in 1:Ntime], price_est[t])
    @expression(model,price_act_t[t in 1:Ntime], price_act[t])
    @expression(model,fcas_act_t[t in 1:Ntime,n in 1:Nfcas] , fcas_act[t,n])
    @expression(model,fcas_est_t[t in 1:Ntime,n in 1:Nfcas] , fcas_est[t,n])
    @expression(model,tot_fcas_act_t[t in 1:Ntime] , sum(fcas_act[t,n] for n in 1:Nfcas) )
    @expression(model,tot_fcas_est_t[t in 1:Ntime] , sum(fcas_est[t,n] for n in 1:Nfcas) )
    @expression(model,avail_t[t in 1:Ntime],avail[t])
    

    # operational constraints
    @constraint(model,p_d_max[t in 1:Ntime],p_d[t] <= accepted_bids_ch*pmax*avail[t])
    @constraint(model,p_c_max[t in 1:Ntime],p_c[t] <= accepted_bids_dch*pmax*avail[t])
    @constraint(model,fcas_d_max_reg[t in 1:Ntime,n in [4 8]] , fcas_d[t,n] <= 2*pmax*accepted_bids_fcas_reg)
    @constraint(model,fcas_d_max_cont1[t in 1:Ntime,n in 1:3], fcas_d[t,n] <= 2*pmax*accepted_bids_fcas_cont)
    @constraint(model,fcas_d_max_cont2[t in 1:Ntime,n in 5:7] , fcas_d[t,n] <= 2*pmax*accepted_bids_fcas_cont)
    @constraint(model,fcas_d_max_raise[t in 1:Ntime,n in 1:3] ,p_d[t]-p_c[t] + fcas_d[t,n] + fcas_d[t,4] <= pmax)
    @constraint(model,fcas_d_max_lower[t in 1:Ntime,n in 5:7] ,fcas_d[t,n] + fcas_d[t,8] <= p_d[t]-p_c[t] + pmax)

    @constraint(model,soc_max[t in 1:Ntime],soc[t] <= emax)
    @constraint(model,soc_eq[t in 2:Ntime],soc[t] == soc[t-1] + q_c*p_c[t]/ DI_ph  - (1/q_d)*p_d[t]/ DI_ph )
    @constraint(model,soc_eq_end[t in Ntime],soc[t] == emax)
    @constraint(model,soc_eq_circ[t in 1],soc[t] == soc[Ntime] + q_c*p_c[t]/ DI_ph  - (1/q_d)*p_d[t]/ DI_ph)

    @expression(model,spot_rev_di[t in 1:Ntime], (price_est[t])*dch_mlf*p_d[t]  / DI_ph )
    @expression(model,spot_cost_di[t in 1:Ntime], (price_est[t])*p_c[t]/ch_mlf  / DI_ph )
    @expression(model,fcas_rev_di[t in 1:Ntime,n in 1:Nfcas],fcas_d[t,n]*(fcas_est[t,n] + price_est[t]*fcas_util[n])/ DI_ph )

    @expression(model,c_deg_di[t in 1:Ntime], 0*c_deg*(p_d[t]+p_c[t])   / DI_ph )
    @expression(model,deg_di[t in 1:Ntime], (p_d[t]+p_c[t]) / DI_ph )

    @expression(model,net_rev_di[t in 1:Ntime],spot_rev_di[t]-spot_cost_di[t]+sum(fcas_rev_di[t,n] for n in 1:Nfcas))
    #@expression(model,net_prof_di[t in 1:Ntime],net_rev_di[t] - c_deg_di[t] )

    @expression(model,net_prof_di[t in 1:Ntime],net_rev_di[t] )

    @expression(model,deg_interval, sum(deg_di[t] for t in 1:Ntime) )
    
    # Degradation constraint
    @constraint(model,dec_con,deg_interval<= emax*max_cycles*2)

    scen_vec = gen_avail_ft[!,[:scen_day,:index]]
    scen_day = gen_avail_ft[!,:scen_day]
    unique_scen_days = unique(scen_day)
    Nscen_days = length(unique_scen_days)
    scen_vec.time_vec = 1:Ntime

    # Degradation constraint
    @expression(model,deg_day[d in 1:Nscen_days],sum(deg_di[t] for t in scen_vec[ scen_vec.scen_day .== unique_scen_days[d],:time_vec]  )   )
    @constraint(model,dec_con_day[d in 1:Nscen_days],deg_day[d] <= emax*cycles_per_day*2)

    @expression(model,sum_prof_di,sum(net_prof_di[t] for t in 1:Ntime))
    @objective(model,Max,sum_prof_di)

    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)
    #set_silent(model)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 0.01)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end

function stor_dispatch_perfect(pm_dict,g,price_result_dict,gen_avail_ft,horizon)

    DI_pd = 48
    DI_ph = 2

    stor_g = pm_dict[:"stor"]
    c_i = stor_g.inv_cost[g]
    c_f = stor_g.c_f[g]
    c_deg = stor_g.c_deg[g]
    econ_life = stor_g.econ_life[g]
    tax_life = stor_g.tax_life[g]
    pmax = stor_g.pmax[g]
    dur = stor_g.dur[g]
    emax = pmax*dur
    q_d = stor_g.q_d[g]
    q_c = stor_g.q_c[g]

    price_est = price_result_dict["price_act"] 
    fcas_est =  price_result_dict["fcas_act"]

    cycles_per_day = 1
    if horizon == "day"
        maxper = 1
    elseif horizon == "week"
        maxper = 7
    elseif horizon == "month"
        maxper = 30
    elseif horizon == "quarter"
        maxper = 90
    elseif horizon == "year"
        maxper = 365
    else
        error("Invalid horizon specified. Use 'day', 'week', 'month', 'quarter', or 'year'.")
    end
    max_cycles = maxper*cycles_per_day


    result_dict = Dict{Any,Any}()
    model = Model()

    Ntime = nrow(gen_avail_ft)

    Nfcas = 8
    fcas_util = zeros(Nfcas)
    fcas_util[1:3].=0
    fcas_util[4]=0.2
    fcas_util[5:7].=0
    fcas_util[8]=-0.1
    degrad = 0.03

    @variable(model, p_d[t in 1:Ntime] >= 0)
    @variable(model, p_c[t in 1:Ntime] >= 0)
    @variable(model, fcas_d[t in 1:Ntime,n in 1:Nfcas] >= 0)
    @variable(model, soc[t in 1:Ntime] >= 0)

    # operational constraints
    @constraint(model,p_d_max[t in 1:Ntime],p_d[t] <= pmax)
    @constraint(model,p_c_max[t in 1:Ntime],p_c[t] <= pmax)
    @constraint(model,fcas_d_max[t in 1:Ntime,n in 1:Nfcas] , fcas_d[t,n] <= 2*pmax)
    @constraint(model,fcas_d_max_raise[t in 1:Ntime,n in 1:3] ,p_d[t]-p_c[t] + fcas_d[t,n] + fcas_d[t,4] <= pmax)
    @constraint(model,fcas_d_max_lower[t in 1:Ntime,n in 5:7] ,fcas_d[t,n] + fcas_d[t,8] <= p_d[t]-p_c[t] + pmax)

    @constraint(model,soc_max[t in 1:Ntime],soc[t] <= emax)
    @constraint(model,soc_eq[t in 2:Ntime],soc[t] == soc[t-1] + q_c*p_c[t]/ DI_ph  - (1/q_d)*p_d[t]/ DI_ph )
    @constraint(model,soc_eq_end[t in Ntime],soc[t] == emax)
    @constraint(model,soc_eq_circ[t in 1],soc[t] == soc[Ntime] + q_c*p_c[t]/ DI_ph  - (1/q_d)*p_d[t]/ DI_ph)

    @expression(model,spot_rev_di[t in 1:Ntime], (price_est[t])*p_d[t]  / DI_ph )
    @expression(model,spot_cost_di[t in 1:Ntime], (price_est[t])*p_c[t]  / DI_ph )
    @expression(model,fcas_rev_di[t in 1:Ntime,n in 1:Nfcas],fcas_d[t,n]*(fcas_est[t,n] + price_est[t]*fcas_util[n])/ DI_ph )

    @expression(model,c_deg_di[t in 1:Ntime], 0*c_deg*(p_d[t]+p_c[t])   / DI_ph )
    @expression(model,deg_di[t in 1:Ntime], (p_d[t]+p_c[t]) / DI_ph )

    @expression(model,net_rev_di[t in 1:Ntime],spot_rev_di[t]-spot_cost_di[t]+sum(fcas_rev_di[t,n] for n in 1:Nfcas))
    #@expression(model,net_prof_di[t in 1:Ntime],net_rev_di[t] - c_deg_di[t] )

    @expression(model,net_prof_di[t in 1:Ntime],net_rev_di[t] )

    @expression(model,deg_interval, sum(deg_di[t] for t in 1:Ntime) )

    # Degradation constraint
    @constraint(model,dec_con,deg_interval<= emax*max_cycles)

    scen_vec = gen_avail_ft[!,[:scen_day,:index]]
    scen_day = gen_avail_ft[!,:scen_day]
    unique_scen_days = unique(scen_day)
    Nscen_days = length(unique_scen_days)
    scen_vec.time_vec = 1:Ntime

    # Degradation constraint
    @expression(model,deg_day[d in 1:Nscen_days],sum(deg_di[t] for t in scen_vec[ scen_vec.scen_day .== unique_scen_days[d],:time_vec]  )   )
    @constraint(model,dec_con_day[d in 1:Nscen_days],deg_day[d] <= emax*cycles_per_day)


    @expression(model,sum_prof_di,sum(net_prof_di[t] for t in 1:Ntime))
    @objective(model,Max,sum_prof_di)

    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)
    #set_silent(model)
    #set_optimizer_attribute(model, "Method", 2)
    #t_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 0.01)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end

function full_storage_dispatch_imperfect(pm_dict, stor_S, horizon, junk_bid_pct,x_factor)


    if horizon == "day"
        Nindex = pm_dict["gen_avail_f"].scen_day[end,:]
    elseif horizon == "week"
        Nindex = pm_dict["gen_avail_f"].scen_week[end,:]
    elseif horizon == "month"
        Nindex = pm_dict["gen_avail_f"].scen_month[end,:]
    elseif horizon == "qtr"
        Nindex = pm_dict["gen_avail_f"].scen_qtr[end,:]
    elseif horizon == "year"
        Nindex = pm_dict["gen_avail_f"].scen_year[end,:]
    else
        error("Invalid horizon specified. Choose from 'day', 'week', 'month', or 'year'.")
    end

    gen_avail_f = pm_dict["gen_avail_f"]

    DI_pd = 48
    DI_ph = 2
    Ntime = nrow(gen_avail_f)

    Nfcas = 8
    fcas_util = zeros(Nfcas)
    fcas_util[1:3].=0
    fcas_util[4]=0.2
    fcas_util[5:7].=0
    fcas_util[8]=-0.1
    
    # create 1x1 array for p_d and p_c
    # p_d_out = []
    # p_c_out = []
    # fcas_d_out = [] 
    # soc_out = []
    # price_act_out = []
    # price_est_out = []
    # fcas_act_out = []
    # fcas_est_out = []
    
    p_d_out = Float64[]
    p_c_out = Float64[]
    soc_out = Float64[]
    price_act_out = Float64[]
    price_est_out = Float64[]
    fcas_act_out = zeros(0, 8)
    fcas_est_out = zeros(0, 8)
    fcas_d_out = zeros(0, 8)


    for t_index in 1:Nindex[1]
        gen_avail_ft = extract_times(pm_dict,horizon,t_index)
        price_result_dict = add_uncert(pm_dict,gen_avail_ft,t_index,x_factor)
        res = stor_dispatch_imperfect(pm_dict,stor_S,price_result_dict,gen_avail_ft,horizon,t_index,junk_bid_pct)
        p_d_out = vcat(p_d_out,value.(res[:p_d]))
        p_c_out = vcat(p_c_out,value.(res[:p_c]))
        fcas_d_out = vcat(fcas_d_out,value.(res[:fcas_d]))
        soc_out = vcat(soc_out,value.(res[:soc]))
        price_act_out = vcat(price_act_out,Array(price_result_dict["price_act"]))
        price_est_out = vcat(price_est_out,Array(price_result_dict["price_est"]))
        fcas_act_out = vcat(fcas_act_out,Array(price_result_dict["fcas_act"][:,:]))
        fcas_est_out = vcat(fcas_est_out,Array(price_result_dict["fcas_est"][:,:]))
    end

    act_spot_rev_di = dch_mlf .* price_act_out[:,1] .* p_d_out[:,1] ./ DI_ph

    act_spot_cost_di = price_act_out .* p_c_out ./ch_mlf ./ DI_ph
    act_fcas_rev_di = zeros(Ntime,Nfcas)
    act_fcas_rev_di_x = zeros(Ntime,Nfcas)
    for n in 1:Nfcas,t in 1:Ntime
        act_fcas_rev_di[t,n] = fcas_d_out[t,n]*(fcas_act_out[t,n] + price_act_out[t]*fcas_util[n])/ DI_ph
        act_fcas_rev_di_x[t,n] = fcas_d_out[t,n]*(fcas_act_out[t,n])/ DI_ph
    end

    act_net_rev_di = zeros(Ntime)
    act_net_rev_di_x = zeros(Ntime)
    for t in 1:Ntime
        act_net_rev_di[t] = act_spot_rev_di[t]-act_spot_cost_di[t]+sum(act_fcas_rev_di[t,n] for n in 1:Nfcas)
        act_net_rev_di_x[t] = act_spot_rev_di[t]-act_spot_cost_di[t]+sum(act_fcas_rev_di_x[t,n] for n in 1:Nfcas)
    end


    results_df = DataFrame(
        index = 1:Ntime,
        p_d = p_d_out,
        p_c = p_c_out,
        soc = soc_out,
        price_act = price_act_out,
        price_est = price_est_out,
        act_spot_rev_di = act_spot_rev_di,
        act_spot_cost_di = act_spot_cost_di,
        act_net_rev_di = act_net_rev_di,
        act_net_rev_di_x = act_net_rev_di_x,
    )

    # Add FCAS columns (flattened into separate columns)
    for n in 1:Nfcas
        results_df[!, Symbol("fcas_d_" * string(n))] = fcas_d_out[:, n]
        results_df[!, Symbol("fcas_act_" * string(n))] = fcas_act_out[:, n]
        results_df[!, Symbol("fcas_est_" * string(n))] = fcas_est_out[:, n]
        results_df[!, Symbol("act_fcas_rev_di_" * string(n))] = act_fcas_rev_di[:, n]
    end

    results_df.total_fcas_rev_di = sum(act_fcas_rev_di, dims=2)[:]

    results_df = leftjoin(results_df, gen_avail_f[:, [:index, :scen_day, :scen_month, :scen_qtr, :scen_yr]], on = :index)

    # # Net revenue (original)
    # daily_agg     = combine(groupby(results_df, :scen_day),   :act_net_rev_di => sum => :daily_net_rev)
    # monthly_agg   = combine(groupby(results_df, :scen_month), :act_net_rev_di => sum => :monthly_net_rev)
    # quarterly_agg = combine(groupby(results_df, :scen_qtr),   :act_net_rev_di => sum => :quarterly_net_rev)
    # yearly_agg    = combine(groupby(results_df, :scen_yr),    :act_net_rev_di => sum => :yearly_net_rev)

    # # Net revenue (_x variant)
    # monthly_agg_x   = combine(groupby(results_df, :scen_month), :act_net_rev_di_x => sum => :monthly_net_rev)
    # quarterly_agg_x = combine(groupby(results_df, :scen_qtr),   :act_net_rev_di_x => sum => :quarterly_net_rev)
    # yearly_agg_x    = combine(groupby(results_df, :scen_yr),    :act_net_rev_di_x => sum => :yearly_net_rev)

    # # FCAS revenue
    # daily_agg_fcas     = combine(groupby(results_df, :scen_day),   :total_fcas_rev_di => sum => :daily_fcas_rev)
    # monthly_agg_fcas   = combine(groupby(results_df, :scen_month), :total_fcas_rev_di => sum => :monthly_fcas_rev)
    # quarterly_agg_fcas = combine(groupby(results_df, :scen_qtr),   :total_fcas_rev_di => sum => :quarterly_fcas_rev)
    
    # === DAILY AGGREGATIONS ===

    # Daily net revenue (original) with scen_month
    daily_agg = combine(groupby(results_df, :scen_day),
        :act_net_rev_di => sum => :daily_net_rev,
        :scen_month => maximum => :scen_month
    )

    # Daily net revenue (_x variant) with scen_month
    daily_agg_x = combine(groupby(results_df, :scen_day),
        :act_net_rev_di_x => sum => :daily_net_rev,
        :scen_month => maximum => :scen_month
    )

    # Daily FCAS revenue with scen_month
    daily_agg_fcas = combine(groupby(results_df, :scen_day),
        :total_fcas_rev_di => sum => :daily_fcas_rev,
        :scen_month => maximum => :scen_month
    )


    # === MONTHLY AGGREGATIONS ===

    monthly_agg = combine(groupby(results_df, :scen_month),
        :act_net_rev_di => sum => :monthly_net_rev
    )

    monthly_agg_x = combine(groupby(results_df, :scen_month),
        :act_net_rev_di_x => sum => :monthly_net_rev
    )

    monthly_agg_fcas = combine(groupby(results_df, :scen_month),
        :total_fcas_rev_di => sum => :monthly_fcas_rev
    )


    # === QUARTERLY AGGREGATIONS ===

    quarterly_agg = combine(groupby(results_df, :scen_qtr),
        :act_net_rev_di => sum => :quarterly_net_rev
    )

    quarterly_agg_x = combine(groupby(results_df, :scen_qtr),
        :act_net_rev_di_x => sum => :quarterly_net_rev
    )

    quarterly_agg_fcas = combine(groupby(results_df, :scen_qtr),
        :total_fcas_rev_di => sum => :quarterly_fcas_rev
    )


    # === YEARLY AGGREGATIONS ===

    yearly_agg = combine(groupby(results_df, :scen_yr),
        :act_net_rev_di => sum => :yearly_net_rev
    )

    yearly_agg_x = combine(groupby(results_df, :scen_yr),
        :act_net_rev_di_x => sum => :yearly_net_rev
    )

    # (Optional) yearly FCAS if needed
    yearly_agg_fcas = combine(groupby(results_df, :scen_yr),
        :total_fcas_rev_di => sum => :yearly_fcas_rev
    )

    res_dict = Dict{Any, Any}()

    # Base data
    res_dict["results_df"] = results_df

    # Net revenue (original)
    res_dict["daily_agg"]     = daily_agg
    res_dict["monthly_agg"]   = monthly_agg
    res_dict["quarterly_agg"] = quarterly_agg
    res_dict["yearly_agg"]    = yearly_agg

    # Net revenue (_x variant)
    res_dict["daily_agg_x"]     = daily_agg_x
    res_dict["monthly_agg_x"]   = monthly_agg_x
    res_dict["quarterly_agg_x"] = quarterly_agg_x
    res_dict["yearly_agg_x"]    = yearly_agg_x

    # FCAS revenue
    res_dict["daily_agg_fcas"]     = daily_agg_fcas
    res_dict["monthly_agg_fcas"]   = monthly_agg_fcas
    res_dict["quarterly_agg_fcas"] = quarterly_agg_fcas


    return res_dict
end

function full_storage_dispatch_perfect(pm_dict, stor_S, horizon)


    if horizon == "day"
        Nindex = pm_dict["gen_avail_f"].scen_day[end,:]
    elseif horizon == "week"
        Nindex = pm_dict["gen_avail_f"].scen_week[end,:]
    elseif horizon == "month"
        Nindex = pm_dict["gen_avail_f"].scen_month[end,:]
    elseif horizon == "qtr"
        Nindex = pm_dict["gen_avail_f"].scen_qtr[end,:]
    elseif horizon == "year"
        Nindex = pm_dict["gen_avail_f"].scen_year[end,:]
    else
        error("Invalid horizon specified. Choose from 'day', 'week', 'month', or 'year'.")
    end

    gen_avail_f = pm_dict["gen_avail_f"]

    DI_pd = 48
    DI_ph = 2
    Ntime = nrow(gen_avail_f)

    Nfcas = 8
    fcas_util = zeros(Nfcas)
    fcas_util[1:3].=0
    fcas_util[4]=0.2
    fcas_util[5:7].=0
    fcas_util[8]=-0.1
    
    # create 1x1 array for p_d and p_c
    p_d_out = []
    p_c_out = []
    fcas_d_out = [] 
    soc_out = []
    price_act_out = []
    price_est_out = []
    fcas_act_out = []
    fcas_est_out = []

    x_factor = 1.0 

    for t_index in 1:Nindex[1]
        gen_avail_ft = extract_times(pm_dict,horizon,t_index)
        price_result_dict = add_uncert(pm_dict,gen_avail_ft,t_index,x_factor)
        res =   stor_dispatch_perfect(pm_dict,stor_S,price_result_dict,gen_avail_ft,horizon)
        p_d_out = vcat(p_d_out,value.(res[:p_d]))
        p_c_out = vcat(p_c_out,value.(res[:p_c]))
        fcas_d_out = vcat(fcas_d_out,value.(res[:fcas_d]))
        soc_out = vcat(soc_out,value.(res[:soc]))
        price_act_out = vcat(price_act_out,Array(price_result_dict["price_act"]))
        price_est_out = vcat(price_est_out,Array(price_result_dict["price_est"]))
        fcas_act_out = vcat(fcas_act_out,Array(price_result_dict["fcas_act"][:,:]))
        fcas_est_out = vcat(fcas_est_out,Array(price_result_dict["fcas_est"][:,:]))
    end

    act_spot_rev_di = price_act_out[:,1] .* p_d_out[:,1] ./ DI_ph

    act_spot_cost_di = price_act_out .* p_c_out ./ DI_ph
    act_fcas_rev_di = zeros(Ntime,Nfcas)
    for n in 1:Nfcas,t in 1:Ntime
        act_fcas_rev_di[t,n] = fcas_d_out[t,n]*(fcas_act_out[t,n] + price_act_out[t]*fcas_util[n])/ DI_ph
    end

    act_net_rev_di = zeros(Ntime)
    for t in 1:Ntime
        act_net_rev_di[t] = act_spot_rev_di[t]-act_spot_cost_di[t]+sum(act_fcas_rev_di[t,n] for n in 1:Nfcas)
    end


    results_df = DataFrame(
        index = 1:Ntime,
        p_d = p_d_out,
        p_c = p_c_out,
        soc = soc_out,
        price_act = price_act_out,
        price_est = price_est_out,
        act_spot_rev_di = act_spot_rev_di,
        act_spot_cost_di = act_spot_cost_di,
        act_net_rev_di = act_net_rev_di,
    )

    # Add FCAS columns (flattened into separate columns)
    for n in 1:Nfcas
        results_df[!, Symbol("fcas_d_" * string(n))] = fcas_d_out[:, n]
        results_df[!, Symbol("fcas_act_" * string(n))] = fcas_act_out[:, n]
        results_df[!, Symbol("fcas_est_" * string(n))] = fcas_est_out[:, n]
        results_df[!, Symbol("act_fcas_rev_di_" * string(n))] = act_fcas_rev_di[:, n]
    end

    results_df.total_fcas_rev_di = sum(act_fcas_rev_di, dims=2)[:]

    results_df = leftjoin(results_df, gen_avail_f[:, [:index, :scen_month, :scen_qtr, :scen_yr]], on = :index)

    monthly_agg = combine(groupby(results_df, :scen_month), :act_net_rev_di => sum => :monthly_net_rev)
    quarterly_agg = combine(groupby(results_df, :scen_qtr), :act_net_rev_di => sum => :quarterly_net_rev)
    yearly_agg = combine(groupby(results_df, :scen_yr), :act_net_rev_di => sum => :yearly_net_rev)
    

    # Aggregate and average monthly fcas regulation dispatch which are for n in [4,8]
    monthly_agg_fcas_reg = combine(groupby(results_df, :scen_month),   
        [:fcas_d_4, :fcas_d_8] .=> mean .=> [:monthly_fcas_reg_disp_4, :monthly_fcas_reg_disp_8])
    # Aggregate and sum monthly fcas regulation revenue which are for n in [4,8]
    monthly_agg_fcas_reg_rev = combine(groupby(results_df, :scen_month),   
        [:act_fcas_rev_di_4, :act_fcas_rev_di_8] .=> sum .=> [:monthly_fcas_reg_rev_4, :monthly_fcas_reg_rev_8])     
    # Aggregate and average monthly fcas contingency dispatch which are for n in [1:3,5:7]
    monthly_agg_fcas_cont_disp = combine(groupby(results_df, :scen_month),   
        [:fcas_d_1, :fcas_d_2, :fcas_d_3, :fcas_d_5, :fcas_d_6, :fcas_d_7] .=> mean .=> [:monthly_fcas_cont_disp_1, :monthly_fcas_cont_disp_2, :monthly_fcas_cont_disp_3, :monthly_fcas_cont_disp_5, :monthly_fcas_cont_disp_6, :monthly_fcas_cont_disp_7])  
    # Aggregate and average monthly fcas contingency revenue which are for n in [1:3,5:7]
    monthly_agg_fcas_cont_rev = combine(groupby(results_df, :scen_month),   
        [:act_fcas_rev_di_1, :act_fcas_rev_di_2, :act_fcas_rev_di_3, :act_fcas_rev_di_5, :act_fcas_rev_di_6, :act_fcas_rev_di_7] .=> sum .=> [:monthly_fcas_cont_rev_1, :monthly_fcas_cont_rev_2, :monthly_fcas_cont_rev_3, :monthly_fcas_cont_rev_5, :monthly_fcas_cont_rev_6, :monthly_fcas_cont_rev_7]) 
    # Aggregate and sum the monthly energy net revenues
    monthly_agg_energy_rev = combine(groupby(results_df, :scen_month),   
        :act_net_rev_di => sum => :monthly_energy_rev)

    

    res_dict = Dict{Any, Any}()
    res_dict["results_df"] = results_df
    res_dict["monthly_agg"] = monthly_agg
    res_dict["quarterly_agg"] = quarterly_agg
    res_dict["yearly_agg"] = yearly_agg
    # add the monthly fcas reg and cont dispatch, monthly fcas reg and cont revenue and energy revenues 
    res_dict["monthly_agg_fcas_reg"] = monthly_agg_fcas_reg
    res_dict["monthly_agg_fcas_reg_rev"] = monthly_agg_fcas_reg_rev
    res_dict["monthly_agg_fcas_cont_disp"] = monthly_agg_fcas_cont_disp
    res_dict["monthly_agg_fcas_cont_rev"] = monthly_agg_fcas_cont_rev
    res_dict["monthly_agg_energy_rev"] = monthly_agg_energy_rev 



    return res_dict
end

function full_gen_dispatch_imperfect(pm_dict, stor_S, horizon, junk_bid_pct,x_factor)


    if horizon == "day"
        Nindex = pm_dict["gen_avail_f"].scen_day[end,:]
    elseif horizon == "week"
        Nindex = pm_dict["gen_avail_f"].scen_week[end,:]
    elseif horizon == "month"
        Nindex = pm_dict["gen_avail_f"].scen_month[end,:]
    elseif horizon == "qtr"
        Nindex = pm_dict["gen_avail_f"].scen_qtr[end,:]
    elseif horizon == "year"
        Nindex = pm_dict["gen_avail_f"].scen_year[end,:]
    else
        error("Invalid horizon specified. Choose from 'day', 'week', 'month', or 'year'.")
    end

    gen_avail_f = pm_dict["gen_avail_f"]

    DI_pd = 48
    DI_ph = 2
    Ntime = nrow(gen_avail_f)


    DI_pd = 48
    DI_ph = 2

    g = stor_S
    stor_g = pm_dict[:"gen_disp"]
    c_i = stor_g.inv_cost[g]
    c_f = stor_g.c_f[g]
    c_v = stor_g.c_v[g]
    econ_life = stor_g.econ_life[g]
    tax_life = stor_g.tax_life[g]
    pmax = stor_g.pmax[g]
    ramp_up = stor_g.ramp_up[g]
    ramp_down = stor_g.ramp_down[g]
    min_load = stor_g.min_load[g]
    min_up = stor_g.min_up[g]
    min_down = stor_g.min_down[g]
    start_cost = stor_g.start_cost[g]
    shut_cost = stor_g.shut_cost[g]
    heat_rate = stor_g.heat_rate[g]
    vom = stor_g.vom[g]
    avail_index = stor_g.avail_index[g]
    aux = stor_g.aux[g]

    avail = gen_avail_f[!,string(avail_index)]
    fuel_cost_index = pm_dict[:"fuel_cost_index"]
    fuel_cost = gen_avail_f[!,fuel_cost_index]

    Nfcas = 8
    fcas_util = zeros(Nfcas)
    fcas_util[1:3].=0
    fcas_util[4]=0.2
    fcas_util[5:7].=0
    fcas_util[8]=-0.1
    
    # create 1x1 array for p_d and p_c
    # p_d_out = []
    # u_d_out = []
    # start_out = []
    # fcas_d_out = [] 
    # #soc_out = []
    # price_act_out = []
    # price_est_out = []
    # fcas_act_out = []
    # fcas_est_out = []
    # fuel_cost_out = []
    # start_cost_out = []

    p_d_out = Float64[]
    u_d_out = Float64[]
    start_out = Float64[]
    fcas_d_out = zeros(0, 8)   # For 8 ancillary service columns, otherwise Float64[] if unstructured
    price_act_out = Float64[]
    price_est_out = Float64[]
    fcas_act_out = zeros(0, 8) # Structured (8 columns), otherwise Float64[]
    fcas_est_out = zeros(0, 8) # Structured (8 columns), otherwise Float64[]
    fuel_cost_out = Float64[]
    start_cost_out = Float64[]

    for t_index in 1:Nindex[1]
        gen_avail_ft = extract_times(pm_dict,horizon,t_index)
        price_result_dict = add_uncert(pm_dict,gen_avail_ft,t_index,x_factor)
        res = gen_dispatch_imperfect(pm_dict,stor_S,price_result_dict,gen_avail_ft,horizon,t_index,junk_bid_pct)
        p_d_out = vcat(p_d_out,value.(res[:p_d]))
        u_d_out = vcat(u_d_out,value.(res[:u_d]))
        start_out = vcat(start_out,value.(res[:start_d]))
        #p_c_out = vcat(p_c_out,value.(res[:p_c]))
        fcas_d_out = vcat(fcas_d_out,value.(res[:fcas_d]))
        #soc_out = vcat(soc_out,value.(res[:soc]))
        price_act_out = vcat(price_act_out,Array(price_result_dict["price_act"]))
        price_est_out = vcat(price_est_out,Array(price_result_dict["price_est"]))
        fcas_act_out = vcat(fcas_act_out,Array(price_result_dict["fcas_act"][:,:]))
        fcas_est_out = vcat(fcas_est_out,Array(price_result_dict["fcas_est"][:,:]))
        fuel_cost_out = vcat(fuel_cost_out,value.(res[:spot_cost_di]))
        start_cost_out = vcat(start_cost_out,value.(res[:start_cost_di]))
    end

    act_spot_rev_di = dch_mlf .* price_act_out[:,1] .* p_d_out[:,1] ./ DI_ph
    act_spot_cost_di = fuel_cost_out .+ start_cost_out
    act_fcas_rev_di = zeros(Ntime,Nfcas)
    act_fcas_rev_di_x = zeros(Ntime,Nfcas)
    for n in 1:Nfcas,t in 1:Ntime
        act_fcas_rev_di[t,n] = fcas_d_out[t,n]*(fcas_act_out[t,n] + price_act_out[t]*fcas_util[n])/ DI_ph
        act_fcas_rev_di_x[t,n] = fcas_d_out[t,n]*(fcas_act_out[t,n] )/ DI_ph
    end

    act_net_rev_di = zeros(Ntime)
    act_net_rev_di_x = zeros(Ntime)
    for t in 1:Ntime
        act_net_rev_di[t] = act_spot_rev_di[t]-act_spot_cost_di[t]+sum(act_fcas_rev_di[t,n] for n in 1:Nfcas)
        act_net_rev_di_x[t] = act_spot_rev_di[t]-act_spot_cost_di[t]+sum(act_fcas_rev_di_x[t,n] for n in 1:Nfcas)
    end


    results_df = DataFrame(
        index = 1:Ntime,
        p_d = p_d_out,
        u_d = u_d_out,
        start_d = start_out,
        price_act = price_act_out,
        price_est = price_est_out,
        act_spot_rev_di = act_spot_rev_di,
        act_spot_cost_di = act_spot_cost_di,
        act_net_rev_di = act_net_rev_di,
        act_net_rev_di_x = act_net_rev_di_x,
    )

    # Add FCAS columns (flattened into separate columns)
    for n in 1:Nfcas
        results_df[!, Symbol("fcas_d_" * string(n))] = fcas_d_out[:, n]
        results_df[!, Symbol("fcas_act_" * string(n))] = fcas_act_out[:, n]
        results_df[!, Symbol("fcas_est_" * string(n))] = fcas_est_out[:, n]
        results_df[!, Symbol("act_fcas_rev_di_" * string(n))] = act_fcas_rev_di[:, n]
    end

    results_df.total_fcas_rev_di = sum(act_fcas_rev_di, dims=2)[:]

    results_df = leftjoin(results_df, gen_avail_f[:, [:index, :scen_day, :scen_month, :scen_qtr, :scen_yr]], on = :index)
    # # Net revenue (original)
    # daily_agg     = combine(groupby(results_df, :scen_day),   :act_net_rev_di => sum => :daily_net_rev)
    # monthly_agg   = combine(groupby(results_df, :scen_month), :act_net_rev_di => sum => :monthly_net_rev)
    # quarterly_agg = combine(groupby(results_df, :scen_qtr),   :act_net_rev_di => sum => :quarterly_net_rev)
    # yearly_agg    = combine(groupby(results_df, :scen_yr),    :act_net_rev_di => sum => :yearly_net_rev)

    # # Net revenue (_x variant)
    # monthly_agg_x   = combine(groupby(results_df, :scen_month), :act_net_rev_di_x => sum => :monthly_net_rev)
    # quarterly_agg_x = combine(groupby(results_df, :scen_qtr),   :act_net_rev_di_x => sum => :quarterly_net_rev)
    # yearly_agg_x    = combine(groupby(results_df, :scen_yr),    :act_net_rev_di_x => sum => :yearly_net_rev)

    # # FCAS revenue
    # daily_agg_fcas     = combine(groupby(results_df, :scen_day),   :total_fcas_rev_di => sum => :daily_fcas_rev)
    # monthly_agg_fcas   = combine(groupby(results_df, :scen_month), :total_fcas_rev_di => sum => :monthly_fcas_rev)
    # quarterly_agg_fcas = combine(groupby(results_df, :scen_qtr),   :total_fcas_rev_di => sum => :quarterly_fcas_rev)

    # === DAILY AGGREGATIONS ===

    # Daily net revenue (original) with scen_month
    daily_agg = combine(groupby(results_df, :scen_day),
        :act_net_rev_di => sum => :daily_net_rev,
        :scen_month => maximum => :scen_month
    )

    # Daily net revenue (_x variant) with scen_month
    daily_agg_x = combine(groupby(results_df, :scen_day),
        :act_net_rev_di_x => sum => :daily_net_rev,
        :scen_month => maximum => :scen_month
    )

    # Daily FCAS revenue with scen_month
    daily_agg_fcas = combine(groupby(results_df, :scen_day),
        :total_fcas_rev_di => sum => :daily_fcas_rev,
        :scen_month => maximum => :scen_month
    )


    # === MONTHLY AGGREGATIONS ===

    monthly_agg = combine(groupby(results_df, :scen_month),
        :act_net_rev_di => sum => :monthly_net_rev
    )

    monthly_agg_x = combine(groupby(results_df, :scen_month),
        :act_net_rev_di_x => sum => :monthly_net_rev
    )

    monthly_agg_fcas = combine(groupby(results_df, :scen_month),
        :total_fcas_rev_di => sum => :monthly_fcas_rev
    )


    # === QUARTERLY AGGREGATIONS ===

    quarterly_agg = combine(groupby(results_df, :scen_qtr),
        :act_net_rev_di => sum => :quarterly_net_rev
    )

    quarterly_agg_x = combine(groupby(results_df, :scen_qtr),
        :act_net_rev_di_x => sum => :quarterly_net_rev
    )

    quarterly_agg_fcas = combine(groupby(results_df, :scen_qtr),
        :total_fcas_rev_di => sum => :quarterly_fcas_rev
    )


    # === YEARLY AGGREGATIONS ===

    yearly_agg = combine(groupby(results_df, :scen_yr),
        :act_net_rev_di => sum => :yearly_net_rev
    )

    yearly_agg_x = combine(groupby(results_df, :scen_yr),
        :act_net_rev_di_x => sum => :yearly_net_rev
    )

    # (Optional) yearly FCAS if needed
    yearly_agg_fcas = combine(groupby(results_df, :scen_yr),
        :total_fcas_rev_di => sum => :yearly_fcas_rev
    )

    res_dict = Dict{Any, Any}()

    # Base data
    res_dict["results_df"] = results_df

    # Net revenue (original)
    res_dict["daily_agg"]     = daily_agg
    res_dict["monthly_agg"]   = monthly_agg
    res_dict["quarterly_agg"] = quarterly_agg
    res_dict["yearly_agg"]    = yearly_agg

    # Net revenue (_x variant)
    res_dict["daily_agg_x"]     = daily_agg_x
    res_dict["monthly_agg_x"]   = monthly_agg_x
    res_dict["quarterly_agg_x"] = quarterly_agg_x
    res_dict["yearly_agg_x"]    = yearly_agg_x

    # FCAS revenue
    res_dict["daily_agg_fcas"]     = daily_agg_fcas
    res_dict["monthly_agg_fcas"]   = monthly_agg_fcas
    res_dict["quarterly_agg_fcas"] = quarterly_agg_fcas


    return res_dict
end


function full_gen_dispatch_perfect(pm_dict, stor_S, horizon)


    if horizon == "day"
        Nindex = pm_dict["gen_avail_f"].scen_day[end,:]
    elseif horizon == "week"
        Nindex = pm_dict["gen_avail_f"].scen_week[end,:]
    elseif horizon == "month"
        Nindex = pm_dict["gen_avail_f"].scen_month[end,:]
    elseif horizon == "qtr"
        Nindex = pm_dict["gen_avail_f"].scen_qtr[end,:]
    elseif horizon == "year"
        Nindex = pm_dict["gen_avail_f"].scen_year[end,:]
    else
        error("Invalid horizon specified. Choose from 'day', 'week', 'month', or 'year'.")
    end

    gen_avail_f = pm_dict["gen_avail_f"]

    DI_pd = 48
    DI_ph = 2
    Ntime = nrow(gen_avail_f)


    DI_pd = 48
    DI_ph = 2

    g = stor_S
    stor_g = pm_dict[:"gen_disp"]
    c_i = stor_g.inv_cost[g]
    c_f = stor_g.c_f[g]
    c_v = stor_g.c_v[g]
    econ_life = stor_g.econ_life[g]
    tax_life = stor_g.tax_life[g]
    pmax = stor_g.pmax[g]
    ramp_up = stor_g.ramp_up[g]
    ramp_down = stor_g.ramp_down[g]
    min_load = stor_g.min_load[g]
    min_up = stor_g.min_up[g]
    min_down = stor_g.min_down[g]
    start_cost = stor_g.start_cost[g]
    shut_cost = stor_g.shut_cost[g]
    heat_rate = stor_g.heat_rate[g]
    vom = stor_g.vom[g]
    avail_index = stor_g.avail_index[g]
    aux = stor_g.aux[g]

    avail = gen_avail_f[!,string(avail_index)]
    fuel_cost_index = pm_dict[:"fuel_cost_index"]
    fuel_cost = gen_avail_f[!,fuel_cost_index]

    Nfcas = 8
    fcas_util = zeros(Nfcas)
    fcas_util[1:3].=0
    fcas_util[4]=0.2
    fcas_util[5:7].=0
    fcas_util[8]=-0.1
    
    # create 1x1 array for p_d and p_c
    p_d_out = []
    u_d_out = []
    start_out = []
    fcas_d_out = [] 
    #soc_out = []
    price_act_out = []
    price_est_out = []
    fcas_act_out = []
    fcas_est_out = []

    fuel_cost_out = []
    start_cost_out = []
    
    x_factor = 1.0 


    for t_index in 1:Nindex[1]
        gen_avail_ft = extract_times(pm_dict,horizon,t_index)
        price_result_dict = add_uncert(pm_dict,gen_avail_ft,t_index,x_factor)
        res = gen_dispatch_perfect(pm_dict,stor_S,price_result_dict,gen_avail_ft,horizon)
        p_d_out = vcat(p_d_out,value.(res[:p_d]))
        u_d_out = vcat(u_d_out,value.(res[:u_d]))
        start_out = vcat(start_out,value.(res[:start_d]))
        #p_c_out = vcat(p_c_out,value.(res[:p_c]))
        fcas_d_out = vcat(fcas_d_out,value.(res[:fcas_d]))
        #soc_out = vcat(soc_out,value.(res[:soc]))
        price_act_out = vcat(price_act_out,Array(price_result_dict["price_act"]))
        price_est_out = vcat(price_est_out,Array(price_result_dict["price_est"]))
        fcas_act_out = vcat(fcas_act_out,Array(price_result_dict["fcas_act"][:,:]))
        fcas_est_out = vcat(fcas_est_out,Array(price_result_dict["fcas_est"][:,:]))
        fuel_cost_out = vcat(fuel_cost_out,Array(price_result_dict["fuel_cost_di"]))
        start_cost_out = vcat(start_cost_out,Array(price_result_dict["start_cost_di"]))
    end

    act_spot_rev_di = dch_mlf .* price_act_out[:,1] .* p_d_out[:,1] ./ DI_ph
    act_spot_cost_di = fuel_cost_out .+ start_cost_out
    act_fcas_rev_di = zeros(Ntime,Nfcas)
    for n in 1:Nfcas,t in 1:Ntime
        act_fcas_rev_di[t,n] = fcas_d_out[t,n]*(fcas_act_out[t,n] + price_act_out[t]*fcas_util[n])/ DI_ph
    end

    act_net_rev_di = zeros(Ntime)
    for t in 1:Ntime
        act_net_rev_di[t] = act_spot_rev_di[t]-act_spot_cost_di[t]+sum(act_fcas_rev_di[t,n] for n in 1:Nfcas)
    end


    results_df = DataFrame(
        index = 1:Ntime,
        p_d = p_d_out,
        u_d = u_d_out,
        start_d = start_out,
        price_act = price_act_out,
        price_est = price_est_out,
        act_spot_rev_di = act_spot_rev_di,
        act_spot_cost_di = act_spot_cost_di,
        act_net_rev_di = act_net_rev_di,
    )

    # Add FCAS columns (flattened into separate columns)
    for n in 1:Nfcas
        results_df[!, Symbol("fcas_d_" * string(n))] = fcas_d_out[:, n]
        results_df[!, Symbol("fcas_act_" * string(n))] = fcas_act_out[:, n]
        results_df[!, Symbol("fcas_est_" * string(n))] = fcas_est_out[:, n]
        results_df[!, Symbol("act_fcas_rev_di_" * string(n))] = act_fcas_rev_di[:, n]
    end

    results_df.total_fcas_rev_di = sum(act_fcas_rev_di, dims=2)[:]

    results_df = leftjoin(results_df, gen_avail_f[:, [:index, :scen_month, :scen_qtr, :scen_yr]], on = :index)

    monthly_agg = combine(groupby(results_df, :scen_month), :act_net_rev_di => sum => :monthly_net_rev)
    quarterly_agg = combine(groupby(results_df, :scen_qtr), :act_net_rev_di => sum => :quarterly_net_rev)
    yearly_agg = combine(groupby(results_df, :scen_yr), :act_net_rev_di => sum => :yearly_net_rev)

    res_dict = Dict{Any, Any}()
    res_dict["results_df"] = results_df
    res_dict["monthly_agg"] = monthly_agg
    res_dict["quarterly_agg"] = quarterly_agg
    res_dict["yearly_agg"] = yearly_agg

    return res_dict
end


function indiv_storage_dispatch_imperfect(pm_dict, stor_S, horizon, junk_bid_pct,x_factor,t_index)


    if horizon == "day"
        Nindex = pm_dict["gen_avail_f"].scen_day[end,:]
    elseif horizon == "week"
        Nindex = pm_dict["gen_avail_f"].scen_week[end,:]
    elseif horizon == "month"
        Nindex = pm_dict["gen_avail_f"].scen_month[end,:]
    elseif horizon == "qtr"
        Nindex = pm_dict["gen_avail_f"].scen_qtr[end,:]
    elseif horizon == "year"
        Nindex = pm_dict["gen_avail_f"].scen_year[end,:]
    else
        error("Invalid horizon specified. Choose from 'day', 'week', 'month', or 'year'.")
    end

    gen_avail_f = pm_dict["gen_avail_f"]

    DI_pd = 48
    DI_ph = 2
    Ntime = nrow(gen_avail_f)

    Nfcas = 8
    fcas_util = zeros(Nfcas)
    fcas_util[1:3].=0
    fcas_util[4]=0.2
    fcas_util[5:7].=0
    fcas_util[8]=-0.1
    
    # create 1x1 array for p_d and p_c
    p_d_out = []
    p_c_out = []
    fcas_d_out = [] 
    soc_out = []
    price_act_out = []
    price_est_out = []
    fcas_act_out = []
    fcas_est_out = []

    
    gen_avail_ft = extract_times(pm_dict,horizon,t_index)
    price_result_dict = add_uncert(pm_dict,gen_avail_ft,t_index,x_factor)
    res = stor_dispatch_imperfect(pm_dict,stor_S,price_result_dict,gen_avail_ft,horizon,t_index,junk_bid_pct)

    return res
end


function indiv_gen_dispatch_imperfect(pm_dict, stor_S, horizon, junk_bid_pct,x_factor,t_index)


    if horizon == "day"
        Nindex = pm_dict["gen_avail_f"].scen_day[end,:]
    elseif horizon == "week"
        Nindex = pm_dict["gen_avail_f"].scen_week[end,:]
    elseif horizon == "month"
        Nindex = pm_dict["gen_avail_f"].scen_month[end,:]
    elseif horizon == "qtr"
        Nindex = pm_dict["gen_avail_f"].scen_qtr[end,:]
    elseif horizon == "year"
        Nindex = pm_dict["gen_avail_f"].scen_year[end,:]
    else
        error("Invalid horizon specified. Choose from 'day', 'week', 'month', or 'year'.")
    end

    gen_avail_f = pm_dict["gen_avail_f"]

    DI_pd = 48
    DI_ph = 2
    Ntime = nrow(gen_avail_f)


    DI_pd = 48
    DI_ph = 2

    g = stor_S
    stor_g = pm_dict[:"gen_disp"]
    c_i = stor_g.inv_cost[g]
    c_f = stor_g.c_f[g]
    c_v = stor_g.c_v[g]
    econ_life = stor_g.econ_life[g]
    tax_life = stor_g.tax_life[g]
    pmax = stor_g.pmax[g]
    ramp_up = stor_g.ramp_up[g]
    ramp_down = stor_g.ramp_down[g]
    min_load = stor_g.min_load[g]
    min_up = stor_g.min_up[g]
    min_down = stor_g.min_down[g]
    start_cost = stor_g.start_cost[g]
    shut_cost = stor_g.shut_cost[g]
    heat_rate = stor_g.heat_rate[g]
    vom = stor_g.vom[g]
    avail_index = stor_g.avail_index[g]
    aux = stor_g.aux[g]

    avail = gen_avail_f[!,string(avail_index)]
    fuel_cost_index = pm_dict[:"fuel_cost_index"]
    fuel_cost = gen_avail_f[!,fuel_cost_index]

    Nfcas = 8
    fcas_util = zeros(Nfcas)
    fcas_util[1:3].=0
    fcas_util[4]=0.2
    fcas_util[5:7].=0
    fcas_util[8]=-0.1
    
    # create 1x1 array for p_d and p_c
    p_d_out = []
    u_d_out = []
    start_out = []
    fcas_d_out = [] 
    #soc_out = []
    price_act_out = []
    price_est_out = []
    fcas_act_out = []
    fcas_est_out = []

    fuel_cost_out = []
    start_cost_out = []

    
    gen_avail_ft = extract_times(pm_dict,horizon,t_index)
    price_result_dict = add_uncert(pm_dict,gen_avail_ft,t_index,x_factor)
    res = gen_dispatch_imperfect(pm_dict,stor_S,price_result_dict,gen_avail_ft,horizon,t_index,junk_bid_pct)
    
    return res
end


function fv_toll(perf_cashflow)
    fv = mean(perf_cashflow)
    return fv
end

function fv_TB(pm_dict,g,horizon_hrs)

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

    X = horizon_hrs*2  # example value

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

    daily_diff_df.top_bottom_diff .*= horizon_hrs

    # Step 2a: Aggregate and sum by scen_month and multiply by X
    month_agg = combine(groupby(daily_diff_df, :scen_month), :top_bottom_diff => sum => :sum_diff)
    #month_agg.sum_diff .*= horizon_hrs

    # Step 2b: Aggregate and sum by scen_qtr and multiply by X
    qtr_agg = combine(groupby(daily_diff_df, :scen_qtr), :top_bottom_diff => sum => :sum_diff)
    #qtr_agg.sum_diff .*= horizon_hrs

    fv_qtr = mean(qtr_agg.sum_diff)
    fv_month = mean(month_agg.sum_diff)    
    return fv_qtr, fv_month, qtr_agg, month_agg, daily_diff_df
end


function fv_cap(pm_dict,strike)

    DI_ph = 2
    
    gen_avail_f = pm_dict[:"gen_avail_f"]
    
    price_choice = pm_dict[:"price_choice"]
    demand_choice = pm_dict[:"demand_choice"]

    price_matrix = gen_avail_f[:, [:scen_day, :scen_month, :scen_qtr]]
    price_matrix.prices = round.(gen_avail_f[!,price_choice],digits=0)

    price_matrix.cap_cashflows = max.(price_matrix.prices .- strike,0) ./ DI_ph  

    # Step 2a: Aggregate and sum by scen_month and multiply by X
    month_agg = combine(groupby(price_matrix, :scen_month), :cap_cashflows => sum => :cap_cf)

    # Step 2b: Aggregate and sum by scen_qtr and multiply by X
    qtr_agg = combine(groupby(price_matrix, :scen_qtr), :cap_cashflows => sum => :cap_cf)

    fv_qtr = mean(qtr_agg.cap_cf)
    fv_month = mean(month_agg.cap_cf)    
    return fv_qtr, fv_month, qtr_agg, month_agg, price_matrix
end


function fv_collar(cashflow,strike,share_proj,type)
    if type == "floor"
        payments_pu = max.(0, strike .- cashflow)
        value_pu = mean(payments_pu)

        payments = payments_pu .* share_proj
        value = value_pu .* share_proj
    elseif type == "cap"
        payments_pu = max.(0, cashflow .- strike)
        value_pu = mean(payments_pu)

        payments = payments_pu .* share_proj
        value = value_pu .* share_proj
    end
    return value, payments
end

function toll_fixed_price_gearing(pm_dict,g,imperf_cashflow,floating_cashflow,vol,price,perf_flag,resource)

    DI_pd = 48
    DI_ph = 2

    scaling_factor_cost = 1e6 # $ to $000s
    Big_M = 10e8/scaling_factor_cost

    gen_avail_f = pm_dict[:"gen_avail_f"]
    
    if resource == "stor"
        gen_g = pm_dict[:"stor"][g,:]
        dur = gen_g.dur
    elseif resource == "gen"
        gen_g = pm_dict[:"gen_disp"][g,:]
    end

    c_i = gen_g.inv_cost
    c_f = gen_g.c_f
    finance_costs = pm_dict[:"finance_costs"]
    econ_life = gen_g.econ_life
    tax_life = gen_g.tax_life
    pmax = gen_g.pmax
    aux = gen_g.aux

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
    d_t = econ_life - 5
    e_t = econ_life

    k_d_q = k_d/4
    k_e_q = k_e/4
    d_t_q = d_t*4
    e_t_q = e_t*4

    k_d_qtr = k_d_q / (1- ((1+k_d_q)^(-d_t_q))  )
    print("k_d_qtr: ", k_d_qtr, "\n")
    k_e_qtr = k_e_q / (1- ((1+k_e_q)^(-e_t_q))  )

    k_e_yr = k_e / (1- ((1+k_e)^(-e_t))  )

    mth_to_qtr = unique(gen_avail_f[:,[:scen_month,:scen_qtr]])
    qtr_to_yr = unique(gen_avail_f[:,[:scen_qtr,:scen_yr]])

    c_f_yr = c_f .* pmax ./ scaling_factor_cost
    c_f_qtr = c_f_yr / 4 
    c_f_mth = c_f_yr / 12 

    
    model = Model()
    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)

    @expression(model,wh_gross_margin[q in 1:Nqtr],imperf_cashflow[q]/scaling_factor_cost)
    @expression(model,deriv_in[q in 1:Nqtr],price/scaling_factor_cost)   
    
    if perf_flag == 1
        deriv_out_cf = floating_cashflow/scaling_factor_cost
    else
        deriv_out_cf = imperf_cashflow/scaling_factor_cost
    end

    @expression(model,deriv_out[q in 1:Nqtr],deriv_out_cf[q])
    @expression(model,deriv_net[q in 1:Nqtr], vol * (deriv_in[q]-deriv_out[q]) )   
    @expression(model,net_margin[q in 1:Nqtr],wh_gross_margin[q]+deriv_net[q])
 
    net_margin_n = (imperf_cashflow ./ scaling_factor_cost) .+ (vol .* (price/scaling_factor_cost .- deriv_out_cf))
    p10 = quantile(net_margin_n, 0.1)
    p10_idx = argmin(abs.(net_margin_n .- p10))

    p05 = quantile(net_margin_n, 0.05)
    p05_idx = argmin(abs.(net_margin_n .- p05))

    p01 = quantile(net_margin_n, 0.01)
    p01_idx = argmin(abs.(net_margin_n .- p01))

    @expression(model,net_cf[q in 1:Nqtr],net_margin[q] )
    @expression(model,ebitda_qtr[q in 1:Nqtr],net_cf[q] - c_f_qtr )

    @variable(model, debt >= 0)
    @variable(model, equity >= 0)

    @expression(model,total_cap,c_i*pmax*(1.0+finance_costs)/scaling_factor_cost )

    @expression(model,debt_service_qtr[q in 1:Nqtr],k_d_qtr*debt)
    i_list = zeros(d_t_q)
    for k in 1:d_t_q
        i_list[k] = NPFinancial.ipmt.(Real(k_d_q), k, d_t_q, -1)
    end
    mean_i = mean(i_list)

    #@expression(model,int_qtr[m in 1:Nqtr], NPFinancial.ipmt.(Real(k_d_q), m, d_t_q, -1)*debt)
    @expression(model,int_qtr[m in 1:Nqtr], mean_i*debt)
    @expression(model,ppmt_qtr[m in 1:Nqtr],debt_service_qtr[m] - int_qtr[m])
    #@expression(model,ppmt_qtr_test[m in 1:Nqtr],NPFinancial.ppmt.(Real(k_d_q), m, d_t_q,-1)* debt)
    @expression(model,debt_out_qtr[m in 1:Nqtr],debt - sum(ppmt_qtr[n] for n in 1:m))

    @expression(model,depn_qtr[m in 1:Nqtr],total_cap*pmax/(tax_life*4))
    @expression(model,tax_qtr[q in 1:Nqtr],(ebitda_qtr[q]-depn_qtr[q])*tax_rate )

    @expression(model,cfads_qtr[q in 1:Nqtr],ebitda_qtr[q] - tax_qtr[q])
    @expression(model,eq_distrib_qtr[q in 1:Nqtr],cfads_qtr[q] - debt_service_qtr[q])
    @constraint(model,ctotal_cap, debt + equity  == total_cap)
    @constraint(model,max_gearing, debt <= (debt + equity)*max_gearing )

    min_idx = p10_idx
    @constraint(model,dscr_min[q in min_idx], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
    
    #@constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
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
    #set_optimizer_attribute(model, "OptimalityTol", 1e-9)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end



function toll_fixed_vol_gearing(pm_dict,g,imperf_cashflow,floating_cashflow,vol,price_blank,perf_flag,resource)

    DI_pd = 48
    DI_ph = 2

    scaling_factor_cost = 1e6 # $ to $000s
    Big_M = 10e8/scaling_factor_cost

    gen_avail_f = pm_dict[:"gen_avail_f"]
    
    if resource == "stor"
        gen_g = pm_dict[:"stor"][g,:]
        dur = gen_g.dur
    elseif resource == "gen"
        gen_g = pm_dict[:"gen_disp"][g,:]
    end

    c_i = gen_g.inv_cost
    c_f = gen_g.c_f
    finance_costs = pm_dict[:"finance_costs"]
    econ_life = gen_g.econ_life
    tax_life = gen_g.tax_life
    pmax = gen_g.pmax
    aux = gen_g.aux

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
    d_t = econ_life - 5
    e_t = econ_life

    k_d_q = k_d/4
    k_e_q = k_e/4
    d_t_q = d_t*4
    e_t_q = e_t*4

    k_d_qtr = k_d_q / (1- ((1+k_d_q)^(-d_t_q))  )
    print("k_d_qtr: ", k_d_qtr, "\n")
    k_e_qtr = k_e_q / (1- ((1+k_e_q)^(-e_t_q))  )

    k_e_yr = k_e / (1- ((1+k_e)^(-e_t))  )

    mth_to_qtr = unique(gen_avail_f[:,[:scen_month,:scen_qtr]])
    qtr_to_yr = unique(gen_avail_f[:,[:scen_qtr,:scen_yr]])

    c_f_yr = c_f .* pmax ./ scaling_factor_cost
    c_f_qtr = c_f_yr / 4 
    c_f_mth = c_f_yr / 12 

    
    model = Model()
    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)

    @variable(model,price >= 0)

    @expression(model,wh_gross_margin[q in 1:Nqtr],imperf_cashflow[q]/scaling_factor_cost)
    @expression(model,deriv_in[q in 1:Nqtr],price/scaling_factor_cost)   
    
    if perf_flag == 1
        deriv_out_cf = floating_cashflow/scaling_factor_cost
    else
        deriv_out_cf = imperf_cashflow/scaling_factor_cost
    end

    @expression(model,deriv_out[q in 1:Nqtr],deriv_out_cf[q])
    @expression(model,deriv_net[q in 1:Nqtr], vol * (deriv_in[q]-deriv_out[q]) )   
    @expression(model,net_margin[q in 1:Nqtr],wh_gross_margin[q]+deriv_net[q])
    
    
    net_margin_n = (imperf_cashflow ./ scaling_factor_cost) .+ (vol .* (.- deriv_out_cf))
    
    p10 = quantile(net_margin_n, 0.1)
    p10_idx = argmin(abs.(net_margin_n .- p10))

    p05 = quantile(net_margin_n, 0.05)
    p05_idx = argmin(abs.(net_margin_n .- p05))

    p01 = quantile(net_margin_n, 0.01)
    p01_idx = argmin(abs.(net_margin_n .- p01))

    @expression(model,net_cf[q in 1:Nqtr],net_margin[q] )
    @expression(model,ebitda_qtr[q in 1:Nqtr],net_cf[q] - c_f_qtr )

    @variable(model, debt >= 0)
    @variable(model, equity >= 0)

    @expression(model,total_cap,c_i*pmax*(1.0+finance_costs)/scaling_factor_cost )

    @expression(model,debt_service_qtr[q in 1:Nqtr],k_d_qtr*debt)
    #i_list = zeros(d_t_q)
    #for k in 1:d_t_q
    #    i_list[k] = NPFinancial.ipmt.(Real(k_d_q), k, d_t_q, -1)
    #end
    #mean_i = mean(i_list)

    @expression(model,int_qtr[m in 1:Nqtr], NPFinancial.ipmt.(Real(k_d_q), m, d_t_q, -1)*debt)
    #@expression(model,int_qtr[m in 1:Nqtr], mean_i*debt)
    @expression(model,ppmt_qtr[m in 1:Nqtr],debt_service_qtr[m] - int_qtr[m])
    #@expression(model,ppmt_qtr_test[m in 1:Nqtr],NPFinancial.ppmt.(Real(k_d_q), m, d_t_q,-1)* debt)
    @expression(model,debt_out_qtr[m in 1:Nqtr],debt - sum(ppmt_qtr[n] for n in 1:m))

    @expression(model,depn_qtr[m in 1:Nqtr],total_cap*pmax/(tax_life*4))
    @expression(model,tax_qtr[q in 1:Nqtr],(ebitda_qtr[q]-depn_qtr[q])*tax_rate )

    @expression(model,cfads_qtr[q in 1:Nqtr],ebitda_qtr[q] - tax_qtr[q])
    @expression(model,eq_distrib_qtr[q in 1:Nqtr],cfads_qtr[q] - debt_service_qtr[q])
    @constraint(model,ctotal_cap, debt + equity  == total_cap)
    @constraint(model,max_gearing, debt <= (debt + equity)*max_gearing )

    min_idx = p10_idx
    @constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
    
    #@constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
    @constraint(model,dscr_ave, sum(cfads_qtr[q] for q in 1:Nqtr) >= k_d_qtr*debt*ave_dscr*Nqtr )

    @constraint(model,min_eq_distrib_qtr[q in 1:Nqtr], eq_distrib_qtr[q] >= 0*min_k_e_qtr*equity )
    @constraint(model,eq_dist_ave, sum(eq_distrib_qtr[q] for q in 1:Nqtr) >= k_e_qtr*equity*Nqtr )

    Nyear = Int(Nqtr ÷ 4)
    
    @objective(model, Min, price)
    #@variable(model, inv_equity >= 0)
    #@constraint(model, inv_equity_con, inv_equity * equity == 1)
    #@objective(model, Max, sum(eq_distrib_qtr[q] for q in 1:Nqtr) * inv_equity / Nyear)
    
    #set_optimizer_attribute(model, "NonConvex", 2)

    #set_silent(model)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 1e-9)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end


function toll_fixed_vol_gearing_collar(pm_dict,g,imperf_cashflow,floating_cashflow,vol,price_blank,perf_flag,resource)

    DI_pd = 48
    DI_ph = 2

    scaling_factor_cost = 1e6 # $ to $000s
    Big_M = 10e8/scaling_factor_cost

    gen_avail_f = pm_dict[:"gen_avail_f"]
    
    if resource == "stor"
        gen_g = pm_dict[:"stor"][g,:]
        dur = gen_g.dur
    elseif resource == "gen"
        gen_g = pm_dict[:"gen_disp"][g,:]
    end

    c_i = gen_g.inv_cost
    c_f = gen_g.c_f
    finance_costs = pm_dict[:"finance_costs"]
    econ_life = gen_g.econ_life
    tax_life = gen_g.tax_life
    pmax = gen_g.pmax
    aux = gen_g.aux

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
    d_t = econ_life - 5
    e_t = econ_life

    k_d_q = k_d/4
    k_e_q = k_e/4
    d_t_q = d_t*4
    e_t_q = e_t*4

    k_d_qtr = k_d_q / (1- ((1+k_d_q)^(-d_t_q))  )
    print("k_d_qtr: ", k_d_qtr, "\n")
    k_e_qtr = k_e_q / (1- ((1+k_e_q)^(-e_t_q))  )

    k_e_yr = k_e / (1- ((1+k_e)^(-e_t))  )

    mth_to_qtr = unique(gen_avail_f[:,[:scen_month,:scen_qtr]])
    qtr_to_yr = unique(gen_avail_f[:,[:scen_qtr,:scen_yr]])

    c_f_yr = c_f .* pmax ./ scaling_factor_cost
    c_f_qtr = c_f_yr / 4 
    c_f_mth = c_f_yr / 12 

    
    model = Model()
    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)

    @variable(model,price )#>= 0)

    @expression(model,wh_gross_margin[q in 1:Nqtr],imperf_cashflow[q]/scaling_factor_cost)
    @expression(model,deriv_in[q in 1:Nqtr],price/scaling_factor_cost)   
    
    if perf_flag == 1
        deriv_out_cf = floating_cashflow/scaling_factor_cost
    else
        deriv_out_cf = imperf_cashflow/scaling_factor_cost
    end

    @expression(model,deriv_out[q in 1:Nqtr],deriv_out_cf[q])
    @expression(model,deriv_net[q in 1:Nqtr], vol * (deriv_in[q]-deriv_out[q]) )   
    @expression(model,net_margin[q in 1:Nqtr],wh_gross_margin[q]+deriv_net[q])
    
    
    net_margin_n = (imperf_cashflow ./ scaling_factor_cost) .+ (vol .* (.- deriv_out_cf))
    
    p10 = quantile(net_margin_n, 0.1)
    p10_idx = argmin(abs.(net_margin_n .- p10))

    p05 = quantile(net_margin_n, 0.05)
    p05_idx = argmin(abs.(net_margin_n .- p05))

    p01 = quantile(net_margin_n, 0.01)
    p01_idx = argmin(abs.(net_margin_n .- p01))

    @expression(model,net_cf[q in 1:Nqtr],net_margin[q] )
    @expression(model,ebitda_qtr[q in 1:Nqtr],net_cf[q] - c_f_qtr )

    @variable(model, debt >= 0)
    @variable(model, equity >= 0)

    @expression(model,total_cap,c_i*pmax*(1.0+finance_costs)/scaling_factor_cost )

    @expression(model,debt_service_qtr[q in 1:Nqtr],k_d_qtr*debt)
    #i_list = zeros(d_t_q)
    #for k in 1:d_t_q
    #    i_list[k] = NPFinancial.ipmt.(Real(k_d_q), k, d_t_q, -1)
    #end
    #mean_i = mean(i_list)

    @expression(model,int_qtr[m in 1:Nqtr], NPFinancial.ipmt.(Real(k_d_q), m, d_t_q, -1)*debt)
    #@expression(model,int_qtr[m in 1:Nqtr], mean_i*debt)
    @expression(model,ppmt_qtr[m in 1:Nqtr],debt_service_qtr[m] - int_qtr[m])
    #@expression(model,ppmt_qtr_test[m in 1:Nqtr],NPFinancial.ppmt.(Real(k_d_q), m, d_t_q,-1)* debt)
    @expression(model,debt_out_qtr[m in 1:Nqtr],debt - sum(ppmt_qtr[n] for n in 1:m))

    @expression(model,depn_qtr[m in 1:Nqtr],total_cap*pmax/(tax_life*4))
    @expression(model,tax_qtr[q in 1:Nqtr],(ebitda_qtr[q]-depn_qtr[q])*tax_rate )

    @expression(model,cfads_qtr[q in 1:Nqtr],ebitda_qtr[q] - tax_qtr[q])
    @expression(model,eq_distrib_qtr[q in 1:Nqtr],cfads_qtr[q] - debt_service_qtr[q])
    @constraint(model,ctotal_cap, debt + equity  == total_cap)
    @constraint(model,max_gearing, debt <= (debt + equity)*max_gearing )

    min_idx = p10_idx
    @constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
    
    #@constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
    @constraint(model,dscr_ave, sum(cfads_qtr[q] for q in 1:Nqtr) >= k_d_qtr*debt*ave_dscr*Nqtr )

    @constraint(model,min_eq_distrib_qtr[q in 1:Nqtr], eq_distrib_qtr[q] >= 0*min_k_e_qtr*equity )
    @constraint(model,eq_dist_ave, sum(eq_distrib_qtr[q] for q in 1:Nqtr) >= k_e_qtr*equity*Nqtr )

    Nyear = Int(Nqtr ÷ 4)
    
    @objective(model, Min, price)
    #@variable(model, inv_equity >= 0)
    #@constraint(model, inv_equity_con, inv_equity * equity == 1)
    #@objective(model, Max, sum(eq_distrib_qtr[q] for q in 1:Nqtr) * inv_equity / Nyear)
    
    #set_optimizer_attribute(model, "NonConvex", 2)

    #set_silent(model)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 1e-9)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end



function toll_fixed_vol_minprice_collar(pm_dict,g,imperf_cashflow,proxy_cashflows,floor_rev_share,cap_rev_share,perf_flag,resource)

    DI_pd = 48
    DI_ph = 2

    scaling_factor_cost = 1 # $ to $000s
    Big_M = 10e8/scaling_factor_cost

    floor_vol = floor_rev_share
    cap_vol = 1-cap_rev_share

    gen_avail_f = pm_dict[:"gen_avail_f"]
    
    if resource == "stor"
        gen_g = pm_dict[:"stor"][g,:]
        dur = gen_g.dur
    elseif resource == "gen"
        gen_g = pm_dict[:"gen_disp"][g,:]
    end

    c_i = gen_g.inv_cost
    c_f = gen_g.c_f
    finance_costs = pm_dict[:"finance_costs"]
    econ_life = gen_g.econ_life
    tax_life = gen_g.tax_life
    pmax = gen_g.pmax
    aux = gen_g.aux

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
    print("k_e: ", k_e, "\n")

    d_t = econ_life - 5
    e_t = econ_life

    k_d_q = k_d/4
    k_e_q = k_e/4
    d_t_q = d_t*4
    e_t_q = e_t*4

    k_d_qtr = k_d_q #/ (1- ((1+k_d_q)^(-d_t_q))  )
    print("k_d_qtr: ", k_d_qtr, "\n")
    k_e_qtr = k_e_q #/ (1- ((1+k_e_q)^(-e_t_q))  )

    k_e_yr = k_e / (1- ((1+k_e)^(-e_t))  )

    mth_to_qtr = unique(gen_avail_f[:,[:scen_month,:scen_qtr]])
    qtr_to_yr = unique(gen_avail_f[:,[:scen_qtr,:scen_yr]])

    c_f_yr = c_f .* pmax ./ scaling_factor_cost
    c_f_qtr = c_f_yr / 4 
    c_f_mth = c_f_yr / 12 
    
    model = Model()
    solver_mip = Gurobi.Optimizer
    set_optimizer(model,solver_mip)

    @variable(model, debt >= 0)
    @variable(model, equity >= 0)

    @expression(model,wh_gross_margin[q in 1:Nqtr],imperf_cashflow[q]/scaling_factor_cost)
    @expression(model,unadj_ebitda[q in 1:Nqtr],wh_gross_margin[q]-c_f_qtr)
    if perf_flag == 1
        floating_cashflow = proxy_cashflows./scaling_factor_cost
    else
        floating_cashflow = imperf_cashflow./scaling_factor_cost
    end

    @variable(model,cap_thres >= 0)
    @variable(model,floor_thres >= 0)

    #@expression(model,deriv_in[q in 1:Nqtr],price/scaling_factor_cost)   
    #@expression(model,deriv_out[q in 1:Nqtr],deriv_out_cf[q])

    #@expression(model,deriv_net[q in 1:Nqtr], vol * (deriv_in[q]-deriv_out[q]) )   

    big_M = 2 * maximum(floating_cashflow) - minimum(floating_cashflow)
    @variable(model,floor_payoff[q in 1:Nqtr] >= 0)
    @variable(model,floor_dummy[q in 1:Nqtr],Bin)
    @constraint(model,floor_payoff_min[q in 1:Nqtr],floor_payoff[q] >= floor_thres - floating_cashflow[q])
    @constraint(model,floor_payoff_max1[q in 1:Nqtr],floor_payoff[q] <= floor_thres - floating_cashflow[q] + big_M*floor_dummy[q])
    @constraint(model,floor_payoff_max2[q in 1:Nqtr],floor_payoff[q] <= big_M*(1-floor_dummy[q]))

    @variable(model,cap_payoff[q in 1:Nqtr] >= 0)
    @variable(model,cap_dummy[q in 1:Nqtr],Bin)
    @constraint(model,cap_payoff_min[q in 1:Nqtr],cap_payoff[q] >= floating_cashflow[q] - cap_thres)
    @constraint(model,cap_payoff_max1[q in 1:Nqtr],cap_payoff[q] <= floating_cashflow[q]-cap_thres + big_M*cap_dummy[q])
    @constraint(model,cap_payoff_max2[q in 1:Nqtr],cap_payoff[q] <= big_M*(1-cap_dummy[q]))

    @expression(model,floor_net[q in 1:Nqtr],floor_vol*floor_payoff[q])
    @expression(model,cap_net[q in 1:Nqtr],cap_vol*cap_payoff[q])
    @expression(model,deriv_net[q in 1:Nqtr],floor_net[q]-cap_net[q])
    @expression(model,net_margin[q in 1:Nqtr],wh_gross_margin[q]+deriv_net[q])   
    
    net_margin_n = (imperf_cashflow ./ scaling_factor_cost)
    
    p10 = quantile(net_margin_n, 0.1)
    p10_idx = argmin(abs.(net_margin_n .- p10))

    p05 = quantile(net_margin_n, 0.05)
    p05_idx = argmin(abs.(net_margin_n .- p05))

    p01 = quantile(net_margin_n, 0.01)
    p01_idx = argmin(abs.(net_margin_n .- p01))

    @expression(model,net_cf[q in 1:Nqtr],net_margin[q] )
    @expression(model,ebitda_qtr[q in 1:Nqtr],net_cf[q] - c_f_qtr )

    
    @expression(model,total_cap,c_i*pmax*(1.0+finance_costs)/scaling_factor_cost )

    @expression(model,debt_service_qtr[q in 1:Nqtr],k_d_qtr*debt)
    i_list = zeros(d_t_q)
    for k in 1:d_t_q
        i_list[k] = NPFinancial.ipmt(Real(k_d_q), k, d_t_q, -1)
    end
    mean_i = mean(i_list)

    #@expression(model,int_qtr[m in 1:Nqtr], NPFinancial.ipmt.(Real(k_d_q), m, d_t_q, -1)*debt)
    @expression(model,int_qtr[m in 1:Nqtr], mean_i*debt)
    @expression(model,ppmt_qtr[m in 1:Nqtr],debt_service_qtr[m] - int_qtr[m])
    #@expression(model,ppmt_qtr_test[m in 1:Nqtr],NPFinancial.ppmt.(Real(k_d_q), m, d_t_q,-1)* debt)
    @expression(model,debt_out_qtr[m in 1:Nqtr],debt - sum(ppmt_qtr[n] for n in 1:m))

    @expression(model,depn_qtr[m in 1:Nqtr],total_cap/(tax_life*4))
    @expression(model,tax_qtr[q in 1:Nqtr],(ebitda_qtr[q]-depn_qtr[q])*tax_rate )

    @expression(model,cfads_qtr[q in 1:Nqtr],ebitda_qtr[q] - tax_qtr[q])
    @expression(model,eq_distrib_qtr[q in 1:Nqtr],cfads_qtr[q] - debt_service_qtr[q])
    @constraint(model,ctotal_cap, debt + equity  == total_cap)
    @constraint(model,max_gearing, debt <= (debt + equity)*max_gearing )

    min_idx = p01_idx
    #@constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
    @constraint(model,dscr_min[q in min_idx], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
    
    #@constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
    @constraint(model,dscr_ave, sum(cfads_qtr[q] for q in 1:Nqtr) >= k_d_qtr*debt*ave_dscr*Nqtr )

    @constraint(model,min_eq_distrib_qtr[q in 1:Nqtr], eq_distrib_qtr[q] >= 0*min_k_e_qtr*equity )
    @constraint(model,eq_dist_ave, sum(eq_distrib_qtr[q] for q in 1:Nqtr) == k_e_qtr*equity*Nqtr )

    Nyear = Int(Nqtr ÷ 4)
    
    @objective(model, Min, floor_thres)
    #@variable(model, inv_equity >= 0)
    #@constraint(model, inv_equity_con, inv_equity * equity == 1)
    #@objective(model, Max, sum(eq_distrib_qtr[q] for q in 1:Nqtr) * inv_equity / Nyear)
    
    set_optimizer_attribute(model, "NonConvex", 2)

    #set_silent(model)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 1e-9)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end


function toll_fixed_vol_minprice_ferm(pm_dict,g,imperf_cashflow,proxy_cashflows,floor_rev_share,cap_rev_share,perf_flag,resource)

    DI_pd = 48
    DI_ph = 2

    scaling_factor_cost = 1 # $ to $000s
    Big_M = 10e8/scaling_factor_cost

    floor_vol = floor_rev_share
    cap_vol = 1-cap_rev_share

    gen_avail_f = pm_dict[:"gen_avail_f"]
    
    if resource == "stor"
        gen_g = pm_dict[:"stor"][g,:]
        dur = gen_g.dur
    elseif resource == "gen"
        gen_g = pm_dict[:"gen_disp"][g,:]
    end

    c_i = gen_g.inv_cost
    c_f = gen_g.c_f
    finance_costs = pm_dict[:"finance_costs"]
    econ_life = gen_g.econ_life
    tax_life = gen_g.tax_life
    pmax = gen_g.pmax
    aux = gen_g.aux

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
    print("k_e: ", k_e, "\n")

    d_t = econ_life - 5
    e_t = econ_life

    k_d_q = k_d/4
    k_e_q = k_e/4
    d_t_q = d_t*4
    e_t_q = e_t*4

    k_d_qtr = k_d_q #/ (1- ((1+k_d_q)^(-d_t_q))  )
    print("k_d_qtr: ", k_d_qtr, "\n")
    k_e_qtr = k_e_q #/ (1- ((1+k_e_q)^(-e_t_q))  )

    k_e_yr = k_e / (1- ((1+k_e)^(-e_t))  )

    mth_to_qtr = unique(gen_avail_f[:,[:scen_month,:scen_qtr]])
    qtr_to_yr = unique(gen_avail_f[:,[:scen_qtr,:scen_yr]])

    c_f_yr = c_f .* pmax ./ scaling_factor_cost
    c_f_qtr = c_f_yr / 4 
    c_f_mth = c_f_yr / 12 
    
    model = Model()
    solver_mip = Gurobi.Optimizer
    set_optimizer(model,solver_mip)

    @variable(model, debt >= 0)
    @variable(model, equity >= 0)

    @expression(model,wh_gross_margin[q in 1:Nqtr],imperf_cashflow[q]/scaling_factor_cost)
    @expression(model,unadj_ebitda[q in 1:Nqtr],wh_gross_margin[q]-c_f_qtr)
    if perf_flag == 1
        floating_cashflow = proxy_cashflows./scaling_factor_cost
    else
        floating_cashflow = imperf_cashflow./scaling_factor_cost
    end

    @variable(model,cap_thres >= 0)
    @variable(model,floor_thres >= 0)
    @constraint(model,floor_thres == cap_thres)

    #@expression(model,deriv_in[q in 1:Nqtr],price/scaling_factor_cost)   
    #@expression(model,deriv_out[q in 1:Nqtr],deriv_out_cf[q])

    #@expression(model,deriv_net[q in 1:Nqtr], vol * (deriv_in[q]-deriv_out[q]) )   

    big_M = 2 * maximum(floating_cashflow) - minimum(floating_cashflow)
    @variable(model,floor_payoff[q in 1:Nqtr] >= 0)
    @variable(model,floor_dummy[q in 1:Nqtr],Bin)
    @constraint(model,floor_payoff_min[q in 1:Nqtr],floor_payoff[q] >= floor_thres - floating_cashflow[q])
    @constraint(model,floor_payoff_max1[q in 1:Nqtr],floor_payoff[q] <= floor_thres - floating_cashflow[q] + big_M*floor_dummy[q])
    @constraint(model,floor_payoff_max2[q in 1:Nqtr],floor_payoff[q] <= big_M*(1-floor_dummy[q]))

    @variable(model,cap_payoff[q in 1:Nqtr] >= 0)
    @variable(model,cap_dummy[q in 1:Nqtr],Bin)
    @constraint(model,cap_payoff_min[q in 1:Nqtr],cap_payoff[q] >= floating_cashflow[q] - cap_thres)
    @constraint(model,cap_payoff_max1[q in 1:Nqtr],cap_payoff[q] <= floating_cashflow[q]-cap_thres + big_M*cap_dummy[q])
    @constraint(model,cap_payoff_max2[q in 1:Nqtr],cap_payoff[q] <= big_M*(1-cap_dummy[q]))

    @expression(model,floor_net[q in 1:Nqtr],floor_vol*floor_payoff[q])
    @expression(model,cap_net[q in 1:Nqtr],cap_vol*cap_payoff[q])
    @expression(model,deriv_net[q in 1:Nqtr],floor_net[q]-cap_net[q])
    @expression(model,net_margin[q in 1:Nqtr],wh_gross_margin[q]+deriv_net[q])   
    
    net_margin_n = (imperf_cashflow ./ scaling_factor_cost)
    
    p10 = quantile(net_margin_n, 0.1)
    p10_idx = argmin(abs.(net_margin_n .- p10))

    p05 = quantile(net_margin_n, 0.05)
    p05_idx = argmin(abs.(net_margin_n .- p05))

    p01 = quantile(net_margin_n, 0.01)
    p01_idx = argmin(abs.(net_margin_n .- p01))

    @expression(model,net_cf[q in 1:Nqtr],net_margin[q] )
    @expression(model,ebitda_qtr[q in 1:Nqtr],net_cf[q] - c_f_qtr )

    
    @expression(model,total_cap,c_i*pmax*(1.0+finance_costs)/scaling_factor_cost )

    @expression(model,debt_service_qtr[q in 1:Nqtr],k_d_qtr*debt)
    i_list = zeros(d_t_q)
    for k in 1:d_t_q
        i_list[k] = NPFinancial.ipmt(Real(k_d_q), k, d_t_q, -1)
    end
    mean_i = mean(i_list)

    #@expression(model,int_qtr[m in 1:Nqtr], NPFinancial.ipmt.(Real(k_d_q), m, d_t_q, -1)*debt)
    @expression(model,int_qtr[m in 1:Nqtr], mean_i*debt)
    @expression(model,ppmt_qtr[m in 1:Nqtr],debt_service_qtr[m] - int_qtr[m])
    #@expression(model,ppmt_qtr_test[m in 1:Nqtr],NPFinancial.ppmt.(Real(k_d_q), m, d_t_q,-1)* debt)
    @expression(model,debt_out_qtr[m in 1:Nqtr],debt - sum(ppmt_qtr[n] for n in 1:m))

    @expression(model,depn_qtr[m in 1:Nqtr],total_cap/(tax_life*4))
    @expression(model,tax_qtr[q in 1:Nqtr],(ebitda_qtr[q]-depn_qtr[q])*tax_rate )

    @expression(model,cfads_qtr[q in 1:Nqtr],ebitda_qtr[q] - tax_qtr[q])
    @expression(model,eq_distrib_qtr[q in 1:Nqtr],cfads_qtr[q] - debt_service_qtr[q])
    @constraint(model,ctotal_cap, debt + equity  == total_cap)
    @constraint(model,max_gearing, debt <= (debt + equity)*max_gearing )

    min_idx = p01_idx
    #@constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
    @constraint(model,dscr_min[q in min_idx], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
    
    #@constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
    @constraint(model,dscr_ave, sum(cfads_qtr[q] for q in 1:Nqtr) >= k_d_qtr*debt*ave_dscr*Nqtr )

    @constraint(model,min_eq_distrib_qtr[q in 1:Nqtr], eq_distrib_qtr[q] >= 0*min_k_e_qtr*equity )
    @constraint(model,eq_dist_ave, sum(eq_distrib_qtr[q] for q in 1:Nqtr) == k_e_qtr*equity*Nqtr )

    Nyear = Int(Nqtr ÷ 4)
    
    @objective(model, Min, floor_thres)
    #@variable(model, inv_equity >= 0)
    #@constraint(model, inv_equity_con, inv_equity * equity == 1)
    #@objective(model, Max, sum(eq_distrib_qtr[q] for q in 1:Nqtr) * inv_equity / Nyear)
    
    set_optimizer_attribute(model, "NonConvex", 2)

    #set_silent(model)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 1e-9)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end


function toll_fixed_vol_gearing_merch(pm_dict,g,imperf_basis_f,imperf_cashflow_f,vol,merch_cashflows_f,perf_flag,resource)

    DI_pd = 48
    DI_ph = 2

    scaling_factor_cost = 1e6 # $ to $000s
    Big_M = 10e8/scaling_factor_cost

    gen_avail_f = pm_dict[:"gen_avail_f"]
    
    if resource == "stor"
        gen_g = pm_dict[:"stor"][g,:]
        dur = gen_g.dur
    elseif resource == "gen"
        gen_g = pm_dict[:"gen_disp"][g,:]
    end

    c_i = gen_g.inv_cost
    c_f = gen_g.c_f
    finance_costs = pm_dict[:"finance_costs"]
    econ_life = gen_g.econ_life
    tax_life = gen_g.tax_life
    pmax = gen_g.pmax
    aux = gen_g.aux

    r_f = pm_dict[:"r_f"]
    k_d_margin = pm_dict[:"k_d_margin"]
    k_e_margin = pm_dict[:"k_e_margin"]
    tax_rate = pm_dict[:"tax_rate"]

    # debt sizing
    min_dscr = pm_dict[:"min_dscr"]
    ave_dscr = pm_dict[:"ave_dscr"]
    min_k_e_qtr = pm_dict[:"min_k_e_qtr"]
    min_k_e_yr = pm_dict[:"min_k_e_yr"]
    
    # merchant debt sizing  
    max_gearing = pm_dict[:"max_gearing"]

    k_d_margin_merch = pm_dict[:"k_d_margin_merch"]
    k_e_margin_merch = pm_dict[:"k_e_margin_merch"]
    min_dscr_merch = pm_dict[:"min_dscr_merch"]
    ave_dscr_merch = pm_dict[:"ave_dscr_merch"]
    
    min_dscr_flag_merch = pm_dict[:"min_dscr_flag_merch"]
    ave_dscr_flag_merch = pm_dict[:"ave_dscr_flag_merch"]
    
    max_gearing_merch = pm_dict[:"max_gearing_merch"]
    
    min_k_e_qtr_merch = pm_dict[:"min_k_e_qtr_merch"]
    min_k_e_yr_merch = pm_dict[:"min_k_e_yr_merch"]


    # region selection
    price_choice = pm_dict[:"price_choice"]
    #demand_choice = pm_dict[:"demand_choice"]

    Nqtr = length(imperf_cashflow_f)

    k_d = r_f + k_d_margin
    k_e = r_f + k_e_margin
    d_t = econ_life - 5
    e_t = econ_life

    k_d_q = k_d/4
    k_e_q = k_e/4
    d_t_q = d_t*4
    e_t_q = e_t*4


    k_d_merch = r_f + k_d_margin_merch
    k_e_merch = r_f + k_e_margin_merch

    k_d_q_merch = k_d_merch / 4
    k_e_q_merch = k_e_merch / 4

    # Assuming d_t and e_t are the same for merch case, if different define accordingly
    d_t_q_merch = d_t * 4
    e_t_q_merch = e_t * 4



    k_d_qtr = k_d_q / (1- ((1+k_d_q)^(-d_t_q))  )
    print("k_d_qtr: ", k_d_qtr, "\n")
    k_e_qtr = k_e_q / (1- ((1+k_e_q)^(-e_t_q))  )


    k_d_qtr_merch = k_d_q_merch / (1 - ((1 + k_d_q_merch)^(-d_t_q_merch)))
    println("k_d_qtr_merch: ", k_d_qtr_merch, "\n")
    k_e_qtr_merch = k_e_q_merch / (1 - ((1 + k_e_q_merch)^(-e_t_q_merch)))

    k_e_yr = k_e / (1- ((1+k_e)^(-e_t))  )

    mth_to_qtr = unique(gen_avail_f[:,[:scen_month,:scen_qtr]])
    qtr_to_yr = unique(gen_avail_f[:,[:scen_qtr,:scen_yr]])

    c_f_yr = c_f .* pmax ./ scaling_factor_cost
    c_f_qtr = c_f_yr / 4 
    c_f_mth = c_f_yr / 12 

    
    model = Model()
    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)

    @variable(model,price >= 0)
    @expression(model,deriv_in[q in 1:Nqtr],price/scaling_factor_cost)   

    imperf_cashflow = imperf_cashflow_f/scaling_factor_cost 
    imperf_basis = imperf_basis_f/scaling_factor_cost 
    imperf_basis_vol = imperf_basis*vol 
    merch_cashflows = merch_cashflows_f /scaling_factor_cost

    @expression(model,imperf_basis_q[q in 1:Nqtr],imperf_basis[q])
    @expression(model,imperf_basis_vol_q[q in 1:Nqtr],imperf_basis_vol[q])        
    @expression(model,merch_cashflows_q[q in 1:Nqtr],merch_cashflows[q])

    #@expression(model,deriv_out[q in 1:Nqtr],deriv_out_cf[q])
    #@expression(model,deriv_net[q in 1:Nqtr], vol * (deriv_in[q]-deriv_out[q]) )   
    @expression(model,net_margin[q in 1:Nqtr],deriv_in[q]+imperf_basis_vol_q[q])
    
    net_margin_n = imperf_basis_vol
    
    p10 = quantile(net_margin_n, 0.1)
    p10_idx = argmin(abs.(net_margin_n .- p10))

    p05 = quantile(net_margin_n, 0.05)
    p05_idx = argmin(abs.(net_margin_n .- p05))

    p01 = quantile(net_margin_n, 0.01)
    p01_idx = argmin(abs.(net_margin_n .- p01))

    @expression(model,net_cf[q in 1:Nqtr],net_margin[q] )
    @expression(model,ebitda_qtr[q in 1:Nqtr],net_cf[q] - c_f_qtr )

    @variable(model, debt >= 0)
    @variable(model, equity >= 0)

    @variable(model, debt_merch >= 0)
    @variable(model, equity_merch >= 0)


    @expression(model,total_cap,c_i*pmax*(1.0+finance_costs)/scaling_factor_cost )

    @expression(model,debt_service_qtr[q in 1:Nqtr],k_d_qtr*debt)
    @expression(model,debt_service_qtr_merch[q in 1:Nqtr],k_d_qtr_merch*debt_merch)
    #i_list = zeros(d_t_q)
    #for k in 1:d_t_q
    #    i_list[k] = NPFinancial.ipmt.(Real(k_d_q), k, d_t_q, -1)
    #end
    #mean_i = mean(i_list)

    @expression(model,int_qtr[m in 1:Nqtr], NPFinancial.ipmt.(Real(k_d_q), m, d_t_q, -1)*debt)
    @expression(model,int_qtr_merch[m in 1:Nqtr], NPFinancial.ipmt.(Real(k_d_q_merch), m, d_t_q_merch, -1)*debt_merch)
    #@expression(model,int_qtr[m in 1:Nqtr], mean_i*debt)
    @expression(model,ppmt_qtr[m in 1:Nqtr],debt_service_qtr[m] - int_qtr[m])
    @expression(model,ppmt_qtr_merch[m in 1:Nqtr],debt_service_qtr_merch[m] - int_qtr_merch[m])
    #@expression(model,ppmt_qtr_test[m in 1:Nqtr],NPFinancial.ppmt.(Real(k_d_q), m, d_t_q,-1)* debt)
    @expression(model,debt_out_qtr[m in 1:Nqtr],debt - sum(ppmt_qtr[n] for n in 1:m))
    @expression(model,debt_out_qtr_merch[m in 1:Nqtr],debt_merch - sum(ppmt_qtr_merch[n] for n in 1:m))

    @expression(model,depn_qtr[m in 1:Nqtr],total_cap*pmax/(tax_life*4))
    @expression(model,tax_qtr[q in 1:Nqtr],(ebitda_qtr[q]-depn_qtr[q])*tax_rate )
    @expression(model,cfads_qtr[q in 1:Nqtr],ebitda_qtr[q] - tax_qtr[q])
    @expression(model,eq_distrib_qtr[q in 1:Nqtr],cfads_qtr[q] - debt_service_qtr[q])

    @expression(model,tax_qtr_merch[q in 1:Nqtr],(merch_cashflows[q])*tax_rate )
    @expression(model,cfads_qtr_merch[q in 1:Nqtr],merch_cashflows[q] - tax_qtr_merch[q])
    @expression(model,eq_distrib_qtr_merch[q in 1:Nqtr],cfads_qtr_merch[q] - debt_service_qtr_merch[q])


    @constraint(model,ctotal_cap, debt + debt_merch + equity+equity_merch == total_cap)
    @constraint(model,max_gearing, debt <= (debt + equity)*max_gearing )
    @constraint(model,max_gearing_merch, debt_merch <= (debt_merch+equity_merch)*max_gearing_merch )

    min_idx = p10_idx
    #@constraint(model,dscr_min[q in min_idx], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
    @constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
    #@constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )

    @constraint(model,dscr_min_merch[q in 1:Nqtr], cfads_qtr_merch[q] >= min_dscr_merch*debt_service_qtr_merch[q] )

    @constraint(model,dscr_ave, sum(cfads_qtr[q] for q in 1:Nqtr) >= k_d_qtr*debt*ave_dscr*Nqtr )
    @constraint(model,dscr_ave_merch, sum(cfads_qtr_merch[q] for q in 1:Nqtr) >= k_d_qtr_merch*debt_merch*ave_dscr_merch*Nqtr )

    @constraint(model,min_eq_distrib_qtr[q in 1:Nqtr], eq_distrib_qtr[q] >= 0*min_k_e_qtr*equity )
    @constraint(model,eq_dist_ave, sum(eq_distrib_qtr[q] for q in 1:Nqtr) >= k_e_qtr*equity*Nqtr )

    @constraint(model,min_eq_distrib_qtr_merch[q in 1:Nqtr], eq_distrib_qtr_merch[q] >= 0*min_k_e_qtr_merch*equity_merch )
    @constraint(model,eq_dist_ave_merch, sum(eq_distrib_qtr_merch[q] for q in 1:Nqtr) >= k_e_qtr_merch*equity_merch*Nqtr )

    Nyear = Int(Nqtr ÷ 4)
    
    @objective(model, Min, price)
    #@variable(model, inv_equity >= 0)
    #@constraint(model, inv_equity_con, inv_equity * equity == 1)
    #@objective(model, Max, sum(eq_distrib_qtr[q] for q in 1:Nqtr) * inv_equity / Nyear)
    
    #set_optimizer_attribute(model, "NonConvex", 2)

    #set_silent(model)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 1e-9)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end

function downside_deviation_mean(returns)
    #μ = mean(returns)
    #μ = 0.043
    μ = 0.08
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

function toll_fixed_price_ratios(pm_dict,g,imperf_cashflow,floating_cashflow,vol,price,perf_flag,resource)

    DI_pd = 48
    DI_ph = 2

    scaling_factor_cost = 1e6 # $ to $000s
    Big_M = 10e8/scaling_factor_cost

    #cashflow = cashflow ./ scaling_factor_cost

    gen_avail_f = pm_dict[:"gen_avail_f"]
    
    if resource == "stor"
        gen_g = pm_dict[:"stor"][g,:]
        dur = gen_g.dur
    elseif resource == "gen"
        gen_g = pm_dict[:"gen_disp"][g,:]
    end

    c_i = gen_g.inv_cost
    c_f = gen_g.c_f
    finance_costs = pm_dict[:"finance_costs"]
    econ_life = gen_g.econ_life
    tax_life = gen_g.tax_life
    pmax = gen_g.pmax
    aux = gen_g.aux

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
    Var_50 = quantile(roic,0.50)

    mean_Var_5 = (mean_roic - r_f) / Var_5
    mean_Var_10 = (mean_roic - r_f) / Var_10
    mean_Var_15 = (mean_roic - r_f) / Var_15
    mean_Var_20 = (mean_roic - r_f) / Var_20
    mean_Var_25 = (mean_roic - r_f) / Var_25  

    mod_sharpe = (Var_50-Var_5)/Var_50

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
    
    push!(result_dict, "mean_Var_10" => mod_sharpe)
    
    push!(result_dict, "mean_CVar_10" => mean_CVar_10)

    push!(result_dict, "Var_10" => Var_10)

    push!(result_dict, "net_margin" => net_margin)

    push!(result_dict, "total_cap" => total_cap)
    
    push!(result_dict, "wh_gross_margin" => wh_gross_margin)
    
    push!(result_dict, "deriv_in" => deriv_in)
    
    push!(result_dict, "deriv_out" => deriv_out)

    push!(result_dict, "c_f_qtr" => c_f_qtr)

    return result_dict
end

function stor_dispatch_arch(pm_dict,g,uncert)

    DI_pd = 48
    DI_ph = 2

    stor_g = pm_dict[:"stor"]
    c_i = stor_g.inv_cost[g]
    c_f = stor_g.c_f[g]
    c_deg = stor_g.c_deg[g]
    econ_life = stor_g.econ_life[g]
    tax_life = stor_g.tax_life[g]
    pmax = stor_g.pmax[g]
    dur = stor_g.dur[g]
    emax = pmax*dur
    q_d = stor_g.q_d[g]
    q_c = stor_g.q_c[g]
    gen_avail_f = pm_dict[:"gen_avail_f"]

    # region selection
    price_choice = pm_dict[:"price_choice"]
    demand_choice = pm_dict[:"demand_choice"]

    result_dict = Dict{Any,Any}()
    model = Model()
    price_o = round.(gen_avail_f[!,price_choice],digits=0)
    fcas_o = round.(gen_avail_f[!,[:fcas1,:fcas2,:fcas3,:fcas4,:fcas5,:fcas6,:fcas7,:fcas8]],digits=0)

    Ntime = nrow(gen_avail_f)
    Nyear = gen_avail_f.scen_yr[Ntime]
    Nmonth = gen_avail_f.scen_month[Ntime]
    Nqtr = gen_avail_f.scen_qtr[Ntime]
    Nfcas = 8
    fcas_util = zeros(Nfcas)
    fcas_util[1:3].=0
    fcas_util[4]=0.2
    fcas_util[5:7].=0
    fcas_util[8]=-0.1
    degrad = 0.03

    # Get DI (1 to 48)
    DI = gen_avail_f.DI

    # Get Cauchy distributions
    price_uncert = pm_dict[:"hh_price_uncert"]
    distr_n_vec = Cauchy.(price_uncert.loc, price_uncert.scale)

    # Seed for reproducibility
    Random.seed!(123)

    # Generate price deviation: 1 value per row
    price_dev = [rand(distr_n_vec[di]) for di in DI]

    # Generate FCAS deviations: each is a 1×8 row vector
    fcas_dev = [rand(distr_n_vec[di], 8) for di in DI]

    # Convert to a matrix: stack vertically into Ntime × 8 array
    fcas_dev_matrix = reduce(vcat, [f' for f in fcas_dev])  # transpose each to row vector before vcat
    price_o = round.(gen_avail_f[!, price_choice], digits=0)
    fcas_o = round.(gen_avail_f[!, [:fcas1, :fcas2, :fcas3, :fcas4, :fcas5, :fcas6, :fcas7, :fcas8]], digits=0)

    price = round.(clamp.(price_o .+ price_dev, -1000, 15000),digits=2)
    fcas = round.(clamp.(fcas_o .+ fcas_dev_matrix, 0, 15000),digits=2)

    #mth_to_qtr = unique(gen_avail_f[:,[:scen_month,:scen_qtr]])
    #qtr_to_yr = unique(gen_avail_f[:,[:scen_qtr,:scen_yr]])

    @variable(model, p_d[t in 1:Ntime] >= 0)
    @variable(model, p_c[t in 1:Ntime] >= 0)
    @variable(model, fcas_d[n in 1:Nfcas,t in 1:Ntime] >= 0)
    @variable(model, soc[t in 1:Ntime] >= 0)

    # operational constraints
    @constraint(model,p_d_max[t in 1:Ntime],p_d[t] <= pmax)
    @constraint(model,p_c_max[t in 1:Ntime],p_c[t] <= pmax)
    @constraint(model,fcas_d_max[n in 1:Nfcas,t in 1:Ntime] , fcas_d[n,t] <= 2*pmax)
    @constraint(model,fcas_d_max_raise[n in 1:3,t in 1:Ntime] ,p_d[t]-p_c[t] + fcas_d[n,t] + fcas_d[4,t] <= pmax)
    @constraint(model,fcas_d_max_lower[n in 5:7,t in 1:Ntime] ,fcas_d[n,t] + fcas_d[8,t] <= p_d[t]-p_c[t] + pmax)

    @constraint(model,soc_max[t in 1:Ntime],soc[t] <= emax*(1-degrad)^(gen_avail_f.scen_yr[t]-1))
    @constraint(model,soc_eq[t in 2:Ntime],soc[t] == soc[t-1] + q_c*p_c[t]/ DI_ph  - (1/q_d)*p_d[t]/ DI_ph )

    @expression(model,spot_rev_di[t in 1:Ntime], (price[t])*p_d[t]  / DI_ph )
    @expression(model,spot_cost_di[t in 1:Ntime], (price[t])*p_c[t]  / DI_ph )
    @expression(model,fcas_rev_di[n in 1:Nfcas,t in 1:Ntime],fcas_d[n,t]*(fcas[t,n] + price[t]*fcas_util[n])/ DI_ph )

    @expression(model,c_deg_di[t in 1:Ntime], 0*c_deg*(p_d[t]+p_c[t])   / DI_ph )
    @expression(model,deg_di[t in 1:Ntime], (p_d[t]+p_c[t]) / DI_ph )

    @expression(model,net_rev_di[t in 1:Ntime],spot_rev_di[t]-spot_cost_di[t]+sum(fcas_rev_di[n,t] for n in 1:Nfcas))
    #@expression(model,net_prof_di[t in 1:Ntime],net_rev_di[t] - c_deg_di[t] )

    @expression(model,net_prof_di[t in 1:Ntime],net_rev_di[t] )

    @expression(model,deg_qtr[q in 1:Nqtr], sum(deg_di[t] for t in gen_avail_f[gen_avail_f.scen_qtr .== q,:].index) )

    # Degradation constraint
    @constraint(model,dec_con[q in 1:Nqtr],deg_qtr[q]<= emax*1*90 )

    @expression(model,sum_prof_di,sum(net_prof_di[t] for t in 1:Ntime))
    @objective(model,Max,sum_prof_di)

    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)
    #set_silent(model)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 0.01)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    p_d_out = value.(model[:p_d])
    p_c_out = value.(model[:p_c])
    fcas_d_out = value.(model[:fcas_d])
    soc_out = value.(model[:soc])

    act_spot_rev_di = price_o .* p_d_out ./ DI_ph
    act_spot_cost_di = price_o .* p_c_out ./ DI_ph
    act_fcas_rev_di = zeros(Ntime,Nfcas)
    for n in 1:Nfcas,t in 1:Ntime
        act_fcas_rev_di[t,n] = fcas_d_out[n,t]*(fcas_o[t,n] + price_o[t]*fcas_util[n])/ DI_ph
    end
    act_c_deg_di = 0 .* c_deg .* (p_c_out.+ p_d_out) ./ DI_ph

    act_net_rev_di = zeros(Ntime)
    act_net_prof_di = zeros(Ntime)
    for t in 1:Ntime
        act_net_rev_di[t] = act_spot_rev_di[t]-act_spot_cost_di[t]+sum(act_fcas_rev_di[t,n] for n in 1:Nfcas)
        act_net_prof_di[t]= act_net_rev_di[t] - act_c_deg_di[t]
    end

    push!(result_dict, "act_spot_rev_di" => act_spot_rev_di)
    push!(result_dict, "act_spot_cost_di" => act_spot_cost_di)
    push!(result_dict, "act_fcas_rev_di" => act_fcas_rev_di)
    push!(result_dict, "act_c_deg_di" => act_c_deg_di)
    push!(result_dict, "act_net_rev_di" => act_net_rev_di)
    push!(result_dict, "act_net_prof_di" => act_net_prof_di)

    push!(result_dict, "p_d_out" => p_d_out)
    push!(result_dict, "p_c_out" => p_c_out)
    push!(result_dict, "fcas_d_out" => fcas_d_out)
    push!(result_dict, "soc_out" => soc_out)

    return result_dict
end

function stor_dispatch(pm_dict,g,uncert)

    DI_pd = 48
    DI_ph = 2

    stor_g = pm_dict[:"stor"]
    c_i = stor_g.inv_cost[g]
    c_f = stor_g.c_f[g]
    c_deg = stor_g.c_deg[g]
    econ_life = stor_g.econ_life[g]
    tax_life = stor_g.tax_life[g]
    pmax = stor_g.pmax[g]
    dur = stor_g.dur[g]
    emax = pmax*dur
    q_d = stor_g.q_d[g]
    q_c = stor_g.q_c[g]
    gen_avail_f = pm_dict[:"gen_avail_f"]

    # region selection
    price_choice = pm_dict[:"price_choice"]
    demand_choice = pm_dict[:"demand_choice"]

    result_dict = Dict{Any,Any}()
    model = Model()
    price_o = round.(gen_avail_f[!,price_choice],digits=0)
    fcas_o = round.(gen_avail_f[!,[:fcas1,:fcas2,:fcas3,:fcas4,:fcas5,:fcas6,:fcas7,:fcas8]],digits=0)

    Ntime = nrow(gen_avail_f)
    Nyear = gen_avail_f.scen_yr[Ntime]
    Nmonth = gen_avail_f.scen_month[Ntime]
    Nqtr = gen_avail_f.scen_qtr[Ntime]
    Nfcas = 8
    fcas_util = zeros(Nfcas)
    fcas_util[1:3].=0
    fcas_util[4]=0.2
    fcas_util[5:7].=0
    fcas_util[8]=-0.1
    degrad = 0.03

    # Get DI (1 to 48)
    DI = gen_avail_f.DI

    # Get Cauchy distributions
    price_uncert = pm_dict[:"hh_price_uncert"]
    distr_n_vec = Cauchy.(price_uncert.loc, price_uncert.scale)

    # Seed for reproducibility
    Random.seed!(123)

    # Generate price deviation: 1 value per row
    price_dev = [rand(distr_n_vec[di]) for di in DI]

    # Generate FCAS deviations: each is a 1×8 row vector
    fcas_dev = [rand(distr_n_vec[di], 8) for di in DI]

    # Convert to a matrix: stack vertically into Ntime × 8 array
    fcas_dev_matrix = reduce(vcat, [f' for f in fcas_dev])  # transpose each to row vector before vcat
    price_o = round.(gen_avail_f[!, price_choice], digits=0)
    fcas_o = round.(gen_avail_f[!, [:fcas1, :fcas2, :fcas3, :fcas4, :fcas5, :fcas6, :fcas7, :fcas8]], digits=0)

    price = round.(clamp.(price_o .+ price_dev, -1000, 15000),digits=2)
    fcas = round.(clamp.(fcas_o .+ fcas_dev_matrix, 0, 15000),digits=2)

    #mth_to_qtr = unique(gen_avail_f[:,[:scen_month,:scen_qtr]])
    #qtr_to_yr = unique(gen_avail_f[:,[:scen_qtr,:scen_yr]])

    @variable(model, p_d[t in 1:Ntime] >= 0)
    @variable(model, p_c[t in 1:Ntime] >= 0)
    @variable(model, fcas_d[n in 1:Nfcas,t in 1:Ntime] >= 0)
    @variable(model, soc[t in 1:Ntime] >= 0)

    # operational constraints
    @constraint(model,p_d_max[t in 1:Ntime],p_d[t] <= pmax)
    @constraint(model,p_c_max[t in 1:Ntime],p_c[t] <= pmax)
    @constraint(model,fcas_d_max[n in 1:Nfcas,t in 1:Ntime] , fcas_d[n,t] <= 2*pmax)
    @constraint(model,fcas_d_max_raise[n in 1:3,t in 1:Ntime] ,p_d[t]-p_c[t] + fcas_d[n,t] + fcas_d[4,t] <= pmax)
    @constraint(model,fcas_d_max_lower[n in 5:7,t in 1:Ntime] ,fcas_d[n,t] + fcas_d[8,t] <= p_d[t]-p_c[t] + pmax)

    @constraint(model,soc_max[t in 1:Ntime],soc[t] <= emax*(1-degrad)^(gen_avail_f.scen_yr[t]-1))
    @constraint(model,soc_eq[t in 2:Ntime],soc[t] == soc[t-1] + q_c*p_c[t]/ DI_ph  - (1/q_d)*p_d[t]/ DI_ph )

    @expression(model,spot_rev_di[t in 1:Ntime], (price[t])*p_d[t]  / DI_ph )
    @expression(model,spot_cost_di[t in 1:Ntime], (price[t])*p_c[t]  / DI_ph )
    @expression(model,fcas_rev_di[n in 1:Nfcas,t in 1:Ntime],fcas_d[n,t]*(fcas[t,n] + price[t]*fcas_util[n])/ DI_ph )

    @expression(model,c_deg_di[t in 1:Ntime], 0*c_deg*(p_d[t]+p_c[t])   / DI_ph )
    @expression(model,deg_di[t in 1:Ntime], (p_d[t]+p_c[t]) / DI_ph )

    @expression(model,net_rev_di[t in 1:Ntime],spot_rev_di[t]-spot_cost_di[t]+sum(fcas_rev_di[n,t] for n in 1:Nfcas))
    #@expression(model,net_prof_di[t in 1:Ntime],net_rev_di[t] - c_deg_di[t] )

    @expression(model,net_prof_di[t in 1:Ntime],net_rev_di[t] )

    @expression(model,deg_qtr[q in 1:Nqtr], sum(deg_di[t] for t in gen_avail_f[gen_avail_f.scen_qtr .== q,:].index) )

    # Degradation constraint
    @constraint(model,dec_con[q in 1:Nqtr],deg_qtr[q]<= emax*1*90 )

    @expression(model,sum_prof_di,sum(net_prof_di[t] for t in 1:Ntime))
    @objective(model,Max,sum_prof_di)

    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)
    #set_silent(model)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 0.01)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    p_d_out = value.(model[:p_d])
    p_c_out = value.(model[:p_c])
    fcas_d_out = value.(model[:fcas_d])
    soc_out = value.(model[:soc])

    act_spot_rev_di = price_o .* p_d_out ./ DI_ph
    act_spot_cost_di = price_o .* p_c_out ./ DI_ph
    act_fcas_rev_di = zeros(Ntime,Nfcas)
    for n in 1:Nfcas,t in 1:Ntime
        act_fcas_rev_di[t,n] = fcas_d_out[n,t]*(fcas_o[t,n] + price_o[t]*fcas_util[n])/ DI_ph
    end
    act_c_deg_di = 0 .* c_deg .* (p_c_out.+ p_d_out) ./ DI_ph

    act_net_rev_di = zeros(Ntime)
    act_net_prof_di = zeros(Ntime)
    for t in 1:Ntime
        act_net_rev_di[t] = act_spot_rev_di[t]-act_spot_cost_di[t]+sum(act_fcas_rev_di[t,n] for n in 1:Nfcas)
        act_net_prof_di[t]= act_net_rev_di[t] - act_c_deg_di[t]
    end

    push!(result_dict, "act_spot_rev_di" => act_spot_rev_di)
    push!(result_dict, "act_spot_cost_di" => act_spot_cost_di)
    push!(result_dict, "act_fcas_rev_di" => act_fcas_rev_di)
    push!(result_dict, "act_c_deg_di" => act_c_deg_di)
    push!(result_dict, "act_net_rev_di" => act_net_rev_di)
    push!(result_dict, "act_net_prof_di" => act_net_prof_di)

    push!(result_dict, "p_d_out" => p_d_out)
    push!(result_dict, "p_c_out" => p_c_out)
    push!(result_dict, "fcas_d_out" => fcas_d_out)
    push!(result_dict, "soc_out" => soc_out)

    return result_dict
end


function rev_swap(pm_dict,g,disp_res,con_price_f,vol,fixed_fin,gearing_ratio)

    DI_pd = 48
    DI_ph = 2

    gen_avail_f = pm_dict[:"gen_avail_f"]

    p_c_out = disp_res["p_c_out"]
    p_d_out = disp_res["p_d_out"]
    soc_out = disp_res["soc_out"]
    fcas_d_out = disp_res["fcas_d_out"] # (Nfcas,Ntime)

    energy_rev_DI = disp_res["act_spot_rev_di"]
    energy_cost_DI = disp_res["act_spot_cost_di"]
    fcas_rev_DI = disp_res["act_fcas_rev_di"]
    sum_fcas_rev_DI = sum(Array(fcas_rev_DI),dims=2)
    c_deg = disp_res["act_c_deg_di"]

    gen_g = pm_dict[:"stor"][g,:]
    c_i = gen_g.inv_cost
    c_f = gen_g.c_f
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

    # region selection
    price_choice = pm_dict[:"price_choice"]
    demand_choice = pm_dict[:"demand_choice"]

    model = Model()

    price = round.(gen_avail_f[!,price_choice],digits=0)
    fcas = round.(gen_avail_f[!,[:fcas1,:fcas2,:fcas3,:fcas4,:fcas5,:fcas6,:fcas7,:fcas8]],digits=0)

    Ntime = nrow(gen_avail_f)
    Nyear = gen_avail_f.scen_yr[Ntime]
    Nmonth = gen_avail_f.scen_month[Ntime]

    c_f_yr = c_f .* pmax
    c_f_qtr = c_f_yr / 4
    c_f_mth = c_f_yr / 12

    mth_to_qtr = unique(gen_avail_f[:,[:scen_month,:scen_qtr]])
    qtr_to_yr = unique(gen_avail_f[:,[:scen_qtr,:scen_yr]])

    k_d = r_f + k_d_margin
    k_e = r_f + k_e_margin
    d_t = econ_life - 5
    e_t = econ_life

    k_d_q = k_d/4
    k_e_q = k_e/4
    d_t_q = d_t*4
    e_t_q = e_t*4

    k_d_qtr = k_d_q / (1- ((1+k_d_q)^(-d_t_q))  )
    k_e_qtr = k_e_q / (1- ((1+k_e_q)^(-e_t_q))  )

    k_e_yr = k_e / (1- ((1+k_e)^(-e_t))  )


    rev_di = energy_rev_DI .- energy_cost_DI .+ sum_fcas_rev_DI

    #net_rev_di = rev_di .- c_deg

    rev_qtr = zeros(Nqtr)
    c_deg_qtr = zeros(Nqtr)
    fcas_rev_qtr = zeros(Nqtr)

    for q in 1:Nqtr
        t = gen_avail_f[gen_avail_f.scen_qtr .== q,:].index
        rev_qtr[q] = sum(rev_di[t])
        c_deg_qtr[q] = 0*sum(c_deg[t])
        fcas_rev_qtr[q] = sum(sum_fcas_rev_DI[t])
    end

    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)

    if (con_price_f == 0)
        @variable(model, con_price >= 0)
    else
        con_price = con_price_f
    end

    @expression(model,contract_in_qtr[q in 1:Nqtr],vol*con_price )
    @expression(model,contract_out_qtr[q in 1:Nqtr],vol*rev_qtr[q] )
    @expression(model,contract_net_qtr[q in 1:Nqtr],contract_in_qtr[q] - contract_out_qtr[q] )

    @expression(model,net_rev_qtr[q in 1:Nqtr], rev_qtr[q] + contract_net_qtr[q] - c_deg_qtr[q] )
    @expression(model,ebitda_qtr[q in 1:Nqtr],  net_rev_qtr[q] - c_f_qtr )

    @variable(model, debt >= 0)
    @variable(model, equity >= 0)

    @expression(model,debt_service_qtr[m in 1:Nqtr],k_d_qtr*debt)
    @expression(model,int_qtr[m in 1:Nqtr], NPFinancial.ipmt.(Real(k_d_q), m, d_t_q, -1)*debt)
    @expression(model,ppmt_qtr[m in 1:Nqtr],debt_service_qtr[m] - int_qtr[m])
    #@expression(model,ppmt_qtr_test[m in 1:Nqtr],NPFinancial.ppmt.(Real(k_d_q), m, d_t_q,-1)* debt)
    @expression(model,debt_out_qtr[m in 1:Nqtr],debt - sum(ppmt_qtr[n] for n in 1:m))

    @expression(model,depn_qtr[m in 1:Nqtr],c_i*pmax/(tax_life*4))
    @expression(model,tax_qtr[q in 1:Nqtr],(ebitda_qtr[q]-depn_qtr[q])*tax_rate )

    @expression(model,cfads_qtr[q in 1:Nqtr],ebitda_qtr[q] - tax_qtr[q])

    @expression(model,cfads_ex_fcas_qtr[q in 1:Nqtr], ebitda_qtr[q] - tax_qtr[q] - fcas_rev_qtr[q] )

    @expression(model,eq_distrib_qtr[q in 1:Nqtr],cfads_qtr[q] - debt_service_qtr[q])
    @expression(model,eq_distrib_ex_fcas_qtr[q in 1:Nqtr],cfads_ex_fcas_qtr[q] - debt_service_qtr[q])
    @expression(model,eq_distrib_yr[y in 1:Nyear],sum(eq_distrib_qtr[q] for q in qtr_to_yr[qtr_to_yr.scen_yr .== y,:scen_qtr]))

    @constraint(model,total_cap, debt + equity  == c_i*pmax*1.0 )

    if fixed_fin == 1
        @constraint(model,debt_gearing, debt == c_i*pmax*1.0*gearing_ratio )
    elseif fixed_fin == 0
        @constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
        @constraint(model,dscr_ave, sum(cfads_qtr[q] for q in 1:Nqtr) >= k_d_qtr*debt*ave_dscr*Nqtr )
    end

    if (con_price_f == 0)
        #@constraint(model,eq_dist_min_qtr[q in 1:Nqtr], eq_distrib_qtr[q]-(0*fcas_rev_qtr[q]) >= min_k_e_qtr*equity )
        @constraint(model,eq_dist_min_yr[y in 1:Nyear], eq_distrib_yr[y] >= min_k_e_yr*equity )
        @constraint(model,eq_dist_ave, sum(eq_distrib_qtr[q] for q in 1:Nqtr) >= k_e_qtr*equity*Nqtr )
        @objective(model,Min,con_price)
    else
        @variable(model,inv_equity>=0)
        @constraint(model,inv_equity_con, inv_equity*equity  == 1)
        @objective(model,Max, sum(eq_distrib_qtr[q] for q in 1:Nqtr)*inv_equity/Nyear)
        set_optimizer_attribute(model, "NonConvex", 2)
    end

    #set_silent(model)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 0.01)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end

function spread(pm_dict,g,disp_res,con_price_f,vol,fixed_fin,gearing_ratio)

    DI_pd = 48
    DI_ph = 2

    gen_avail_f = pm_dict[:"gen_avail_f"]

    p_c_out = disp_res["p_c_out"]
    p_d_out = disp_res["p_d_out"]
    soc_out = disp_res["soc_out"]
    fcas_d_out = disp_res["fcas_d_out"] # (Nfcas,Ntime)

    energy_rev_DI = disp_res["act_spot_rev_di"]
    energy_cost_DI = disp_res["act_spot_cost_di"]
    fcas_rev_DI = disp_res["act_fcas_rev_di"]
    sum_fcas_rev_DI = sum(Array(fcas_rev_DI),dims=2)
    c_deg = disp_res["act_c_deg_di"]

    gen_g = pm_dict[:"stor"][g,:]
    c_i = gen_g.inv_cost
    c_f = gen_g.c_f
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

    # region selection
    price_choice = pm_dict[:"price_choice"]
    demand_choice = pm_dict[:"demand_choice"]

    model = Model()

    price = round.(gen_avail_f[!,price_choice],digits=0)
    fcas = round.(gen_avail_f[!,[:fcas1,:fcas2,:fcas3,:fcas4,:fcas5,:fcas6,:fcas7,:fcas8]],digits=0)

    Ntime = nrow(gen_avail_f)
    Nyear = gen_avail_f.scen_yr[Ntime]
    Nmonth = gen_avail_f.scen_month[Ntime]

    c_f_yr = c_f .* pmax
    c_f_qtr = c_f_yr / 4
    c_f_mth = c_f_yr / 12

    mth_to_qtr = unique(gen_avail_f[:,[:scen_month,:scen_qtr]])
    qtr_to_yr = unique(gen_avail_f[:,[:scen_qtr,:scen_yr]])

    k_d = r_f + k_d_margin
    k_e = r_f + k_e_margin
    d_t = econ_life - 5
    e_t = econ_life

    k_d_q = k_d/4
    k_e_q = k_e/4
    d_t_q = d_t*4
    e_t_q = e_t*4

    k_d_qtr = k_d_q / (1- ((1+k_d_q)^(-d_t_q))  )
    k_e_qtr = k_e_q / (1- ((1+k_e_q)^(-e_t_q))  )

    k_e_yr = k_e / (1- ((1+k_e)^(-e_t))  )


    rev_di = energy_rev_DI .- energy_cost_DI .+ sum_fcas_rev_DI

    #net_rev_di = rev_di .- c_deg

    rev_qtr = zeros(Nqtr)
    c_deg_qtr = zeros(Nqtr)
    fcas_rev_qtr = zeros(Nqtr)

    for q in 1:Nqtr
        t = gen_avail_f[gen_avail_f.scen_qtr .== q,:].index
        rev_qtr[q] = sum(rev_di[t])
        c_deg_qtr[q] = 0*sum(c_deg[t])
        fcas_rev_qtr[q] = sum(sum_fcas_rev_DI[t])
    end

    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)

    if (con_price_f == 0)
        @variable(model, con_price >= 0)
    else
        con_price = con_price_f
    end

    @expression(model,contract_in_qtr[q in 1:Nqtr],vol*con_price )
    @expression(model,contract_out_qtr[q in 1:Nqtr],vol*rev_qtr[q] )
    @expression(model,contract_net_qtr[q in 1:Nqtr],contract_in_qtr[q] - contract_out_qtr[q] )

    @expression(model,net_rev_qtr[q in 1:Nqtr], rev_qtr[q] + contract_net_qtr[q] - c_deg_qtr[q] )
    @expression(model,ebitda_qtr[q in 1:Nqtr],  net_rev_qtr[q] - c_f_qtr )

    @variable(model, debt >= 0)
    @variable(model, equity >= 0)

    @expression(model,debt_service_qtr[m in 1:Nqtr],k_d_qtr*debt)
    @expression(model,int_qtr[m in 1:Nqtr], NPFinancial.ipmt.(Real(k_d_q), m, d_t_q, -1)*debt)
    @expression(model,ppmt_qtr[m in 1:Nqtr],debt_service_qtr[m] - int_qtr[m])
    #@expression(model,ppmt_qtr_test[m in 1:Nqtr],NPFinancial.ppmt.(Real(k_d_q), m, d_t_q,-1)* debt)
    @expression(model,debt_out_qtr[m in 1:Nqtr],debt - sum(ppmt_qtr[n] for n in 1:m))

    @expression(model,depn_qtr[m in 1:Nqtr],c_i*pmax/(tax_life*4))
    @expression(model,tax_qtr[q in 1:Nqtr],(ebitda_qtr[q]-depn_qtr[q])*tax_rate )

    @expression(model,cfads_qtr[q in 1:Nqtr],ebitda_qtr[q] - tax_qtr[q])

    @expression(model,cfads_ex_fcas_qtr[q in 1:Nqtr], ebitda_qtr[q] - tax_qtr[q] - fcas_rev_qtr[q] )

    @expression(model,eq_distrib_qtr[q in 1:Nqtr],cfads_qtr[q] - debt_service_qtr[q])
    @expression(model,eq_distrib_ex_fcas_qtr[q in 1:Nqtr],cfads_ex_fcas_qtr[q] - debt_service_qtr[q])
    @expression(model,eq_distrib_yr[y in 1:Nyear],sum(eq_distrib_qtr[q] for q in qtr_to_yr[qtr_to_yr.scen_yr .== y,:scen_qtr]))

    @constraint(model,total_cap, debt + equity  == c_i*pmax*1.0 )

    if fixed_fin == 1
        @constraint(model,debt_gearing, debt == c_i*pmax*1.0*gearing_ratio )
    elseif fixed_fin == 0
        @constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
        @constraint(model,dscr_ave, sum(cfads_qtr[q] for q in 1:Nqtr) >= k_d_qtr*debt*ave_dscr*Nqtr )
    end

    if (con_price_f == 0)
        #@constraint(model,eq_dist_min_qtr[q in 1:Nqtr], eq_distrib_qtr[q]-(0*fcas_rev_qtr[q]) >= min_k_e_qtr*equity )
        @constraint(model,eq_dist_min_yr[y in 1:Nyear], eq_distrib_yr[y] >= min_k_e_yr*equity )
        @constraint(model,eq_dist_ave, sum(eq_distrib_qtr[q] for q in 1:Nqtr) >= k_e_qtr*equity*Nqtr )
        @objective(model,Min,con_price)
    else
        @variable(model,inv_equity>=0)
        @constraint(model,inv_equity_con, inv_equity*equity  == 1)
        @objective(model,Max, sum(eq_distrib_qtr[q] for q in 1:Nqtr)*inv_equity/Nyear)
        set_optimizer_attribute(model, "NonConvex", 2)
    end

    #set_silent(model)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 0.01)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end

function rev_swap_yardstick(pm_dict,g,disp_res,disp_res_perfect,con_price_f,vol,fixed_fin,gearing_ratio)

    DI_pd = 48
    DI_ph = 2

    gen_avail_f = pm_dict[:"gen_avail_f"]

    p_c_out = disp_res["p_c_out"]
    p_d_out = disp_res["p_d_out"]
    soc_out = disp_res["soc_out"]
    fcas_d_out = disp_res["fcas_d_out"] # (Nfcas,Ntime)

    energy_rev_DI = disp_res["act_spot_rev_di"]
    energy_cost_DI = disp_res["act_spot_cost_di"]
    fcas_rev_DI = disp_res["act_fcas_rev_di"]
    sum_fcas_rev_DI = sum(Array(fcas_rev_DI),dims=2)
    c_deg = disp_res["act_c_deg_di"]

    # perfect foresight
    p_c_out_perfect = disp_res_perfect["p_c_out"]
    p_d_out_perfect = disp_res_perfect["p_d_out"]
    soc_out_perfect = disp_res_perfect["soc_out"]
    fcas_d_out_perfect = disp_res_perfect["fcas_d_out"] # (Nfcas,Ntime)

    energy_rev_DI_perfect = disp_res_perfect["act_spot_rev_di"]
    energy_cost_DI_perfect = disp_res_perfect["act_spot_cost_di"]
    fcas_rev_DI_perfect = disp_res_perfect["act_fcas_rev_di"]
    sum_fcas_rev_DI_perfect = sum(Array(fcas_rev_DI_perfect),dims=2)
    c_deg_perfect = disp_res_perfect["act_c_deg_di"]


    gen_g = pm_dict[:"stor"][g,:]
    c_i = gen_g.inv_cost
    c_f = gen_g.c_f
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

    # region selection
    price_choice = pm_dict[:"price_choice"]
    demand_choice = pm_dict[:"demand_choice"]

    model = Model()

    price = round.(gen_avail_f[!,price_choice],digits=0)
    fcas = round.(gen_avail_f[!,[:fcas1,:fcas2,:fcas3,:fcas4,:fcas5,:fcas6,:fcas7,:fcas8]],digits=0)

    Ntime = nrow(gen_avail_f)
    Nyear = gen_avail_f.scen_yr[Ntime]
    Nmonth = gen_avail_f.scen_month[Ntime]

    c_f_yr = c_f .* pmax
    c_f_qtr = c_f_yr / 4
    c_f_mth = c_f_yr / 12

    mth_to_qtr = unique(gen_avail_f[:,[:scen_month,:scen_qtr]])
    qtr_to_yr = unique(gen_avail_f[:,[:scen_qtr,:scen_yr]])

    k_d = r_f + k_d_margin
    k_e = r_f + k_e_margin
    d_t = econ_life - 5
    e_t = econ_life

    k_d_q = k_d/4
    k_e_q = k_e/4
    d_t_q = d_t*4
    e_t_q = e_t*4

    k_d_qtr = k_d_q / (1- ((1+k_d_q)^(-d_t_q))  )
    k_e_qtr = k_e_q / (1- ((1+k_e_q)^(-e_t_q))  )

    k_e_yr = k_e / (1- ((1+k_e)^(-e_t))  )


    rev_di = energy_rev_DI .- energy_cost_DI .+ sum_fcas_rev_DI
    rev_di_perfect = energy_rev_DI_perfect .- energy_cost_DI_perfect .+ sum_fcas_rev_DI_perfect

    #net_rev_di = rev_di .- c_deg
    rev_qtr = zeros(Nqtr)
    c_deg_qtr = zeros(Nqtr)
    fcas_rev_qtr = zeros(Nqtr)

    rev_qtr_perfect = zeros(Nqtr)
    c_deg_qtr_perfect = zeros(Nqtr)
    fcas_rev_qtr_perfect = zeros(Nqtr)

    for q in 1:Nqtr
        t = gen_avail_f[gen_avail_f.scen_qtr .== q,:].index
        rev_qtr[q] = sum(rev_di[t])
        c_deg_qtr[q] = sum(c_deg[t])
        fcas_rev_qtr[q] = sum(sum_fcas_rev_DI[t])

        rev_qtr_perfect[q] = sum(rev_di_perfect[t])
        c_deg_qtr_perfect[q] = sum(c_deg_perfect[t])
        fcas_rev_qtr_perfect[q] = sum(sum_fcas_rev_DI_perfect[t])

    end

    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)

    if (con_price_f == 0)
        @variable(model, con_price >= 0)
    else
        con_price = con_price_f
    end

    @expression(model,contract_in_qtr[q in 1:Nqtr],vol*con_price )
    @expression(model,contract_out_qtr[q in 1:Nqtr],vol*rev_qtr_perfect[q] )
    @expression(model,contract_net_qtr[q in 1:Nqtr],contract_in_qtr[q] - contract_out_qtr[q] )

    @expression(model,net_rev_qtr[q in 1:Nqtr], rev_qtr[q] + contract_net_qtr[q] - c_deg_qtr[q] )
    @expression(model,ebitda_qtr[q in 1:Nqtr],  net_rev_qtr[q] - c_f_qtr )

    @variable(model, debt >= 0)
    @variable(model, equity >= 0)

    @expression(model,debt_service_qtr[m in 1:Nqtr],k_d_qtr*debt)
    @expression(model,int_qtr[m in 1:Nqtr], NPFinancial.ipmt.(Real(k_d_q), m, d_t_q, -1)*debt)
    @expression(model,ppmt_qtr[m in 1:Nqtr],debt_service_qtr[m] - int_qtr[m])
    #@expression(model,ppmt_qtr_test[m in 1:Nqtr],NPFinancial.ppmt.(Real(k_d_q), m, d_t_q,-1)* debt)
    @expression(model,debt_out_qtr[m in 1:Nqtr],debt - sum(ppmt_qtr[n] for n in 1:m))

    @expression(model,depn_qtr[m in 1:Nqtr],c_i*pmax/(tax_life*4))
    @expression(model,tax_qtr[q in 1:Nqtr],(ebitda_qtr[q]-depn_qtr[q])*tax_rate )

    @expression(model,cfads_qtr[q in 1:Nqtr],ebitda_qtr[q] - tax_qtr[q])

    @expression(model,cfads_ex_fcas_qtr[q in 1:Nqtr], ebitda_qtr[q] - tax_qtr[q] - fcas_rev_qtr[q] )

    @expression(model,eq_distrib_qtr[q in 1:Nqtr],cfads_qtr[q] - debt_service_qtr[q])
    @expression(model,eq_distrib_ex_fcas_qtr[q in 1:Nqtr],cfads_ex_fcas_qtr[q] - debt_service_qtr[q])
    @expression(model,eq_distrib_yr[y in 1:Nyear],sum(eq_distrib_qtr[q] for q in qtr_to_yr[qtr_to_yr.scen_yr .== y,:scen_qtr]))

    @constraint(model,total_cap, debt + equity  == c_i*pmax*1.0 )

    if fixed_fin == 1
        @constraint(model,debt_gearing, debt == c_i*pmax*1.0*gearing_ratio )
    elseif fixed_fin == 0
        @constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
        @constraint(model,dscr_ave, sum(cfads_qtr[q] for q in 1:Nqtr) >= k_d_qtr*debt*ave_dscr*Nqtr )
    end

    if (con_price_f == 0)
        #@constraint(model,eq_dist_min_qtr[q in 1:Nqtr], eq_distrib_qtr[q]-(0*fcas_rev_qtr[q]) >= min_k_e_qtr*equity )
        @constraint(model,eq_dist_min_yr[y in 1:Nyear], eq_distrib_yr[y] >= min_k_e_yr*equity )
        @constraint(model,eq_dist_ave, sum(eq_distrib_qtr[q] for q in 1:Nqtr) >= k_e_qtr*equity*Nqtr )
        @objective(model,Min,con_price)
    else
        @variable(model,inv_equity>=0)
        @constraint(model,inv_equity_con, inv_equity*equity  == 1)
        @objective(model,Max, sum(eq_distrib_qtr[q] for q in 1:Nqtr)*inv_equity/Nyear)
        set_optimizer_attribute(model, "NonConvex", 2)
    end

    #set_silent(model)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 0.01)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end

function avail(pm_dict,g,disp_res,avail_thres,fixed_fin,gearing_ratio)

    DI_pd = 48
    DI_ph = 2

    gen_avail_f = pm_dict[:"gen_avail_f"]

    p_c_out = disp_res["p_c_out"]
    p_d_out = disp_res["p_d_out"]
    soc_out = disp_res["soc_out"]
    fcas_d_out = disp_res["fcas_d_out"] # (Nfcas,Ntime)

    energy_rev_DI = disp_res["act_spot_rev_di"]
    energy_cost_DI = disp_res["act_spot_cost_di"]
    fcas_rev_DI = disp_res["act_fcas_rev_di"]
    sum_fcas_rev_DI = sum(Array(fcas_rev_DI),dims=2)
    c_deg = disp_res["act_c_deg_di"]

    gen_g = pm_dict[:"stor"][g,:]
    c_i = gen_g.inv_cost
    c_f = gen_g.c_f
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

    # region selection
    price_choice = pm_dict[:"price_choice"]
    demand_choice = pm_dict[:"demand_choice"]

    model = Model()

    price = round.(gen_avail_f[!,price_choice],digits=0)
    fcas = round.(gen_avail_f[!,[:fcas1,:fcas2,:fcas3,:fcas4,:fcas5,:fcas6,:fcas7,:fcas8]],digits=0)

    Ntime = nrow(gen_avail_f)
    Nyear = gen_avail_f.scen_yr[Ntime]
    Nmonth = gen_avail_f.scen_month[Ntime]
    Nqtr = gen_avail_f.scen_qtr[Ntime]

    c_f_yr = c_f .* pmax
    c_f_qtr = c_f_yr / 4
    c_f_mth = c_f_yr / 12

    mth_to_qtr = unique(gen_avail_f[:,[:scen_month,:scen_qtr]])
    qtr_to_yr = unique(gen_avail_f[:,[:scen_qtr,:scen_yr]])

    k_d = r_f + k_d_margin
    k_e = r_f + k_e_margin
    d_t = econ_life - 5
    e_t = econ_life

    k_d_q = k_d/4
    k_e_q = k_e/4
    d_t_q = d_t*4
    e_t_q = e_t*4

    k_d_qtr = k_d_q / (1- ((1+k_d_q)^(-d_t_q))  )
    k_e_qtr = k_e_q / (1- ((1+k_e_q)^(-e_t_q))  )

    k_e_yr = k_e / (1- ((1+k_e)^(-e_t))  )


    rev_di = energy_rev_DI .- energy_cost_DI .+ sum_fcas_rev_DI

    #net_rev_di = rev_di .- c_deg

    rev_qtr = zeros(Nqtr)
    c_deg_qtr = zeros(Nqtr)
    fcas_rev_qtr = zeros(Nqtr)

    for q in 1:Nqtr
        t = gen_avail_f[gen_avail_f.scen_qtr .== q,:].index
        rev_qtr[q] = sum(rev_di[t])
        c_deg_qtr[q] = 0*sum(c_deg[t])
        fcas_rev_qtr[q] = sum(sum_fcas_rev_DI[t])
    end

    rev_qtr = avail_thres .+ rev_qtr
    net_rev_qtr = rev_qtr .- c_deg_qtr
    ebitda_qtr = net_rev_qtr .- c_f_qtr
    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)

    @variable(model, debt >= 0)
    @variable(model, equity >= 0)

    @expression(model,debt_service_qtr[m in 1:Nqtr],k_d_qtr*debt)
    @expression(model,int_qtr[m in 1:Nqtr], NPFinancial.ipmt.(Real(k_d_q), m, d_t_q, -1)*debt)
    @expression(model,ppmt_qtr[m in 1:Nqtr],debt_service_qtr[m] - int_qtr[m])
    #@expression(model,ppmt_qtr_test[m in 1:Nqtr],NPFinancial.ppmt.(Real(k_d_q), m, d_t_q,-1)* debt)
    @expression(model,debt_out_qtr[m in 1:Nqtr],debt - sum(ppmt_qtr[n] for n in 1:m))
    @expression(model,rev_qtr_out[q in 1:Nqtr],rev_qtr[q])
    @expression(model,depn_qtr[m in 1:Nqtr],c_i*pmax/(tax_life*4))
    @expression(model,tax_qtr[q in 1:Nqtr],(ebitda_qtr[q]-depn_qtr[q])*tax_rate )

    @expression(model,spot_qtr[q in 1:Nqtr],ebitda_qtr[q] - tax_qtr[q])
    @expression(model,cfads_qtr[q in 1:Nqtr],ebitda_qtr[q] - tax_qtr[q])

    @expression(model,cfads_ex_fcas_qtr[q in 1:Nqtr], ebitda_qtr[q] - tax_qtr[q] - fcas_rev_qtr[q] )

    @expression(model,eq_distrib_qtr[q in 1:Nqtr],cfads_qtr[q] - debt_service_qtr[q])
    @expression(model,eq_distrib_ex_fcas_qtr[q in 1:Nqtr],cfads_ex_fcas_qtr[q] - debt_service_qtr[q])
    @constraint(model,total_cap, debt + equity  == c_i*pmax*1.0 )

    if fixed_fin == 1
        @constraint(model,debt_gearing, debt == c_i*pmax*1.0*gearing_ratio )
    else
        @constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
        @constraint(model,dscr_ave, sum(cfads_qtr[q] for q in 1:Nqtr) >= k_d_qtr*debt*ave_dscr*Nqtr )
    end

    @variable(model,inv_equity>=0)
    @constraint(model,inv_equity_con, inv_equity*equity  == 1)
    @objective(model,Max, sum(eq_distrib_qtr[q] for q in 1:Nqtr)*inv_equity/Nyear)
    set_optimizer_attribute(model, "NonConvex", 2)

    #set_silent(model)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 0.01)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end

function floor_con(pm_dict,g,disp_res,floor_thres,fixed_fin,gearing_ratio)

    DI_pd = 48
    DI_ph = 2

    gen_avail_f = pm_dict[:"gen_avail_f"]

    p_c_out = disp_res["p_c_out"]
    p_d_out = disp_res["p_d_out"]
    soc_out = disp_res["soc_out"]
    fcas_d_out = disp_res["fcas_d_out"] # (Nfcas,Ntime)

    energy_rev_DI = disp_res["act_spot_rev_di"]
    energy_cost_DI = disp_res["act_spot_cost_di"]
    fcas_rev_DI = disp_res["act_fcas_rev_di"]
    sum_fcas_rev_DI = sum(Array(fcas_rev_DI),dims=2)
    c_deg = disp_res["act_c_deg_di"]

    gen_g = pm_dict[:"stor"][g,:]
    c_i = gen_g.inv_cost
    c_f = gen_g.c_f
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

    # region selection
    price_choice = pm_dict[:"price_choice"]
    demand_choice = pm_dict[:"demand_choice"]

    model = Model()

    price = round.(gen_avail_f[!,price_choice],digits=0)
    fcas = round.(gen_avail_f[!,[:fcas1,:fcas2,:fcas3,:fcas4,:fcas5,:fcas6,:fcas7,:fcas8]],digits=0)

    Ntime = nrow(gen_avail_f)
    Nyear = gen_avail_f.scen_yr[Ntime]
    Nmonth = gen_avail_f.scen_month[Ntime]
    Nqtr = gen_avail_f.scen_qtr[Ntime]

    c_f_yr = c_f .* pmax
    c_f_qtr = c_f_yr / 4
    c_f_mth = c_f_yr / 12

    mth_to_qtr = unique(gen_avail_f[:,[:scen_month,:scen_qtr]])
    qtr_to_yr = unique(gen_avail_f[:,[:scen_qtr,:scen_yr]])

    k_d = r_f + k_d_margin
    k_e = r_f + k_e_margin
    d_t = econ_life - 5
    e_t = econ_life

    k_d_q = k_d/4
    k_e_q = k_e/4
    d_t_q = d_t*4
    e_t_q = e_t*4

    k_d_qtr = k_d_q / (1- ((1+k_d_q)^(-d_t_q))  )
    k_e_qtr = k_e_q / (1- ((1+k_e_q)^(-e_t_q))  )

    k_e_yr = k_e / (1- ((1+k_e)^(-e_t))  )


    rev_di = energy_rev_DI .- energy_cost_DI .+ sum_fcas_rev_DI

    #net_rev_di = rev_di .- c_deg

    rev_qtr = zeros(Nqtr)
    c_deg_qtr = zeros(Nqtr)
    fcas_rev_qtr = zeros(Nqtr)

    for q in 1:Nqtr
        t = gen_avail_f[gen_avail_f.scen_qtr .== q,:].index
        rev_qtr[q] = sum(rev_di[t])
        c_deg_qtr[q] = sum(c_deg[t])
        fcas_rev_qtr[q] = sum(sum_fcas_rev_DI[t])
    end

    rev_qtr = max.(floor_thres,rev_qtr)
    net_rev_qtr = rev_qtr .- c_deg_qtr
    ebitda_qtr = net_rev_qtr .- c_f_qtr
    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)

    @variable(model, debt >= 0)
    @variable(model, equity >= 0)

    @expression(model,debt_service_qtr[m in 1:Nqtr],k_d_qtr*debt)
    @expression(model,int_qtr[m in 1:Nqtr], NPFinancial.ipmt.(Real(k_d_q), m, d_t_q, -1)*debt)
    @expression(model,ppmt_qtr[m in 1:Nqtr],debt_service_qtr[m] - int_qtr[m])
    #@expression(model,ppmt_qtr_test[m in 1:Nqtr],NPFinancial.ppmt.(Real(k_d_q), m, d_t_q,-1)* debt)
    @expression(model,debt_out_qtr[m in 1:Nqtr],debt - sum(ppmt_qtr[n] for n in 1:m))

    @expression(model,depn_qtr[m in 1:Nqtr],c_i*pmax/(tax_life*4))
    @expression(model,tax_qtr[q in 1:Nqtr],(ebitda_qtr[q]-depn_qtr[q])*tax_rate )

    @expression(model,cfads_qtr[q in 1:Nqtr],ebitda_qtr[q] - tax_qtr[q])

    @expression(model,cfads_ex_fcas_qtr[q in 1:Nqtr], ebitda_qtr[q] - tax_qtr[q] - fcas_rev_qtr[q] )

    @expression(model,eq_distrib_qtr[q in 1:Nqtr],cfads_qtr[q] - debt_service_qtr[q])
    @expression(model,eq_distrib_ex_fcas_qtr[q in 1:Nqtr],cfads_ex_fcas_qtr[q] - debt_service_qtr[q])
    @constraint(model,total_cap, debt + equity  == c_i*pmax*1.0 )

    if fixed_fin == 1
        @constraint(model,debt_gearing, debt == c_i*pmax*1.0*gearing_ratio )
    elseif fixed_fin == 0
        @constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
        @constraint(model,dscr_ave, sum(cfads_qtr[q] for q in 1:Nqtr) >= k_d_qtr*debt*ave_dscr*Nqtr )
    end

    @variable(model,inv_equity>=0)
    @constraint(model,inv_equity_con, inv_equity*equity  == 1)
    @objective(model,Max, sum(eq_distrib_qtr[q] for q in 1:Nqtr)*inv_equity/Nyear)
    set_optimizer_attribute(model, "NonConvex", 2)

    #set_silent(model)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 0.01)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end

function collar(pm_dict,g,disp_res,floor_thres,cap_thres,cap_share_proj,fixed_fin,gearing_ratio)

    DI_pd = 48
    DI_ph = 2

    gen_avail_f = pm_dict[:"gen_avail_f"]

    p_c_out = disp_res["p_c_out"]
    p_d_out = disp_res["p_d_out"]
    soc_out = disp_res["soc_out"]
    fcas_d_out = disp_res["fcas_d_out"] # (Nfcas,Ntime)

    energy_rev_DI = disp_res["act_spot_rev_di"]
    energy_cost_DI = disp_res["act_spot_cost_di"]
    fcas_rev_DI = disp_res["act_fcas_rev_di"]
    sum_fcas_rev_DI = sum(Array(fcas_rev_DI),dims=2)
    c_deg = disp_res["act_c_deg_di"]

    gen_g = pm_dict[:"stor"][g,:]
    c_i = gen_g.inv_cost
    c_f = gen_g.c_f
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

    # region selection
    price_choice = pm_dict[:"price_choice"]
    demand_choice = pm_dict[:"demand_choice"]

    model = Model()

    price = round.(gen_avail_f[!,price_choice],digits=0)
    fcas = round.(gen_avail_f[!,[:fcas1,:fcas2,:fcas3,:fcas4,:fcas5,:fcas6,:fcas7,:fcas8]],digits=0)

    Ntime = nrow(gen_avail_f)
    Nyear = gen_avail_f.scen_yr[Ntime]
    Nmonth = gen_avail_f.scen_month[Ntime]
    Nqtr = gen_avail_f.scen_qtr[Ntime]

    c_f_yr = c_f .* pmax
    c_f_qtr = c_f_yr / 4
    c_f_mth = c_f_yr / 12

    mth_to_qtr = unique(gen_avail_f[:,[:scen_month,:scen_qtr]])
    qtr_to_yr = unique(gen_avail_f[:,[:scen_qtr,:scen_yr]])

    k_d = r_f + k_d_margin
    k_e = r_f + k_e_margin
    d_t = econ_life - 5
    e_t = econ_life

    k_d_q = k_d/4
    k_e_q = k_e/4
    d_t_q = d_t*4
    e_t_q = e_t*4

    k_d_qtr = k_d_q / (1- ((1+k_d_q)^(-d_t_q))  )
    k_e_qtr = k_e_q / (1- ((1+k_e_q)^(-e_t_q))  )

    k_e_yr = k_e / (1- ((1+k_e)^(-e_t))  )


    rev_di = energy_rev_DI .- energy_cost_DI .+ sum_fcas_rev_DI

    #net_rev_di = rev_di .- c_deg

    rev_qtr = zeros(Nqtr)
    c_deg_qtr = zeros(Nqtr)
    fcas_rev_qtr = zeros(Nqtr)

    for q in 1:Nqtr
        t = gen_avail_f[gen_avail_f.scen_qtr .== q,:].index
        rev_qtr[q] = sum(rev_di[t])
        c_deg_qtr[q] = sum(c_deg[t])
        fcas_rev_qtr[q] = sum(sum_fcas_rev_DI[t])
    end

    rev_qtr = max.(floor_thres,rev_qtr)
    excess_qtr = max.(rev_qtr .- cap_thres,0)
    excess_share_proj = cap_share_proj .* excess_qtr
    rev_qtr = min.(cap_thres,rev_qtr)
    rev_qtr = rev_qtr .+ excess_share_proj
    net_rev_qtr = rev_qtr .- (0 .* c_deg_qtr)
    ebitda_qtr = net_rev_qtr .- c_f_qtr
    solver_mip = HiGHS.Optimizer
    set_optimizer(model,solver_mip)

    @variable(model, debt >= 0)
    @variable(model, equity >= 0)

    @expression(model,debt_service_qtr[m in 1:Nqtr],k_d_qtr*debt)
    @expression(model,int_qtr[m in 1:Nqtr], NPFinancial.ipmt.(Real(k_d_q), m, d_t_q, -1)*debt)
    @expression(model,ppmt_qtr[m in 1:Nqtr],debt_service_qtr[m] - int_qtr[m])
    #@expression(model,ppmt_qtr_test[m in 1:Nqtr],NPFinancial.ppmt.(Real(k_d_q), m, d_t_q,-1)* debt)
    @expression(model,debt_out_qtr[m in 1:Nqtr],debt - sum(ppmt_qtr[n] for n in 1:m))

    @expression(model,depn_qtr[m in 1:Nqtr],c_i*pmax/(tax_life*4))
    @expression(model,tax_qtr[q in 1:Nqtr],(ebitda_qtr[q]-depn_qtr[q])*tax_rate )

    @expression(model,rev_qtr_out[q in 1:Nqtr],rev_qtr[q])
    @expression(model,cfads_qtr[q in 1:Nqtr],ebitda_qtr[q] - tax_qtr[q])

    @expression(model,cfads_ex_fcas_qtr[q in 1:Nqtr], ebitda_qtr[q] - tax_qtr[q] - fcas_rev_qtr[q] )

    @expression(model,eq_distrib_qtr[q in 1:Nqtr],cfads_qtr[q] - debt_service_qtr[q])
    @expression(model,eq_distrib_ex_fcas_qtr[q in 1:Nqtr],cfads_ex_fcas_qtr[q] - debt_service_qtr[q])
    @constraint(model,total_cap, debt + equity  == c_i*pmax*1.0 )

    if fixed_fin == 1
        @constraint(model,debt_gearing, debt == c_i*pmax*1.0*gearing_ratio )
    else
        @constraint(model,dscr_min[q in 1:Nqtr], cfads_qtr[q] >= min_dscr*debt_service_qtr[q] )
        @constraint(model,dscr_ave, sum(cfads_qtr[q] for q in 1:Nqtr) >= k_d_qtr*debt*ave_dscr*Nqtr )
    end

    @variable(model,inv_equity>=0)
    @constraint(model,inv_equity_con, inv_equity*equity  == 1)
    @objective(model,Max, sum(eq_distrib_qtr[q] for q in 1:Nqtr)*inv_equity/Nyear)
    set_optimizer_attribute(model, "NonConvex", 2)

    #set_silent(model)
    #set_optimizer_attribute(model, "NonConvex", 2)
    #set_optimizer_attribute(model, "Method", 2)
    #set_optimizer_attribute(model, "FeasibilityTol", 0.01)
    #set_optimizer_attribute(model, "OptimalityTol", 0.01)
    #set_optimizer_attribute(model, "MIPGap", 0.01)
    #set_optimizer_attribute(model, "Presolve", 1)
    #set_optimizer_attribute(model, "NumericFocus", 3)
    @time optimize!(model)

    return model
end
