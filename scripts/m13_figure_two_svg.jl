# FigureTwo drawing routines. Keep both climate paths and both weather
# maps on common scales. The surveillance units differ between countries.
const INK = "#172e43"
const OCHRE = "#a44d23"
const TEAL = "#17696a"
const GRID = "#dbe2e4"
const PALE = "#c4e2de"
const GREY = "#74727d"
const W = 463
const H = 126

escape(s) = replace(string(s), "&"=>"&amp;", "<"=>"&lt;", ">"=>"&gt;")
num(x) = @sprintf("%.3g", x)
function label(io, x, y, s; size=18, anchor="middle", bold=false, colour=INK)
    println(io, """<text x="$x" y="$y" font-size="$size" text-anchor="$anchor" fill="$colour" font-weight="$(bold ? 700 : 400)">$(escape(s))</text>""")
end
function line(io, x, y, xx, yy; c=GRID, w=1, dash="none")
    println(io, """<path d="M$x $y L$xx $yy" fill="none" stroke="$c" stroke-width="$w" stroke-dasharray="$dash"/>""")
end
dot(io,x,y,r,c) = println(io, """<circle cx="$x" cy="$y" r="$r" fill="$c"/>""")
rect(io,x,y,w,h,c) = println(io, """<rect x="$x" y="$y" width="$w" height="$h" fill="$c"/>""")
heading(io,x,y,s) = label(io,x,y,s; anchor="start",bold=true,size=21)
function key(io,x,y,s,c; dash="none",w=3)
    line(io,x,y-6,x+42,y-6; c,w,dash)
    label(io,x+51,y,s; anchor="start")
end

function colour(v)
    z = clamp(log(v)/log(1.35), -1, 1)
    a, b = (80,142,141), z < 0 ? (210,238,241) : (23,46,67)
    channels = round.(Int, a .+ abs(z) .* (b .- a))
    return @sprintf("#%02x%02x%02x", channels...)
end

function weather_map(io, left, cells)
    low, high = extrema(first.(cells))
    qmin, qmax = extrema(getindex.(cells,2))
    dx, dy = W/(high+2-low), 180/(qmax+1-qmin)
    x(t) = left + (t-low)*dx
    y(q) = 248 - (q-qmin)*dy
    for (t,q,v) in cells
        rect(io,x(t),y(q+1),2dx+0.2,dy+0.2,colour(v))
    end
    line(io,left,68,left,248;c=GREY)
    line(io,left,248,left+W,248;c=GREY)
    for t in (10ceil(Int,low/10)):10:high+2
        label(io,x(t),269,t)
    end
    for q in (5ceil(Int,qmin/5)):5:qmax+1
        label(io,left-10,y(q)+6,q;anchor="end")
    end
    label(io,left+W/2,293,"Temperature (°C)")
    println(io, """<text transform="translate($(left-52) 158) rotate(-90)" text-anchor="middle" font-size="16">Specific humidity (g/kg)</text>""")
end

function axes(io, left, top, yr, lo, hi)
    x(d) = left + W * Dates.value(d-Date(yr,1,1))/daysinyear(yr)
    y(v) = top + H * (hi-v)/(hi-lo)
    for v in (lo,(lo+hi)/2,hi)
        line(io,left,y(v),left+W,y(v))
        label(io,left-10,y(v)+6,num(v);anchor="end")
    end
    for month in 1:2:12
        d = Date(yr,month,1)
        label(io,x(d)+10,top+H+21,Dates.format(d,"u");size=16)
    end
    return x,y
end

# Break both intervals and lines at a missing value or a missing date.
function runs(f, dates, keep)
    start = 0
    for i in eachindex(dates)
        if start > 0 && (!keep(i) || dates[i]-dates[i-1] != Day(7))
            f(start:i-1)
            start = 0
        end
        keep(i) && start == 0 && (start = i)
    end
    start > 0 && f(start:length(dates))
end

function trace(io, dates, values, x, y, c; w=3, dash="none")
    runs(dates, i -> finite(values[i])) do indices
        if length(indices) == 1
            i = first(indices)
            dot(io,x(dates[i]),y(values[i]),w,c)
        else
            points = join(("$(x(dates[i])),$(y(values[i]))" for i in indices)," ")
            println(io, """<polyline points="$points" fill="none" stroke="$c" stroke-width="$w" stroke-linejoin="round" stroke-dasharray="$dash"/>""")
        end
    end
end

function climate_path(io, site, model, x, y)
    (; dates, traces) = site
    rows = traces[model,0]
    runs(dates, i -> finite(rows[dates[i]].lo)) do indices
        bottom = ["$(x(dates[i])),$(y(rows[dates[i]].lo))" for i in indices]
        top = ["$(x(dates[i])),$(y(rows[dates[i]].hi))" for i in reverse(indices)]
        points = join(vcat(bottom,top)," ")
        println(io, """<polygon fill="$PALE" points="$points"/>""")
    end
    function series(m, i, c, width, dash)
        path = traces[m,i]
        values = [haskey(path,d) ? path[d].v : missing for d in dates]
        trace(io,dates,values,x,y,c;w=width,dash)
    end
    for (m,i) in sort!(collect(keys(traces)))
        m == model && i > 0 && series(m,i,GREY,1.35,"none")
    end
    if model == :shared
        series(:monotonic,0,OCHRE,2.7,"9 5")
        series(:larger,0,TEAL,3.2,"3 4")
    else
        series(:shared,0,INK,2.2,"9 5")
    end
    series(model,0,model == :shared ? INK : TEAL,3,"none")
end

function humidity(io, rows)
    limit = round(maximum(r -> abs(r.change),rows; init=0.1),RoundUp;sigdigits=1)
    for (j,t) in enumerate((5,15,25))
        left = 83 + (j-1)*370
        width = 304
        d = sort(filter(r -> r.t == t,rows);by=r -> r.q)
        label(io,left+width/2,1124,"$t °C";bold=true)
        if isempty(d)
            label(io,left+width/2,1200,"No recurring increment";colour=GREY)
            continue
        end
        x(q) = left + width*(q-1)/24
        y(z) = 1200-59z/limit
        for z in (-limit,0,limit)
            line(io,left,y(z),left+width,y(z);c=iszero(z) ? GREY : GRID)
            label(io,left-8,y(z)+6,num(z);anchor="end",size=16)
        end
        for q in 5:5:25
            label(io,x(q),1280,q;size=16)
        end
        for (i,r) in enumerate(d)
            if i>1 && d[i-1].q+1==r.q
                line(io,x(d[i-1].q),y(d[i-1].change),x(r.q),y(r.change);c=TEAL,w=2)
            end
            dot(io,x(r.q),y(r.change),4,INK)
        end
    end
    label(io,580,1310,"Specific humidity at the midpoint of each increment (g/kg)")
end

function draw(io, data, source)
    (; climate, sites, contrasts, yr) = data
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="180mm" height="214mm" viewBox="0 0 1160 1380" font-family="Liberation Sans,sans-serif" font-size="18">
        <title>Climate multipliers and weekly surveillance, $(escape(source))</title>""")
    rect(io,0,0,1160,1380,"white")
    heading(io,21,29,"A   Shared network")
    heading(io,602,29,"B   Monotonic network")
    label(io,1140,29,source;anchor="end",bold=true,colour=OCHRE)
    label(io,580,54,"Transmission multiplier over observed weather, 2013–2017")
    label(io,361,321,"≤ 0.74";anchor="end")
    for k in 0:99
        rect(io,372+4.15k,307,4.3,15,colour(exp((k/49.5-1)*log(1.35))))
    end
    label(io,580,321,"1";bold=true,colour="white")
    label(io,798,321,"≥ 1.35";anchor="start")
    levels = [v for s in sites for tr in values(s.traces) for r in values(tr)
              for v in (r.lo,r.v,r.hi) if finite(v)]
    lo, hi = floor(min(1,minimum(levels));digits=1), ceil(max(1,maximum(levels));digits=1)
    lo == hi && ((lo,hi)=(0.9,1.1))
    key(io,82,392,"Shared, 4 units",INK)
    key(io,367,392,"Monotonic",OCHRE;dash="9 5")
    key(io,642,392,"Shared, 8 units",TEAL;dash="3 4")
    key(io,84,618,"Location-specific",TEAL)
    key(io,366,618,"Shared",INK;dash="9 5")
    rect(io,606,604,45,15,PALE)
    label(io,660,618,"95% resampling interval";anchor="start")
    key(io,884,618,"Similar likelihood",GREY;w=1.35)
    for (j,(site,left)) in enumerate(zip(sites,(83,664)))
        weather_map(io,left,climate[j])
        heading(io,left-56,361,"$(j==1 ? "C" : "D")   $(site.name), $yr")
        for (model,top) in ((:shared,409),(:varying,636))
            x,y = axes(io,left,top,yr,lo,hi)
            climate_path(io,site,model,x,y)
        end
        label(io,left+W/2,589,"$(j==1 ? "E" : "F")   $(site.name) • location-specific multiplier";bold=true)
        units = site.country == "JP" ? "Cases per sentinel site" : "PCR positivity (%)"
        heading(io,left-56,825,"$(j==1 ? "G" : "H")   $units")
        maximum_activity = maximum(skipmissing(values(site.activity));init=0.001)
        x,y = axes(io,left,846,yr,0,round(maximum_activity,RoundUp;sigdigits=2))
        trace(io,site.dates,[get(site.activity,("fitted",d),missing) for d in site.dates],x,y,TEAL)
        for d in site.dates
            v = get(site.activity,("reported",d),missing)
            finite(v) && dot(io,x(d),y(v),3.1,INK)
        end
    end
    dot(io,337,1019,3.1,INK)
    label(io,349,1025,"Weekly reports";anchor="start")
    key(io,563,1025,"Shared network fit",TEAL)
    heading(io,23,1073,"I   Change in transmission per 1 g/kg rise in specific humidity (%)")
    label(io,580,1096,"Shared network at fixed temperatures, where both humidity levels recur")
    humidity(io,contrasts)
    line(io,23,1329,1137,1329)
    label(io,580,1352,"C–F show weekly geometric mean multipliers. Bands use paired block refits. Grey lines are unsmoothed fits")
    label(io,580,1374,"within 1.92 log-likelihood units of the best qualifying unsmoothed fit for each model.")
    println(io,"</svg>")
end
