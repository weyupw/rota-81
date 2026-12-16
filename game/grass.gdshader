shader_type spatial;
// Lawn: scanned grass ground (Poly Haven, CC0) sampled at two scales, with large
// patches of greener and drier grass so the repeat does not show from a distance.
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
float hash(vec2 q) { return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 q) { vec2 i=floor(q); vec2 f=fract(q); f=f*f*(3.0-2.0*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y); }
void vertex() { p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
 vec3 near=texture(grass_albedo,p.xz*0.28).rgb;
 vec3 far=texture(grass_albedo,p.xz*0.045+0.37).rgb;
 float patch=noise(p.xz*0.03)*0.6+noise(p.xz*0.11)*0.4;
 vec3 tint=mix(vec3(0.62,0.98,0.42),vec3(0.86,1.0,0.5),patch);
 vec3 g=mix(near,far,0.35);
 float l=dot(g,vec3(0.333));
 ALBEDO=mix(vec3(l),g,0.5)*tint*0.78;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 ALBEDO*=1.7; // This renderer shows the same values much darker.
#endif
 NORMAL_MAP=texture(grass_normal,p.xz*0.28).rgb;
 NORMAL_MAP_DEPTH=0.6;
 ROUGHNESS=1.0;
}
