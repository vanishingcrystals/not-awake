# Writes one POV-Ray scene per view from world.toml: every node in four directions,
# plus variants (stairwell differences, lightquake, false awakenings, paralysis
# frames, views with a page in them). Also works out where wall numbers and the
# figure land on screen.
# julia gen_views.jl <world.toml> <out_dir>
using TOML, Printf, LinearAlgebra

const DIRS = ["N", "E", "S", "W"]
const DVEC = Dict("N" => (0.0, 1.0), "E" => (1.0, 0.0), "S" => (0.0, -1.0), "W" => (-1.0, 0.0))
const PITCH = -0.16          # look_at drop over 1 m: the camera looks slightly down

const STAIR_ANOMS = ["light", "extra_rail", "eye", "door_open", "window_day", "drawing", "shoes", "water", "balloon", "rabbit"]
const FA_ANOMS    = ["fa_bricked", "fa_tvface", "fa_window", "fa_sleeper"]

struct Cam
    loc::Vector{Float64}
    look::Vector{Float64}
end

function camera_for(pos, d, eye)
    dx, dz = DVEC[d]
    Cam([pos[1], eye, pos[2]], [pos[1] + dx, eye + PITCH, pos[2] + dz])
end

pov_camera(c::Cam, hfov) = @sprintf("camera { perspective location <%.4f, %.4f, %.4f> look_at <%.4f, %.4f, %.4f> right x*4/3 angle %.2f }\n",
    c.loc..., c.look..., hfov)

# POV-Ray's camera basis (left-handed, sky = +y): right = sky x dir, up = dir x right
function project(c::Cam, p, hfov, W, H)
    d = normalize(c.look - c.loc)
    r = normalize(cross([0.0, 1.0, 0.0], d))
    u = cross(d, r)
    v = p - c.loc
    zc = dot(v, d)
    zc <= 0.05 && return nothing
    t = tan(deg2rad(hfov) / 2)
    sx = (dot(v, r) / zc) / t
    sy = (dot(v, u) / zc) / (t * 3 / 4)
    ((sx + 1) / 2 * W, (1 - sy) / 2 * H)
end

# one of Dad's pages, with a small light so it can be found
const PAGE_POV = """
union {
  box { <-0.105, 0, -0.148>, <0.105, 0.003, 0.148>
    texture { pigment { gradient z color_map { [0 rgb <0.92, 0.9, 0.84>] [0.9 rgb <0.92, 0.9, 0.84>] [0.9 rgb <0.55, 0.6, 0.8>] [1 rgb <0.55, 0.6, 0.8>] } scale 0.012 }
              finish { diffuse 0.8 ambient 0.22 } } }
  box { <-0.105, 0.0031, -0.148>, <-0.08, 0.0032, 0.148> pigment { color rgb <0.85, 0.4, 0.4> } finish { ambient 0.2 } }
  rotate y*PAGE_YAW translate PAGE_AT
}
"""

function scene(io, include, decls::Dict, cam, hfov; page = nothing)
    println(io, "#version 3.7;")
    for (k, v) in sort(collect(decls); by = first)
        if v isa AbstractString
            println(io, "#declare $k = \"$v\";")
        else
            println(io, "#declare $k = $v;")
        end
    end
    println(io, "#include \"$include\"")
    if page !== nothing
        @printf(io, "#declare PAGE_AT = <%.3f, %.3f, %.3f>;\n#declare PAGE_YAW = %.1f;\n", page[1]..., page[2])
        print(io, PAGE_POV)
    end
    print(io, pov_camera(cam, hfov))
end

function main(args)
    world = TOML.parsefile(args[1])
    out = args[2]
    povdir = joinpath(out, "pov_views"); mkpath(povdir)
    for f in readdir(povdir); rm(joinpath(povdir, f)); end
    camcfg = world["camera"]
    eye, hfov = camcfg["eye"], camcfg["hfov"]
    W, H = camcfg["screen_w"], camcfg["screen_h"]
    zones = Dict(z["id"] => z for z in world["zone"])
    nodes = Dict(n["id"] => n for n in world["node"])
    manifest = IOBuffer()
    println(manifest, "key,kind,pov,ramps,dither,width,height")
    overlays = IOBuffer()
    println(overlays, "key,name,quad")
    nviews = 0

    function emit(key, zone, decls, cam; include = zones[zone]["include"], ramps = zones[zone]["ramps"], dither = 26, page = nothing)
        f = joinpath(povdir, replace(key, "@" => "__") * ".pov")
        open(f, "w") do io
            scene(io, include, decls, cam, hfov; page = page)
        end
        println(manifest, "$key,view,$(relpath(f, out)),$ramps,$dither,$(camcfg["width"]),$(camcfg["height"])")
        nviews += 1
    end

    function anchors_for(key, cam)
        for a in get(world, "anchor", [])
            pts = [project(cam, Float64.(p), hfov, W, H) for p in a["corners"]]
            any(isnothing, pts) && continue
            xs = [p[1] for p in pts]; ys = [p[2] for p in pts]
            if minimum(xs) >= 0 && maximum(xs) <= W && minimum(ys) >= 0 && maximum(ys) <= H && maximum(xs) - minimum(xs) >= 4
                # corners in the order the TOML gives them: top-left, top-right, bottom-left, bottom-right
                @printf(overlays, "%s,%s,%s\n", key, a["name"], join([@sprintf("%d %d", round(Int, p[1]), round(Int, p[2])) for p in pts], " "))
            end
        end
    end

    # where each page lies, in world space: in front of the camera of its view
    pages = Dict{String, Any}()
    for pg in world["page"]
        v = pg["view"]
        haskey(nodes, join(split(v, "_")[1:end-1], "_")) || continue
        n = nodes[join(split(v, "_")[1:end-1], "_")]
        d = split(v, "_")[end]
        dx, dz = DVEC[d]
        lvl = get(n, "level", 0.0)
        at = haskey(pg, "at") ? Float64.(pg["at"]) :
             [n["pos"][1] + dx * 2.2 - dz * 0.3, lvl + 0.004, n["pos"][2] + dz * 2.2 + dx * 0.3]
        pages[v] = (at, get(pg, "yaw", 17.0 * pg["n"]))
    end

    for n in world["node"]
        zone = n["zone"]; inc = zones[zone]["include"]
        isempty(inc) && continue
        e = eye + get(n, "level", 0.0)
        for d in DIRS
            cam = camera_for(n["pos"], d, e)
            key = "$(n["id"])_$d"
            if startswith(n["id"], "FA_")
                emit(key, zone, Dict("PHASE" => "morning", "ANOM" => "none"), cam)
                for a in FA_ANOMS
                    emit("$key@$a", zone, Dict("PHASE" => "morning", "ANOM" => a), cam)
                end
                continue
            end
            emit(key, zone, Dict("ANOM" => "none", "PHASE" => "night"), cam)
            if zone == "STAIR"
                for a in STAIR_ANOMS
                    emit("$key@$a", zone, Dict("ANOM" => a, "PHASE" => "night"), cam)
                end
                anchors_for(key, cam)
            elseif zone == "SHED"
                emit("$key@quake", zone, Dict("ANOM" => "quake", "PHASE" => "night"), cam)
                emit("$key@day", zone, Dict("ANOM" => "none", "PHASE" => "day"), cam)
            end
            if haskey(pages, key)
                emit("$key@page", zone, Dict("ANOM" => "none", "PHASE" => "night"), cam; page = pages[key])
                if zone == "SHED"
                    emit("$key@quake_page", zone, Dict("ANOM" => "quake", "PHASE" => "night"), cam; page = pages[key])
                end
            end
        end
    end

    # the hallway photo is a render of the same hallway
    hall = nodes["NA_HALL1"]
    open(joinpath(povdir, "PRE_hall_photo.pov"), "w") do io
        scene(io, "zone_na.inc", Dict("NO_PHOTO" => 1, "NO_MEDIA" => 1, "ANOM" => "none", "PHASE" => "night"),
              camera_for(hall["pos"], "N", eye), hfov)
    end

    # paralysis camera: on the pillow, facing the door
    nullcam = Cam([0.0, 0.78, -1.42], [0.0, 1.62, 1.4])
    for f in 0:5
        emit("NULL_F$f", "NULL", Dict("FIG" => f, "ANOM" => "none"), nullcam; dither = 22)
    end
    emit("NULL_CEIL", "NULL", Dict("FIG" => -1, "ANOM" => "none"), Cam([0.0, 0.78, -1.42], [0.0, 2.4, -1.30]); dither = 22)

    # driver's seat camera
    carcam = Cam([-0.4, 1.22, 2.42], [-0.34, 1.1, -1.0])
    emit("CAR_IN", "SHED", Dict("ANOM" => "none", "PHASE" => "night"), carcam; include = "car_in.inc")
    emit("CAR_IN@quake", "SHED", Dict("ANOM" => "quake", "PHASE" => "night"), carcam; include = "car_in.inc")
    emit("CAR_IN@day", "SHED", Dict("ANOM" => "none", "PHASE" => "day"), carcam; include = "car_in.inc")

    # figure position on screen for near / mid / far
    sprites = IOBuffer()
    println(sprites, "scale,dist,foot_x,foot_y,height_px")
    c0 = camera_for([0.0, 0.0], "N", eye)
    for (nm, dist) in [("near", 1.6), ("mid", 3.4), ("far", 6.8)]
        foot = project(c0, [0.0, 0.0, dist], hfov, W, H)
        head = project(c0, [0.0, 1.86, dist], hfov, W, H)
        @printf(sprites, "%s,%.2f,%d,%d,%d\n", nm, dist, round(Int, foot[1]), round(Int, foot[2]), round(Int, foot[2] - head[2]))
    end

    write(joinpath(out, "manifest.csv"), take!(manifest))
    write(joinpath(out, "overlays.csv"), take!(overlays))
    write(joinpath(out, "sprites.csv"), take!(sprites))
    @printf("gen_views: %d view scenes, overlays + sprite placement written to %s\n", nviews, out)
end

main(ARGS)
