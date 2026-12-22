// The shed
// SHED_DOOR (0,-2.2) facing the car, SHED_SIDE (-1.7,2.0) by the driver's door
// ANOM "quake": lit from inside the car. PHASE "day": last morning.
#include "na_common.inc"

#declare DAY = Ph("day");
#declare QUAKE = An("quake");
#declare CRACK = DAY;
#include "panther.inc"

#declare PLANK = texture { pigment { gradient x color_map { [0 rgb <0.22, 0.16, 0.11>] [0.92 rgb <0.3, 0.22, 0.15>] [0.95 rgb <0.08, 0.06, 0.04>] [1 rgb <0.08, 0.06, 0.04>] } scale 0.18 }
  finish { diffuse 0.7 } }
#declare PLANK_Z = texture { PLANK rotate y*90 }

#if (DAY)
  light_source { <0, 6, -14> color rgb <1.0, 0.94, 0.82> * 2.0 }
  light_source { <0, 2.5, 1> color rgb <0.6, 0.62, 0.7> * 0.5 shadowless }
  sky_sphere { pigment { gradient y color_map { [0 rgb <0.8, 0.85, 0.9>] [1 rgb <0.45, 0.6, 0.85>] } } }
#else
  #if (!QUAKE)
  // strip light
  light_source { <0.6, 2.7, 1.2> color rgb <0.78, 0.9, 0.86> * 0.95 fade_distance 3.4 fade_power 2 }
  light_source { <0.0, 2.6, -2.0> color rgb <0.78, 0.9, 0.86> * 0.3 fade_distance 3.0 fade_power 2 shadowless }
  box { <0.2, 2.78, 0.6>, <1.0, 2.82, 0.66> TGlow(rgb <0.85, 1.0, 0.95>, 0.9) }
  // and a bare bulb over the shelves
  BareBulb(<-1.9, 2.3, 1.4>, rgb <1.0, 0.8, 0.55>, 0.6, 2.2)
  #else
  // ANOM "quake"
  box { <0.2, 2.78, 0.6>, <1.0, 2.82, 0.66> TCol(rgb 0.3, 0.5) }
  light_source { <0, 1.9, 1.8> color rgb <0.62, 0.22, 1.0> * 1.6 fade_distance 2.6 fade_power 2 }
  light_source { <0, 1.2, -1.6> color rgb <0.5, 0.15, 0.9> * 0.8 fade_distance 2.0 fade_power 2 }
  #end
  // the yard light through the doors
  light_source { <0, 3.0, -7> color rgb <1.0, 0.55, 0.2> * 0.8 }
  background { color rgb <0.02, 0.02, 0.04> }
#end
#default { finish { ambient rgb <0.03, 0.025, 0.04> } }

// floor, walls, roof
box { <-2.6, -0.1, -3.2>, <2.6, 0, 6.6> texture { pigment { granite color_map { [0 rgb 0.22] [1 rgb 0.3] } scale 0.4 } finish { diffuse 0.7 } } }
box { <-2.7, 0, -3.2>, <-2.6, 3.0, 6.6> texture { PLANK_Z } }
box { <2.6, 0, -3.2>, <2.7, 3.0, 6.6> texture { PLANK_Z } }
box { <-2.7, 0, 6.6>, <2.7, 3.0, 6.7> texture { PLANK } }
box { <-2.7, 3.0, -3.2>, <2.7, 3.1, 6.7> texture { PLANK_Z } }
#for (k, 0, 5) box { <-2.6, 2.8, -2.8 + k * 1.8>, <2.6, 2.92, -2.7 + k * 1.8> texture { PLANK } } #end
// the front wall with its doors open onto the yard
box { <-2.7, 0, -3.3>, <-1.4, 3.0, -3.2> texture { PLANK } }
box { <1.4, 0, -3.3>, <2.7, 3.0, -3.2> texture { PLANK } }
box { <-1.4, 2.4, -3.3>, <1.4, 3.0, -3.2> texture { PLANK } }
object { box { <0, 0, -0.02>, <1.35, 2.38, 0.02> texture { PLANK } } rotate y*70 translate <-1.4, 0, -3.25> }
object { box { <-1.35, 0, -0.02>, <0, 2.38, 0.02> texture { PLANK } } rotate y*-70 translate <1.4, 0, -3.25> }
// the yard, the back of the flats
box { <-40, -0.2, -40>, <40, -0.1, -3.3> texture { pigment { color rgb <0.16, 0.15, 0.14> } finish { diffuse 0.6 } } }
#if (!DAY)
  union {
    box { <-12, 0, -22>, <12, 14, -20> TCol(rgb <0.1, 0.09, 0.1>, 0.6) }
    #for (k, 0, 23)
      #if (mod(k * 7, 5) != 1 & k != 9)
        box { <-10 + mod(k, 8) * 2.6, 2 + int(k / 8) * 3.6, -20.01>, <-9.2 + mod(k, 8) * 2.6, 3.1 + int(k / 8) * 3.6, -19.99>
          TGlow(rgb <1.0, 0.72, 0.4> * (0.4 + 0.6 * mod(k * 13, 7) / 7), 1) }
      #end
    #end
  }
#end

// the car, nose towards the doors (car_in.inc builds its own, from the inside)
#ifndef (NO_CAR) #declare NO_CAR = 0; #end
#if (!NO_CAR)
object { PantherDeVille translate <0, 0, -0.6> }
#end

// the bench on the east wall, with the thermometer and a calendar
union {
  box { <1.9, 0.85, -2.6>, <2.6, 0.92, 0.4> texture { PLANK } }
  box { <1.95, 0, -2.55>, <2.0, 0.85, -2.5> texture { PLANK } }
  box { <1.95, 0, 0.3>, <2.0, 0.85, 0.35> texture { PLANK } }
  box { <2.59, 1.3, -2.9>, <2.6, 1.7, -2.8> TCol(rgb 0.9, 0.7) }
  cylinder { <2.585, 1.33, -2.85>, <2.585, 1.67, -2.85>, 0.006 pigment { color rgb <0.8, 0.05, 0.05> } }
  box { <2.59, 1.4, -0.9>, <2.6, 1.95, -0.4> TCol(rgb <0.92, 0.9, 0.85>, 0.7) }
  box { <2.585, 1.85, -0.88>, <2.59, 1.93, -0.42> TCol(rgb <0.7, 0.15, 0.1>, 0.7) }
  #for (k, 0, 27) box { <2.585, 1.45 + int(k / 7) * 0.09, -0.86 + mod(k, 7) * 0.065>, <2.586, 1.49 + int(k / 7) * 0.09, -0.83 + mod(k, 7) * 0.065> TCol(rgb 0.4, 0.7) } #end
}
// shelves on the west wall: tins, a jerrycan, the empty hook
union {
  box { <-2.6, 1.2, -2.8>, <-2.25, 1.24, 0.2> texture { PLANK } }
  box { <-2.6, 1.8, -2.8>, <-2.25, 1.84, 0.2> texture { PLANK } }
  #for (k, 0, 6)
    cylinder { <-2.42, 1.24, -2.6 + k * 0.4>, <-2.42, 1.24 + 0.12 + mod(k, 3) * 0.05, -2.6 + k * 0.4>, 0.07 + mod(k, 2) * 0.02
      TCol(rgb <0.3 + mod(k, 3) * 0.2, 0.25, 0.15 + mod(k, 2) * 0.2>, 0.6) }
  #end
  cylinder { <-2.6, 1.65, -2.95>, <-2.5, 1.68, -2.95>, 0.012 TCol(rgb 0.5, 0.6) }
}
#include "p_bench_vice_01.inc"
#include "p_metal_toolbox.inc"
#include "p_metal_jerrycan.inc"
#include "p_old_tyre.inc"
#include "p_vintage_suitcase.inc"
#include "p_rubber_boots.inc"
object { P_metal_toolbox rotate y*80 translate <2.28, 0.92, -1.5> }
object { P_bench_vice_01 rotate y*90 translate <2.2, 0.92, -0.4> }
object { P_metal_jerrycan rotate y*-90 translate <-2.4, 0, -1.3> }
object { P_metal_jerrycan rotate y*-70 translate <-2.36, 0, -1.75> }
object { P_old_tyre rotate x*8 rotate y*-90 translate <-2.44, 0, -0.55> }
object { P_vintage_suitcase rotate y*90 translate <2.3, 0, -1.4> }
object { P_rubber_boots scale 0.8 rotate y*-90 translate <-2.35, 0, -2.6> }
// the inside of the planks frosts over by the car's side
#if (!DAY)
  box { <-2.599, 0.0, 0.5>, <-2.598, 2.8, 4.5> texture { pigment { granite turbulence 0.4 color_map { [0 rgbt <0.86, 0.92, 1.0, 0.45>] [0.18 rgbt <0.86, 0.92, 1.0, 0.8>] [0.3 rgbt 1] [1 rgbt 1] } scale 0.06 } finish { diffuse 0.9 specular 0.3 } } }
#end
