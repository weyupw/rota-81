shader_type spatial;
varying vec3 p;
float hash(vec2 q) { return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 q) { vec2 i=floor(q); vec2 f=fract(q); f=f*f*(3.0-2.0*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y); }
void vertex() { p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
 float n=noise(p.xz*0.32)*0.55+noise(p.xz*2.8)*0.3+noise(p.xz*34.0)*0.15;
 ALBEDO=mix(vec3(0.025,0.055,0.012),vec3(0.085,0.13,0.035),n);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 ALBEDO*=vec3(2.6,2.9,2.4); // This renderer shows the same values much darker.
#endif
 ROUGHNESS=1.0;
}
