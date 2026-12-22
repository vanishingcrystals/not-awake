// Arcadia Centre
// ground floor: MA1 (0,0) entrance  MA2 (0,6) atrium  MA4 (6,6) arcade  MA5 (-6,6) closed wing
// upper floor (y = 6): MA3 (0,12) food court  MA6 (6,12) lift
#include "na_common.inc"

#declare UP = 6.0;
#declare FLOOR = texture { pigment { checker color rgb <0.86, 0.82, 0.72> color rgb <0.62, 0.52, 0.42> scale 0.6 }
  finish { diffuse 0.6 specular 0.5 roughness 0.02 reflection { 0.05, 0.25 } } }
#declare CREAM = texture { pigment { color rgb <0.9, 0.86, 0.78> } finish { diffuse 0.75 } }
#declare TEAL = texture { pigment { color rgb <0.2, 0.62, 0.6> } finish { diffuse 0.6 specular 0.4 } }
#declare CHROMEM = texture { pigment { color rgb 0.8 } finish { reflection 0.55 specular 0.9 roughness 0.004 metallic } }
#default { finish { ambient rgb <0.08, 0.075, 0.07> } }
background { color rgb <0.1, 0.1, 0.12> }

// skylight
box { <-3, 12.4, 3>, <3, 12.5, 15> TGlow(rgb <0.97, 0.96, 0.92>, 1.2) }
light_source { <0, 11, 8> color rgb <0.95, 0.95, 0.9> * 0.9 area_light <4, 0, 0>, <0, 0, 6>, 3, 3 adaptive 0 fade_distance 8 fade_power 1 }

// ground floor slab, upper floor slab with a hole over the atrium
box { <-12, -0.1, -2>, <12, 0, 18> texture { FLOOR } }
difference {
  box { <-12, UP - 0.3, -2>, <12, UP, 18> }
  box { <-3, UP - 1, 3>, <3, UP + 1, 10.5> }
  texture { FLOOR }
}
box { <-12, UP - 0.32, -2>, <12, UP - 0.3, 18> texture { CREAM } }
box { <-12, 12.5, -2>, <12, 12.6, 18> texture { CREAM } }
// balustrade round the hole
#macro Glass(a, b) box { a, b texture { pigment { color rgbf <0.8, 0.95, 0.95, 0.85> } finish { reflection 0.15 } } } #end
Glass(<-3, UP, 2.95>, <3, UP + 1.0, 3.0>)
Glass(<-3.05, UP, 3>, <-3, UP + 1.0, 10.5>)
Glass(<3, UP, 3>, <3.05, UP + 1.0, 10.5>)
cylinder { <-3, UP + 1.0, 3>, <3, UP + 1.0, 3>, 0.03 texture { CHROMEM } }
// ground-floor ceiling lights (the ones that still work)
#for (k, 0, 5)
  #local lx = -9 + k * 3.6;
  #if (lx > -4)
    light_source { <lx, UP - 0.6, 1> color rgb <1.0, 0.92, 0.78> * 0.55 fade_distance 3 fade_power 2 }
    box { <lx - 0.3, UP - 0.34, 0.7>, <lx + 0.3, UP - 0.33, 1.3> TGlow(rgb <1, 0.95, 0.8>, 1.4) }
  #end
#end

// shopfronts along the concourse (MA1)
#macro Shop(sx0, sz0, w, ry, shut, colr)
  union {
    difference { box { <0, 0, 0>, <w, 4.5, 0.2> } box { <0.2, -0.1, -0.1>, <w - 0.2, 3.2, 0.3> } texture { CREAM } }
    box { <0.2, 0.0, -0.01>, <w - 0.2, 3.2, 0.0> texture { pigment { color rgbf <0.78, 0.84, 0.86, 0.94> } finish { reflection 0.1 diffuse 0.1 } } }
    box { <0, 3.3, -0.1>, <w, 3.9, 0.0> texture { pigment { color colr } finish { emission 0.6 diffuse 0.4 } } }
    #if (shut > 0)
      box { <0.2, 3.2 - shut, -0.05>, <w - 0.2, 3.2, -0.02> texture { pigment { gradient y color_map { [0 rgb 0.55] [0.5 rgb 0.62] [0.5 rgb 0.45] [1 rgb 0.45] } scale 0.08 } finish { diffuse 0.6 specular 0.4 } } }
    #end
    rotate y*ry translate <sx0, 0, sz0>
  }
#end
Shop(1.6, 2.4, 4.0, 90, 1.6, rgb <0.9, 0.2, 0.25>)
Shop(-1.6, -1.6, 4.0, -90, 0, rgb <0.2, 0.5, 0.9>)
light_source { <2.6, 1.7, 0.4> color rgb <0.95, 0.85, 0.7> * 0.9 fade_distance 1.5 fade_power 2 }
#include "p_dummy.inc"
#include "p_potted_plant_01.inc"
#include "p_WetFloorSign_01.inc"
#include "p_CashRegister_01.inc"
#include "p_bronze_whale_statue.inc"
#include "p_wheelchair_01.inc"
#include "p_BarberShopChair_01.inc"
#include "p_plastic_monobloc_chair_01.inc"
// shop dummies; the middle one faces out
#for (k, 0, 2)
  union {
    // torso on a stand
    object { P_dummy clipped_by { plane { -y, -1.08 } } }
    sphere { 0, 1 scale <0.165, 0.035, 0.11> translate <0, 1.085, 0.0> }
    cylinder { <0, 0, 0>, <0, 1.07, 0>, 0.014 } cylinder { <0, 0, 0>, <0, 0.02, 0>, 0.17 }
    rotate y*(k = 1 ? 90 : -90) translate <2.5 + mod(k, 2) * 0.35, 0, -1.25 + k * 1.2>
    texture { pigment { color rgb <0.94, 0.87, 0.8> } finish { diffuse 0.75 specular 0.35 roughness 0.03 } }
  }
#end
light_source { <1.95, 2.6, 0.2> color rgb <1, 0.93, 0.8> * 1.1 fade_distance 1.6 fade_power 2 }
object { P_WetFloorSign_01 rotate y*20 translate <0.75, 0, 2.6> }
box { <1.6, 0, -2>, <4, 4.5, 2.4> texture { CREAM } clipped_by { box { <3.9, -1, -3>, <5, 6, 3> } } }
// store directory west of MA1
union {
  box { <-1.55, 0, -0.5>, <-1.45, 2.0, 0.5> texture { TEAL } }
  box { <-1.451, 0.4, -0.42>, <-1.44, 1.9, 0.42>
    texture { pigment { image_map { png "mall_directory.png" once } scale <0.84, 1.5, 1> rotate y*-90 translate <-1.44, 0.4, -0.42> } finish { emission 0.6 diffuse 0.5 } } }
}
// glass doors behind MA1, fog against them
box { <-1.6, 0, -2.05>, <1.6, 3.2, -2.0> texture { pigment { color rgbf <0.85, 0.9, 0.9, 0.7> } finish { reflection 0.2 } } }
box { <-3, -1, -4>, <3, 5, -3.9> TGlow(rgb <0.5, 0.48, 0.52>, 1) }

// MA2: escalator
// 6 m up over 3.5 m
#declare EZ0 = 7.0;
#declare EZ1 = 10.4;
union {
  #for (s, 0, 28)
    box { <-0.5, s * UP / 28 - 0.1, EZ0 + s * (EZ1 - EZ0) / 28>, <0.5, s * UP / 28 + 0.0, EZ0 + (s + 1) * (EZ1 - EZ0) / 28> texture { CHROMEM } }
  #end
  #for (sx, -1, 1, 2)
    box { <sx * 0.62 - 0.08, 0, EZ0 - 0.6>, <sx * 0.62 + 0.08, 1.0, EZ0> texture { CHROMEM } }
    prism { linear_sweep linear_spline -0.08, 0.08, 5, <EZ0, 0>, <EZ1, UP>, <EZ1, UP + 1.0>, <EZ0, 1.0>, <EZ0, 0>
      rotate z*90 rotate y*-90 translate <sx * 0.62, 0, 0> texture { pigment { color rgbf <0.8, 0.95, 0.95, 0.8> } } }
    cylinder { <sx * 0.62, 1.0, EZ0 - 0.6>, <sx * 0.62, 1.0, EZ0>, 0.04 pigment { color rgb 0.05 } }
    cylinder { <sx * 0.62, 1.0, EZ0>, <sx * 0.62, UP + 1.0, EZ1>, 0.04 texture { pigment { color rgb 0.05 } finish { specular 0.6 } } }
  #end
}
Glass(<-3, UP, 10.45>, <-0.75, UP + 1.0, 10.5>)
Glass(<0.75, UP, 10.45>, <3, UP + 1.0, 10.5>)

// planters with plastic palms in the atrium
#macro Palm(p) object { P_potted_plant_01 scale 1.6 rotate y*(p.z * 50) translate p } #end
Palm(<-2.0, 0, 6.5>) Palm(<2.0, 0, 6.5>) Palm(<-2.0, 0, 10.5>)

// MA4: arcade
box { <4.5, 0, 3>, <11, 0.01, 9> texture { pigment { image_map { png "carpet_arcade.png" } scale 0.8 rotate x*90 } finish { diffuse 0.7 } } }
box { <4.5, 4.0, 3>, <11, 4.1, 9> TCol(rgb 0.03, 0.4) }
box { <11, 0, 3>, <11.1, 4.1, 9> TCol(rgb 0.04, 0.4) }
box { <4.5, 0, 9>, <11, 4.1, 9.1> TCol(rgb 0.04, 0.4) }
box { <4.5, 0, 2.9>, <11, 4.1, 3> TCol(rgb 0.04, 0.4) }
#macro Cabinet(p, ry, scr)
  union {
    box { <-0.35, 0, -0.35>, <0.35, 1.8, 0.35> TCol(rgb 0.05, 0.4) }
    box { <-0.28, 1.0, -0.36>, <0.28, 1.45, -0.35> texture { pigment { image_map { png scr once } scale <0.56, 0.45, 1> translate <-0.28, 1.0, 0> } finish { diffuse 0 ambient 0 emission 1.4 } } }
    box { <-0.35, 1.6, -0.37>, <0.35, 1.78, -0.35> TGlow(rgb <1, 0.3, 0.8>, 1.5) }
    rotate y*ry translate p
  }
#end
#for (k, 0, 4) Cabinet(<10.5, 0, 3.8 + k * 1.1>, 90, "arcade_screen.png") #end
light_source { <8.4, 3, 6> color rgb <0.9, 0.25, 1.0> * 2.6 fade_distance 2.6 fade_power 2 }
light_source { <6.5, 2.2, 7.4> color rgb <0.1, 0.8, 1.0> * 1.4 fade_distance 2 fade_power 2 }
light_source { <8.9, 1.6, 5.4> color rgb <1.0, 0.35, 0.6> * 1.8 fade_distance 1.4 fade_power 2 }
#for (k, 0, 3) cylinder { <4.6, 3.2 + k * 0.12, 8.95>, <11, 3.2 + k * 0.12, 8.95>, 0.02 TGlow(rgb <1 - k * 0.3, 0.25 + k * 0.2, 0.5 + k * 0.15>, 2) } cylinder { <10.95, 3.2 + k * 0.12, 3.05>, <10.95, 3.2 + k * 0.12, 8.95>, 0.02 TGlow(rgb <1 - k * 0.3, 0.25 + k * 0.2, 0.5 + k * 0.15>, 2) } #end
// claw machine north of MA4
union {
  box { <5.6, 0, 8.0>, <6.4, 0.9, 8.8> TCol(rgb <0.9, 0.15, 0.4>, 0.7) }
  box { <5.6, 0.9, 8.0>, <6.4, 2.0, 8.8> texture { pigment { color rgbf <0.9, 0.95, 1.0, 0.85> } finish { reflection 0.2 } } }
  box { <5.6, 2.0, 8.0>, <6.4, 2.3, 8.8> TGlow(rgb <1.0, 0.85, 0.3>, 1.3) }
  sphere { 0, 0.1 scale <1, 0.9, 0.8> translate <6.0, 1.02, 8.2> TCol(rgb <0.95, 0.75, 0.82>, 0.85) }
  sphere { 0, 0.03 scale <0.6, 2.4, 0.5> translate <6.03, 1.2, 8.2> TCol(rgb <0.95, 0.75, 0.82>, 0.85) }
  light_source { <6.0, 1.8, 8.4> color rgb <1, 0.85, 0.6> * 0.3 fade_distance 0.6 fade_power 2 }
}
// ticket counter south of MA4
box { <5.2, 0, 3.1>, <7.6, 1.1, 3.6> TCol(rgb <0.95, 0.85, 0.2>, 0.7) }
box { <5.2, 1.6, 3.05>, <7.6, 2.6, 3.1> texture { pigment { image_map { png "prize_wall.png" once } scale <2.4, 1.0, 1> translate <5.2, 1.6, 0> } finish { emission 0.4 diffuse 0.6 } } }

// MA5: closed wing
box { <-11, 0, 3>, <-4.5, 4.1, 3.1> TCol(rgb 0.2, 0.5) }
box { <-11, 0, 9>, <-4.5, 4.1, 9.1> TCol(rgb 0.2, 0.5) }
box { <-11.1, 0, 3>, <-11, 4.1, 9> texture { CREAM } }
box { <-11, 4.0, 3>, <-4.5, 4.1, 9> TCol(rgb 0.25, 0.5) }
union {
  difference { cylinder { <-7.5, 0, 8.0>, <-7.5, 0.5, 8.0>, 0.9 } cylinder { <-7.5, 0.1, 8.0>, <-7.5, 0.6, 8.0>, 0.8 } }
  texture { TEAL }
}
object { P_bronze_whale_statue rotate y*35 translate <-7.5, 0.1, 8.0> }
object { P_wheelchair_01 rotate y*150 translate <-9.3, 0, 7.6> }
object { P_BarberShopChair_01 rotate y*200 translate <-5.4, 0, 3.9> }
#for (k, 0, 18) cylinder { <-7.5 + 0.6 * cos(k * 1.7) * (0.3 + mod(k, 5) * 0.1), 0.1, 8.0 + 0.6 * sin(k * 1.7) * (0.3 + mod(k, 5) * 0.1)>, <-7.5 + 0.6 * cos(k * 1.7) * (0.3 + mod(k, 5) * 0.1), 0.105, 8.0 + 0.6 * sin(k * 1.7) * (0.3 + mod(k, 5) * 0.1)>, 0.012 texture { CHROMEM } } #end
object { P_CashRegister_01 scale 0.8 rotate y*180 translate <6.9, 1.1, 3.35> }
// cinema to the south: one film showing, blank poster
box { <-8.2, 0.8, 3.11>, <-7.0, 2.6, 3.12> TCol(rgb 0.92, 0.7) }
box { <-9.6, 0, 3.11>, <-8.5, 2.2, 3.15> TCol(rgb 0.15, 0.6) }
// toilets, west
box { <-11.11, 0, 5.4>, <-11.0, 2.2, 6.6> pigment { color rgb 0 } }
box { <-16, 0, 5.4>, <-11.1, 2.2, 6.6> texture { pigment { image_map { png "tile_pool.png" } scale 0.35 } finish { diffuse 0.8 } } }
light_source { <-12, 1.8, 6.0> color rgb <0.8, 0.95, 1.0> * 0.35 fade_distance 1.5 fade_power 2 }
// the one light in the closed wing
light_source { <-6.0, 3.6, 6.0> color rgb <0.9, 0.95, 0.85> * 0.22 fade_distance 2 fade_power 2 }

// upper floor: the food court at MA3, the lift at MA6
#for (k, 0, 11)
  union {
    cylinder { <0, UP, 0>, <0, UP + 0.72, 0>, 0.05 }
    cylinder { <0, UP + 0.72, 0>, <0, UP + 0.75, 0>, 0.45 }
    box { <-0.15, UP + 0.75, -0.2>, <0.15, UP + 0.77, 0.2> }
    texture { pigment { color rgb <0.95, 0.6 + mod(k, 3) * 0.1, 0.2 + mod(k, 2) * 0.5> } finish { diffuse 0.6 specular 0.5 } }
    translate <-3.6 + mod(k, 4) * 2.4, 0, 12.5 + int(k / 4) * 1.6>
  }
  object { P_plastic_monobloc_chair_01 rotate y*(90 + mod(k * 5, 7) * 4) translate <-3.6 + mod(k, 4) * 2.4 + 0.72, UP, 12.5 + int(k / 4) * 1.6> }
#end
#for (k, 0, 3)
  object { Shop(-5.2 + k * 2.6, 17.0, 2.4, 0, mod(k, 2) * 1.2, rgb <mod(k, 2) * 0.8 + 0.1, 0.5, 0.9 - mod(k, 2) * 0.7>) translate y*UP }
  light_source { <-4 + k * 2.6, UP + 2.4, 17.6> color rgb <1, 0.9, 0.7> * 0.5 fade_distance 1.2 fade_power 2 }
  box { <-5.0 + k * 2.6, UP + 1.9, 17.8>, <-3.0 + k * 2.6, UP + 2.5, 17.85> texture { pigment { image_map { png "prize_wall.png" once } scale <2, 0.6, 1> translate <-5.0 + k * 2.6, UP + 1.9, 0> } finish { emission 0.7 diffuse 0.4 } } }
#end
light_source { <0, UP + 3.5, 14> color rgb <1, 0.95, 0.85> * 0.6 fade_distance 4 fade_power 1 }
// the speaker on a pole west of MA3
cylinder { <-1.8, UP, 12>, <-1.8, UP + 3, 12>, 0.04 texture { CHROMEM } }
box { <-1.95, UP + 2.6, 11.85>, <-1.65, UP + 3.0, 12.15> TCol(rgb 0.9, 0.7) }
// MA6: lift platform, post, cables
box { <5.2, UP, 13.0>, <6.8, UP + 0.05, 14.6> texture { CHROMEM } }
box { <6.75, UP, 14.7>, <6.85, UP + 1.3, 14.8> texture { CHROMEM } }
box { <6.68, UP + 1.0, 14.69>, <6.92, UP + 1.28, 14.7> TCol(rgb 0.15, 0.5) }
sphere { <6.8, UP + 1.2, 14.69>, 0.03 TGlow(rgb <1, 0.9, 0.5>, 1.5) }
sphere { <6.8, UP + 1.08, 14.69>, 0.03 TGlow(rgb <1, 0.9, 0.5>, 0.4) }
#for (k, 0, 3) cylinder { <5.25 + mod(k, 2) * 1.5, UP + 0.05, 13.05 + int(k / 2) * 1.5>, <5.25 + mod(k, 2) * 1.5, 40, 13.05 + int(k / 2) * 1.5>, 0.012 TCol(rgb 0.1, 0.5) } #end
light_source { <6, UP + 3, 13.8> color rgb <1, 0.95, 0.85> * 0.4 fade_distance 2 fade_power 2 }
fog { fog_type 1 distance 42 color rgb <0.6, 0.58, 0.54> }
