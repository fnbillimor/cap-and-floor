using DataFrames
using DataStructures

function top_prices2(prices, x::Int64)
    sorted_prices = sort(prices,rev=true)
    top_prices = sorted_prices[1:x]
    return top_prices
end

top_prices2([2, 2, 323.2, 3], 4)

