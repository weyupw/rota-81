shader_type spatial;
// Gri taş döşeme (Arnavut kaldırımı benzeri). Desen dünya koordinatından üretilir.
uniform vec4 stone : source_color = vec4(0.47,0.47,0.46,1.0);
uniform vec4 joint : source_color = vec4(0.23,0.22,0.21,1.0);
varying vec3 world;
vec2 hash2(vec2 p) { p=vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))); return fract(sin(p)*43758.5453); }
void vertex() { world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
 vec2 p=world.xz/0.34;
 float pixel=max(length(dFdx(p)),length(dFdy(p)));
 vec2 cell=floor(p); vec2 f=fract(p);
 float d1=8.0; float d2=8.0; vec2 id=vec2(0);
 for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++) {
  vec2 g=vec2(float(x),float(y)); vec2 o=0.15+0.7*hash2(cell+g);
  float d=length(g+o-f);
  if(d<d1){d2=d1;d1=d;id=cell+g;} else if(d<d2){d2=d;}
 }
 float edge=d2-d1;
 float far=clamp(pixel*1.5,0.0,1.0);
 float gap=mix(1.0-smoothstep(0.04,0.12+pixel,edge),0.25,far);
 float tone=0.8+0.35*hash2(id).x;
 vec3 c=stone.rgb*tone*(0.92+0.1*hash2(id*3.1).y);
 ALBEDO=mix(c,joint.rgb,gap*0.85);
 ROUGHNESS=mix(0.72,0.95,gap);
}
