shader_type spatial;
render_mode cull_back;
// Cut limestone: a photo-scanned block texture (Poly Haven, CC0) projected from three
// sides in world space, tinted to the warm Edirne stone and varied block by block.
uniform vec3 stone_color : source_color = vec3(0.76,0.68,0.54);
uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_rough : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile = 0.45;
varying vec3 position_world;
varying vec3 normal_world;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void vertex() {
 position_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
 vec3 w=pow(abs(normal_world),vec3(4.0));
 w/=w.x+w.y+w.z;
 vec2 ux=position_world.zy*tile, uy=position_world.xz*tile, uz=position_world.xy*tile;
 vec3 albedo=texture(stone_albedo,ux).rgb*w.x+texture(stone_albedo,uy).rgb*w.y+texture(stone_albedo,uz).rgb*w.z;
 float rough=texture(stone_rough,ux).r*w.x+texture(stone_rough,uy).r*w.y+texture(stone_rough,uz).r*w.z;
 vec3 nrm=texture(stone_normal,ux).rgb*w.x+texture(stone_normal,uy).rgb*w.y+texture(stone_normal,uz).rgb*w.z;
 // Large-scale weathering so long walls do not repeat visibly.
 float stain=hash(floor(position_world.xz*0.12)+floor(position_world.y*0.15));
 float lum=dot(albedo,vec3(0.333));
 // Keep the scan's joints and grain as light and shade over the honey limestone colour.
 vec3 chroma=albedo/max(lum,0.05);
 float shade=clamp(0.8+(lum-0.42)*1.2,0.42,1.15);
 ALBEDO=stone_color*shade*mix(vec3(1.0),chroma,0.25)*(0.92+stain*0.1);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 ALBEDO*=1.35;
#endif
 NORMAL_MAP=nrm;
 NORMAL_MAP_DEPTH=0.8;
 ROUGHNESS=clamp(rough*1.05,0.6,1.0);
}
