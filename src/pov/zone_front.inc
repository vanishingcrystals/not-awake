// 14 Hollins Road
// living x[-2.5,2.5] z[-2,2]  dining z[2,5]  kitchen x[2.5,5] z[2,5]
// hall x[-5,-2.5] z[-2,2]  kids' room x[-5,-2.5] z[2,5]
#include "na_common.inc"

#declare H = 2.4;
#declare PANEL = TImgX("woodpanel.png", 0.6, 0.6, 0.7)
#declare PANEL_Z = TImg("woodpanel.png", 0.6, 0.6, 0.7)
#declare PAPER = TImgX("wallpaper_floral.png", 0.45, 0.45, 0.8)
#declare PAPER_Z = TImg("wallpaper_floral.png", 0.45, 0.45, 0.8)
#declare KIDPAPER = TImgX("wallpaper_kids.png", 0.5, 0.5, 0.85)
#declare KIDPAPER_Z = TImg("wallpaper_kids.png", 0.5, 0.5, 0.85)

// lighting
light_source { <0, 3.5, -9> color rgb <1.0, 0.9, 0.72> * 1.7 area_light <2, 0, 0>, <0, 1, 0>, 3, 2 adaptive 0 }
light_source { <9, 3.0, 3.5> color rgb <1.0, 0.92, 0.75> * 1.0 }
light_source { <-3.75, 2.2, 3.5> color rgb <1.0, 0.95, 0.85> * 0.35 shadowless }
light_source { <0, 2.2, 1> color rgb <0.9, 0.85, 0.75> * 0.3 shadowless }
#default { finish { ambient rgb <0.06, 0.05, 0.05> } }

// floors and ceiling
box { <-5.1, -0.05, -2.1>, <5.1, 0, 5.1> TImgY("carpet_beige.png", 0.5, 0.5, 0.75) }
box { <2.5, 0.001, 2.0>, <5.0, 0.013, 5.0> TImgY("linoleum.png", 0.4, 0.4, 0.7) }
box { <-5.1, H, -2.1>, <5.1, H + 0.05, 5.1> TCol(rgb <0.9, 0.88, 0.82>, 0.7) }
// outer walls
#macro WinHole(x0, x1, z0, z1) box { <x0, 0.9, z0>, <x1, 2.0, z1> } #end
difference { box { <-5.1, 0, -2.1>, <5.1, H, -2.0> } box { <-4.2, -0.1, -2.2>, <-3.3, 2.05, -1.9> } texture { PAPER_Z } }       // south, front door hole
difference { box { <2.5, 0, -2.0>, <2.6, H, 2.0> } WinHole(2.4, 2.7, -1.2, 1.2) texture { PAPER } }                            // living east, window
box { <5.0, 0, 2.0>, <5.1, H, 5.0> texture { PANEL } }
difference { box { <-5.1, 0, 5.0>, <5.1, H, 5.1> } box { <3.3, -0.1, 4.9>, <4.2, 2.05, 5.2> } box { <-4.2, 0, 4.9>, <-3.3, 2.1, 5.2> } texture { PAPER_Z } }
box { <-5.1, 0, -2.0>, <-5.0, H, 2.0> texture { PAPER } }
difference { box { <-5.1, 0, 2.0>, <-5.0, H, 5.0> } WinHole(-5.2, -4.9, 2.9, 4.1) texture { KIDPAPER } }
// inner walls
difference { box { <-2.55, 0, -2.0>, <-2.45, H, 2.0> } box { <-2.6, -0.1, -0.6>, <-2.4, 2.1, 0.6> } texture { PANEL } }      // living/hall arch
difference { box { <-2.5, 0, 1.95>, <2.5, H, 2.05> } box { <-1.0, -0.1, 1.9>, <1.0, 2.15, 2.1> } texture { PANEL_Z } }         // living/dining arch
difference { box { <2.45, 0, 2.0>, <2.55, H, 5.0> } box { <2.4, -0.1, 3.0>, <2.6, 2.1, 4.0> } texture { PAPER } }            // dining/kitchen
difference { box { <-5.0, 0, 1.95>, <-2.5, H, 2.05> } box { <-4.2, -0.1, 1.9>, <-3.3, 2.05, 2.1> } texture { KIDPAPER_Z } }    // hall/kids
box { <-2.55, 0, 2.0>, <-2.45, H, 5.0> texture { KIDPAPER } }
box { <2.55, 0, 1.95>, <5.0, H, 2.05> texture { PAPER_Z } }                                                                   // kitchen south
// the glare outside every window
box { <2.7, -1, -2>, <2.8, 4, 1.9> TGlow(rgb <1.0, 0.98, 0.92>, 1.6) }
// outside the kids' window
box { <-5.3, -1, 2>, <-5.2, 4, 5> texture { pigment { gradient y color_map { [0 rgb <1.0, 0.95, 0.8>] [0.45 rgb <1, 1, 0.97>] [1 rgb <0.6, 0.8, 1.0>] } scale 5 translate -y } finish { diffuse 0 ambient 0 emission 1.05 } } }
// net curtains
box { <2.42, 0.9, -1.2>, <2.43, 2.0, 1.2> texture { pigment { gradient z color_map { [0 rgbt <1, 1, 1, 0.35>] [0.5 rgbt <1, 1, 1, 0.55>] [1 rgbt <1, 1, 1, 0.35>] } scale 0.06 } finish { diffuse 0.9 } } }

// living room
// three-piece suite, floral
#macro Sofa(seats, p, r)
  union {
    box { <0, 0, 0>, <0.8 * seats, 0.42, 0.85> }
    box { <0, 0.42, 0.65>, <0.8 * seats, 0.85, 0.85> }
    box { <-0.15, 0, 0>, <0, 0.62, 0.85> }
    box { <0.8 * seats, 0, 0>, <0.8 * seats + 0.15, 0.62, 0.85> }
    texture { pigment { image_map { png "floral_fabric.png" } scale 0.3 } finish { diffuse 0.75 } }
    rotate y*r translate p
  }
#end
Sofa(3, <-1.2, 0, 1.0>, 0)
#include "p_ArmChair_01.inc"
#include "p_vintage_grandfather_clock_01.inc"
#include "p_tea_set_01.inc"
#include "p_vintage_radio_transceiver.inc"
#include "p_rubber_duck_toy.inc"
#include "p_carved_wooden_elephant.inc"
object { P_ArmChair_01 rotate y*78 translate <1.9, 0, 0.2> }
object { P_vintage_grandfather_clock_01 translate <-2.02, 0, 1.7> }
object { P_tea_set_01 scale 0.9 translate <0, 0.4, 0.15> }
object { P_rubber_duck_toy rotate y*30 translate <-4.35, 0, 3.95> }
object { P_carved_wooden_elephant scale 3 rotate y*-60 translate <-4.0, 0, 4.25> }
// coffee table
union {
  box { <-0.6, 0.38, -0.3>, <0.6, 0.4, 0.3> texture { pigment { color rgbf <0.8, 0.9, 0.85, 0.85> } finish { reflection 0.2 } } }
  box { <-0.58, 0, -0.28>, <0.58, 0.04, 0.28> TCol(rgb <0.5, 0.35, 0.2>, 0.6) }
  translate <0, 0, 0.15>
}
// television with test card
union {
  box { <-0.55, 0, -1.95>, <0.55, 0.55, -1.5> TCol(rgb <0.35, 0.22, 0.14>, 0.6) }
  box { <-0.42, 0.55, -1.95>, <0.42, 1.15, -1.45> TCol(rgb <0.18, 0.17, 0.16>, 0.6) }
  box { <-0.34, 0.62, -1.452>, <0.3, 1.08, -1.44>
    texture { pigment { image_map { png "testcard.png" once } scale <0.64, 0.46, 1> translate <-0.34, 0.62, 0> } finish { diffuse 0 ambient 0 emission 1.1 } } }
  light_source { <0, 0.85, -1.2> color rgb <0.6, 0.6, 0.7> * 0.25 fade_distance 0.8 fade_power 2 }
}
// standard lamp
cylinder { <-2.1, 0, -1.6>, <-2.1, 1.55, -1.6>, 0.02 TCol(rgb 0.6, 0.7) }
cone { <-2.1, 1.45, -1.6>, 0.25, <-2.1, 1.75, -1.6>, 0.15 texture { pigment { color rgbf <1, 0.85, 0.6, 0.4> } finish { emission 0.3 } } }

// dining
union {
  box { <-0.7, 0.72, 3.0>, <0.7, 0.76, 4.0> texture { pigment { image_map { png "lace.png" } scale 0.25 rotate x*90 } finish { diffuse 0.85 } } }
  #for (k, 0, 3) box { <-0.65 + mod(k, 2) * 1.25, 0, 3.05 + int(k / 2) * 0.85>, <-0.6 + mod(k, 2) * 1.25, 0.72, 3.1 + int(k / 2) * 0.85> TCol(rgb <0.35, 0.22, 0.14>, 0.6) } #end
  // plastic fruit
  sphere { <0.1, 0.8, 3.5>, 0.05 TCol(rgb <0.95, 0.75, 0.1>, 0.5) }
  sphere { <-0.05, 0.8, 3.55>, 0.05 TCol(rgb <0.8, 0.1, 0.1>, 0.5) }
  sphere { <0.0, 0.82, 3.42>, 0.05 TCol(rgb <0.3, 0.7, 0.2>, 0.5) }
}
// china cabinet, north wall
union {
  box { <-0.9, 0, 4.55>, <0.9, 1.9, 4.98> TCol(rgb <0.32, 0.2, 0.12>, 0.6) }
  box { <-0.8, 0.9, 4.54>, <0.8, 1.8, 4.55> texture { pigment { color rgbf <0.85, 0.9, 0.92, 0.92> } finish { reflection 0.07 } } }
  box { <-0.8, 1.32, 4.6>, <0.8, 1.34, 4.95> TCol(rgb <0.32, 0.2, 0.12>, 0.6) }
  #for (k, 0, 4)
    cylinder { <0, 0, 0>, <0, 0.012, 0>, 0.12 rotate x*-75 translate <-0.6 + k * 0.3, 1.46, 4.8> TCol(rgb <0.95, 0.95, 0.92>, 0.75) }
    torus { 0.1, 0.004 rotate x*15 translate <-0.6 + k * 0.3, 1.46, 4.79> TCol(rgb <0.2, 0.35, 0.7>, 0.7) }
    cylinder { <0, 0, 0>, <0, 0.04, 0>, 0.04 translate <-0.6 + k * 0.3, 0.96, 4.75> TCol(rgb <0.95, 0.95, 0.92>, 0.75) }
  #end
}
// family photos
#for (k, 0, 5)
  object { Picture("photo_blur.png", 0.24, 0.3, rgb <0.75, 0.62, 0.3>) rotate y*-90 translate <-2.44, 1.2 + mod(k, 2) * 0.42, 2.5 + int(k / 2) * 0.62> }
#end

// kitchen
box { <4.55, 0, 2.1>, <4.98, 0.9, 4.9> TCol(rgb <0.85, 0.8, 0.6>, 0.7) }                // counter
box { <4.55, 0.9, 2.1>, <4.98, 0.93, 4.9> TCol(rgb <0.6, 0.55, 0.4>, 0.7) }
object { P_vintage_radio_transceiver scale 0.8 rotate y*90 translate <4.76, 0.93, 2.7> }            // the radio
box { <2.6, 0, 2.05>, <3.25, 1.75, 2.6> TCol(rgb <0.95, 0.94, 0.9>, 0.75) }               // fridge
#for (k, 0, 9) box { <2.65 + mod(k * 3, 5) * 0.11, 0.9 + int(k / 3) * 0.2, 2.599>, <2.72 + mod(k * 3, 5) * 0.11, 0.98 + int(k / 3) * 0.2, 2.61>
  TCol(rgb <(mod(k, 3) = 0), (mod(k, 3) = 1), (mod(k, 3) = 2)> * 0.8 + 0.1, 0.8) } #end
// back door with green frosted glass
box { <3.3, 0, 5.0>, <4.2, 2.05, 5.04> TCol(rgb <0.9, 0.9, 0.85>, 0.7) }
box { <3.45, 1.0, 4.99>, <4.05, 1.9, 5.0> TGlow(rgb <0.45, 0.95, 0.5>, 1.0) }

// hall
box { <-4.2, 0, -2.06>, <-3.3, 2.05, -2.02> TCol(rgb <0.45, 0.2, 0.15>, 0.6) }
box { <-4.0, 1.2, -2.07>, <-3.5, 1.9, -2.06> texture { pigment { color rgb <0.9, 0.7, 0.3> } finish { emission 0.5 diffuse 0.5 } } }
// stairs
#for (s, 0, 12) box { <-5.0, s * 0.18, -1.6 + s * 0.24>, <-4.2, (s + 1) * 0.18, 2.0> TImgY("carpet_beige.png", 0.5, 0.5, 0.7) } #end
box { <-5.0, 2.3, -1.6>, <-4.2, 2.4, 2.0> pigment { color rgb 0 } }

// kids' room
// bunk bed
union {
  #for (k, 0, 3) box { <-3.0 + mod(k, 2) * 0.48, 0, 2.15 + int(k / 2) * 1.9>, <-2.95 + mod(k, 2) * 0.48, 1.8, 2.2 + int(k / 2) * 1.9> } #end
  box { <-3.0, 0.3, 2.15>, <-2.5, 0.42, 4.1> }
  box { <-3.0, 1.3, 2.15>, <-2.5, 1.42, 4.1> }
  TCol(rgb <0.9, 0.15, 0.12>, 0.7)
}
box { <-2.98, 0.42, 2.2>, <-2.52, 0.55, 4.05> TCol(rgb <0.2, 0.35, 0.85>, 0.7) }
box { <-2.98, 1.42, 2.2>, <-2.52, 1.55, 4.05> TCol(rgb <0.95, 0.8, 0.1>, 0.7) }
// toy blocks on the floor
#for (k, 0, 8)
  box { -0.07, 0.07 rotate y*(k * 37) translate <-4.2 + mod(k * 5, 7) * 0.12, 0.07 + int(k / 6) * 0.14, 2.6 + mod(k * 3, 4) * 0.14>
    TCol(rgb <(mod(k, 3) = 0), (mod(k, 3) != 0), (mod(k, 3) = 1)> * 0.85 + 0.05, 0.75) }
#end
// the wardrobe, open, with dark inside
box { <-4.3, 0, 4.6>, <-3.2, 2.0, 4.98> TCol(rgb <0.95, 0.95, 0.9>, 0.75) }
box { <-4.2, 0.05, 4.59>, <-3.3, 1.95, 4.61> pigment { color rgb <0.02, 0.015, 0.0> } }
object { Door(0.55, 1.9, 75, rgb <0.95, 0.95, 0.9>) translate <-4.2, 0.05, 4.58> }
light_source { <-3.75, 0.8, 4.8> color rgb <1.0, 0.85, 0.5> * 0.3 fade_distance 0.4 fade_power 2 }
// crayon drawings taped round the window
#for (k, 0, 3)
  box { <-4.99, 0.6 + mod(k, 2) * 0.32 + 1.0 * int(k / 2), 2.25 + int(k / 2) * 0.1>, <-4.985, 0.88 + mod(k, 2) * 0.32 + 1.0 * int(k / 2), 2.6 + int(k / 2) * 0.1>
    texture { pigment { image_map { png "drawing_car.png" once } scale <0.35, 0.28, 1> rotate y*90 translate <-4.985, 0.6 + mod(k, 2) * 0.32 + 1.0 * int(k / 2), 2.6 + int(k / 2) * 0.1> } finish { diffuse 0.85 } } }
#end
// glow-in-the-dark stars on the ceiling
#for (k, 0, 30)
  sphere { <-4.9 + mod(k * 17, 23) * 0.1, H - 0.002, 2.1 + mod(k * 11, 28) * 0.1>, 0.025 scale <1, 0.1, 1> TGlow(rgb <0.75, 1.0, 0.6>, 0.8) }
#end
