
# financial assumptions
r_f = 0.035 # risk free rate
k_d_margin = 0.01 # investment grade (BBB) spread
k_e_margin = 0.045 # equity risk premuium post-tax nominal
tax_rate = 0.25

# contract parameters
zpf=0
zsw=0
zpl = 0

retail_share = 0.0

# debt sizing
min_dscr = 1.05
ave_dscr = 1.30
min_ffo_debt = 0.2
min_dscr_flag = 1
ave_dscr_flag = 1
min_ffo_debt_flag = 0

# equity sizing

min_k_e_qtr = 0.00/4 # 0.03
min_k_e_yr = 0.00

# region selection
price_choice = "SA1 Price"
demand_choice = "SA1 Scheduled Demand"
P_trans = 700

# loading VWAP for retail

Ntime = nrow(gen_avail_f)
Nyear = gen_avail_f.scen_yr[Ntime]
Nmonth = gen_avail_f.scen_month[Ntime]
Nqtr = gen_avail_f.scen_qtr[Ntime]

VWAP_yr = zeros(Nyear)
price = gen_avail_f[!,price_choice]

for n in 1:Nyear
    demand_n = gen_avail_f[gen_avail_f.scen_yr .== n,demand_choice]
    price_n = price[gen_avail_f.scen_yr .== n]
    VWAP_yr[n] = sum(price_n .* demand_n) / sum(demand_n)
end


VWAP_yr_back = zeros(Nyear)
if price_file == "historical.csv"
    VWAP_yr_back[1] = 31.14
elseif price_file == "future_24_34.csv"
    VWAP_yr_back[1] = 55.14
else
    VWAP_yr_back[1] = 55.14
end

for n in 2:Nyear
    VWAP_yr_back[n] = VWAP_yr[n-1]
end

# load dictionary
pm_dict = Dict{Any,Any}()

push!(pm_dict, "fye_flag" => fye_flag)
push!(pm_dict, "start_yr" => start_yr)
push!(pm_dict, "end_yr" => end_yr)
push!(pm_dict, "gen_avail_f" => gen_avail_f)
push!(pm_dict, "gen" => gen)
push!(pm_dict, "gen_disp" => gen_disp)
push!(pm_dict, "stor" => stor)
push!(pm_dict, "zpf" => zpf)
push!(pm_dict, "zsw" => zsw)
push!(pm_dict, "zpl" => zpl)
push!(pm_dict, "r_f" => r_f)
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
push!(pm_dict, "VWAP_yr_back" => VWAP_yr_back)
push!(pm_dict, "retail_share" => retail_share)
push!(pm_dict, "P_trans" => P_trans)
a=1
