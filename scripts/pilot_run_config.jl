using SHA: sha256
import TOML

function read_pilot_run_config(path, required; optional=NamedTuple())
    content = read(path, String)
    config = TOML.parse(content)
    allowed = merge(required, optional)
    for (key, value) in config
        name = Symbol(key)
        haskey(allowed, name) || throw(ArgumentError("unknown configuration field: $key"))
        type = allowed[name]
        value isa type && !(value isa Bool && type <: Real && type != Bool) ||
            throw(ArgumentError("configuration field $key must have type $type"))
    end
    for name in keys(required)
        haskey(config, string(name)) || throw(ArgumentError("missing configuration field: $name"))
    end
    return (; config, sha256=bytes2hex(sha256(content)))
end
