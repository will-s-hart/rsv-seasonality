using Test, Dates
include("../scripts/m13_figure_two.jl")

# Entirely invented surfaces, starts, reports and resampling draws.
function mock_figure_two(dir)
    F = FigureTwo
    ids = ("JP-40","hhs4")
    dates = [(id,d) for (id,first) in zip(ids,(Date(2015,1,8),Date(2015,1,7)))
             for d in first:Week(1):Date(2015,12,28)]
    write(joinpath(dir,"locations.csv"), "location_id,location_name\nJP-40,Fukuoka\nhhs4,HHS Region 4\n")
    open(joinpath(dir,"climate.csv"),"w") do io
        println(io,"series,temperature_c,humidity_g_kg,multiplier,lower,upper")
        for t in -6:2:34, q in 1:23
            abs(q-3-0.012(t+5)^2) <= 2+0.05(t+5) || continue
            for (name,v) in zip(F.LABELS,(0.001(t-14)^2-0.12,0.012(14-t)))
                F.csv(io,name,t,q,exp(v),missing,missing)
            end
        end
    end
    open(joinpath(dir,"humidity-contrasts.csv"),"w") do io
        println(io,"series,temperature_c,lower_humidity_g_kg,upper_humidity_g_kg,change_percent,lower,upper,prefectures,hhs_regions")
        for (t,levels) in ((5,2:5),(15,6:11)), q in levels
            q == 9 && continue
            F.csv(io,first(F.LABELS),t,q,q+1,0.47(q-7),missing,missing,3,1)
        end
    end
    open(joinpath(dir,"weekly.csv"),"w") do io
        println(io,"location_id,country_code,scenario,date,activity,lower,upper")
        for (id,d) in dates
            jp = id == first(ids)
            phase = dayofyear(d)/366
            peak(t) = exp(-((phase-t)/0.08)^2)
            fit = jp ? 0.06+0.65peak(0.28)+1.1peak(0.73) : 0.01+0.13peak(0.16)+0.08peak(0.97)
            for (kind,v) in (("reported",fit*(1+0.19sin(90phase))),("fitted",fit))
                F.csv(io,id,jp ? "JP" : "US",kind,d,month(d)==5 && jp ? missing : v,missing,missing)
            end
        end
    end
    days = [(id,d+Day(k)) for (id,d) in dates for k in -3:3]
    weeks = [(id,d-Day(3)) for (id,d) in dates]
    push!(weeks,("other",Date(2014,1,1))) # not displayed, still affects ranking
    function record(k; loss=0.0, qualified=true, varying=false, monotonic=false)
        effects = Dict(map(days) do (id,d)
            x = cospi(2(dayofyear(d)-20)/365) + 0.05sin(dayofyear(d)/3)
            z = monotonic ? 0.16x : 0.35x^2-0.16+0.07x
            local_change = varying ? (id==first(ids) ? -0.14 : 0.12)*x : 0.0
            (id,d) => z+local_change+k*(0.06+0.04x)
        end)
        scores = Dict(w => w==last(weeks) ? -loss : -1.0 for w in weeks)
        return (; id=string(k), qualified, weekly_loglikelihood=scores, centred_log_effect=effects)
    end
    estimates = (; shared=record(0), varying=record(0;varying=true),
                  monotonic=record(0;monotonic=true), larger=record(-0.35))
    starts(v) = [record(i;loss, varying=v, qualified=i!=3)
                 for (i,loss) in ((-1.4,0.0),(1.5,1.91),(2,1.93),(3,-1.0))]
    candidates = (; shared=starts(false), varying=starts(true))
    draws = [(; shared=record(k),varying=record(k;varying=true,qualified=k!=9)) for k in (-1,-0.5,0.5,1,9)]
    selected = F.write_responses(dir,weeks,dates,estimates,candidates,draws)
    @test selected[:shared] == selected[:varying] == [1,2]
    @test occursin("true,true",read(joinpath(dir,"starts.csv"),String))
    @test F.intervals(draws,dates[1]...).n == 4
    @test F.intervals([missing; draws],dates[1]...).n == 4
    @test ismissing(F.intervals(draws[1:1],dates[1]...).shared[1])
    @test ismissing(F.week_effect(estimates.shared,"absent",last(first(dates))))
    summary = F.read_summary(dir,ids,2015)
    @test length(summary.sites[1].traces)==8
    @test length(summary.contrasts)==9
    @test maximum(skipmissing(values(summary.sites[2].activity))) > 10
    @test_throws ErrorException F.read_summary(dir,reverse(ids),2015)
    file = joinpath(dir,"figure-two.svg")
    F.render(dir,file,ids...,2015,"MOCK DATA")
    svg = read(file,String)
    @test occursin("MOCK DATA",svg) && occursin("<polygon",svg)
    @test occursin("No recurring increment",svg)
    @test occursin("Similar likelihood",svg)
    @test_throws ErrorException F.render(dir,file,ids...,2015,"MOCK DATA")
    return nothing
end

@testset "Figure 2 distinguishes resampled refits from qualifying starts" begin
    pieces = UnitRange{Int}[]
    FigureTwo.runs(r -> push!(pieces,r),Date(2015,1,1) .+ Day.([0,7,14,21,35]), i -> i!=3)
    @test pieces == [1:2,4:4,5:5]
    isempty(ARGS) ? mktempdir(mock_figure_two) : mock_figure_two(mkdir(only(ARGS)))
end

@testset "Original daily weather, state shares and native exposure" begin
    mktempdir() do dir
        F = FigureTwo
        n = length(F.M12HumidityContrastSupport.DATES)
        # Both humidity endpoints in every year, with unequal population weights.
        loc = (; id="hhs4", country="US", temperatures=fill(5.0,n,2),
            humidities=repeat([3.0 4.0],n),shares=repeat([0.75 0.25],n))
        reference = (; scale=((; centre=5.0,sd=2.0),(; centre=3.0,sd=1.0)),centre=0.1)
        surface = F.physical_surface((w,x) -> w*x[2],0.2,reference)
        F.write_weather(dir,[loc],(; shared=surface,monotonic=surface))
        table = readlines(joinpath(dir,"humidity-contrasts.csv"))
        @test length(table)==2
        @test parse(Float64,split(last(table),',')[5]) ≈ 100expm1(0.2)
        @test surface(5,3)==-0.1
        days = Date(2015,1,4):Day(1):Date(2015,1,17)
        w = (; start_date=first(days),end_date=days[7],count=20,denominator=200)
        site = (; id=loc.id,country_code="US",name="Region",weeks=[w,(; w...,start_date=days[8],end_date=last(days),count=missing)])
        row = (; id=loc.id,days,weeks=[1:7])
        shared = (; predictions=[(; id=loc.id,expected=[10.0],effect=fill(0.1,14))])
        @test length(F.write_surveillance(dir,[site],[row],shared))==2
        @test F.fitted_days(shared,[row])[loc.id,days[1]]==0.1
        @test occursin("fitted,2015-01-07,0.05,",read(joinpath(dir,"weekly.csv"),String))
        @test occursin("reported,2015-01-14,,,",read(joinpath(dir,"weekly.csv"),String))
    end
end
