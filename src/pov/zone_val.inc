// The garden. Lawn x[-3,7] z[-3,7], nodes at (0,0) (4,0) (0,4) (4,4).
#include "na_common.inc"

#default { finish { ambient rgb <0.13, 0.09, 0.15> diffuse 0.8 } }

sky_sphere {
  pigment { gradient y
    color_map {
      [0.00 rgb <0.08, 0.05, 0.10>]
      [0.48 rgb <0.30, 0.14, 0.16>]
      [0.51 rgb <0.98, 0.56, 0.26>]      // the last of the sodium sun
      [0.56 rgb <0.80, 0.36, 0.44>]
      [0.70 rgb <0.34, 0.22, 0.48>]
      [1.00 rgb <0.08, 0.08, 0.24>]
    }
    scale 2 translate -y }
}
light_source { <-80, 38, 30> color rgb <1.0, 0.64, 0.36> * 1.45 }                  // low sun, west
light_source { <40, 60, -40> color rgb <0.36, 0.36, 0.66> * 0.85 shadowless }       // dusk sky fill

// lawn and hedges
box { <-3.2, -0.1, -3.2>, <7.2, 0, 7.2> TImgY("grass.png", 0.6, 0.6, 0.95) }
box { <-40, -0.12, -40>, <40, -0.1, 40> TCol(rgb <0.12, 0.16, 0.1>, 0.6) }
#declare T_HEDGE = TImg("hedge.png", 0.7, 0.7, 1.0)
#declare T_HEDGE_X = TImgX("hedge.png", 0.7, 0.7, 1.0)
box { <-3.2, 0, 6.6>, <7.2, 2.3, 7.2> texture { T_HEDGE } }                        // north
box { <-3.2, 0, -3.2>, <7.2, 2.3, -2.6> texture { T_HEDGE } }                      // south
box { <-3.2, 0, -3.2>, <-2.6, 2.3, 7.2> texture { T_HEDGE_X } }                    // west
box { <6.6, 0, -3.2>, <7.2, 2.3, -0.8> texture { T_HEDGE_X } }                     // east, with a gap
box { <6.6, 0, 0.8>, <7.2, 2.3, 7.2> texture { T_HEDGE_X } }
// west hedge
sphere { <-2.9, 2.6, 0>, 0.5 texture { T_HEDGE } }
cylinder { <-2.9, 2.3, 0>, <-2.9, 3.2, -0.6>, 0.32 texture { T_HEDGE } }

// fountain
union {
  difference {
    cylinder { <2, 0, 2>, <2, 0.45, 2>, 1.0 }
    cylinder { <2, 0.1, 2>, <2, 0.5, 2>, 0.85 }
  }
  cylinder { <2, 0, 2>, <2, 0.8, 2>, 0.16 }
  TCol(rgb <0.72, 0.68, 0.64>, 0.7)
}
cylinder { <2, 0.3, 2>, <2, 0.36, 2>, 0.85
  texture { pigment { color rgbt <0.2, 0.5, 0.6, 0.3> } finish { reflection 0.5 diffuse 0.2 } } }
// water column
cylinder { <2, 0.8, 2>, <2, 60, 2>, 0.13
  texture { pigment { gradient y color_map { [0 rgbt <0.7, 0.95, 1.0, 0.2>] [0.5 rgbt <0.5, 0.8, 0.95, 0.5>] [1 rgbt <0.7, 0.95, 1.0, 0.2>] } scale 0.6 }
            finish { diffuse 0 ambient 0 emission 1.3 } } }
#for (i, 0, 40)
  sphere { <2 + 0.18 * sin(i * 1.7), 1.0 + i * 0.55 + mod(i * 13, 7) * 0.05, 2 + 0.18 * cos(i * 2.3)>, 0.05 + mod(i, 3) * 0.015
    TGlow(rgb <0.8, 0.96, 1.0>, 1.2) }
#end
light_source { <2, 1.2, 2> color rgb <0.5, 0.85, 1.0> * 0.45 fade_distance 1.8 fade_power 2 shadowless }

// stair trees
#macro StairTree(p, nst, dflag)
  union {
    cylinder { <0, 0, 0>, <0, nst * 0.22 + 0.4, 0>, 0.12 TCol(rgb <0.42, 0.3, 0.22>, 0.7) }
    #for (s, 0, nst - 1)
      box { <0.1, -0.025, -0.14>, <0.85, 0.025, 0.14>
        rotate y * (s * 31) translate <0, (dflag ? nst * 0.22 - s * 0.22 : s * 0.22) + 0.2, 0>
        TCol(rgb <0.6, 0.44, 0.32>, 0.7) }
    #end
    sphere { <0, nst * 0.22 + 1.0, 0>, 1.05 scale <1, 0.8, 1> translate <0, 0.1, 0> texture { T_HEDGE } }
    translate p
  }
#end
StairTree(<6.0, 0, 0.2>, 12, 0)
StairTree(<6.0, 0, 5.4>, 10, 1)
StairTree(<-1.8, 0, 6.0>, 9, 0)

// the tall chair
#declare CS = 4.2;
union {
  box { <-0.22, 0.43, -0.22>, <0.22, 0.47, 0.22> }
  box { <-0.22, 0.47, 0.19>, <0.22, 0.95, 0.22> }
  #for (k, 0, 3) box { <-0.21 + mod(k, 2) * 0.39, 0, -0.21 + int(k / 2) * 0.39>, <-0.18 + mod(k, 2) * 0.39, 0.43, -0.18 + int(k / 2) * 0.39> } #end
  texture { pigment { color rgb <0.55, 0.32, 0.22> } finish { diffuse 0.7 } }
  scale CS translate <4.2, 0, 6.0>
}

// bus stop in a puddle
union {
  cylinder { <0.2, 0, -2.1>, <0.2, 2.4, -2.1>, 0.04 TCol(rgb <0.5, 0.52, 0.55>, 0.6) }
  cylinder { <0.2, 2.25, -2.08>, <0.2, 2.25, -2.12>, 0.24 TCol(rgb <0.85, 0.2, 0.22>, 0.7) }
  box { <-0.05, 1.0, -2.08>, <0.45, 1.7, -2.06> TCol(rgb 0.9, 0.7) }
  #for (k, 0, 5)
    box { <0.0, 1.06 + k * 0.1, -2.085>, <0.4, 1.12 + k * 0.1, -2.075>
      TCol(rgb <0.3 + mod(k * 5, 7) * 0.1, 0.2 + mod(k * 3, 5) * 0.15, 0.3 + mod(k, 4) * 0.15>, 0.7) }
  #end
}
cylinder { <0.1, 0.001, -1.9>, <0.1, 0.01, -1.9>, 0.9 scale <1.3, 1, 0.8> translate <0, 0, -0.4>
  texture { pigment { color rgb <0.05, 0.05, 0.08> } finish { reflection 0.75 diffuse 0.05 } } }

// the lone door
union {
  box { <-2.12, 0, 3.5>, <-2.02, 2.2, 3.56> }
  box { <-2.12, 0, 4.44>, <-2.02, 2.2, 4.5> }
  box { <-2.12, 2.14, 3.5>, <-2.02, 2.24, 4.5> }
  TCol(rgb <0.82, 0.8, 0.74>, 0.7)
}
box { <-2.1, 0.01, 3.56>, <-2.08, 2.14, 4.44> TGlow(rgb <1.0, 0.76, 0.48>, 1.2) }
object { Door(0.86, 2.1, 70, rgb <0.4, 0.28, 0.2>) rotate y*-90 translate <-2.06, 0, 3.58> }
light_source { <-1.8, 1.2, 4.0> color rgb <1.0, 0.74, 0.45> * 0.5 fade_distance 1.5 fade_power 2 shadowless }

#include "p_garden_gnome.inc"
#include "p_gothic_statue.inc"
#include "p_Rockingchair_01.inc"
// ornaments
object { P_gothic_statue rotate y*90 translate <5.8, 0, 2.7> }
#for (k, 0, 4) object { P_garden_gnome scale 1.1 rotate y*(70 + mod(k * 17, 31)) translate <-0.9 + mod(k, 2) * 0.4, 0, 3.2 + k * 0.42> } #end
object { P_Rockingchair_01 rotate y*150 translate <1.7, 0, -1.7> }

// the moon is a clock face
union {
  cylinder { <0, 0, 0>, <0, 0, 0.5>, 9 TGlow(rgb <1.0, 0.96, 0.84>, 0.95) }
  #for (k, 0, 11)
    box { <-0.35, 6.4, -0.1>, <0.35, 8.0, 0.0> rotate z * (k * 30) TGlow(rgb <0.35, 0.3, 0.28>, 1) }
  #end
  translate <6, 11, -70>
}

fog { fog_type 2 distance 30 color rgb <0.62, 0.38, 0.44> fog_offset 0 fog_alt 1.4 }
