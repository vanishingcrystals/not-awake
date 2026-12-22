// Title picture: the yard and the shed with the doors open.
#version 3.7;
#declare ANOM = "quake";
#declare PHASE = "night";
#include "zone_shed.inc"
camera { perspective location <1.6, 1.5, -15.5> look_at <0.0, 1.9, 0> right x*4/3 angle 36 }
// yard lamp
light_source { <-5, 5.5, -8> color rgb <1.0, 0.62, 0.28> * 0.8 fade_distance 5 fade_power 2 }
cylinder { <-5, 0, -8>, <-5, 5.5, -8>, 0.06 TCol(rgb 0.1, 0.4) }
sphere { <-5, 5.5, -8>, 0.15 TGlow(rgb <1.0, 0.7, 0.35>, 2) no_shadow }
// a wall along the yard, bins
box { <-9, 0, -4>, <-8.8, 2.0, 4> TCol(rgb <0.25, 0.22, 0.2>, 0.6) }
#include "p_metal_trash_can.inc"
#include "p_trashbag.inc"
object { P_metal_trash_can translate <-5.6, 0, -5> } object { P_trashbag translate <-4.4, 0, -5.4> }
fog { fog_type 2 distance 16 color rgb <0.11, 0.09, 0.14> fog_offset 0.1 fog_alt 1.4 turbulence 0.4 }
fog { fog_type 1 distance 40 color rgb <0.03, 0.025, 0.05> }
