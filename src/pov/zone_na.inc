// The flat
// bedroom  x[-1.6,1.6] z[-1.8,1.4]     hallway x[-0.6,0.6] z[1.5,7.9]
// bathroom x[0.7,3.0]  z[1.6,3.6]      kitchen x[-3.4,-0.7] z[3.8,6.4]
// PHASE "night" | "morning"     ANOM: fa_bricked fa_tvface fa_window fa_sleeper
#include "na_common.inc"
#if (!Ph("morning")) #default { finish { ambient rgb <0.022, 0.02, 0.05> diffuse 0.8 } } #end

#declare H = 2.5;
#declare WALLT = 0.1;
#declare T_WALLPAPER = TImg("wallpaper.png", 0.5, 0.5, 0.75)
#declare T_WALLPAPER_X = TImgX("wallpaper.png", 0.5, 0.5, 0.75)
#declare T_CEIL = TCol(rgb <0.62, 0.6, 0.56>, 0.7)
#declare MORNING = Ph("morning");
#ifndef (DOOR_OPEN) #declare DOOR_OPEN = 14; #end

// lighting
#if (MORNING)
  // sun low in the east, through the bedroom blinds; cool skylight fill
  light_source { <9, 4.2, -0.3> color rgb <1.0, 0.86, 0.66> * 2.6 }
  light_source { <0, 2.3, 0.4> color rgb <0.62, 0.66, 0.78> * 0.38 shadowless }
  light_source { <0, 2.3, 4.8> color rgb <0.7, 0.7, 0.72> * 0.45 fade_distance 3 fade_power 1 shadowless }
  light_source { <-2, 2.3, 5.0> color rgb <0.75, 0.78, 0.86> * 0.5 fade_distance 3 fade_power 1 shadowless }
  background { color rgb <0.86, 0.9, 0.96> }
#else
  // sodium streetlight outside the bedroom window
  light_source { <5.0, 2.75, -0.2> color rgb <1.0, 0.5, 0.14> * 3.4
    area_light <0, 0.25, 0>, <0, 0, 0.25>, 2, 2 adaptive 0 }
  // night-blue skylight leaking around the blinds
  light_source { <1.3, 1.6, 0> color rgb <0.16, 0.18, 0.42> * 0.7 fade_distance 1.5 fade_power 1 shadowless }
  // hallway bulb
  BareBulb(<0, 2.15, 3.9>, rgb <1.0, 0.78, 0.5>, 0.55, 1.6)
  // bathroom bulb
  BareBulb(<2.0, 2.2, 2.6>, rgb <0.82, 0.95, 1.0>, 0.9, 1.4)
  // kitchen pendant
  BareBulb(<-2.0, 1.95, 4.5>, rgb <1.0, 0.7, 0.42>, 0.42, 1.2)
  // light from under the front door
  light_source { <0, 0.04, 7.84> color rgb <0.9, 0.95, 1.0> * 0.7 fade_distance 0.5 fade_power 2 shadowless }
  background { color rgb 0 }
#end

// shells
// floor & ceiling of the whole flat
box { <-3.5, -0.05, -1.9>, <3.1, 0, 8.0> TImgY("floorboards.png", 0.4, 0.8, 0.7) }
box { <-3.5, H, -1.9>, <3.1, H + 0.05, 8.0> TCol(rgb <0.6, 0.58, 0.55>, 0.6) }
// bedroom carpet laid over the boards
box { <-1.6, 0, -1.8>, <1.6, 0.012, 1.4> TImgY("carpet.png", 0.6, 0.6, 0.65) }

// bedroom walls
// south
WallZ(-1.7, 1.7, -1.9, H, WALLT, T_WALLPAPER)
// north wall with door hole x[-0.45,0.45]
difference {
  WallZ(-1.7, 1.7, 1.4, H, WALLT, T_WALLPAPER)
  box { <-0.45, -0.1, 1.3>, <0.45, 2.05, 1.6> }
}
#if (An("fa_bricked"))
  // fa_bricked: door bricked up
  box { <-0.45, 0, 1.42>, <0.45, 2.05, 1.5>
    texture { pigment { brick color rgb <0.5, 0.48, 0.44> color rgb <0.52, 0.22, 0.16>
              brick_size <0.22, 0.075, 0.11> mortar 0.012 } finish { diffuse 0.7 } } }
#else
  object { Door(0.9, 2.05, DOOR_OPEN, rgb <0.62, 0.58, 0.5>) translate <-0.45, 0, 1.42> }
#end
// east wall with window hole z[-0.65,0.65] y[0.9,2.05]
difference {
  WallX(-1.9, 1.5, 1.6, H, WALLT, T_WALLPAPER_X)
  box { <1.5, 0.9, -0.65>, <1.8, 2.05, 0.65> }
}
// window frame + blinds (slats tilted so light comes in as bars)
union {
  box { <1.6, 0.86, -0.69>, <1.72, 0.9, 0.69> }
  box { <1.6, 2.05, -0.69>, <1.72, 2.09, 0.69> }
  box { <1.6, 0.86, -0.69>, <1.72, 2.09, -0.65> }
  box { <1.6, 0.86, 0.65>, <1.72, 2.09, 0.69> }
  TCol(rgb <0.8, 0.78, 0.74>, 0.7)
}
#declare SLAT_OPEN = (MORNING ? 40 : 62);
#for (i, 0, 15)
  box { <-0.006, -0.03, -0.64>, <0.006, 0.03, 0.64>
    rotate z * SLAT_OPEN translate <1.58, 0.95 + i * 0.07, 0>
    TCol(rgb <0.86, 0.84, 0.78>, 0.65) }
#end
// outside the window
#if (An("fa_window"))
  // fa_window: causeway outside
  plane { y, -0.5 texture { pigment { color rgb <0.9, 0.72, 0.86> } finish { diffuse 0 emission 0.9 } } }
  box { <1.8, 1.0, -0.4>, <40, 1.08, 0.4>
    texture { pigment { checker color rgb <0.95, 0.92, 0.9> color rgb <0.82, 0.4, 0.66> scale 0.4 } finish { diffuse 0 emission 0.95 } } }
  sphere { <30, 9, 4>, 2.2 TGlow(rgb <1.0, 0.95, 0.8>, 1.3) }
#else
  #if (MORNING)
    plane { x, 14 TGlow(rgb <0.86, 0.9, 0.98>, 1.1) }
  #else
    plane { x, 14 TGlow(rgb <0.05, 0.035, 0.06>, 1) }
    // street lamp
    sphere { <5.2, 2.8, -0.2>, 0.14 TGlow(rgb <1.0, 0.62, 0.25>, 2.2) }
  #end
#end
// west wall
WallX(-1.9, 1.5, -1.7, H, WALLT, T_WALLPAPER_X)

// bedroom furniture
// bed, head against the south wall
union {
  box { <-0.55, 0, -1.8>, <0.55, 0.32, -0.45> TCol(rgb <0.35, 0.22, 0.16>, 0.6) }          // frame
  box { <-0.55, 0.32, -1.8>, <0.55, 0.9, -1.72> TCol(rgb <0.35, 0.22, 0.16>, 0.6) }        // headboard
  #if (An("fa_sleeper"))
    // fa_sleeper: someone in the bed
    union {
      box { <-0.52, 0.32, -1.7>, <0.52, 0.52, -0.5> }
      sphere { <0.05, 0.56, -1.0>, 0.2 scale <1.4, 0.7, 2.4> translate <0, 0.02, -0.4> }
      sphere { <0.0, 0.6, -1.5>, 0.17 }
      texture { pigment { color rgb <0.6, 0.64, 0.7> } finish { diffuse 0.75 } }
    }
  #else
    difference {
      box { <-0.52, 0.32, -1.7>, <0.52, 0.54, -0.5> }
      // dent in the mattress
      sphere { <0, 0.62, -1.05>, 0.24 scale <1.3, 0.5, 2.6> translate <0, 0, -0.1> }
      texture { pigment { color rgb <0.6, 0.64, 0.7> } finish { diffuse 0.75 } }
    }
    #if (MORNING)
      // covers thrown back
      box { <-0.52, 0.5, -0.95>, <0.52, 0.6, -0.5> rotate x*-8 translate <0, 0.02, 0>
        texture { pigment { color rgb <0.6, 0.64, 0.7> } finish { diffuse 0.75 } } }
    #end
  #end
  box { <-0.42, 0.52, -1.68>, <0.42, 0.66, -1.38> TCol(rgb <0.88, 0.86, 0.82>, 0.7) }       // pillow
}
// dresser + CRT on the west wall
union {
  box { <-1.6, 0, -0.6>, <-1.12, 0.78, 0.6> TCol(rgb <0.28, 0.2, 0.16>, 0.6) }
  box { <-1.13, 0.1, -0.55>, <-1.11, 0.36, 0.55> TCol(rgb <0.22, 0.16, 0.13>, 0.6) }
  box { <-1.13, 0.42, -0.55>, <-1.11, 0.7, 0.55> TCol(rgb <0.22, 0.16, 0.13>, 0.6) }
  // CRT body
  box { <-1.55, 0.78, -0.32>, <-1.18, 1.22, 0.32> TCol(rgb <0.16, 0.16, 0.17>, 0.5) }
  // screen
  #if (MORNING & !An("fa_tvface"))
    box { <-1.181, 0.84, -0.26>, <-1.17, 1.16, 0.26> TCol(rgb <0.05, 0.06, 0.06>, 0.4) }
  #else
    #if (An("fa_tvface"))
      // fa_tvface: face on the screen
      box { <-1.181, 0.84, -0.26>, <-1.17, 1.16, 0.26> TGlow(rgb <0.55, 0.6, 0.58>, 0.8) }
      sphere { 0, 0.11 scale <0.4, 1.25, 1> translate <-1.168, 1.0, 0> TGlow(rgb <0.2, 0.22, 0.22>, 1) }
      sphere { <-1.165, 1.04, -0.04>, 0.012 TGlow(rgb 0.02, 1) }
      sphere { <-1.165, 1.04, 0.04>, 0.012 TGlow(rgb 0.02, 1) }
    #else
      box { <-1.181, 0.84, -0.26>, <-1.17, 1.16, 0.26>
        texture { pigment { image_map { png "crt_sheet.png" once } scale <0.52, 0.32, 1>
          rotate y*-90 translate <-1.17, 0.84, -0.26> }
          finish { diffuse 0 ambient 0 emission 1.05 } } }
      light_source { <-0.95, 1.0, 0> color rgb <0.62, 0.86, 0.7> * 0.35 fade_distance 0.8 fade_power 2 }
    #end
  #end
}
// wardrobe in the north-west corner
box { <-1.6, 0, 0.55>, <-1.0, 2.2, 1.38> TCol(rgb <0.3, 0.22, 0.17>, 0.6) }
box { <-1.01, 0.1, 0.96>, <-0.99, 2.1, 0.98> TCol(rgb <0.15, 0.1, 0.08>, 0.5) }

// hallway
union {
  // east wall: bathroom door hole z[2.2,3.0]
  difference {
    WallX(1.5, 7.9, 0.6, H, WALLT, T_WALLPAPER_X)
    box { <0.5, -0.1, 2.2>, <0.8, 2.05, 3.0> }
  }
  // west wall: kitchen opening z[4.4,5.6]
  difference {
    WallX(1.5, 7.9, -0.7, H, WALLT, T_WALLPAPER_X)
    box { <-0.8, -0.1, 4.4>, <-0.5, 2.15, 5.6> }
  }
  // front door
  WallZ(-0.7, 0.7, 7.9, H, WALLT, T_WALLPAPER)
}
object { Door(0.86, 2.04, 0, rgb <0.32, 0.36, 0.42>) translate <-0.43, 0, 7.88> }
sphere { <0, 1.55, 7.85>, 0.012 TGlow(rgb <1, 1, 0.9>, 0.6) }                          // peephole
box { <-0.43, 0, 7.86>, <0.43, 0.012, 7.9> TGlow(rgb <0.9, 0.95, 1.0>, 1.2) }          // light under the door
// the painted door on the east wall at z~5
box { <0.598, 0, 4.6>, <0.6, 2.1, 5.4>
  texture { pigment { image_map { png "painted_door.png" once } scale <0.8, 2.1, 1>
    rotate y*90 translate <0.6, 0, 5.4> } finish { diffuse 0.8 } } }
// photograph of the hallway on the west wall (rendered first, from NA_HALL1 facing N)
#ifndef (NO_PHOTO)
  object { Picture("hall_photo.png", 0.36, 0.27, rgb <0.15, 0.1, 0.08>) rotate y*-90 translate <-0.595, 1.38, 2.42> }
#end
// Dad's coat, east wall
#include "coat_cloth.inc"
light_source { <-0.35, 2.0, 6.7> color rgb <1.0, 0.75, 0.6> * 0.5 fade_distance 0.8 fade_power 2 }
union {
  cylinder { <0, 1.70, 0.09>, <0, 1.72, 0.03>, 0.01 TCol(rgb 0.6, 0.6) }
  object { COAT_CLOTH texture { pigment { color rgb <0.48, 0.05, 0.05> } finish { diffuse 0.75 } } }
  scale <1.3, 1, 1> rotate y*90 translate <0.52, 0, 7.2>
}
// eleven light switches on the west wall
#for (i, 0, 10)
  box { <-0.6, 1.2 + int(i / 4) * 0.11, 6.9 + mod(i, 4) * 0.1>, <-0.575, 1.28 + int(i / 4) * 0.11, 6.97 + mod(i, 4) * 0.1>
    TCol(rgb <0.86, 0.84, 0.78>, 0.7) }
#end

// bathroom
union {
  WallX(1.5, 3.7, 3.0, H, WALLT, TImgX("bath_tile.png", 0.4, 0.4, 0.75))
  WallZ(0.6, 3.1, 1.5, H, WALLT, TImg("bath_tile.png", 0.4, 0.4, 0.75))
  WallZ(0.6, 3.1, 3.6, H, WALLT, TImg("bath_tile.png", 0.4, 0.4, 0.75))
}
box { <0.7, 0.001, 1.6>, <3.0, 0.013, 3.6> TImgY("bath_tile.png", 0.3, 0.3, 0.7) }
// mirror
box { <2.98, 1.05, 2.25>, <3.0, 1.85, 2.95> texture { pigment { color rgb 0.06 } finish { reflection 0.88 diffuse 0.02 } } }
box { <2.9, 0.75, 2.2>, <3.0, 0.82, 3.0> TCol(rgb 0.9, 0.7) }                            // shelf/sink top
cylinder { <2.95, 0, 2.6>, <2.95, 0.75, 2.6>, 0.08 TCol(rgb 0.9, 0.7) }
// bath
box { <0.75, 0, 3.0>, <2.95, 0.55, 3.58> TCol(rgb <0.9, 0.9, 0.88>, 0.7) }
box { <0.85, 0.5, 3.08>, <2.85, 0.551, 3.5>
  texture {
    pigment { granite color_map { [0.0 rgb <0.01, 0.01, 0.04>] [0.78 rgb <0.02, 0.02, 0.08>] [0.8 rgb <0.7, 0.75, 1.0>] [0.81 rgb <0.02, 0.02, 0.07>] [1.0 rgb <0.03, 0.02, 0.1>] } scale 0.6 }
    finish { diffuse 0 ambient 0 emission 1 reflection 0.25 } } }
// bottles, labels to the wall
#for (i, 0, 5)
  cylinder { <1.0 + i * 0.22, 1.2, 1.66>, <1.0 + i * 0.22, 1.42 + mod(i * 7, 3) * 0.05, 1.66>, 0.04
    texture { pigment { color rgb <0.4 + mod(i, 3) * 0.15, 0.6, 0.55> filter 0.4 } finish { diffuse 0.6 specular 0.3 } } }
#end
box { <0.9, 1.16, 1.6>, <2.4, 1.2, 1.75> TCol(rgb 0.85, 0.7) }

// kitchen
union {
  WallZ(-3.5, -0.6, 3.7, H, WALLT, T_WALLPAPER)
  WallZ(-3.5, -0.6, 6.4, H, WALLT, T_WALLPAPER)
  difference {
    WallX(3.7, 6.5, -3.5, H, WALLT, T_WALLPAPER_X)
    box { <-3.6, 1.0, 4.4>, <-3.3, 2.0, 5.6> }
  }
}
box { <-3.4, 0.001, 3.8>, <-0.7, 0.013, 6.4> TImgY("linoleum.png", 0.5, 0.5, 0.7) }
// fridge
box { <-3.38, 0, 5.75>, <-2.68, 1.8, 6.38> TCol(rgb <0.88, 0.88, 0.84>, 0.75) }
box { <-2.7, 1.1, 5.78>, <-2.67, 1.14, 6.0> TCol(rgb 0.3, 0.5) }
// clock with no hands
union {
  cylinder { <-1.6, 1.95, 6.39>, <-1.6, 1.95, 6.36>, 0.17 TCol(rgb 0.92, 0.7) }
  torus { 0.17, 0.012 rotate x*90 translate <-1.6, 1.95, 6.36> TCol(rgb 0.2, 0.5) }
  #for (i, 0, 11)
    box { <-0.004, 0.13, 6.355>, <0.004, 0.155, 6.36> rotate z*(i * 30) translate <-1.6, 1.95, 0> TCol(rgb 0.1, 0.5) }
  #end
}
// table, two chairs, two cups
union {
  box { <-2.5, 0.72, 3.95>, <-1.5, 0.76, 4.65> }
  #for (i, 0, 3)
    box { <-2.46 + mod(i, 2) * 0.88, 0, 3.99 + int(i / 2) * 0.58>, <-2.42 + mod(i, 2) * 0.88, 0.72, 4.03 + int(i / 2) * 0.58> }
  #end
  TCol(rgb <0.42, 0.28, 0.18>, 0.6)
}
#include "p_dining_chair_02.inc"
#include "p_electric_stove.inc"
#include "p_ClassicNightstand_01.inc"
#include "p_alarm_clock_01.inc"
#macro Chair(p, r) object { P_dining_chair_02 rotate y*r translate p } #end
object { P_electric_stove translate <-1.75, 0, 6.06> }
object { P_ClassicNightstand_01 rotate y*180 translate <0.95, 0, -1.55> }
object { P_alarm_clock_01 rotate y*165 translate <0.92, 0.70, -1.5> }
Chair(<-2.75, 0, 4.3>, 90)
Chair(<-1.25, 0, 4.3>, -90)
cylinder { <-2.25, 0.76, 4.3>, <-2.25, 0.85, 4.3>, 0.04 TCol(rgb <0.9, 0.88, 0.8>, 0.7) }
cylinder { <-1.75, 0.76, 4.32>, <-1.75, 0.85, 4.32>, 0.04 TCol(rgb <0.9, 0.88, 0.8>, 0.7) }
// the sea outside the kitchen window
#if (MORNING)
  plane { x, -30 TGlow(rgb <0.82, 0.88, 0.95>, 1) }
#else
  plane { y, -6
    texture { pigment { color rgb <0.01, 0.02, 0.05> } normal { waves 0.6 frequency 0.4 scale 1.4 }
              finish { diffuse 0.1 reflection 0.55 } } }
  sphere { <-60, 10, 6>, 3 TGlow(rgb <0.9, 0.92, 1.0>, 1.2) }
  plane { x, -120 TGlow(rgb <0.02, 0.02, 0.07>, 1) }
#end

#ifndef (NO_MEDIA)
#if (!MORNING)
box { <-1.6, 0.01, -1.8>, <1.58, 2.49, 1.39> hollow
  texture { pigment { color rgbt 1 } }
  interior { media { scattering { 1, rgb 0.11 extinction 0.2 } method 3 intervals 1 samples 18, 18 } } }
#end
#end
fog { fog_type 1 distance 22 color rgb <0.02, 0.015, 0.03> }
