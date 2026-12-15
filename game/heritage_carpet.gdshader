shader_type spatial;
// Saf düzeninde cami halısı ve Bedesten'in pişmiş toprak zemini. Desen temsilîdir.
uniform vec4 color : source_color = vec4(0.45,0.16,0.12,1.0);
uniform vec4 border_color : source_color = vec4(0.045,0.065,0.14,1.0);
uniform bool terracotta = false;
uniform float facing = 0.0; // hall rotation: rows run parallel to the qibla wall
varying vec3 position_world;
float hash(vec2 p) { p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float noise(vec2 q) {
 vec2 i=floor(q); vec2 f=fract(q); f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() { position_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
 vec2 p=position_world.xz;
 if(!terracotta) { float c=cos(facing); float s=sin(facing); p=vec2(p.x*c-p.y*s,p.x*s+p.y*c); }
 float pixel=max(length(dFdx(p)),length(dFdy(p)));
 float weave=mix(hash(floor(p*260.0)),0.5,clamp(pixel*90.0,0.0,1.0));
 vec3 base;
 if(terracotta) {
  vec2 cell=p/0.48; vec2 q=fract(cell); vec2 e=min(q,1.0-q);
  float joint=(1.0-smoothstep(0.012,0.022+pixel*3.0,min(e.x,e.y)))*(1.0-clamp(pixel*8.0,0.0,0.8));
  base=vec3(0.33,0.135,0.075)*(0.82+hash(floor(cell))*0.28+noise(p*0.7)*0.12);
  base=mix(base,vec3(0.24,0.19,0.145),joint*0.8);
  ROUGHNESS=0.5+noise(p*1.7)*0.2;
 } else {
  vec2 size=vec2(0.82,1.45);
  vec2 cell=p/size; vec2 q=fract(cell);
  float aa=pixel*1.4+0.004;
  float x=abs(q.x-0.5); float y=1.0-q.y; // mihrap yönü -Z
  float t=clamp((y-0.60)/0.30,0.0,1.0);
  float half_width=0.35*pow(1.0-t,0.62);
  float inside=min(half_width-x,min(y-0.09,0.90-y)*1.3);
  float niche=smoothstep(-aa,aa,inside);
  float outline=1.0-smoothstep(0.014,0.014+aa,abs(inside));
  vec2 f=fract(p/0.145)-0.5; float fr=length(f); float fa=atan(f.y,f.x);
  float far=clamp(pixel*16.0,0.0,1.0);
  float bloom=(1.0-smoothstep(0.22,0.30,fr-0.07*cos(fa*5.0)))*(1.0-far);
  vec3 edge=mix(border_color.rgb,vec3(0.50,0.40,0.26),bloom*0.75+far*0.17);
  edge=mix(edge,color.rgb,(1.0-smoothstep(0.09,0.13,fr))*(1.0-far));
  base=mix(edge,color.rgb,niche);
  vec2 m=vec2(q.x-0.5,(y-0.56)*1.5); float mr=length(m); float ma=atan(m.y,m.x);
  float motif=1.0-smoothstep(0.006,0.006+aa,abs(mr-(0.10+0.022*cos(ma*8.0)))-0.006);
  base=mix(base,vec3(0.56,0.43,0.23),max(outline*0.85,motif*0.6*niche));
  float row=min(q.y,1.0-q.y);
  base=mix(base,vec3(0.50,0.38,0.20),(1.0-smoothstep(0.008,0.008+aa,row))*0.8);
  base*=0.86+weave*0.16+noise(p*0.8)*0.10;
  ROUGHNESS=1.0;
 }
 ALBEDO=base;
}
