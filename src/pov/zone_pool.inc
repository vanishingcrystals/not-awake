// The Baths
// Hall A x[-3,3] z[-2,10]: PO1 (0,0) PO2 (0,4) PO3 (0,8)
// Hall B x[3,7] z[6,14]: PO4 (4,8) PO5 (4,12)
// Lane pool west of PO2, deep end west of PO3, water slide in Hall B.
#include "na_common.inc"

#declare TILE = TImg("tile_pool.png", 0.4, 0.4, 0.85)
#declare TILE_X = TImgX("tile_pool.png", 0.4, 0.4, 0.85)
#declare TILE_Y = TImgY("tile_pool.png", 0.4, 0.4, 0.8)
#declare WATER = texture {
  pigment { color rgbf <0.78, 1.0, 1.0, 0.95> }
  normal { ripples 0.1 frequency 6 scale 0.7 turbulence 0.3 }
  finish { diffuse 0.05 reflection { 0.08, 0.45 fresnel on } specular 0.8 roughness 0.002 }
}
#default { finish { ambient rgb <0.2, 0.235, 0.245> } }
background { color rgb <0.94, 0.98, 1.0> }

// skylights
#for (k, 0, 3)
  light_source { <0, 3.6, -0.5 + k * 3.2> color rgb <0.95, 1.0, 1.0> * 0.85 area_light <1.5, 0, 0>, <0, 0, 1.5>, 2, 2 adaptive 0 fade_distance 4 fade_power 1 }
  box { <-0.9, 3.18, -1.4 + k * 3.2>, <0.9, 3.2, 0.4 + k * 3.2> TGlow(rgb <0.97, 1.0, 1.0>, 1.6) no_shadow }
#end
#for (k, 0, 1)
  light_source { <5, 4.8, 8 + k * 4> color rgb <0.95, 1.0, 1.0> * 1.0 area_light <1.5, 0, 0>, <0, 0, 1.5>, 2, 2 adaptive 0 fade_distance 4 fade_power 1 }
  box { <4.1, 4.48, 7.1 + k * 4>, <5.9, 4.5, 8.9 + k * 4> TGlow(rgb <0.97, 1.0, 1.0>, 1.6) no_shadow }
#end

// floor, water, ceilings
box { <-3, -0.25, -2>, <7, -0.2, 14> texture { TILE_Y finish { ambient 0.75 diffuse 0.9 } } }
box { <-3, -0.2, -2>, <7, 0.0, 14> hollow no_shadow texture { WATER } interior { ior 1.33 fade_distance 0.5 fade_power 1 fade_color <0.25, 0.9, 0.95> } }
difference { box { <-3, 3.2, -2>, <3, 3.3, 10> } #for (k, 0, 3) box { <-0.9, 3.1, -1.4 + k * 3.2>, <0.9, 3.4, 0.4 + k * 3.2> } #end texture { TILE_Y } }
difference { box { <3, 4.5, 6>, <7, 4.6, 14> } #for (k, 0, 1) box { <4.1, 4.4, 7.1 + k * 4>, <5.9, 4.7, 8.9 + k * 4> } #end texture { TILE_Y } }
box { <3, 3.2, 6>, <3.1, 4.5, 14> texture { TILE_X } }

// Hall A walls
// south: tiles, a step running along it, nothing else
box { <-3.1, -0.3, -2.1>, <3.1, 3.3, -2.0> texture { TILE } }
box { <-3, -0.3, -2.0>, <3, 0.25, -1.6> texture { TILE_Y } }
// west: an arch onto the lane pool (z 3..5) and one onto the deep end (z 7..9)
difference {
  box { <-3.1, -0.3, -2>, <-3.0, 3.3, 10> }
  box { <-3.2, -0.3, 3.0>, <-2.9, 2.0, 5.0> } cylinder { <-3.2, 2.0, 4.0>, <-2.9, 2.0, 4.0>, 1.0 }
  box { <-3.2, -0.3, 7.0>, <-2.9, 2.0, 9.0> } cylinder { <-3.2, 2.0, 8.0>, <-2.9, 2.0, 8.0>, 1.0 }
  texture { TILE_X }
}
// east: a run of small high windows, then the opening into Hall B
difference {
  box { <3.0, -0.3, -2>, <3.1, 3.3, 6.5> }
  #for (k, 0, 4) box { <2.9, 2.2, -1.4 + k * 1.5>, <3.2, 2.9, -0.7 + k * 1.5> } #end
  texture { TILE_X }
}
#for (k, 0, 4) box { <3.12, 2.2, -1.4 + k * 1.5>, <3.15, 2.9, -0.7 + k * 1.5> TGlow(rgb <0.95, 1.0, 1.0>, 1.4) } #end
box { <3.0, -0.3, 9.5>, <3.1, 3.3, 10> texture { TILE_X } }
box { <3.0, 2.4, 6.5>, <3.1, 3.3, 9.5> texture { TILE_X } }
// north wall of Hall A, with a tiled-over doorway
box { <-3, -0.3, 10>, <3, 3.3, 10.1> texture { TILE } }
box { <-0.5, 0, 9.98>, <0.5, 2.0, 9.99> TCol(rgb <0.75, 0.85, 0.88>, 0.8) }
// tiled seating steps along the west wall, south of the arches
#for (s, 0, 2) box { <-3.0, -0.3, -1.6>, <-2.4 - s * 0.25, 0.15 + s * 0.3, 2.8> texture { TILE_Y } } #end
// pillars, round, in two rows
#for (k, 0, 1)
  cylinder { <-1.5, -0.3, 2.0 + k * 4.0>, <-1.5, 3.2, 2.0 + k * 4.0>, 0.2 texture { TILE } }
  cylinder { <1.5, -0.3, 2.0 + k * 4.0>, <1.5, 3.2, 2.0 + k * 4.0>, 0.2 texture { TILE } }
#end

// lane pool
box { <-9, -1.4, 2>, <-3.0, -0.21, 6> texture { TILE_Y } }
box { <-9, -0.2, 2>, <-3.0, 0.0, 6> hollow no_shadow texture { WATER } interior { ior 1.33 } }
box { <-9.1, -1.5, 1.9>, <-3, 3.3, 2.0> texture { TILE } }
box { <-9.1, -1.5, 6.0>, <-3, 3.3, 6.1> texture { TILE } }
box { <-9.1, -1.5, 1.9>, <-9.0, 3.3, 6.1> texture { TILE_X } }
box { <-9.1, 3.2, 1.9>, <-3, 3.3, 6.1> TGlow(rgb <0.97, 1.0, 1.0>, 1.3) no_shadow }
light_source { <-6, 2.8, 4> color rgb <0.95, 1.0, 1.0> * 0.7 fade_distance 3 fade_power 1 }
#for (r, 0, 1)
  #for (k, 0, 50)
    sphere { <-2.9 - k * 0.12, 0.02, 3.4 + r * 1.2>, 0.04 TCol(rgb <mod(int(k / 4), 2) * 0.8 + 0.1, 0.2, 0.9 - mod(int(k / 4), 2) * 0.7>, 0.7) }
  #end
#end

// deep end
box { <-6, -6, 6.9>, <-3.0, -0.21, 9.1> texture { pigment { color rgb <0.02, 0.08, 0.16> } finish { diffuse 0.3 ambient 0.02 } } }
box { <-6, -0.2, 6.9>, <-3.0, 0.0, 9.1> hollow texture { WATER } interior { ior 1.33 } }
box { <-6.1, -6, 6.8>, <-3, 3.3, 6.9> texture { TILE } }
box { <-6.1, -6, 9.1>, <-3, 3.3, 9.2> texture { TILE } }
box { <-6.1, -6, 6.8>, <-6.0, 3.3, 9.2> texture { TILE_X } }
box { <-6.1, 3.2, 6.8>, <-3, 3.3, 9.2> texture { TILE } }
#declare STEEL = texture { pigment { color rgb 0.85 } finish { reflection 0.5 specular 0.9 } }
cylinder { <-3.25, -2, 7.7>, <-3.25, 1.0, 7.7>, 0.025 texture { STEEL } }
cylinder { <-3.25, -2, 8.3>, <-3.25, 1.0, 8.3>, 0.025 texture { STEEL } }
torus { 0.3, 0.025 rotate x*90 scale <0.4, 1, 1> translate <-3.25, 1.0, 8.0> texture { STEEL } }
#for (k, 0, 5) cylinder { <-3.25, -1.8 + k * 0.4, 7.7>, <-3.25, -1.8 + k * 0.4, 8.3>, 0.02 texture { STEEL } } #end
light_source { <-4.5, -1.5, 8> color rgb <0.3, 0.5, 0.9> * 0.4 fade_distance 1.5 fade_power 2 }

// Hall B
box { <3.0, -0.3, 5.9>, <7.1, 4.6, 6.0> texture { TILE } }
box { <7.0, -0.3, 6>, <7.1, 4.6, 14> texture { TILE_X } }
box { <3.0, -0.3, 10>, <3.1, 4.6, 14> texture { TILE_X } }
difference { box { <3, -0.3, 14>, <7.1, 4.6, 14.1> } box { <5.0, -0.5, 13.9>, <6.4, 1.3, 14.2> } texture { TILE } }
// changing cubicles along the east wall, all the doors shut
#for (k, 0, 4)
  box { <6.2, 0, 6.6 + k * 1.0>, <7.0, 2.0, 6.65 + k * 1.0> TCol(rgb <0.95, 0.95, 0.95>, 0.8) }
  box { <6.18, 0.15, 6.65 + k * 1.0>, <6.2, 2.0, 7.55 + k * 1.0> TCol(rgb <0.95, 0.55, 0.15>, 0.7) }
  sphere { <6.17, 1.0, 7.4 + k * 1.0>, 0.02 TCol(rgb 0.8, 0.8) }
#end
// water slide
#declare FLUME = texture { pigment { color rgb <1.0, 0.82, 0.12> } finish { diffuse 0.6 specular 0.7 roughness 0.01 } }
#declare FL = spline { cubic_spline -0.35, <4.6, 6.0, 8.0>, 0, <4.8, 4.6, 9.0>, 0.35, <5.6, 3.0, 10.4>, 0.65, <5.7, 1.4, 12.0>, 0.9, <5.7, 0.6, 13.4>, 1.3, <5.7, 0.6, 16> }
union {
  #for (k, 0, 47)
    #local a = FL(k * 0.0185); #local b = FL((k + 1) * 0.0185);
    #if (b.z < 12.1) cylinder { a, b + (b - a) * 0.12, 0.5 open } #else cylinder { a, b + (b - a) * 0.12, 0.5 open clipped_by { plane { -y, -0.62 } } } #end
  #end
  texture { FLUME }
}
box { <5.0, 0, 14.2>, <6.4, 1.3, 14.3> TGlow(rgb <1, 1, 0.92>, 2.2) }
light_source { <5.7, 0.8, 13.6> color rgb <1, 1, 0.9> * 0.5 fade_distance 1.2 fade_power 2 }
#include "p_head.inc"
#include "p_lifebuoy.inc"
#include "p_rubber_duck_toy.inc"
#include "p_plastic_monobloc_chair_01.inc"
// giant head in the lane pool
object { P_head scale 6 rotate y*-90 translate <-6.4, -1.25, 4.1> texture { pigment { color rgb <0.93, 0.95, 0.95> } finish { diffuse 0.8 specular 0.3 } } }
object { P_lifebuoy rotate y*-90 translate <3.2, 1.0, 10.8> }
object { P_rubber_duck_toy rotate y*200 translate <0.9, -0.05, 5.6> }
object { P_plastic_monobloc_chair_01 rotate y*180 translate <2.3, -0.2, 9.3> }
object { P_plastic_monobloc_chair_01 rotate y*180 translate <0, -0.2, -1.1> }
// the sign on the west wall of Hall B
box { <3.11, 1.6, 11.6>, <3.12, 2.1, 12.6>
  texture { pigment { image_map { png "sign_pool.png" once } scale <1.0, 0.5, 1> rotate y*-90 translate <3.12, 1.6, 11.6> } finish { diffuse 0.85 ambient 0.4 } } }

fog { fog_type 1 distance 40 color rgb <0.9, 0.97, 0.98> }
