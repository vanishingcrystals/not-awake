// The bedroom seen from the pillow (paralysis).
// FIG: -1 ceiling only, 0 empty doorway, 1 in the doorway, 2 at the foot of the
//      bed, 3 beside the bed, 4 leaning over, 5 light on, coat on the hook
#ifndef (FIG) #declare FIG = 0; #end
#declare DOOR_OPEN = 40;          // door open further than in zone_na
#declare NO_MEDIA = 1;
#include "zone_na.inc"

// dimmer, redder light
#if (FIG != 5)
light_source { <0.9, 1.9, -0.4> color rgb <0.22, 0.05, 0.12> * 0.6 fade_distance 1.6 fade_power 1 shadowless }
#else
// FIG 5: landing light on
light_source { <0.3, 2.1, 2.6> color rgb <1.0, 0.86, 0.62> * 1.4 fade_distance 1.8 fade_power 2 }
light_source { <0.0, 1.6, 0.4> color rgb <1.0, 0.9, 0.75> * 0.25 shadowless }
#end

// a crack in the ceiling directly above the bed
box { <-1.0, H - 0.012, -1.8>, <1.0, H - 0.002, 0.2>
  texture { pigment { image_map { png "ceiling_crack.png" once } scale <2.0, 2.0, 1> rotate x*90 translate <-1.0, 0, -1.8> }
            finish { diffuse 0.7 } } }

// figure
#include "figure.inc"
// its own light group, so the room keeps the same light with and without it
#macro Visitor(lean) object { RedHood rotate y*180 rotate x*lean } #end
#macro Lit(ob) light_group { light_source { <-0.9, 1.75, -1.5> color rgb <1.0, 0.55, 0.5> * 0.9 fade_distance 1.7 fade_power 2 } object { ob } global_lights on } #end

#switch (FIG)
  #case (1) Lit(object { Visitor(0)  rotate y*180 translate <0.2, 0, 1.78> }) #break
  #case (2) Lit(object { Visitor(4)  rotate y*180 translate <0.0, 0, 0.35> }) #break
  #case (3) Lit(object { Visitor(14) rotate y*196 translate <0.72, 0, -0.2> }) #break
  #case (4) Lit(object { Visitor(51) rotate y*180 translate <0.05, 0, 0.69> }) #break
  #case (5)
    // FIG 5: the coat on the door
    #include "coat_cloth.inc"
    union {
      cylinder { <0, 1.70, 0.09>, <0, 1.72, 0.03>, 0.012 TCol(rgb <0.7, 0.6, 0.3>, 0.8) }
      object { COAT_CLOTH texture { pigment { color rgb <0.5, 0.06, 0.05> } finish { diffuse 0.8 } } }
      scale <1.35, 1.06, 1> translate <0.08, 0, 1.9>
    }
  #break
#end
