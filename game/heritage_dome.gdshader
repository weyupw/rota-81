shader_type spatial;
render_mode cull_disabled;
// Kubbe içi madalyon deseni; özgün ve temsilîdir, yazı veya kitabe içermez.
uniform vec4 ground : source_color = vec4(0.80,0.73,0.59,1.0);
uniform vec4 primary : source_color = vec4(0.10,0.17,0.40,1.0);
uniform vec4 accent : source_color = vec4(0.55,0.17,0.10,1.0);
uniform vec2 center = vec2(0.5,0.5);
uniform vec2 crop = vec2(0.3,0.45);
uniform float petals = 16.0;
float fill(float d,float aa) { return 1.0-smoothstep(-aa,aa,d); }
void fragment() {
 vec2 q=(UV-center)/crop;
 float r=length(q); float a=atan(q.y,q.x);
 float aa=max(length(dFdx(q)),length(dFdy(q)))+0.002;
 vec3 gold=vec3(0.68,0.50,0.21);
 vec3 c=ground.rgb;
 float wave=cos(a*petals);
 c=mix(c,gold,fill(abs(r-(0.50+0.055*wave))-0.012,aa));
 c=mix(c,primary.rgb,fill(r-(0.42+0.04*wave),aa));
 c=mix(c,gold,fill(abs(r-(0.33+0.03*cos(a*petals+3.14159)))-0.008,aa));
 c=mix(c,ground.rgb,fill(r-0.23,aa));
 c=mix(c,accent.rgb,fill(r-(0.16+0.04*cos(a*petals*0.5)),aa));
 c=mix(c,gold,fill(r-0.06,aa));
 // Etek kuşağındaki tekrar eden madalyonlar.
 float sector=6.283185/petals;
 float local=mod(a+sector*0.5,sector)-sector*0.5;
 vec2 m=vec2(local*0.78,r-0.78);
 float md=length(m*vec2(1.0,0.75)); float ma=atan(m.y,m.x);
 c=mix(c,accent.rgb,fill(abs(md-(0.078+0.012*cos(ma*6.0)))-0.007,aa));
 c=mix(c,primary.rgb,fill(md-(0.042+0.012*cos(ma*6.0)),aa));
 float rim=step(0.93,r);
 c=mix(c,mix(primary.rgb,gold,fill(abs(sin(a*petals*2.0))*0.04-0.016,aa)),rim*0.9);
 ALBEDO=c;
 ROUGHNESS=0.9;
}
