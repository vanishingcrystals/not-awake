// Stairwell landing, used for every floor.
// down flight north, up flight south, Flat B east, window and floor number west
// ANOM picks what is different.
#include "na_common.inc"

#declare PAINT_LO = texture { pigment { color rgb <0.36, 0.44, 0.38> } finish { diffuse 0.7 specular 0.25 roughness 0.04 } }
#declare PAINT_HI = texture { pigment { color rgb <0.80, 0.76, 0.64> } finish { diffuse 0.75 } }
#declare LINO = TImgY("lino_speck.png", 0.5, 0.5, 0.7)
#declare RISE = 0.17;
#declare TREAD = 0.28;

#if (!An("light"))
  light_source { <0, 2.45, 0> color rgb <1.0, 0.86, 0.62> * 1.3 fade_distance 2.4 fade_power 2 }
  sphere { <0, 2.5, 0>, 0.06 TGlow(rgb <1, 0.9, 0.7>, 1.5) no_shadow }
#else
  sphere { <0, 2.5, 0>, 0.06 TCol(rgb 0.2, 0.4) }
#end
// the bulb on the next landing down and the one above
light_source { <0, 2.45 - 10 * RISE, 5.0> color rgb <1.0, 0.84, 0.6> * 0.5 fade_distance 1.8 fade_power 2 }
light_source { <0, 2.45 + 10 * RISE, -5.0> color rgb <1.0, 0.84, 0.6> * 0.45 fade_distance 1.8 fade_power 2 }
#default { finish { ambient rgb <0.05, 0.055, 0.06> } }
cylinder { <0, 2.6, 0>, <0, 2.52, 0>, 0.07 TCol(rgb 0.15, 0.4) no_shadow }
// the cage round the bulb
#for (k, 0, 5) torus { 0.075, 0.003 rotate z*90 rotate y*(k * 30) translate <0, 2.5, 0> TCol(rgb 0.1, 0.4) no_shadow } #end

// two-tone wall: gloss green to dado height, cream above
#macro Walls(x0, x1, z0, z1, ybase)
  box { <x0, ybase - 2, z0>, <x1, ybase + 1.1, z1> texture { PAINT_LO } }
  box { <x0, ybase + 1.1, z0>, <x1, max(ybase + 3.2, 2.7), z1> texture { PAINT_HI } }
  box { <x0, ybase + 1.08, z0>, <x1, ybase + 1.12, z1> TCol(rgb <0.25, 0.3, 0.26>, 0.6) }
#end

// landing
box { <-1.3, -0.1, -1.2>, <1.3, 0, 1.2> texture { LINO } }
box { <-1.3, 2.6, -6>, <1.3, 2.7, 6> TCol(rgb <0.72, 0.7, 0.62>, 0.6) }
// the west wall has the window in it
difference {
  union { Walls(-1.4, -1.3, -1.2, 1.2, 0) }
  box { <-1.5, 1.26, -0.69>, <-1.2, 2.14, 0.09> texture { PAINT_HI } }
}
Walls(1.3, 1.4, -1.2, 1.2, 0)
// the flights' side walls
Walls(-0.95, -0.85, 1.2, 6.5, -1.7)
Walls(0.85, 0.95, 1.2, 6.5, -1.7)
Walls(-0.95, -0.85, -6.5, -1.2, 1.7)
Walls(0.85, 0.95, -6.5, -1.2, 1.7)
// the corners where the landing meets the flights (dado continued round them)
#macro Corner(xa, xb, za, zb)
  box { <xa, -1, za>, <xb, 1.1, zb> texture { PAINT_LO } }
  box { <xa, 1.1, za>, <xb, 4, zb> texture { PAINT_HI } }
  box { <xa, 1.08, za - 0.002>, <xb, 1.12, zb + 0.002> TCol(rgb <0.25, 0.3, 0.26>, 0.6) }
#end
Corner(-1.29, -0.951, 1.21, 1.3)
Corner(0.951, 1.29, 1.21, 1.3)
Corner(-1.29, -0.951, -1.3, -1.21)
Corner(0.951, 1.29, -1.3, -1.21)

// down flight (north)
#declare RISER = texture { pigment { color rgb <0.26, 0.29, 0.26> } finish { diffuse 0.7 } }
#for (s, 0, 9)
  box { <-0.84, -(s + 1) * RISE, 1.2 + s * TREAD>, <0.84, -s * RISE - 0.01, 1.2 + (s + 1) * TREAD> texture { RISER } }
  box { <-0.84, -s * RISE - 0.01, 1.2 + s * TREAD>, <0.84, -s * RISE, 1.2 + (s + 1) * TREAD> texture { LINO } }
  box { <-0.84, -s * RISE - 0.012, 1.2 + s * TREAD>, <0.84, -s * RISE + 0.003, 1.225 + s * TREAD> TCol(rgb <0.6, 0.55, 0.3>, 0.6) }
#end
box { <-0.95, -1.8, 4.0>, <0.95, -1.7, 5.3> texture { LINO } }
Walls(-0.95, 0.95, 5.3, 5.4, -1.7)
// the soffit of the flight above, sloping down over your head
box { <-0.95, 0, 0>, <0.95, 0.12, 4.4> rotate x*-31 translate <0, 2.6, 1.2> TCol(rgb <0.7, 0.68, 0.6>, 0.6) }

// up flight (south)
#for (s, 0, 9)
  box { <-0.84, 0, -1.2 - s * TREAD>, <0.84, (s + 1) * RISE - 0.01, -1.2 - (s + 1) * TREAD> texture { RISER } }
  box { <-0.84, (s + 1) * RISE - 0.01, -1.2 - s * TREAD>, <0.84, (s + 1) * RISE, -1.2 - (s + 1) * TREAD> texture { LINO } }
  box { <-0.84, (s + 1) * RISE - 0.012, -1.2 - s * TREAD>, <0.84, (s + 1) * RISE + 0.003, -1.225 - s * TREAD> TCol(rgb <0.6, 0.55, 0.3>, 0.6) }
#end
box { <-0.95, 1.6, -4.0>, <0.95, 1.7, -5.3> texture { LINO } }
Walls(-0.95, 0.95, -5.4, -5.3, 1.7)

// handrails
#macro Rail(rx, extra)
  cylinder { <rx, 0.9 - 0 * RISE, 1.2>, <rx, 0.9 - 10 * RISE, 4.0>, 0.025 TCol(rgb <0.36, 0.2, 0.12>, 0.6) }
  cylinder { <rx, 0.9, -1.2>, <rx, 0.9 + 10 * RISE, -4.0>, 0.025 TCol(rgb <0.36, 0.2, 0.12>, 0.6) }
  #if (extra)
    cylinder { <rx, 0.6, 1.2>, <rx, 0.6 - 10 * RISE, 4.0>, 0.025 TCol(rgb <0.36, 0.2, 0.12>, 0.6) }
  #end
#end
Rail(0.8, An("extra_rail"))
Rail(-0.8, 0)

// east wall: Flat B
union {
  box { <1.29, 0, -0.45>, <1.3, 2.05, 0.45> TCol(rgb <0.42, 0.18, 0.14>, 0.6) }
  box { <1.27, 0.9, 0.3>, <1.29, 1.0, 0.34> TCol(rgb <0.8, 0.7, 0.3>, 0.9) }
  box { <1.27, 1.5, -0.06>, <1.29, 1.62, 0.06> TCol(rgb <0.85, 0.8, 0.6>, 0.8) }
  #if (An("eye"))
    sphere { <1.285, 1.55, 0>, 0.012 TGlow(rgb <1, 0.95, 0.85>, 2) }
  #else
    sphere { <1.285, 1.55, 0>, 0.012 TCol(rgb 0.05, 0.4) }
  #end
}
#if (An("door_open"))
  box { <1.29, -0.1, -0.45>, <1.31, 2.06, 0.45> pigment { color rgb 0 } }
  object { Door(0.9, 2.05, 55, rgb <0.42, 0.18, 0.14>) rotate y*-90 translate <1.3, 0, -0.45> }
  light_source { <1.8, 1.0, 0> color rgb <0.5, 0.65, 1.0> * 0.8 fade_distance 1 fade_power 2 }
#end
// doormat
box { <0.75, 0, -0.4>, <1.25, 0.012, 0.4> TCol(rgb <0.4, 0.3, 0.2>, 0.6) }

// west wall: window and floor number panel (the number is painted by the game)
difference {
  box { <-1.31, 1.2, -0.75>, <-1.29, 2.2, 0.15> }
  box { <-1.4, 1.26, -0.69>, <-1.2, 2.14, 0.09> }
  TCol(rgb <0.85, 0.85, 0.8>, 0.6)
}
#if (An("window_day"))
  box { <-1.6, 1.26, -0.69>, <-1.5, 2.14, 0.09> TGlow(rgb <0.7, 0.84, 1.0>, 0.9) }
  light_source { <-1.25, 1.7, -0.3> color rgb <0.8, 0.9, 1.0> * 0.6 fade_distance 1.2 fade_power 2 }
#else
  // view from the window
  box { <-1.6, 1.0, -1.0>, <-1.5, 2.4, 0.4> TGlow(rgb <0.012, 0.016, 0.045>, 1) }
  #for (k, 0, 11) #if (mod(k * 5, 7) != 2)
    box { <-1.499, 1.62 + int(k / 4) * 0.13, -0.62 + mod(k, 4) * 0.17>, <-1.498, 1.68 + int(k / 4) * 0.13, -0.56 + mod(k, 4) * 0.17> TGlow(rgb <1, 0.62 + mod(k, 3) * 0.12, 0.25 + mod(k, 4) * 0.12> * (0.5 + mod(k, 3) * 0.25), 1) }
  #end #end
  box { <-1.35, 1.69, -0.69>, <-1.32, 1.71, 0.09> TCol(rgb <0.85, 0.85, 0.8>, 0.6) }
#end
box { <-1.295, 1.35, 0.25>, <-1.29, 1.95, 0.85> TCol(rgb <0.78, 0.74, 0.62>, 0.75) }

// ANOM objects
#if (An("drawing"))
  box { <1.289, 1.2, 0.55>, <1.29, 1.5, 0.95>
    texture { pigment { image_map { png "drawing_car.png" once } scale <0.4, 0.3, 1> rotate y*90 translate <1.29, 1.2, 0.95> } finish { diffuse 0.8 } } }
#end
#if (An("shoes"))
  union {
    sphere { 0, 0.06 scale <0.5, 0.35, 1.0> translate <-0.35, 0.03, 0.55> }
    sphere { 0, 0.06 scale <0.5, 0.35, 1.0> translate <-0.2, 0.03, 0.58> }
    TCol(rgb <0.8, 0.08, 0.08>, 0.8)
  }
#end
#if (An("water"))
  #for (k, 0, 6)
    sphere { 0, 0.05 scale <0.6, 0.02, 1.3> translate <0.25 * (mod(k, 2) * 2 - 1) * 0.6, 0.005, -1.0 + k * 0.32>
      texture { pigment { color rgb 0.02 } finish { reflection 0.6 specular 0.8 } } }
  #end
#end
#if (An("balloon"))
  sphere { <0.3, 1.45, 2.4>, 0.16 scale <1, 1.15, 1> texture { pigment { color rgb <0.9, 0.05, 0.08> } finish { diffuse 0.6 specular 0.6 roughness 0.02 } } }
  cylinder { <0.3, 1.27, 2.4>, <0.3, -0.2, 2.5>, 0.002 TCol(rgb 0.9, 0.5) }
#end
#if (An("rabbit"))
  union {
    sphere { 0, 0.09 scale <1, 0.9, 0.8> translate <-0.45, 0.09, 0.9> }
    sphere { 0, 0.06 translate <-0.45, 0.22, 0.92> }
    sphere { 0, 0.025 scale <0.6, 2.4, 0.5> translate <-0.48, 0.33, 0.92> }
    sphere { 0, 0.025 scale <0.6, 2.4, 0.5> translate <-0.42, 0.33, 0.92> }
    TCol(rgb <0.95, 0.75, 0.82>, 0.85)
  }
#end
