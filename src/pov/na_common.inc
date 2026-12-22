// Shared macros and textures.
// Textures are small image maps with no interpolation.
// povray +L<textures dir> +L<pov dir> ...
#version 3.7;

#ifndef (USE_RAD) #declare USE_RAD = 0; #end
#ifndef (ANOM)    #declare ANOM = "none"; #end
#ifndef (PHASE)   #declare PHASE = "night"; #end

global_settings {
  assumed_gamma 1.0
  max_trace_level 6
  #if (USE_RAD)
  radiosity {
    pretrace_start 0.08 pretrace_end 0.02
    count 45 nearest_count 4 error_bound 1.4
    recursion_limit 1 low_error_factor 0.7
    gray_threshold 0.0 brightness 1.0 adc_bailout 0.01
  }
  #end
}

#default { finish { ambient 0.035 diffuse 0.78 } }

#macro An(s) (strcmp(ANOM, s) = 0) #end
#macro Ph(s) (strcmp(PHASE, s) = 0) #end

// texture helpers
// image mapped on the XY plane, repeating, sx x sy metres per tile
#macro TImg(f, sx, sy, dif)
  texture { pigment { image_map { png f } scale <sx, sy, 1> }
            finish { diffuse dif } }
#end
// same, for planes facing +/-x (map onto ZY)
#macro TImgX(f, sx, sy, dif)
  texture { pigment { image_map { png f } scale <sx, sy, 1> rotate y*90 }
            finish { diffuse dif } }
#end
// for floors / ceilings (map onto XZ)
#macro TImgY(f, sx, sz, dif)
  texture { pigment { image_map { png f } scale <sx, sz, 1> rotate x*90 }
            finish { diffuse dif } }
#end
#macro TCol(c, dif) texture { pigment { color c } finish { diffuse dif } } #end
#macro TGlow(c, e)  texture { pigment { color c } finish { diffuse 0 ambient 0 emission e } } #end

// a single framed picture / poster hung on a wall: image is placed in the XY
// plane facing -z by default, w x h metres, with lower-left at the origin
#macro Picture(f, pw, ph, frame_c)
  union {
    box { <0, 0, 0>, <pw, ph, 0.01>
      texture { pigment { image_map { png f once } scale <pw, ph, 1> } finish { diffuse 0.85 } } }
    difference {
      box { <-0.03, -0.03, -0.012>, <pw + 0.03, ph + 0.03, 0.02> }
      box { <0.005, 0.005, -0.1>, <pw - 0.005, ph - 0.005, 0.1> }
      TCol(frame_c, 0.6)
    }
  }
#end

// simple fixtures
#macro BareBulb(p, c, power, fade)
  light_source { p color c * power
    fade_distance fade fade_power 2
    looks_like { sphere { 0, 0.05 TGlow(c, 1.4) } } }
  cylinder { p, p + y*0.35, 0.006 TCol(rgb 0.05, 0.3) }
#end

#macro Door(dw, dh, open_deg, col)      // hinge at origin, door leaf along +x, faces -z
  union {
    box { <0, 0, -0.02>, <dw, dh, 0.02> TCol(col, 0.7) }
    box { <0.06, 0.12, -0.03>, <dw - 0.06, dh * 0.45, -0.02> TCol(col * 0.9, 0.7) }
    box { <0.06, dh * 0.52, -0.03>, <dw - 0.06, dh - 0.1, -0.02> TCol(col * 0.9, 0.7) }
    sphere { <dw - 0.08, dh * 0.48, -0.06>, 0.03 TCol(rgb <0.8, 0.66, 0.3>, 0.9) }
    rotate y * -open_deg
  }
#end

// A wall slab between two x positions on plane z=zw, with optional rectangular hole
#macro WallZ(x0, x1, zw, wh, wt, tex)
  box { <x0, 0, zw>, <x1, wh, zw + wt> texture { tex } }
#end
#macro WallX(z0, z1, xw, wh, wt, tex)
  box { <xw, 0, z0>, <xw + wt, wh, z1> texture { tex } }
#end
