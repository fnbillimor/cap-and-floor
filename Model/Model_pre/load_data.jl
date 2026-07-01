fye_flag = 0

# filtering dates, inclusive
start_fye = Dates.Year(2013)  #orig 2013
end_fye = Dates.Year(2023)
start_cal_year = Dates.Year(2017)
end_cal_year = Dates.Year(2023)

price_dir = "./price_decks/"
gen_dir = "./storage/"
results_dir = "./results/"

price_file = "historical_update.csv"
gen_avail_file = "avail_vestas.csv"
gen_file = "gen.csv"
price = CSV.read("$price_dir$price_file",DataFrame)
gen_avail = CSV.read("$gen_dir$gen_avail_file",DataFrame)
gen = CSV.read("$gen_dir$gen_file",DataFrame)

price_uncert_file = "hourly_cauchy_params.csv"
price_uncert = CSV.read("$price_dir$price_uncert_file",DataFrame)


# Create half-hour entries: 0.0, 0.5, 1.0, ..., 23.5
hh_hours = collect(0.0:0.5:23.5)

# Match each half-hour with the full hour value
# (e.g., 7.0 and 7.5 both map to hour 7)
hour_match = floor.(Int, hh_hours)

# Lookup and build half-hour data
hh_price_uncert = DataFrame(
    hh = hh_hours,
    loc = price_uncert.loc[hour_match .+ 1],     # .+1 because Julia arrays are 1-based
    scale = price_uncert.scale[hour_match .+ 1]
)

hh_price_uncert.DI = hh_price_uncert.hh .* 2 .+ 1


gen_disp_file = "gen_disp.csv"
gen_disp = CSV.read("$gen_dir$gen_disp_file",DataFrame)

Ngen_disp = nrow(gen_disp)
Ngen = nrow(gen)
Navail = ncol(gen_avail)-1

price_QLD = price[!,"QLD1 Price"]

stor_file = "stor.csv"
stor = CSV.read("$gen_dir$stor_file",DataFrame)
Nstor = nrow(stor)

d_form = DateFormat("d/m/y H:MM")
price.datetime = DateTime.(price.:"Time-ending",d_form)
gen_avail.datetime = DateTime.(gen_avail.datetime,d_form)
gen_avail.year = Year.(gen_avail.datetime)
gen_avail.month = Month.(gen_avail.datetime)
gen_avail.day = Day.(gen_avail.datetime)
gen_avail.hr = Hour.(gen_avail.datetime)
gen_avail.minute = Minute.(gen_avail.datetime)
gen_avail.week = Week.(gen_avail.datetime)
gen_avail.hour = Hour.(gen_avail.datetime)
gen_avail.DI = Int.((Dates.value.(gen_avail.hr) .* 2) .+ (Dates.value.(gen_avail.minute) ./ 30) .+ 1)
gen_avail.qtr = quarterofyear.(gen_avail.datetime)
gen_avail.fye = Year.(gen_avail.datetime)
gen_avail.fye[Dates.value.(gen_avail.month) .> 6,:] = gen_avail[Dates.value.(gen_avail.month) .> 6,:year] .+ Dates.Year(1)

if fye_flag == 1
    gen_avail_f = gen_avail[(gen_avail.fye .>= start_fye) .& (gen_avail.fye .<= end_fye),:]
    start_yr = start_fye
    end_yr = end_fye
    gen_avail_f.scen_yr = Dates.value.(gen_avail_f.fye) .- Dates.value(start_fye) .+ 1
else
    gen_avail_f = gen_avail[(gen_avail.year .>= start_cal_year) .& (gen_avail.year .<= end_cal_year),:]
    start_yr = start_cal_year
    end_yr = end_cal_year
    gen_avail_f.scen_yr = Dates.value.(gen_avail_f.year) .- Dates.value(start_cal_year) .+ 1
end

i = repeat([1, 2, 3, 4], outer = 3)
m = repeat(1:12, outer = 3)

mask = (Dates.value.(gen_avail_f.month) .== 1) .& (Dates.value.(gen_avail_f.day) .>= 25) .& (Dates.value.(gen_avail_f.day) .<= 31)
gen_avail_f[mask, "22"] .= gen_avail_f[mask, "22"] .* 0.86

#mask_2 = (Dates.value.(gen_avail_f.month) .>= 11) .& (Dates.value.(gen_avail_f.month) .<= 12)
#gen_avail_f[mask_2, "22"] .= gen_avail_f[mask_2, "22"] .* 0.92

#mask_3 = (Dates.value.(gen_avail_f.month) .>= 1) .& (Dates.value.(gen_avail_f.month) .<= 3)
#gen_avail_f[mask_3, "22"] .= gen_avail_f[mask_3, "22"] .* 0.92



gen_avail_f.scen_qtr = 4 .* (gen_avail_f.scen_yr .- 1) .+ i[gen_avail_f.qtr .+ 4 .- (gen_avail_f.qtr[1] .- 1)]
gen_avail_f.scen_month = 12 .* (gen_avail_f.scen_yr .- 1) .+ m[Dates.value.(gen_avail_f.month) .+ 12 .- (Dates.value.(gen_avail_f.month[1]) .- 1)]
gen_avail_f = leftjoin(gen_avail_f, price, on = :datetime)
gen_avail_f = gen_avail_f[completecases(gen_avail_f), :]
gen_avail_f[!,:index] = 1:size(gen_avail_f,1)


# Create a calendar date column (drop time)
gen_avail_f.date = Date.(gen_avail_f.datetime)

# Create unique integer scenario day ID
unique_days = unique(gen_avail_f.date)
day_to_id = Dict(day => i for (i, day) in enumerate(sort(unique_days)))
gen_avail_f.scen_day = [day_to_id[d] for d in gen_avail_f.date]

# scen_week: rolling 7-day week groups starting from first date
gen_avail_f.scen_week = Int.(floor.((gen_avail_f.scen_day .- 1) ./ 7) .+ 1)


# Loading contracts

contract_dict = Dict{Any,Any}()

# merchant
merchant = DataFrame()
merchant.datetime = gen_avail_f.datetime
for n in 1:Navail
    str_n = string(n)
    merchant[!,str_n] .= 0.0
end

push!(contract_dict, "merchant" => merchant)

# flat
flat = DataFrame()
flat.datetime = gen_avail_f.datetime
for n in 1:Navail
    str_n = string(n)
    flat[!,str_n] .= 1.0
end

push!(contract_dict, "flat" => flat)

# shoulder
shoulder = DataFrame()
shoulder.datetime = gen_avail_f.datetime

sh_1_start = 16
sh_1_end = 19
sh_2_start = 36
sh_2_end = 39

for n in 1:Navail
    str_n = string(n)
    shoulder[!,str_n] .= 0.0
    shoulder[(gen_avail_f.DI .>= sh_1_start) .& (gen_avail_f.DI .<= sh_1_end),str_n] .= 1.0
    shoulder[(gen_avail_f.DI .>= sh_2_start) .& (gen_avail_f.DI .<= sh_2_end),str_n] .= 1.0
end

push!(contract_dict, "shoulder" => shoulder)

# inv_bucket
inv_bucket = DataFrame()
inv_bucket.datetime = gen_avail_f.datetime

sh_a_start = 20 #9am
sh_a_end = 31 # 2pm
#sh_2_start = 36
#sh_2_end = 39

for n in 1:Navail
    str_n = string(n)
    inv_bucket[!,str_n] .= 0.0
    inv_bucket[(gen_avail_f.DI .>= sh_a_start) .& (gen_avail_f.DI .<= sh_a_end),str_n] .= 1.0
    #inv_bucket[(gen_avail_f.DI .>= sh_2_start) .& (gen_avail_f.DI .<= sh_2_end),str_n] .= 1.0
end

push!(contract_dict, "inv_bucket" => inv_bucket)


# availability
ppa = DataFrame()
ppa.datetime = gen_avail_f.datetime
for n in 1:Navail
    str_n = string(n)
    ppa[!,str_n] = gen_avail_f[!,str_n]
end

push!(contract_dict, "ppa" => ppa)

# firming contract
firm_ppa = Dict{Any,Any}()
firm_types = 0.1:0.1:1
Nfirm_types = length(firm_types)


for x in 1:Nfirm_types
    ft = firm_types[x]
    firm_ppa_x = DataFrame()
    firm_ppa_x.datetime = gen_avail_f.datetime
    for n in 1:Navail
        str_n = string(n)
        firm_ppa_x[!,str_n] .= 0.0
        for y in 1:48
            DI_avail_n = gen_avail_f[!,str_n]
            DI_avail = DI_avail_n[gen_avail_f.DI .== y,:]
            poe_DI = percentile(vec(DI_avail),ft*100)
            firm_ppa_x[gen_avail_f.DI .== y,str_n] .= poe_DI
        end
    end
    push!(firm_ppa, x => firm_ppa_x)
end

push!(contract_dict, "firm_ppa" => firm_ppa)
