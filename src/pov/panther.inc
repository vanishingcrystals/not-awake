// Panther De Ville, from primitives.
// Origin at the centre of the front axle, on the ground. Nose points to -z, about 5.4 m long.
// QUAKE = 1 lights the cabin purple.

#ifndef (QUAKE) #declare QUAKE = 0; #end
#ifndef (CRACK) #declare CRACK = 0; #end
#declare PAINT = texture { pigment { color rgb <0.30, 0.33, 0.36> }
  finish { diffuse 0.55 specular 0.7 roughness 0.008 reflection { 0.05, 0.2 fresnel on } } }
#declare PAINT2 = texture { pigment { color rgb <0.14, 0.15, 0.17> }
  finish { diffuse 0.5 specular 0.6 roughness 0.01 reflection { 0.04, 0.15 } } }
#declare CHROME = texture { pigment { color rgb 0.75 } finish { diffuse 0.1 specular 0.9 roughness 0.003 reflection 0.7 metallic } }
#declare RUBBER = texture { pigment { color rgb 0.03 } finish { diffuse 0.5 } }
#declare GLASS = texture { pigment { color rgbf <0.4, 0.45, 0.5, 0.8> } finish { reflection 0.2 specular 0.6 } }

#macro Wheel(p)
  union {
    torus { 0.28, 0.1 rotate z*90 texture { RUBBER } }
    torus { 0.24, 0.05 rotate z*90 translate <0.03, 0, 0> pigment { color rgb 0.95 } }
    cylinder { <-0.09, 0, 0>, <0.09, 0, 0>, 0.22 texture { CHROME } }
    #for (k, 0, 23) cylinder { 0, <0, 0.21, 0>, 0.006 rotate x*(k * 15) texture { CHROME } } #end
    translate p
  }
#end

#declare PantherDeVille = union {
  // chassis / sills with running boards
  box { <-0.92, 0.32, -0.3>, <0.92, 0.5, 5.2> texture { PAINT2 } }
  box { <-1.0, 0.36, 1.25>, <1.0, 0.42, 3.75> texture { PAINT2 } }
  // the long bonnet, louvred
  box { <-0.42, 0.5, -0.05>, <0.42, 1.08, 1.75> texture { PAINT } }
  cylinder { <0, 1.0, -0.05>, <0, 1.0, 1.75>, 0.42 scale <1, 0.25, 1> translate <0, 0.82, 0> texture { PAINT } }
  #for (k, 0, 9)
    box { <0.418, 0.72, 0.5 + k * 0.1>, <0.43, 0.9, 0.53 + k * 0.1> texture { CHROME } }
    box { <-0.43, 0.72, 0.5 + k * 0.1>, <-0.418, 0.9, 0.53 + k * 0.1> texture { CHROME } }
  #end
  box { <-0.005, 1.08, -0.05>, <0.005, 1.1, 1.75> texture { CHROME } }
  // tall upright radiator grille
  union {
    box { <-0.3, 0.42, -0.12>, <0.3, 1.04, -0.04> texture { CHROME } }
    cylinder { <0, 1.04, -0.12>, <0, 1.04, -0.04>, 0.3 scale <1, 0.35, 1> translate <0, 0.68, 0> texture { CHROME } }
    #for (k, 0, 13) box { <-0.27 + k * 0.04, 0.46, -0.125>, <-0.255 + k * 0.04, 1.0, -0.115> texture { RUBBER } } #end
    sphere { <0, 1.2, -0.08>, 0.035 texture { CHROME } }
  }
  // front wings: long swept shapes that run back into the sills
  #macro Wing(sx)
    union {
      sphere { 0, 1 scale <0.32, 0.36, 1.0> translate <sx * 0.72, 0.62, 0.35> }
      sphere { 0, 1 scale <0.24, 0.2, 1.0> translate <sx * 0.8, 0.52, 1.25> }
      texture { PAINT }
    }
  #end
  Wing(1) Wing(-1)
  // the headlamps, big and free-standing on a chrome bar
  cylinder { <-0.62, 0.92, -0.02>, <0.62, 0.92, -0.02>, 0.018 texture { CHROME } }
  #macro Lamp(sx)
    union {
      sphere { 0, 0.21 scale <1, 1, 0.7> texture { CHROME } }
      disc { <0, 0, -0.15>, <0, 0, -1>, 0.17 texture { pigment { color rgb <1, 0.97, 0.85> } finish { diffuse 0.3 ambient 0 emission 0.15 reflection 0.4 } } }
      translate <sx * 0.47, 0.92, -0.05>
    }
  #end
  Lamp(1) Lamp(-1)
  // bumpers
  box { <-0.95, 0.34, -0.36>, <0.95, 0.44, -0.28> texture { CHROME } }
  box { <-0.95, 0.34, 5.18>, <0.95, 0.44, 5.26> texture { CHROME } }
  // cabin: four doors, modern glasshouse
  box { <-0.9, 0.5, 1.75>, <0.9, 1.08, 4.2> texture { PAINT } }
  difference {
    box { <-0.86, 1.08, 2.0>, <0.86, 1.52, 3.95> }
    box { <-0.84, 1.1, 2.02>, <0.84, 1.5, 3.93> }
    texture { PAINT }
  }
  box { <-0.86, 1.1, 2.02>, <0.86, 1.5, 3.93> hollow texture { GLASS } }
  box { <-0.88, 1.5, 1.98>, <0.88, 1.56, 3.98> texture { PAINT } }
  box { <-0.91, 0.55, 2.98>, <0.91, 1.07, 3.0> texture { PAINT2 } }
  box { <-0.92, 0.88, 2.3>, <-0.9, 0.9, 2.45> texture { CHROME } }
  box { <-0.92, 0.88, 3.3>, <-0.9, 0.9, 3.45> texture { CHROME } }
  box { <0.9, 0.88, 2.3>, <0.92, 0.9, 2.45> texture { CHROME } }
  box { <0.9, 0.88, 3.3>, <0.92, 0.9, 3.45> texture { CHROME } }
  // rear wings and the bustle boot
  sphere { 0, 1 scale <0.24, 0.3, 0.75> translate <0.78, 0.6, 4.3> texture { PAINT } }
  sphere { 0, 1 scale <0.24, 0.3, 0.75> translate <-0.78, 0.6, 4.3> texture { PAINT } }
  box { <-0.82, 0.48, 4.2>, <0.82, 1.0, 5.2> texture { PAINT } }
  cylinder { <-0.82, 1.0, 4.7>, <0.82, 1.0, 4.7>, 0.5 scale <1, 0.18, 1> translate <0, 0.82, 0> texture { PAINT } }
  box { <-0.18, 0.85, 5.2>, <0.18, 0.89, 5.21> texture { CHROME } }      // WESTWINDS badge strip
  box { <-0.7, 0.62, 5.2>, <-0.55, 0.74, 5.215> pigment { color rgb <0.8, 0.1, 0.05> } }
  box { <0.55, 0.62, 5.2>, <0.7, 0.74, 5.215> pigment { color rgb <0.8, 0.1, 0.05> } }
  // whitewall wire wheels
  Wheel(<-0.85, 0.38, 0.4>) Wheel(<0.85, 0.38, 0.4>)
  Wheel(<-0.85, 0.38, 4.3>) Wheel(<0.85, 0.38, 4.3>)
  #if (QUAKE)
    light_source { <0, 1.2, 3.0> color rgb <0.75, 0.25, 1.0> * 2.4 fade_distance 1.5 fade_power 2 }
    sphere { <0, 1.25, 3.0>, 0.4 hollow texture { pigment { color rgbt 1 } }
      interior { media { emission rgb <0.8, 0.3, 1.0> * 2.5 density { spherical color_map { [0 rgb 0] [1 rgb 1] } } } } }
  #end
  #if (CRACK)
    // cracked windscreen (last morning)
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
}
