shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color = vec4(0.7, 0.6, 0.5, 1.0);
uniform int kind = 0;
varying vec3 position_world;
float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898,78.233,37.719))) * 43758.5453); }
float noise3(vec3 p) {
 vec3 i=floor(p); vec3 f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() { position_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
 vec3 p=position_world;
 float mottling=noise3(p*2.5)*0.11+noise3(p*19.0)*0.035;
 vec3 color=tint.rgb*(0.88+mottling);
 ROUGHNESS=0.88;
 if(kind==1) {
  vec2 cell=fract(p.xz/vec2(1.5,2.0));
  float edge=min(min(cell.x,1.0-cell.x),min(cell.y,1.0-cell.y));
  float border=1.0-smoothstep(0.015,0.028,edge);
  float diamond=abs(cell.x-0.5)+abs(cell.y-0.5)*0.7;
  float motif=1.0-smoothstep(0.015,0.029,abs(diamond-0.23));
  color=mix(color,vec3(0.55,0.39,0.20),max(border*0.6,motif*0.5));
  ROUGHNESS=1.0;
 } else if(kind==2) {
  vec2 uv=vec2(p.x+p.z,p.y)*3.0;
  vec2 cell=fract(uv);
  float edge=min(min(cell.x,1.0-cell.x),min(cell.y,1.0-cell.y));
  float petals=abs(sin(cell.x*6.28318)*sin(cell.y*6.28318));
  color=mix(color,vec3(0.70,0.72,0.60),smoothstep(0.60,0.75,petals)*0.65);
  color=mix(vec3(0.27,0.29,0.26),color,smoothstep(0.015,0.035,edge));
  ROUGHNESS=0.32;
 } else if(kind==3) {
  float grain=sin((p.x+p.z)*32.0+noise3(p*vec3(3,0.3,3))*9.0);
  color*=0.85+grain*0.13;
  ROUGHNESS=0.66;
 }
 ALBEDO=color;
}
