# MLF 
ch_mlf = 0.95
dch_mlf = 0.95



# financial assumptions
r_f = 0.043 # risk free rate
k_d_margin = 0.0180 # investment grade (BBB) spread
k_e_margin = 0.061 #0.061 # equity risk premuium post-tax nominal
tax_rate = 0.30

k_d_margin_merch = k_d_margin + 0.008 # investment grade (BBB) spread
k_e_margin_merch = k_e_margin + 0.02 # equity risk premuium post-tax nominal


finance_costs = 0.05

# contract parameters
zpf=0
zsw=0
zpl=0

# debt sizing
min_dscr = 1.0
ave_dscr = 1.2
min_ffo_debt = 0.2
min_dscr_flag = 1
ave_dscr_flag = 1
min_ffo_debt_flag = 0

max_gearing = 0.90 # max gearing for debt sizing

min_dscr_merch = 1.10
ave_dscr_merch = 1.25
min_ffo_debt_merch = min_ffo_debt
min_dscr_flag_merch = min_dscr_flag
ave_dscr_flag_merch = ave_dscr_flag
min_ffo_debt_flag_merch = min_ffo_debt_flag

max_gearing_merch = 0.5

# equity sizing

min_k_e_qtr = 0.00/4 # 0.03
min_k_e_yr = 0.00

min_k_e_qtr_merch = 0.00/4 # 0.03
min_k_e_yr_merch = 0.00

# region selection
price_choice = "SA1 Price"
demand_choice = "SA1 Scheduled Demand"

# loading VWAP for retail
Ntime = nrow(gen_avail_f)
Nyear = gen_avail_f.scen_yr[Ntime]
Nmonth = gen_avail_f.scen_month[Ntime]
Nqtr = gen_avail_f.scen_qtr[Ntime]
Nweek = gen_avail_f.scen_week[Ntime]
Nday = gen_avail_f.scen_day[Ntime]


price = gen_avail_f[!,price_choice]

fuel_cost_index = "vic_gas_contracted"

# load dictionary
pm_dict = Dict{Any,Any}()

push!(pm_dict, "fuel_cost_index" => fuel_cost_index)
push!(pm_dict, "price_uncert" => price_uncert)
push!(pm_dict, "hh_price_uncert" => hh_price_uncert)
push!(pm_dict, "finance_costs" => finance_costs)
push!(pm_dict, "fye_flag" => fye_flag)
push!(pm_dict, "start_yr" => start_yr)
push!(pm_dict, "end_yr" => end_yr)
push!(pm_dict, "gen_avail_f" => gen_avail_f)
push!(pm_dict, "gen" => gen)
push!(pm_dict, "gen_disp" => gen_disp)
push!(pm_dict, "stor" => stor)
push!(pm_dict, "dch_mlf" => dch_mlf)
push!(pm_dict, "ch_mlf" => ch_mlf)
push!(pm_dict, "zpf" => zpf)
push!(pm_dict, "zsw" => zsw)
push!(pm_dict, "zpl" => zpl)
push!(pm_dict, "r_f" => r_f)
push!(pm_dict, "max_gearing" => max_gearing)
push!(pm_dict, "k_d_margin" => k_d_margin)
push!(pm_dict, "k_e_margin" => k_e_margin)
push!(pm_dict, "tax_rate" => tax_rate)
push!(pm_dict, "min_dscr" => min_dscr)
push!(pm_dict, "ave_dscr" => ave_dscr)
push!(pm_dict, "min_k_e_qtr" => min_k_e_qtr)
push!(pm_dict, "min_k_e_yr" => min_k_e_yr)
push!(pm_dict, "min_ffo_debt" => min_ffo_debt)
push!(pm_dict, "min_dscr_flag" => min_dscr_flag)
push!(pm_dict, "ave_dscr_flag" => ave_dscr_flag)
push!(pm_dict, "min_ffo_debt_flag" => min_ffo_debt_flag)
push!(pm_dict, "price_choice" => price_choice)
push!(pm_dict, "demand_choice" => demand_choice)
#push!(pm_dict, "VWAP_yr_back" => VWAP_yr_back)
#push!(pm_dict, "retail_share" => retail_share)
# Add new merch variables
pm_dict["k_d_margin_merch"] = k_d_margin_merch
pm_dict["k_e_margin_merch"] = k_e_margin_merch
pm_dict["min_dscr_merch"] = min_dscr_merch
pm_dict["ave_dscr_merch"] = ave_dscr_merch
pm_dict["min_ffo_debt_merch"] = min_ffo_debt_merch
pm_dict["min_dscr_flag_merch"] = min_dscr_flag_merch
pm_dict["ave_dscr_flag_merch"] = ave_dscr_flag_merch
pm_dict["min_ffo_debt_flag_merch"] = min_ffo_debt_flag_merch
pm_dict["max_gearing_merch"] = max_gearing_merch
pm_dict["min_k_e_qtr_merch"] = min_k_e_qtr_merch
pm_dict["min_k_e_yr_merch"] = min_k_e_yr_merch