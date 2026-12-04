# Read the three frozen NetCDF4 boxes with the system netCDF-C library.
# Run from the repository root with julia --startup-file=no --project=. scripts/check_era5_pilot.jl
# Set RSV_NETCDF_LIBRARY to the installed library path when its loader name differs.
using Dates
using SHA
using Printf

const PILOT = joinpath(@__DIR__, "..", "data", "pilots", "era5")
const LIBNC = get(ENV, "RSV_NETCDF_LIBRARY", "libnetcdf")
const EPOCH = DateTime(2012, 12, 30)  # valid_time is hours since midnight UTC
const US_STARTS = (Date(2012, 12, 30), Date(2013, 3, 10), Date(2013, 11, 3))

function nc_check(status)
    if status != 0
        message = ccall((:nc_strerror, LIBNC), Cstring, (Cint,), status)
        error(unsafe_string(message))
    end
end

# Check each axis before allowing netCDF-C to fill a Julia buffer. The last
# file dimension (longitude in the weather fields) varies fastest in memory.
function read_variable(file, name, axes)
    var = Ref{Cint}()
    nc_check(ccall((:nc_inq_varid, LIBNC), Cint, (Cint, Cstring, Ref{Cint}), file, name, var))
    rank = Ref{Cint}()
    nc_check(ccall((:nc_inq_varndims, LIBNC), Cint, (Cint, Cint, Ref{Cint}), file, var[], rank))
    rank[] == length(axes) || error("Unexpected rank for $name")
    ids = Vector{Cint}(undef, rank[])
    nc_check(ccall((:nc_inq_vardimid, LIBNC), Cint, (Cint, Cint, Ptr{Cint}), file, var[], ids))
    for (id, (dimension, n)) in zip(ids, axes)
        expected = Ref{Cint}()
        nc_check(ccall((:nc_inq_dimid, LIBNC), Cint, (Cint, Cstring, Ref{Cint}),
                       file, dimension, expected))
        size = Ref{Csize_t}()
        nc_check(ccall((:nc_inq_dimlen, LIBNC), Cint, (Cint, Cint, Ref{Csize_t}), file, id, size))
        id == expected[] && size[] == n || error("Unexpected $dimension axis for $name")
    end
    values = Vector{Float64}(undef, prod(last, axes))
    nc_check(ccall((:nc_get_var_double, LIBNC), Cint, (Cint, Cint, Ptr{Cdouble}), file, var[], values))
    all(isfinite, values) || error("Non-finite value in $name")
    return values
end

# These offsets are scoped to the three pilot weeks. On either US change
# date, the midnight *before* the transition still uses the earlier offset.
function pilot_midnight_utc(day, japan)
    japan && return DateTime(day) - Hour(9)
    eastern_daylight_at_midnight = Date(2013, 3, 10) < day <= Date(2013, 11, 3)
    return DateTime(day) + Hour(eastern_daylight_at_midnight ? 4 : 5)
end

function hourly_specific_humidity(dewpoint_k, pressure_pa)
    # ECMWF saturation vapour pressure over liquid water, including below freezing.
    e = 611.21 * exp(17.502 * (dewpoint_k - 273.16) / (dewpoint_k - 32.19))
    0 < e < pressure_pa || error("Inconsistent dewpoint or surface pressure")
    return 0.622 * e / (pressure_pa - 0.378 * e)
end

function replay(file, box, lat, lon)
    time_axis = ("valid_time", 504)
    lat_axis = ("latitude", length(lat))
    lon_axis = ("longitude", length(lon))
    hours = read_variable(file, "valid_time", (time_axis,))
    read_variable(file, "latitude", (lat_axis,)) == lat || error("Latitude mismatch in $box")
    read_variable(file, "longitude", (lon_axis,)) == lon || error("Longitude mismatch in $box")
    ncell = length(lat) * length(lon)
    fields = (time_axis, lat_axis, lon_axis)
    temperature, dewpoint, pressure = map(("t2m", "d2m", "sp")) do name
        reshape(read_variable(file, name, fields), ncell, :)
    end

    offset = 0
    japan = box != "hhs1"
    for sunday in US_STARTS, d in 0:6
        day = sunday + Day(Int(japan) + d)
        start = pilot_midnight_utc(day, japan)
        stop = pilot_midnight_utc(day + Day(1), japan)
        expected = Dates.value.((start:Hour(1):(stop - Hour(1))) .- EPOCH) .÷ 3_600_000
        indices = (offset + 1):(offset + length(expected))
        hours[indices] == expected || error("UTC sequence mismatch for $box on $day")
        offset = last(indices)

        daily_t = zeros(ncell)
        daily_q = zeros(ncell)
        for h in indices, cell in 1:ncell
            daily_t[cell] += temperature[cell, h] - 273.15
            daily_q[cell] += hourly_specific_humidity(dewpoint[cell, h], pressure[cell, h])
        end
        daily_t ./= length(indices)
        daily_q ./= length(indices)
        @printf("%s,%s,%d,%d,%.5f,%.5f,%.9f,%.9f\n", box, string(day), length(indices), ncell,
                minimum(daily_t), maximum(daily_t), minimum(daily_q), maximum(daily_q))
    end
    offset == length(hours) || error("Unused time records in $box")
end

function main()
    pins = Dict{String,String}()
    for line in eachline(joinpath(PILOT, "SHA256SUMS"))
        digest, name = split(line)
        pins[name] = digest
    end
    println("box,local_date,utc_hours,cells,min_cell_mean_t_C,max_cell_mean_t_C,min_cell_mean_q_kg_kg,max_cell_mean_q_kg_kg")
    for (box, lat, lon) in (("hokkaido", 46:-0.25:41, 139:0.25:147),
                            ("okinawa", 28:-0.25:23.5, 122.5:0.25:132),
                            ("hhs1", 48:-0.25:40.5, -74:0.25:-66.5))
        name = box * ".nc"
        path = joinpath(PILOT, name)
        bytes2hex(open(sha256, path)) == pins[name] || error("SHA-256 mismatch for $name")
        file = Ref{Cint}()
        nc_check(ccall((:nc_open, LIBNC), Cint, (Cstring, Cint, Ref{Cint}), path, 0, file))
        try
            replay(file[], box, lat, lon)
        finally
            nc_check(ccall((:nc_close, LIBNC), Cint, (Cint,), file[]))
        end
    end
end

main()
