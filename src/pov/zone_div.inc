// Causeway. A strip of tiles x[-1.5,1.5] from z=-3.5 to z=23.
#include "na_common.inc"

#default { finish { ambient rgb <0.16, 0.1, 0.16> diffuse 0.75 } }

sky_sphere {
  pigment { gradient y
    color_map {
      [0.00 rgb <0.20, 0.08, 0.26>]      // below the horizon: the sky continues downward
      [0.42 rgb <0.62, 0.30, 0.52>]
      [0.50 rgb <0.98, 0.74, 0.80>]      // horizon glow
      [0.56 rgb <0.86, 0.56, 0.74>]
      [0.75 rgb <0.42, 0.32, 0.66>]
      [1.00 rgb <0.14, 0.12, 0.38>]
    }
    scale 2 translate -y }
}
light_source { <-60, 120, -40> color rgb <1.0, 0.86, 0.9> * 1.05 parallel point_at 0 }
light_source { <50, -30, 30> color rgb <0.36, 0.3, 0.6> * 0.5 shadowless parallel point_at 0 }

// causeway
#declare T_CHECK = texture {
  pigment { checker color rgb <0.94, 0.9, 0.86> color rgb <0.80, 0.42, 0.62> scale 0.5 }
  finish { diffuse 0.78 specular 0.15 roughness 0.05 } }
box { <-1.5, -0.4, -3.5>, <1.5, 0, 23> texture { T_CHECK } }
box { <-1.56, -0.42, -3.5>, <-1.5, 0.05, 23> TCol(rgb <0.55, 0.5, 0.6>, 0.7) }
box { <1.5, -0.42, -3.5>, <1.56, 0.05, 23> TCol(rgb <0.55, 0.5, 0.6>, 0.7) }
// drips under the causeway
#for (i, 0, 26)
  cone { <-1.2 + mod(i * 7, 25) * 0.1, -0.4, -3 + i>, 0.12, <-1.2 + mod(i * 7, 25) * 0.1, -0.9 - mod(i * 3, 5) * 0.2, -3 + i>, 0 TCol(rgb <0.55, 0.5, 0.6>, 0.7) }
#end

// lamps along the east edge
#for (i, 0, 4)
  #declare LZ = i * 5 + 2.5;
  union {
    cylinder { <1.3, 0, LZ>, <1.3, 2.7, LZ>, 0.035 }
    cylinder { <1.3, 2.7, LZ>, <1.05, 2.8, LZ>, 0.02 }
    TCol(rgb <0.22, 0.2, 0.26>, 0.6)
  }
  sphere { <1.05, 2.7, LZ>, 0.1 TGlow(rgb <1.0, 0.86, 0.6>, 1.6) }
  light_source { <1.05, 2.6, LZ> color rgb <1.0, 0.8, 0.55> * 0.5 fade_distance 2 fade_power 2 shadowless }
#end

// south end: your window, from outside
union {
  box { <-0.8, 0, -3.3>, <0.8, 0.08, -3.1> }
  box { <-0.8, 0, -3.3>, <-0.74, 2.2, -3.1> }
  box { <0.74, 0, -3.3>, <0.8, 2.2, -3.1> }
  box { <-0.8, 2.12, -3.3>, <0.8, 2.2, -3.1> }
  TCol(rgb <0.8, 0.78, 0.74>, 0.7)
}
box { <-0.74, 0.08, -3.27>, <0.74, 2.12, -3.25> TGlow(rgb <1.0, 0.5, 0.16>, 0.9) }
#for (i, 0, 26)
  box { <-0.74, -0.025, -0.008>, <0.74, 0.025, 0.008> rotate x*-55 translate <0, 0.12 + i * 0.075, -3.21>
    TCol(rgb <0.82, 0.8, 0.76>, 0.6) }
#end

// north end: the arch
union {
  difference {
    box { <-1.4, 0, 21.8>, <1.4, 3.6, 22.4> }
    box { <-0.8, -0.1, 21.7>, <0.8, 2.6, 22.5> }
    cylinder { <0, 2.6, 21.7>, <0, 2.6, 22.5>, 0.8 }
  }
  TCol(rgb <0.9, 0.86, 0.84>, 0.75)
}
union {
  box { <-0.8, 0, 22.05>, <0.8, 2.6, 22.1> }
  cylinder { <0, 2.6, 22.05>, <0, 2.6, 22.1>, 0.8 }
  TGlow(rgb <1.0, 0.92, 0.98>, 1.6)
}
light_source { <0, 1.6, 21.6> color rgb <1.0, 0.85, 0.95> * 0.8 fade_distance 3 fade_power 2 shadowless }

// sky
// leaning slab, north-east
box { <-9, -90, -7>, <9, 90, 7>
  texture { pigment { color rgb <0.16, 0.1, 0.24> } finish { diffuse 0.4 specular 0.6 roughness 0.02 reflection 0.12 } }
  rotate z*-28 translate <70, 30, 140> }
// ring, east
torus { 38, 4.5 rotate x*90 rotate y*-62 translate <150, 24, 70>
  texture { pigment { color rgb <0.98, 0.94, 0.88> } finish { diffuse 0.5 ambient 0 emission 0.35 } } }
// upside-down house
union {
  box { <-2, 0, -2.5>, <2, 3, 2.5> TCol(rgb <0.82, 0.76, 0.7>, 0.7) }
  prism { linear_sweep linear_spline -2.6, 2.6, 4, <-2.3, 3>, <2.3, 3>, <0, 5>, <-2.3, 3>
    rotate x*90 rotate y*0 TCol(rgb <0.45, 0.22, 0.2>, 0.7) }
  #for (k, 0, 3)
    box { <2.01, 0.8 + int(k / 2) * 1.2, -1.6 + mod(k, 2) * 2.2>, <2.02, 1.5 + int(k / 2) * 1.2, -0.9 + mod(k, 2) * 2.2> TGlow(rgb <1.0, 0.8, 0.45>, 1.3) }
  #end
  rotate z*172 rotate y*15 translate <-19, 5.6, 11>
}
// floating spheres
sphere { <13, 2.0, 9>, 1.2 TCol(rgb <0.6, 0.72, 0.9>, 0.8) }
sphere { <18, -4.0, 5>, 2.4 TCol(rgb <0.92, 0.6, 0.66>, 0.8) }
sphere { <10, 6.5, 15>, 0.6 TCol(rgb <0.95, 0.92, 0.8>, 0.8) }
sphere { <24, 10, 22>, 3.0 TCol(rgb <0.5, 0.86, 0.82>, 0.8) }
// floating doors, west
#for (k, 0, 8)
  union {
    difference { box { <-0.62, -0.06, -0.06>, <0.62, 2.16, 0.06> } box { <-0.5, -0.1, -0.1>, <0.5, 2.04, 0.1> } TCol(rgb <0.93, 0.9, 0.88>, 0.75) }
    box { <-0.5, 0, 0.02>, <0.5, 2.04, 0.03> TGlow(rgb <1.0, 0.86, 0.55> * (0.5 + mod(k, 3) * 0.3), 1) }
    object { Door(1.0, 2.04, mod(k * 23, 60), rgb <0.35 + mod(k * 3, 5) * 0.12, 0.5 - mod(k, 3) * 0.1, 0.55 + mod(k, 2) * 0.2>) translate <-0.5, 0, 0> }
    scale 1.5 rotate y*-90 rotate x*(mod(k * 7, 11) - 5) translate <-7 - mod(k * 5, 4) * 2.2, -1.6 + mod(k * 3, 5) * 1.15, -3 + k * 3.2>
  }
#end
#include "p_dutch_ship_large_01.inc"
// ship
object { P_dutch_ship_large_01 rotate z*-6 rotate y*62 translate <56, -9, 12> }
// more causeways far below
box { <-30, -40, -20>, <-27, -39.6, 80> texture { T_CHECK } }
box { <20, -70, -60>, <80, -69.6, -57> texture { T_CHECK } }

fog { fog_type 2 distance 70 color rgb <0.9, 0.64, 0.8> fog_offset -2 fog_alt 5 turbulence 0.4 turb_depth 0.3 }
