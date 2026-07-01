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

include("functions_mod.jl")
include("load_data.jl")
include("load_dicts_stor.jl")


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

