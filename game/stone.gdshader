shader_type spatial;
render_mode cull_back;
uniform vec3 stone_color : source_color = vec3(0.38,0.34,0.27);
varying vec3 position_world;
varying vec3 normal_world;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void vertex() {
 position_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
 vec2 p=abs(normal_world.x)>abs(normal_world.z) ? position_world.zy : position_world.xy;
 if (abs(normal_world.y)>0.75) p=position_world.xz;
 float row=floor(p.y/0.48);
 vec2 cell=vec2(p.x/1.05+mod(row,2.0)*0.5,p.y/0.48);
 vec2 f=fract(cell);
 vec2 edge=min(f,1.0-f);
 float joint=1.0-smoothstep(0.013,0.031,min(edge.x,edge.y));
 float block=hash(floor(cell));
 float grain=hash(floor(p*85.0));
 ALBEDO=stone_color*(0.83+block*0.23+grain*0.055)*(1.0-joint*0.22);
 ROUGHNESS=0.91;
}
