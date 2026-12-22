// Green Hill
// AE1 (0,0)  AE2 (0,6)  AE3 (6,6), inside the dome  AE5 (0,12)
#include "na_common.inc"

sky_sphere {
  pigment { gradient y color_map {
    [0.0 rgb <0.55, 0.85, 1.0>] [0.5 rgb <0.72, 0.92, 1.0>] [0.55 rgb <0.45, 0.78, 1.0>] [1.0 rgb <0.08, 0.38, 0.9>] }
    scale 2 translate -y }
  pigment { bozo turbulence 0.65 octaves 6 omega 0.6 lambda 2.2
    color_map { [0.0 rgbt 1] [0.55 rgbt 1] [0.65 rgbt <1, 1, 1, 0.4>] [0.8 rgbt <1, 1, 1, 0.05>] [1 rgbt <0.95, 0.97, 1, 0>] }
    scale <0.25, 0.08, 0.25> translate <0, 0.14, 0> }
}
light_source { <-60, 90, -40> color rgb <1.0, 0.98, 0.92> * 1.35 }
light_source { <40, 30, 50> color rgb <0.6, 0.8, 1.0> * 0.45 shadowless }
#default { finish { ambient rgb <0.16, 0.2, 0.24> } }

#declare GRASS = texture {
  pigment { gradient y color_map { [0 rgb <0.15, 0.55, 0.05>] [1 rgb <0.55, 0.92, 0.18>] } scale 3 translate -0.8*y }
  normal { granite 0.06 scale 0.4 }
  finish { diffuse 0.75 specular 0.55 roughness 0.04 reflection { 0, 0.08 } } }
// rolling hills: spheres sunk into a plane
plane { y, -0.6 texture { GRASS } }
sphere { <0, -38, 6>, 38.4 texture { GRASS } }
sphere { <24, -30, 30>, 32 texture { GRASS } }
sphere { <-30, -24, 40>, 28 texture { GRASS } }
sphere { <40, -36, -10>, 38 texture { GRASS } }
// a path of glass paving across the hill
#for (k, 0, 14)
  box { <-0.5, 0.36, -0.5>, <0.5, 0.42, 0.5> rotate y*12 translate <0.1 * sin(k), 0, -1 + k * 0.95>
    texture { pigment { color rgbf <0.75, 0.95, 1.0, 0.6> } finish { reflection 0.25 specular 0.9 roughness 0.002 } } }
#end
#for (k, 0, 6)
  box { <-0.5, 0.36, -0.5>, <0.5, 0.42, 0.5> translate <0.95 + k * 0.85, 0, 6>
    texture { pigment { color rgbf <0.75, 0.95, 1.0, 0.6> } finish { reflection 0.25 specular 0.9 } } }
#end

// bubbles
#declare BUB = texture { pigment { color rgbf <0.95, 1.0, 1.0, 0.94> }
  finish { reflection { 0.05, 0.6 fresnel on } specular 1 roughness 0.001 irid { 0.35 thickness 0.4 turbulence 0.3 } } }
#for (k, 0, 26)
  sphere { <-6 + mod(k * 37, 23) * 0.6, 1.0 + mod(k * 13, 9) * 0.45, -2 + mod(k * 29, 31) * 0.6>, 0.12 + mod(k, 4) * 0.08 hollow texture { BUB } interior { ior 1.02 } }
#end

// the dome at AE3
difference {
  sphere { <6, 0.4, 6>, 3.2 }
  sphere { <6, 0.4, 6>, 3.15 }
  box { <2, -3, 4.6>, <4, 2.4, 7.4> }
  texture { pigment { color rgbf <0.7, 0.95, 1.0, 0.85> } finish { reflection 0.15 specular 0.9 roughness 0.003 } }
}
#for (k, 0, 7) torus { 3.18, 0.025 rotate z*(k * 22.5) translate <6, 0.4, 6> texture { pigment { color rgb 0.92 } finish { reflection 0.5 specular 0.9 } } } #end
// inside the dome: tree, plinth, monitor
union {
  cylinder { <6, 0.4, 7.6>, <6, 1.6, 7.6>, 0.08 TCol(rgb <0.45, 0.32, 0.2>, 0.7) }
  sphere { <6, 2.2, 7.6>, 0.75 texture { GRASS } }
}
box { <5.2, 0.4, 4.2>, <6.8, 1.1, 4.8> TCol(rgb 0.97, 0.8) }
box { <5.7, 1.1, 4.4>, <6.3, 1.55, 4.5> TCol(rgb 0.95, 0.8) }
box { <5.75, 1.14, 4.5>, <6.25, 1.51, 4.51> texture { pigment { image_map { png "desktop_hill.png" once } scale <-0.5, 0.37, 1> translate <6.25, 1.14, 0> } finish { diffuse 0 ambient 0 emission 1.1 } } }

// lake
plane { y, -0.58 clipped_by { box { <-30, -1, 11>, <30, 0, 60> } }
  texture { pigment { color rgb <0.1, 0.55, 0.9> } normal { ripples 0.05 scale 0.8 } finish { reflection 0.75 specular 0.9 roughness 0.001 } } }
// fish, west of AE2
#for (k, 0, 7)
  union {
    sphere { 0, 0.18 scale <1.6, 0.8, 0.45> }
    cone { <-0.28, 0, 0>, 0.0, <-0.52, 0, 0>, 0.16 scale <1, 1, 0.2> }
    texture { pigment { color rgb <1.0, 0.55 + mod(k, 3) * 0.12, 0.1> } finish { specular 0.9 roughness 0.005 reflection 0.1 } }
    rotate y*(-k * 45 - 90) translate <-4 + 1.6 * cos(k * pi / 4), 1.8 + 0.3 * sin(k * 2), 6 + 1.6 * sin(k * pi / 4)>
  }
#end
// a chrome ball on the hill east of AE5
sphere { <3.4, 1.4, 12.4>, 0.9 texture { pigment { color rgb 0.8 } finish { reflection 0.92 specular 1 roughness 0.001 metallic } } }
// a window frame standing in the grass west of AE5: the bedroom on the other side
union {
  difference { box { <-2.6, 0.2, 11.2>, <-2.5, 2.6, 12.8> } box { <-2.7, 0.35, 11.35>, <-2.4, 2.45, 12.65> } }
  TCol(rgb 0.95, 0.8)
}
box { <-2.56, 0.35, 11.35>, <-2.54, 2.45, 12.65> TGlow(rgb <1.0, 0.55, 0.2> * 0.6, 1) }
// round trees
#for (k, 0, 5)
  union {
    cylinder { <0, 0, 0>, <0, 2.4, 0>, 0.12 TCol(rgb <0.42, 0.3, 0.2>, 0.7) }
    sphere { <0, 3.0, 0>, 1.2 texture { GRASS } }
    translate <-12 + k * 6.5, 0, 20 + mod(k * 7, 5) * 3>
  }
#end
#include "p_Television_01.inc"
#include "p_SchoolDesk_01.inc"
object { P_Television_01 rotate y*-55 translate <-1.9, 0.33, 3.2> }
object { P_SchoolDesk_01 rotate y*15 translate <1.9, 0.3, 9.2> }
// sun glow
disc { <-80, 70, 140>, <0.5, -0.4, -1>, 8 TGlow(rgb <1, 1, 0.9>, 1.2) }
