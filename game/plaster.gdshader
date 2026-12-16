shader_type spatial;
// House plaster: only the relief and soft blotches of a scanned plaster texture
// (Poly Haven, CC0) are kept; the colour comes from the facade paint.
uniform vec3 paint : source_color = vec3(0.85,0.8,0.7);
uniform sampler2D plaster_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile = 0.3;
varying vec3 pw;
varying vec3 nw;
void vertex() {
 pw=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 nw=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
 vec3 w=pow(abs(nw),vec3(4.0));
 w/=w.x+w.y+w.z;
 vec2 ux=pw.zy*tile, uy=pw.xz*tile, uz=pw.xy*tile;
 vec3 c=texture(plaster_albedo,ux).rgb*w.x+texture(plaster_albedo,uy).rgb*w.y+texture(plaster_albedo,uz).rgb*w.z;
 float lum=dot(c,vec3(0.299,0.587,0.114));
 ALBEDO=paint*clamp(0.72+(lum-0.55)*0.8,0.5,1.05);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 ALBEDO*=1.25;
#endif
 NORMAL_MAP=texture(plaster_normal,ux).rgb*w.x+texture(plaster_normal,uy).rgb*w.y+texture(plaster_normal,uz).rgb*w.z;
 NORMAL_MAP_DEPTH=0.7;
 ROUGHNESS=0.92;
}

