shader_type spatial;
uniform vec4 color : source_color = vec4(0.45,0.16,0.12,1.0);
uniform bool terracotta = false;
varying vec3 local_position;
varying vec3 position_world;
void vertex() { local_position=VERTEX; position_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float band(float x,float width) { return 1.0-smoothstep(width,width+fwidth(x)*1.5,abs(x)); }
void fragment() {
 vec2 p=position_world.xz;
 float noise=fract(sin(dot(floor(p*340.0),vec2(12.9898,78.233)))*43758.5453);
 vec3 base=color.rgb*(0.88+noise*0.07);
 if(terracotta) {
  vec2 q=fract(p/0.48); vec2 e=min(q,1.0-q);
  float joint=1.0-smoothstep(0.016,0.028,min(e.x,e.y));
  base=mix(vec3(0.28,0.145,0.083)*(0.93+noise*0.09),vec3(0.32,0.26,0.19),joint);
 } else {
  vec2 q=fract(p/vec2(0.86,1.65));
  float stripe=band(q.y-0.025,0.012)+band(q.y-0.08,0.006);
  vec2 v=(q-vec2(0.5,0.49))*vec2(1.0,0.72);
  float a=atan(v.y,v.x); float r=length(v);
  float leaf=band(r-(0.12+0.025*cos(a*8.0)),0.006);
  float motif=max(leaf*0.5,min(stripe,1.0)*0.64);
  base=mix(base,vec3(0.49,0.37,0.20),motif);
 }
 ALBEDO=base;
 ROUGHNESS=terracotta?0.77:1.0;
}
