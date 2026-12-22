// Kasumi-cho. Nothing is built more than about 10 m out; the fog covers it.
// CI1 (0,0) crossing  CI2 (0,5) junction  CI3 (5,5) flyover and car
// CI4 (-5,5) alley  CI5 (0,10) station  CI6 (5,10) noodle stall
#include "na_common.inc"

#default { finish { ambient rgb <0.04, 0.035, 0.05> } }
background { color rgb <0.045, 0.035, 0.075> }

#declare ASPHALT = texture { pigment { granite color_map { [0 rgb 0.05] [1 rgb 0.1] } scale 0.3 }
  normal { bumps 0.15 scale 0.05 } finish { diffuse 0.55 specular 0.6 roughness 0.01 reflection { 0.12, 0.6 } } }
#declare PAVE = texture { pigment { checker color rgb 0.16 color rgb 0.19 scale 0.5 } finish { diffuse 0.5 reflection 0.12 specular 0.4 } }
#declare CONC = texture { pigment { granite color_map { [0 rgb 0.22] [1 rgb 0.3] } scale 0.6 } finish { diffuse 0.65 } }
#macro Neon(p0, p1, c) cylinder { p0, p1, 0.03 TGlow(c, 2.2) } #end
#macro Sign(p, w, h, fname, c, ry)
  union {
    box { <0, 0, 0>, <w, h, 0.05> TCol(rgb 0.05, 0.4) }
    box { <0.03, 0.03, -0.001>, <w - 0.03, h - 0.03, 0.0>
      texture { pigment { image_map { png fname once } scale <w - 0.06, h - 0.06, 1> translate <0.03, 0.03, 0> }
        finish { diffuse 0 ambient 0 emission 2.6 } } }
    light_source { <w / 2, h / 2, -0.5> color c * 2.2 fade_distance 1.1 fade_power 2 }
    rotate y*ry translate p
  }
#end

// ground: roads through the junctions, pavements along the buildings
plane { y, 0 texture { ASPHALT } }
box { <-1.2, -0.01, -40>, <1.2, 0.002, 40> texture { pigment { gradient z color_map { [0 rgb 0.75] [0.5 rgb 0.75] [0.5 rgbt 1] [1 rgbt 1] } scale 2 } finish { diffuse 0.6 } } clipped_by { box { <-0.06, -1, -40>, <0.06, 1, 40> } } }
// zebra crossing south of CI1
#for (k, 0, 6) box { <-2.2 + k * 0.65, 0, -1.6>, <-1.9 + k * 0.65, 0.004, -0.8> TCol(rgb 0.85, 0.7) } #end

// buildings
#macro Block(x0, z0, x1, z1, h, sd)
  box { <x0, 0, z0>, <x1, h, z1> texture { CONC } }
  #for (k, 0, 30)
    #local wx = x0 + 0.3 + mod(k * 7 + sd, 9) / 9 * (x1 - x0 - 0.6);
    #local wy = 2.4 + mod(k * 5 + sd, 7) * 1.4;
    #if (mod(k + sd, 3) != 0)
      box { <wx, wy, z0 - 0.01>, <wx + 0.35, wy + 0.5, z1 + 0.01> TGlow(rgb <0.9, 0.85, 0.7> * (0.3 + mod(k * 3, 5) * 0.12), 1) }
      box { <x0 - 0.01, wy, z0 + 0.3 + mod(k * 3 + sd, 7) / 7 * (z1 - z0 - 0.6)>, <x1 + 0.01, wy + 0.5, z0 + 0.65 + mod(k * 3 + sd, 7) / 7 * (z1 - z0 - 0.6)>
        TGlow(rgb <0.6, 0.8, 0.9> * (0.25 + mod(k, 4) * 0.1), 1) }
    #end
  #end
#end
Block(-12, -9, -2.2, 2.6, 14, 1)
Block(2.2, -9, 12, 2.6, 18, 4)
Block(-12, 7.4, -6.2, 18, 16, 7)
Block(-3.8, 7.4, -2.2, 18, 12, 2)
Block(2.2, 16.2, 12, 24, 20, 5)
Block(9.6, 12.4, 12, 16.2, 9, 6)
Block(-12, 2.6, -6.6, 3.8, 6, 3)
// pavements
box { <-2.2, 0, -9>, <-1.4, 0.12, 2.6> texture { PAVE } }
box { <1.4, 0, -9>, <2.2, 0.12, 2.6> texture { PAVE } }

// CI1: signals and a vending machine
union {
  cylinder { <1.6, 0, 0.4>, <1.6, 2.6, 0.4>, 0.04 TCol(rgb 0.3, 0.5) }
  box { <1.5, 2.1, 0.32>, <1.7, 2.55, 0.36> TCol(rgb 0.08, 0.4) }
  box { <1.53, 2.16, 0.315>, <1.67, 2.3, 0.32> TGlow(rgb <0.2, 1.0, 0.5>, 2) }
}
union {
  box { <1.75, 0.12, -1.0>, <2.2, 1.95, -0.2> TCol(rgb 0.85, 0.7) }
  box { <1.749, 0.9, -0.95>, <1.75, 1.85, -0.25> TGlow(rgb <0.85, 0.95, 1.0>, 1.4) }
  #for (k, 0, 11) box { <1.745, 0.95 + int(k / 4) * 0.3, -0.92 + mod(k, 4) * 0.16>, <1.748, 1.15 + int(k / 4) * 0.3, -0.82 + mod(k, 4) * 0.16> TCol(rgb <0.9, 0.2 + mod(k, 3) * 0.3, 0.3>, 0.7) } #end
  light_source { <1.3, 1.3, -0.6> color rgb <0.8, 0.9, 1.0> * 0.6 fade_distance 1.0 fade_power 2 }
}

// CI3: the flyover, its pillars, the car underneath
box { <2.5, 4.2, -4>, <12, 5.0, 14> texture { CONC } }
cylinder { <4.0, 0, 3.2>, <4.0, 4.2, 3.2>, 0.45 texture { CONC } }
cylinder { <4.0, 0, 8.2>, <4.0, 4.2, 8.2>, 0.45 texture { CONC } }
light_source { <6, 3.9, 5> color rgb <1.0, 0.6, 0.25> * 0.9 fade_distance 2 fade_power 2 }
box { <5.6, 4.1, 4.9>, <6.4, 4.2, 5.1> TGlow(rgb <1, 0.65, 0.3>, 1.6) }
#declare QUAKE = 0;
#declare CRACK = 0;
#include "panther.inc"
object { PantherDeVille rotate y*90 translate <6.2, 0, 5.2> }

// CI4: the alley, narrow, yellow light at the end, a door with no handle
box { <-7.8, 0, 3.8>, <-6.6, 12, 4.0> texture { CONC } }
box { <-7.8, 0, 6.2>, <-6.6, 12, 7.4> texture { CONC } }
box { <-9.8, 0, 3.8>, <-9.6, 6, 7.4> texture { CONC } }
box { <-9.61, 0, 4.7>, <-9.6, 2.1, 5.6> TCol(rgb <0.55, 0.5, 0.3>, 0.6) }
box { <-9.6, 0.02, 4.7>, <-9.5, 2.1, 4.75> TGlow(rgb <1.0, 0.92, 0.45>, 1.6) }
light_source { <-9.3, 1.0, 4.9> color rgb <1.0, 0.9, 0.4> * 0.6 fade_distance 1.3 fade_power 2 }
#for (k, 0, 4) cylinder { <-6.5, 3.0 + k * 0.6, 5.2>, <-9.6, 2.6 + k * 0.7, 5.6>, 0.012 TCol(rgb 0.05, 0.4) } #end
Sign(<-6.62, 2.6, 4.1>, 0.5, 1.6, "neon_v1.png", rgb <1.0, 0.3, 0.6>, -90)

// CI5: the station entrance, steps going down under a canopy
box { <-1.6, 3.0, 11.6>, <1.6, 3.2, 14> texture { CONC } }
#for (s, 0, 8) box { <-1.2, -0.18 * (s + 1), 12.2 + s * 0.3>, <1.2, -0.18 * s, 12.5 + s * 0.3> texture { pigment { color rgb <0.36, 0.44, 0.38> } finish { diffuse 0.7 } } } #end
box { <-1.4, -2, 12.2>, <-1.2, 1.0, 15> texture { CONC } }
box { <1.2, -2, 12.2>, <1.4, 1.0, 15> texture { CONC } }
light_source { <0, 2.6, 12.6> color rgb <0.8, 1.0, 0.9> * 0.6 fade_distance 1.8 fade_power 2 }
box { <-1.0, 2.95, 12.4>, <1.0, 3.0, 12.6> TGlow(rgb <0.8, 1.0, 0.9>, 1.6) }
Sign(<-1.0, 2.2, 11.55>, 2.0, 0.6, "neon_station.png", rgb <0.3, 0.9, 1.0>, 0)
// the timetable on a post west of CI5
box { <-1.9, 0.9, 9.8>, <-1.85, 1.8, 10.4> TGlow(rgb <0.9, 0.95, 0.85>, 0.8) }

// CI6: noodle stall
union {
  box { <6.2, 0, 11.4>, <8.2, 1.0, 12.2> TCol(rgb <0.45, 0.2, 0.12>, 0.6) }
  box { <6.1, 2.0, 11.0>, <8.3, 2.1, 12.4> TCol(rgb <0.7, 0.12, 0.08>, 0.6) }
  #for (k, 0, 4) box { <6.2 + k * 0.42, 1.55, 10.98>, <6.55 + k * 0.42, 2.0, 11.0> TCol(rgb <0.9, 0.85, 0.75>, 0.7) } #end
  sphere { <7.2, 1.7, 11.1>, 0.18 scale <1, 1.3, 1> TGlow(rgb <1.0, 0.35, 0.15>, 1.6) }
  light_source { <7.2, 1.5, 10.8> color rgb <1.0, 0.45, 0.2> * 0.8 fade_distance 1.2 fade_power 2 }
  sphere { <7.2, 1.25, 11.8>, 0.35 hollow texture { pigment { color rgbt 1 } } interior { media { scattering { 1, rgb 0.8 } density { spherical color_map { [0 rgb 0] [1 rgb 1] } } } } }
}
Sign(<9.0, 3.4, 12.38>, 0.6, 2.2, "neon_v2.png", rgb <0.4, 1.0, 0.6>, 0)
Sign(<2.25, 2.9, -2.0>, 0.5, 1.8, "neon_v3.png", rgb <1.0, 0.55, 0.15>, 90)
// the mall across the road, north of CI6: glass doors, all lit
box { <3.5, 0, 16.0>, <9.5, 7.0, 16.2> TCol(rgb 0.2, 0.5) }
box { <5.0, 0.12, 15.98>, <8.0, 2.8, 16.0> TGlow(rgb <0.95, 0.92, 0.8>, 1.3) }
Sign(<5.0, 3.2, 15.95>, 3.0, 0.7, "neon_mall.png", rgb <0.9, 0.9, 1.0>, 0)

// neon tubes
Neon(<-2.19, 3.4, -8>, <-2.19, 3.4, 2.5>, rgb <1.0, 0.12, 0.5>)
Neon(<2.19, 4.3, -8>, <2.19, 4.3, 2.5>, rgb <0.1, 0.85, 1.0>)
Neon(<-2.19, 2.7, 7.6>, <-2.19, 2.7, 17>, rgb <0.1, 0.85, 1.0>)
Neon(<2.52, 4.2, -4>, <2.52, 4.2, 14>, rgb <1.0, 0.12, 0.5>)
Neon(<-6.19, 1.0, 7.38>, <-6.19, 7.0, 7.38>, rgb <0.5, 0.2, 1.0>)
Neon(<-3.82, 0.4, 7.38>, <-3.82, 6.0, 7.38>, rgb <1.0, 0.12, 0.5>)
#macro Wash(p, c, pw) light_source { p color c * pw fade_distance 1.6 fade_power 2 shadowless } #end
Wash(<-1.6, 3.2, -4>, rgb <1.0, 0.12, 0.5>, 1.5) Wash(<-1.6, 3.2, 0.8>, rgb <1.0, 0.12, 0.5>, 1.5)
Wash(<1.6, 4.0, -4>, rgb <0.1, 0.85, 1.0>, 1.4) Wash(<1.6, 4.0, 1.0>, rgb <0.1, 0.85, 1.0>, 1.4)
Wash(<-1.7, 2.5, 9>, rgb <0.1, 0.85, 1.0>, 1.5) Wash(<-1.7, 2.5, 13>, rgb <0.1, 0.85, 1.0>, 1.2)
Wash(<-5.2, 3.0, 6.6>, rgb <0.5, 0.2, 1.0>, 1.6) Wash(<3.4, 3.8, 9>, rgb <1.0, 0.12, 0.5>, 1.2) Wash(<8.5, 2.5, 8>, rgb <0.15, 0.5, 1.0>, 1.6)
Wash(<5, 1.8, 0.8>, rgb <0.2, 1.0, 0.6>, 1.0) Wash(<6.5, 2.0, 15.4>, rgb <1.0, 0.95, 0.8>, 1.6)
// shutters and doors
#for (k, 0, 3)
  box { <-2.21, 0.12, -7.5 + k * 2.6>, <-2.195, 2.5, -5.9 + k * 2.6> texture { pigment { gradient y color_map { [0 rgb 0.34] [0.5 rgb 0.4] [0.5 rgb 0.2] [1 rgb 0.2] } scale 0.12 } finish { diffuse 0.7 specular 0.4 } } }
  box { <2.195, 0.12, -8.2 + k * 2.6>, <2.21, 2.3, -7.0 + k * 2.6> TCol(rgb <0.3 - k * 0.05, 0.2, 0.22 + k * 0.05>, 0.7) }
#end
Sign(<-2.25, 2.0, 0.4>, 0.5, 1.6, "neon_v3.png", rgb <1.0, 0.55, 0.15>, -90)
Sign(<4.6, 1.5, 2.55>, 1.6, 0.5, "neon_station.png", rgb <0.3, 0.9, 1.0>, 180)
Sign(<-4.8, 1.6, 7.35>, 0.4, 1.4, "neon_v2.png", rgb <0.4, 1.0, 0.6>, 0)

#include "p_korean_public_payphone_01.inc"
#include "p_trashbag.inc"
#include "p_exterior_aircon_unit.inc"
#include "p_concrete_road_barrier.inc"
#include "p_utility_box_01.inc"
#include "p_fire_hydrant.inc"
#include "p_plastic_monobloc_chair_01.inc"
#include "p_metal_trash_can.inc"
// street furniture
object { P_korean_public_payphone_01 rotate y*-90 translate <-2.03, 1.05, 2.0> }
light_source { <-1.5, 2.1, 2.0> color rgb <0.8, 0.95, 1.0> * 0.7 fade_distance 0.8 fade_power 2 }
object { P_trashbag translate <-1.85, 0.12, -2.5> } object { P_trashbag rotate y*110 translate <-1.8, 0.12, -3.1> }
object { P_utility_box_01 rotate y*-90 translate <-1.95, 0.12, -1.6> }
object { P_fire_hydrant scale 0.8 translate <1.75, 0.12, 1.7> }
object { P_concrete_road_barrier rotate y*82 translate <3.5, 0, 6.6> } object { P_concrete_road_barrier rotate y*97 translate <3.6, 0, 8.4> }
object { P_exterior_aircon_unit scale 0.6 translate <-7.2, 2.2, 6.05> } object { P_exterior_aircon_unit scale 0.6 rotate y*180 translate <-7.2, 3.1, 4.15> }
object { P_metal_trash_can scale 0.9 translate <-7.6, 0, 4.4> } object { P_trashbag rotate y*40 translate <-8.6, 0, 4.4> }
object { P_plastic_monobloc_chair_01 rotate y*185 translate <6.7, 0, 10.75> } object { P_plastic_monobloc_chair_01 rotate y*160 translate <7.8, 0, 10.7> }

// overhead wires everywhere
#for (k, 0, 8) cylinder { <-2.2, 5.5 + mod(k, 3) * 0.3, -6 + k * 3>, <2.2, 5.2 + mod(k * 2, 3) * 0.3, -5 + k * 3>, 0.01 TCol(rgb 0.02, 0.4) } #end

// streetlamps, sodium
#macro StreetLamp(p)
  cylinder { p, p + y * 4.4, 0.05 TCol(rgb 0.25, 0.5) }
  sphere { p + <0, 4.4, 0>, 0.12 TGlow(rgb <1.0, 0.7, 0.3>, 2.0) }
  light_source { p + <0, 4.2, 0> color rgb <1.0, 0.65, 0.25> * 0.9 fade_distance 3 fade_power 2 }
#end
StreetLamp(<-1.9, 0, 1.0>) StreetLamp(<1.9, 0, 6.0>) StreetLamp(<-1.9, 0, 11.0>)

// fog
fog { fog_type 2 distance 11 color rgb <0.055, 0.075, 0.11> fog_offset 0 fog_alt 3 turbulence 0.3 }
fog { fog_type 1 distance 12 color rgb <0.045, 0.035, 0.075> }
