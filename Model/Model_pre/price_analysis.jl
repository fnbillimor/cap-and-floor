using DataFrames
using DataStructures
using CSV
using Dates
using Random
using Distributions
using StatsBase
using Statistics
using StatsPlots

#using ExtremeStats
using Extremes
using JLD
using Gadfly

price_demand_file = "price_demand.csv"
price_demand = (CSV.read("$price_demand_file",DataFrame))

chosen_price = "VIC1 Price"
chosen_demand = "VIC1 Scheduled Demand"
time_col = "Time-ending"
un_day_col = "unique_day"

price_demand = price_demand[:,[time_col,un_day_col,chosen_price,chosen_demand]]
price_demand = dropmissing(price_demand)

price_demand.price = price_demand[:,chosen_price]
price_demand.demand = price_demand[:,chosen_demand]

d_form = DateFormat("d/m/y H:MM")
price_demand.datetime = DateTime.(price_demand.:"Time-ending",d_form)
price_demand.year = year.(price_demand.datetime)
price_demand.month = month.(price_demand.datetime)
price_demand.day = day.(price_demand.datetime)
price_demand.hr = hour.(price_demand.datetime)
price_demand.minute = minute.(price_demand.datetime)
price_demand.DI = ((price_demand.hr) .* 2) .+ ((price_demand.minute) ./ 30) .+ 1
price_demand.qtr = quarterofyear.(price_demand.datetime)
price_demand.fye = year.(price_demand.datetime)
price_demand.fye[price_demand.month .> 6,:] = price_demand[(price_demand.month) .> 6,:year] .+ Dates.year(1)

i = repeat([1, 2, 3, 4], outer = 3)
m = repeat(1:12, outer = 3)

start_cal_year = (price_demand.year[1])
price_demand.scen_yr = (price_demand.year) .- (start_cal_year) .+ 1
price_demand.scen_qtr = 4 .* (price_demand.scen_yr .- 1) .+ i[price_demand.qtr .+ 4 .- (price_demand.qtr[1] .- 1)]
price_demand.scen_month = 12 .* (price_demand.scen_yr .- 1) .+ m[(price_demand.month) .+ 12 .- ((price_demand.month[1]) .- 1)]

price_demand = price_demand[completecases(price_demand), :]
price_demand.dem_price = price_demand[:,:price] .* price_demand[:,:demand]

gdf = groupby(price_demand, :unique_day)
sum_dem_price = combine(gdf, :dem_price => sum)
sum_dem = combine(gdf, :demand => sum)
ave_price = sum_dem_price.dem_price_sum ./ sum_dem.demand_sum

fm = gevfitpwm(ave_price)

#fm = gevfit(ave_price)
parametervar(fm)
cint(fm)[1]
set_default_plot_size(21cm ,16cm)
diagnosticplots(fm)

maximum(ave_price)
minimum(ave_price)
percentile(ave_price,90)
percentile(ave_price,10)
percentile(ave_price,99)
percentile(ave_price,1)

r = returnlevel(fm, 100)
r.value
c = cint(r)
r.value[]
c[]

set_default_plot_size(18cm ,15cm)
Extremes.mrlplot(ave_price)

thres = 100

df = ave_price[ave_price .> thres]
df =  df .- thres

fm = gpfit(df)
parametervar(fm)
cint(fm)
set_default_plot_size(21cm ,16cm)
diagnosticplots(fm)

# Non stationary block maxima
fm₀ = gevfit(ave_price)

400*0.010*365


price_demand_rec = price_demand[price_demand.scen_yr .>= 8,:]
fm = gevfitpwm(price_demand_rec,:price)
#fm = gevfit(ave_price)
parametervar(fm)
cint(fm)[1]
set_default_plot_size(21cm ,16cm)
diagnosticplots(fm)

fm =  fit_mle(Exponential,ave_price)
Distributions.qqplot(fm)

Distributions.qqplot(fm, ave_price)
