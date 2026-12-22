// Wall textures for the gallery, square and orthographic so they tile.
// Declare=TEX=n   0 stone, 1 face, 2 face with mouth open, 3 plaque, 4 arch, 5 exit
#version 3.7;
#include "na_common.inc"
#ifndef (TEX) #declare TEX = 0; #end

camera { orthographic location <0.5, 0.5, -3> look_at <0.5, 0.5, 0> right x*1 up y*1 }
light_source { <-0.6, 3.2, -2.2> color rgb <1.0, 0.86, 0.7> * 1.25 }
light_source { <2.0, -1.0, -2.0> color rgb <0.25, 0.2, 0.3> * 0.5 shadowless }
#default { finish { ambient 0.06 diffuse 0.8 } }

#declare T_STONE = texture {
  pigment { granite color_map { [0 rgb <0.30, 0.26, 0.24>] [0.6 rgb <0.42, 0.37, 0.33>] [1 rgb <0.52, 0.46, 0.4>] } scale 0.35 }
  normal { granite 0.35 scale 0.25 } }

// two courses of blocks with sunken joints
#macro Blocks()
  difference {
    box { <0, 0, 0>, <1, 1, 0.3> }
    #for (r, 0, 3)
      box { <-0.1, r * 0.25 - 0.008, -0.1>, <1.1, r * 0.25 + 0.008, 0.012> }
      #for (c, 0, 2)
        box { <mod(r, 2) * 0.25 + c * 0.5 - 0.008, r * 0.25, -0.1>, <mod(r, 2) * 0.25 + c * 0.5 + 0.008, r * 0.25 + 0.25, 0.012> }
      #end
    #end
    texture { T_STONE }
  }
#end

#include "p_head.inc"
#macro Face(cry)
  // head from Blender Studio's Human Base Meshes, set into the wall
  // cry: stretched, with an open mouth
  union {
    object { P_head translate <0, -0.2, 0.06> scale <2.3, 2.3 + cry * 0.5, 2.0> texture { T_STONE } }
    #if (cry) sphere { 0, 1 scale <0.045, 0.085, 0.06> translate <0, -0.115, -0.15> pigment { color rgb <0.02, 0.01, 0.01> } finish { ambient 0 diffuse 0.2 } } #end
  }
#end

#switch (TEX)
  #case (0)
    Blocks()
  #break
  #case (1)
    Blocks()
    object { Face(0) translate <0.5, 0.56, 0.02> }
  #break
  #case (2)
    Blocks()
    object { Face(1) rotate z*8 translate <0.47, 0.54, 0.02> }
    object { Face(1) scale 0.45 rotate z*-20 translate <0.2, 0.18, 0.04> }
  #break
  #case (3)
    Blocks()
    box { <0.18, 0.4, -0.02>, <0.82, 0.72, 0.0>
      texture { pigment { image_map { png "plaque1.png" once } scale <0.64, 0.32, 1> translate <0.18, 0.4, 0> }
                finish { diffuse 0.7 specular 0.5 roughness 0.05 metallic } } }
  #break
  #case (4)
    difference {
      Blocks()
      box { <0.22, -0.1, -0.5>, <0.78, 0.62, 0.5> }
      cylinder { <0.5, 0.62, -0.5>, <0.5, 0.62, 0.5>, 0.28 }
    }
    box { <0, 0, 0.6>, <1, 1, 0.7> pigment { color rgb 0.0 } finish { ambient 0 diffuse 0 } }
  #break
  #case (5)
    Blocks()
    box { <0.24, 0.0, -0.03>, <0.76, 0.78, 0.0> TCol(rgb <0.3, 0.2, 0.14>, 0.7) }
    box { <0.24, 0.0, -0.035>, <0.76, 0.02, -0.03> TGlow(rgb <1.0, 0.9, 0.7>, 2) }
    box { <0.27, 0.03, -0.04>, <0.29, 0.76, -0.03> TGlow(rgb <1.0, 0.9, 0.7>, 1.6) }
    light_source { <0.5, 0.05, -0.3> color rgb <1.0, 0.86, 0.6> * 0.8 fade_distance 0.3 fade_power 2 }
  #break
#end
