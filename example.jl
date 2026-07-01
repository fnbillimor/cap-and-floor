using Distributions
using Plots

mean_n = 10
sd_n = 5
r_f = 5

# For mean=m, sd=s:
# mean = exp(μ + σ^2/2), sd = sqrt((exp(σ^2) - 1) * exp(2μ + σ^2))
function lognormal_params(m, s)
    σ2 = log(1 + (s / m)^2)
    μ = log(m) - σ2 / 2
    σ = sqrt(σ2)
    return μ, σ
end

function downside_deviation(returns, mar)
    # Extract only those returns below MAR
    downside = returns .- mar
    downside = downside[downside .< 0]
    # Calculate the square root of the mean squared downside deviations
    if isempty(downside)
        return 0.0
    end
    return sqrt(mean(downside .^ 2))
end

# Define distributions
normal_dist = Normal(mean_n, sd_n)
# LogNormal in Julia uses μ and σ of the *underlying normal*.
# To get lognormal with mean=1, sd=1, solve for parameters:
μ = 0.0 # initial guess (to be corrected)
σ = 0.0 # initial guess


μ, σ = lognormal_params(mean_n, sd_n)
lognormal_dist = LogNormal(μ, σ)

samples_lognorm = rand(lognormal_dist,10000000) 
samples_norm = rand(normal_dist,10000000) 

sd_norm = std(samples_norm)
sd_lognorm = std(samples_lognorm)

ssd_norm = downside_deviation(samples_norm,r_f)
ssd_lognorm = downside_deviation(samples_lognorm,r_f)

semivar_norm = ssd_norm^2
semivar_lognorm = ssd_lognorm^2

sharpe_norm = (mean_n - r_f)/sd_n
sharpe_lognorm = (mean_n - r_f)/sd_n 

sortino_norm = round((mean_n - r_f)/ssd_norm,digits=1)
sortino_lognorm = round((mean_n - r_f)/ssd_lognorm,digits=1)

# Range for plotting
x_normal = -2:0.01:25
x_lognormal = 0:0.01:25

# Plot side by side
plot(
    plot(x_normal, pdf.(normal_dist, x_normal), title="Normal (μ=10, σ=5)", label="PDF",     fontfamily = "Computer Modern",lw=2),    

    plot(x_lognormal, pdf.(lognormal_dist, x_lognormal), title="LogNormal (μ=10, σ=5)", label="PDF",     fontfamily = "Computer Modern", lw=2),
    layout=(1,2),
    size=(800,400)
)
savefig("julia_set.png")    # Save as PNG (good for presentations)
