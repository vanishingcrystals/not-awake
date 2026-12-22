// Title lettering, Liberation Serif, rendered with alpha and composited over title.pov.
#version 3.7;
#include "na_common.inc"
camera { orthographic location <0, 0, -10> look_at 0 right x*8 up y*2 }
light_source { <-6, 4, -8> color rgb <1.0, 0.96, 0.9> * 1.3 }
light_source { <5, -2, -6> color rgb <0.4, 0.45, 0.7> * 0.4 shadowless }
#declare F = "/usr/share/fonts/truetype/liberation/LiberationSerif-Regular.ttf";
#declare WORD = "NOT AWAKE";
#declare SP = 0.82;                       // advance per letter: wider than the font's own
#declare N = strlen(WORD);
#declare X0 = -(N - 1) * SP / 2;
#for (i, 1, N)
  #local ch = substr(WORD, i, 1);
  #if (strcmp(ch, " ") != 0)
    #local glyph = text { ttf F ch 0.15, 0 }
    #local mn = min_extent(glyph); #local mx = max_extent(glyph);
    object { glyph translate <-(mn.x + mx.x) / 2, -0.36, 0> scale 1.1 translate <X0 + (i - 1) * SP, 0, 0>
      texture { pigment { color rgb <0.86, 0.84, 0.8> } finish { diffuse 0.85 specular 0.2 } } }
  #end
#end
// a thin rule under it, broken in the middle
box { <-3.5, -0.62, 0>, <-0.25, -0.6, 0.05> TCol(rgb <0.7, 0.68, 0.64>, 0.8) }
box { <0.25, -0.62, 0>, <3.5, -0.6, 0.05> TCol(rgb <0.7, 0.68, 0.64>, 0.8) }
