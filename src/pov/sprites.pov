// Raycaster sprites and the watch, on a transparent background (+UA).
// Frame is 1 m wide by 2 m tall with the feet on the bottom edge.
// Declare=SPR=n   0 sunflower, 1 rabbit, 2 palm, 3 page, 4 watch, 5 figure
#version 3.7;
#include "na_common.inc"
#ifndef (SPR) #declare SPR = 0; #end

#if (SPR = 4)
  // watch camera
  camera { orthographic location <0, 0.5, 0> look_at <0, 0, 0> right x*0.16 up z*0.12 }
#else
  camera { orthographic location <0, 1, -6> look_at <0, 1, 0> right x*1 up y*2 }
#end
light_source { <-3, 5, -6> color rgb <1.0, 0.96, 0.9> * 1.1 }
light_source { <4, 2, -3> color rgb <0.55, 0.6, 0.8> * 0.5 shadowless }
#default { finish { ambient 0.1 diffuse 0.8 } }

#switch (SPR)
  #case (0)   // sunflower
    union {
      cylinder { <0, 0, 0>, <0, 1.62, 0>, 0.025 TCol(rgb <0.3, 0.55, 0.15>, 0.7) }
      #for (k, 0, 3) sphere { 0, 0.12 scale <1, 0.15, 0.5> rotate z*(30 - 60 * mod(k, 2)) translate <(mod(k, 2) * 2 - 1) * 0.12, 0.4 + k * 0.28, 0> TCol(rgb <0.25, 0.6, 0.15>, 0.7) } #end
      #for (k, 0, 15) sphere { 0, 0.09 scale <1, 0.35, 0.2> translate <0.2, 0, 0> rotate z*(k * 22.5) translate <0, 1.75, -0.02> TCol(rgb <1.0, 0.8, 0.08>, 0.8) } #end
      cylinder { <0, 1.75, -0.03>, <0, 1.75, -0.07>, 0.13 texture { pigment { granite color_map { [0 rgb <0.25, 0.12, 0.04>] [1 rgb <0.45, 0.25, 0.08>] } scale 0.03 } } }
    }
  #break
  #case (1)   // rabbit
    union {
      sphere { <0, 0.38, 0>, 0.34 scale <1, 1.05, 0.9> }
      sphere { <0, 0.9, 0>, 0.24 }
      sphere { 0, 0.07 scale <0.7, 3.4, 0.45> rotate z*10 translate <-0.1, 1.32, 0> }
      sphere { 0, 0.07 scale <0.7, 3.4, 0.45> rotate z*-14 translate <0.11, 1.3, 0> }
      sphere { <-0.17, 0.08, -0.18>, 0.11 scale <1, 0.7, 1.4> }
      sphere { < 0.17, 0.08, -0.18>, 0.11 scale <1, 0.7, 1.4> }
      texture { pigment { color rgb <0.96, 0.76, 0.84> } normal { bumps 0.25 scale 0.01 } finish { diffuse 0.85 } }
    }
    sphere { <-0.08, 0.95, -0.21>, 0.025 TCol(rgb 0.02, 0.4) }
    sphere { < 0.08, 0.95, -0.21>, 0.025 TCol(rgb 0.02, 0.4) }
    sphere { <0, 0.88, -0.235>, 0.02 TCol(rgb <0.9, 0.4, 0.5>, 0.7) }
  #break
  #case (2)   // potted palm
    union {
      cylinder { <0, 0, 0>, <0, 0.35, 0>, 0.22 TCol(rgb <0.2, 0.62, 0.6>, 0.7) }
      #for (k, 0, 8) cylinder { <0, 0.35 + k * 0.16, 0>, <0, 0.5 + k * 0.16, 0>, 0.06 - k * 0.003 TCol(rgb <0.55 - mod(k, 2) * 0.1, 0.4, 0.25>, 0.7) } #end
      #for (k, 0, 7) sphere { 0, 0.5 scale <1, 0.06, 0.18> translate <0.48, -0.1, 0> rotate z*-28 rotate y*(k * 45 + 10) translate <0, 1.82, 0> TCol(rgb <0.2, 0.62, 0.22>, 0.8) } #end
    }
  #break
  #case (3)   // page
    box { <-0.105, 0.02, 0>, <0.105, 0.317, 0.003>
      texture { pigment { gradient y color_map { [0 rgb <0.94, 0.92, 0.86>] [0.88 rgb <0.94, 0.92, 0.86>] [0.88 rgb <0.55, 0.6, 0.8>] [1 rgb <0.55, 0.6, 0.8>] } scale 0.014 } finish { ambient 0.5 } } rotate x*-12 }
  #break
  #case (4)   // watch; the game draws the time
    union {
      box { <-0.09, -0.01, -0.017>, <0.09, 0.0, 0.017> TCol(rgb 0.05, 0.5) }
      box { <-0.032, 0.0, -0.028>, <0.032, 0.012, 0.028> texture { pigment { color rgb 0.1 } finish { specular 0.6 roughness 0.02 } } }
      box { <-0.026, 0.012, -0.02>, <0.026, 0.013, 0.02> texture { pigment { color rgb <0.6, 0.66, 0.55> } finish { ambient 0.35 diffuse 0.6 } } }
      #for (k, 0, 1) cylinder { <-0.035 + k * 0.07, 0.006, 0.012>, <-0.04 + k * 0.08, 0.006, 0.012>, 0.003 texture { pigment { color rgb 0.6 } finish { metallic } } } #end
    }
  #break
  #case (5)   // figure
    #ifndef (SWAY) #declare SWAY = 0; #end
    #switch (SWAY)
      #case (1) #include "figure_sway1.inc" #declare FIG_MESH = FIGURE_SWAY1; #break
      #case (2) #include "figure_sway2.inc" #declare FIG_MESH = FIGURE_SWAY2; #break
      #case (3) #include "figure_sway3.inc" #declare FIG_MESH = FIGURE_SWAY3; #break
    #end
    #include "figure.inc"
    object { RedHood rotate y*8 }
  #break
#end
