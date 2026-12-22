// View from the driver's seat (right-hand drive). Camera is in gen_views.jl, CAR_IN.
#declare NO_CAR = 1;
#include "zone_shed.inc"

#declare CZ = -0.6;                     // the car's position in the shed
#declare WALNUT = texture { pigment { wood turbulence 0.08 color_map { [0 rgb <0.36, 0.18, 0.08>] [0.6 rgb <0.48, 0.26, 0.11>] [1 rgb <0.3, 0.14, 0.06>] } scale 0.02 rotate y*80 }
  finish { diffuse 0.6 specular 0.6 roughness 0.006 reflection 0.06 } }
#declare CLEAR = texture { pigment { color rgbf <0.92, 0.96, 1.0, 0.94> } finish { reflection 0.06 specular 0.5 } }
#declare HIDE = texture { pigment { color rgb <0.72, 0.64, 0.52> } normal { bumps 0.15 scale 0.01 } finish { diffuse 0.7 specular 0.2 } }

union {
  // what you can see of the bonnet through the glass
  box { <-0.42, 0.5, -0.05>, <0.42, 1.08, 1.75> texture { PAINT } }
  cylinder { <0, 1.0, -0.05>, <0, 1.0, 1.75>, 0.42 scale <1, 0.25, 1> translate <0, 0.82, 0> texture { PAINT } }
  box { <-0.005, 1.08, -0.05>, <0.005, 1.1, 1.75> texture { CHROME } }
  sphere { <0, 1.2, -0.08>, 0.035 texture { CHROME } }
  sphere { 0, 1 scale <0.32, 0.36, 1.0> translate <0.72, 0.62, 0.35> texture { PAINT } }
  sphere { 0, 1 scale <0.32, 0.36, 1.0> translate <-0.72, 0.62, 0.35> texture { PAINT } }
  sphere { 0, 0.21 scale <1, 1, 0.7> translate <0.47, 0.92, -0.05> texture { CHROME } }
  sphere { 0, 0.21 scale <1, 1, 0.7> translate <-0.47, 0.92, -0.05> texture { CHROME } }
  // scuttle, pillars, header rail, roof lining
  box { <-0.9, 0.9, 1.75>, <0.9, 1.08, 2.02> texture { PAINT } }
  box { <-0.9, 1.08, 1.98>, <-0.84, 1.52, 2.04> texture { PAINT } }
  box { <0.84, 1.08, 1.98>, <0.9, 1.52, 2.04> texture { PAINT } }
  box { <-0.9, 1.5, 1.96>, <0.9, 1.58, 2.06> texture { PAINT } }
  box { <-0.9, 1.56, 2.0>, <0.9, 1.6, 3.9> texture { HIDE } }
  box { <-0.86, 1.1, 2.0>, <0.86, 1.5, 2.005> texture { CLEAR } }
  #if (CRACK)
    #declare CR = seed(1985);
    #for (k, 0, 13)
      #declare a0 = k * 25.7 + rand(CR) * 12;
      #declare p0 = <-0.18, 1.3, 1.996>;
      #declare l1 = 0.06 + rand(CR) * 0.18;
      #declare p1 = p0 + <cos(radians(a0)) * l1, sin(radians(a0)) * l1 * 0.8, 0>;
      #declare a1 = a0 + (rand(CR) - 0.5) * 40;
      #declare p2 = p1 + <cos(radians(a1)), sin(radians(a1)) * 0.8, 0> * rand(CR) * 0.12;
      cylinder { p0, p1, 0.0018 pigment { color rgb 1 } finish { ambient 0.5 } }
      cylinder { p1, p2, 0.0014 pigment { color rgb 1 } finish { ambient 0.5 } }
    #end
  #end
  // doors: cream hide, chrome handles, glass above
  box { <-0.92, 0.4, 2.05>, <-0.86, 1.08, 3.9> texture { HIDE } }
  box { <0.86, 0.4, 2.05>, <0.92, 1.08, 3.9> texture { HIDE } }
  box { <-0.9, 1.08, 2.05>, <-0.88, 1.5, 3.9> texture { CLEAR } }
  box { <0.88, 1.08, 2.05>, <0.9, 1.5, 3.9> texture { CLEAR } }
  box { <-0.86, 0.86, 2.4>, <-0.84, 0.9, 2.56> texture { CHROME } }
  // the dashboard
  box { <-0.86, 0.82, 2.02>, <0.86, 1.07, 2.24> texture { WALNUT } }
  box { <-0.86, 1.04, 2.0>, <0.86, 1.09, 2.3> texture { HIDE } }
  #macro Dial(px, py, r, h_deg, m_deg)
    union {
      cylinder { <0, 0, 0>, <0, 0, -0.012>, r texture { pigment { color rgb <0.92, 0.88, 0.76> } finish { diffuse 0.75 } } }
      torus { r, 0.006 rotate x*90 translate <0, 0, -0.012> texture { CHROME } }
      #for (k, 0, 11) box { <-0.002, r * 0.78, -0.014>, <0.002, r * 0.92, -0.013> rotate z*(k * 30) pigment { color rgb 0.1 } } #end
      #if (h_deg >= 0)
        box { <-0.003, 0, -0.016>, <0.003, r * 0.55, -0.015> rotate z*-h_deg pigment { color rgb 0.05 } }
        box { <-0.002, 0, -0.018>, <0.002, r * 0.82, -0.017> rotate z*-m_deg pigment { color rgb 0.05 } }
      #else
        box { <-0.002, 0, -0.016>, <0.002, r * 0.8, -0.015> rotate z*-(-h_deg) pigment { color rgb <0.7, 0.1, 0.05> } }
      #end
      sphere { <0, 0, -0.019>, 0.006 texture { CHROME } }
      translate <px, py, 2.24>
    }
  #end
  Dial(-0.56, 0.95, 0.055, -225, 0)     // speedometer
  Dial(-0.4, 0.95, 0.065, 125, 60)      // clock, 4:10
  Dial(-0.24, 0.95, 0.055, -230, 0)     // revs
  #for (k, 0, 5) cylinder { <-0.12 + k * 0.05, 0.86, 2.23>, <-0.12 + k * 0.05, 0.86, 2.2>, 0.008 texture { CHROME } } #end
  box { <0.2, 0.86, 2.239>, <0.62, 1.0, 2.241> texture { WALNUT } }
  sphere { <0.42, 0.93, 2.24>, 0.01 texture { CHROME } }
  // steering wheel
  union {
    torus { 0.19, 0.012 texture { pigment { color rgb 0.03 } finish { specular 0.6 roughness 0.01 } } }
    torus { 0.11, 0.004 texture { CHROME } }
    #for (k, 0, 2) cylinder { 0, <0.19, 0, 0>, 0.006 rotate y*(90 + k * 120) texture { CHROME } } #end
    cylinder { <0, -0.02, 0>, <0, 0.02, 0>, 0.03 texture { CHROME } }
    rotate x*-62 translate <-0.4, 0.98, 2.62>
  }
  cylinder { <-0.4, 0.98, 2.62>, <-0.4, 0.82, 2.24>, 0.02 pigment { color rgb 0.05 } }
  // bench seat, and the coat lying across the passenger side
  box { <-0.84, 0.35, 2.85>, <0.84, 0.72, 3.4> texture { HIDE } }
  box { <-0.84, 0.72, 3.25>, <0.84, 1.25, 3.4> texture { HIDE } }
  translate z*CZ
}
#if (QUAKE)
  light_source { <0, 1.3, 1.6 + CZ> color rgb <0.75, 0.25, 1.0> * 1.6 fade_distance 1.2 fade_power 2 }
  light_source { <0, 1.0, -2.0> color rgb <0.7, 0.2, 1.0> * 2.0 fade_distance 2.0 fade_power 2 }
#end
// light on the dashboard
light_source { <-0.3, 1.5, 2.9 + CZ> color rgb <0.78, 0.9, 0.86> * 0.18 shadowless }
