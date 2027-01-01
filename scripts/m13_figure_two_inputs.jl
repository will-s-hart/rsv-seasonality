# Included in FigureTwo. Use a common panel, no geographic re-centring.
# Each surface takes temperature in °C and specific humidity in g/kg.
function physical_surface(network, weights, reference)
    length(reference.scale) == 2 || error("expected a two-variable climate fit")
    function surface(t,q)
        x = map((v,s) -> (v-s.centre)/s.sd, (t,q), reference.scale)
        return network(weights,x) - reference.centre
    end
    return surface
end

function fitted_days(result, panel)
    length(panel) == length(result.predictions) || error("location count changed")
    effects = Dict{Tuple{String,Date},Float64}()
    for (row,p) in zip(panel,result.predictions)
        row.id == p.id && length(row.days) == length(p.effect) || error("location or date mismatch")
        for (day,v) in zip(row.days,p.effect)
            effects[row.id,day] = v
        end
    end
    return effects
end

function write_weather(dir, locations, surfaces)
    h = M12HumidityContrastSupport
    years = [findall(d -> year(d) == y, h.DATES) for y in 2013:2017]
    cells = Dict{Tuple{Int,Int},Vector{Float64}}()
    support = Dict{Tuple{Int,Int},Vector{String}}()
    for loc in locations
        for i in eachindex(loc.temperatures,loc.humidities,loc.shares)
            t, q = loc.temperatures[i], loc.humidities[i]
            cell = (2floor(Int,t/2), floor(Int,q))
            sums = get!(() -> zeros(3),cells,cell)
            weight = loc.shares[i]/size(loc.shares,1)
            sums[1] += weight
            sums[2] += weight*surfaces.shared(t,q)
            sums[3] += weight*surfaces.monotonic(t,q)
        end
        for r in h.location_humidity_contrasts(loc,years)
            r.supported || continue
            key = (r.temperature_c,r.lower_humidity_g_kg)
            push!(get!(() -> String[], support, key),r.country)
        end
    end
    open(joinpath(dir,"climate.csv"),"w") do io
        println(io,"series,temperature_c,humidity_g_kg,multiplier,lower,upper")
        for ((t,q),sums) in sort!(collect(cells);by=first), (j,label) in enumerate(LABELS)
            csv(io,label,t,q,exp(sums[j+1]/sums[1]),missing,missing)
        end
    end
    open(joinpath(dir,"humidity-contrasts.csv"),"w") do io
        println(io,"series,temperature_c,lower_humidity_g_kg,upper_humidity_g_kg,change_percent,lower,upper,prefectures,hhs_regions")
        for ((t,q),countries) in sort!(collect(support);by=first)
            change = 100expm1(surfaces.shared(t,q+1)-surfaces.shared(t,q))
            csv(io,first(LABELS),t,q,q+1,change,missing,missing,count(==("JP"),countries),count(==("US"),countries))
        end
    end
end

# Use the surveillance calendar, preserving weeks with no observed count.
# The M10 prediction already contains expected positives in the US.
function write_surveillance(dir, locations, panel, shared)
    predictions = Dict{Tuple{String,Date},Float64}()
    length(panel)==length(shared.predictions) || error("different fitting panels")
    for (row,p) in zip(panel,shared.predictions)
        row.id==p.id && length(row.weeks)==length(p.expected) || error("mismatched weekly fit")
        for (week,v) in zip(row.weeks,p.expected)
            predictions[row.id,row.days[first(week)]] = v
        end
    end
    midpoints = Tuple{String,Date}[]
    open(joinpath(dir,"locations.csv"),"w") do io
        println(io,"location_id,location_name")
        for l in locations
            csv(io,l.id,l.name)
        end
    end
    open(joinpath(dir,"weekly.csv"),"w") do io
        println(io,"location_id,country_code,scenario,date,activity,lower,upper")
        for l in locations, w in l.weeks
            Date(2013,1,1) <= w.start_date <= w.end_date <= Date(2017,12,31) || continue
            date = w.start_date + Day(3)
            push!(midpoints,(l.id,date))
            observed = !ismissing(w.count) && !ismissing(w.denominator) && w.denominator > 0
            reported = observed ? w.count/w.denominator : missing
            expected = observed ? predictions[l.id,w.start_date]/w.denominator : missing
            for (key,v) in (("reported",reported),("fitted",expected))
                csv(io,l.id,l.country_code,key,date,v,missing,missing)
            end
        end
    end
    return midpoints
end
