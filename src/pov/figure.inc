// The red robe (mesh from figure_cloth.inc). Faces -z, about 1.9 m tall.
#ifndef (FIG_MESH) #include "figure_cloth.inc" #declare FIG_MESH = FIGURE_CLOTH; #end
#declare RedHood = union {
  object { FIG_MESH texture { pigment { color rgb <0.46, 0.028, 0.032> } finish { diffuse 0.72 ambient 0.01 } } }
  sphere { 0, 1 scale <0.118, 0.158, 0.13> translate <0, 1.69, 0.0> texture { pigment { color rgb 0 } finish { diffuse 0 ambient 0 } } }
  scale <0.7, 1.02, 0.74>
}
