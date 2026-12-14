shader_type spatial;
render_mode cull_disabled;
// Dünya koordinatlı iç mekân yüzeyleri. Desenler özgün ve temsilîdir.
// 0: kesme taş, 1: mermer, 2: kalem işli sıva, 3: çini pano, 4: badanalı sıva
uniform vec4 color : source_color = vec4(0.72,0.63,0.49,1.0);
uniform vec4 accent : source_color = vec4(0.55,0.20,0.13,1.0);
uniform int kind = 0;
uniform float pattern_size = 2.6;
varying vec3 position_world;
varying vec3 normal_world;
float hash(vec2 p) { p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float noise(vec2 q) {
 vec2 i=floor(q); vec2 f=fract(q); f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float line(float d,float width,float aa) { return 1.0-smoothstep(width,width+aa,abs(d)); }
void vertex() {
 position_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
 vec3 n=abs(normal_world);
 vec2 p=n.x>n.z ? position_world.zy : position_world.xy;
 if(n.y>0.75) p=position_world.xz;
 float pixel=max(length(dFdx(p)),length(dFdy(p)));
 float stain=noise(p*0.55)*0.6+noise(p*2.7)*0.4;
 float grain=mix(noise(p*38.0),0.5,clamp(pixel*30.0,0.0,1.0));
 vec3 c=color.rgb;
 ROUGHNESS=0.9;
 if(kind==0) {
  vec2 cell=vec2(p.x/0.92,p.y/0.42);
  cell.x+=mod(floor(cell.y),2.0)*0.5;
  vec2 f=fract(cell); vec2 e=min(f,1.0-f)*vec2(0.92,0.42);
  float joint=(1.0-smoothstep(0.006,0.012+pixel*1.5,min(e.x,e.y)))*(1.0-clamp(pixel*9.0,0.0,0.85));
  float block=hash(floor(cell));
  c*=0.86+block*0.16+stain*0.12+(grain-0.5)*0.09;
  c=mix(c,c*vec3(1.04,0.97,0.86),hash(floor(cell)+7.0)*0.7);
  c*=1.0-joint*0.30;
 } else if(kind==1) {
  float warp=noise(p*1.3)*3.2+noise(p*4.1);
  float vein=pow(1.0-abs(sin(p.x*1.1+p.y*2.3+warp*2.0)),9.0);
  c*=0.95+stain*0.07;
  c=mix(c,vec3(0.47,0.47,0.48),vein*0.30);
  ROUGHNESS=0.38;
 } else if(kind==2) {
  c*=0.93+stain*0.09;
  vec2 cell=p/pattern_size; vec2 q=fract(cell)-0.5;
  float aa=pixel/pattern_size*1.5+0.002;
  float r=length(q); float a=atan(q.y,q.x);
  float rose=r-(0.25+0.035*cos(a*8.0));
  float inner=r-(0.12+0.028*cos(a*8.0+3.14159));
  float diamond=abs(q.x)+abs(q.y)-0.5;
  float fade=1.0-clamp(pixel*5.0,0.0,0.8);
  c=mix(c,accent.rgb,line(rose,0.008,aa)*0.75*fade);
  c=mix(c,vec3(0.17,0.28,0.42),(1.0-smoothstep(0.0,aa,inner))*0.62*fade);
  c=mix(c,vec3(0.67,0.50,0.23),line(inner,0.007,aa)*0.8*fade);
  c=mix(c,accent.rgb,line(diamond,0.006,aa)*0.5*fade);
 } else if(kind==3) {
  vec2 cell=p/0.5; vec2 q=fract(cell)-0.5;
  float aa=pixel*3.0+0.004;
  float r=length(q); float a=atan(q.y,q.x);
  vec2 corner=0.5-abs(q); float rc=length(corner); float ac=atan(corner.y,corner.x);
  float flower=r-(0.21+0.065*cos(a*6.0));
  float leaf=rc-(0.25+0.07*cos(ac*8.0));
  float stem=line(sin((q.x+q.y)*12.566)*0.055+q.x-q.y,0.012,aa);
  c=vec3(0.82,0.85,0.82);
  c=mix(c,vec3(0.10,0.36,0.39),stem*0.8);
  c=mix(c,vec3(0.055,0.13,0.42),1.0-smoothstep(0.0,aa,leaf));
  c=mix(c,vec3(0.07,0.17,0.50),1.0-smoothstep(0.0,aa,flower));
  c=mix(c,vec3(0.62,0.13,0.07),1.0-smoothstep(0.09,0.09+aa,r));
  c=mix(c,vec3(0.86,0.87,0.80),1.0-smoothstep(0.035,0.035+aa,r));
  vec2 edge=min(fract(cell*2.0),1.0-fract(cell*2.0));
  c*=1.0-(1.0-smoothstep(0.01,0.025,min(edge.x,edge.y)))*0.18*(1.0-clamp(pixel*20.0,0.0,1.0));
  c=mix(c,vec3(0.33,0.42,0.55),clamp(pixel*7.0-0.25,0.0,0.85));
  ROUGHNESS=0.24;
 } else {
  c*=0.93+stain*0.10+(grain-0.5)*0.03;
 }
 ALBEDO=c;
}
