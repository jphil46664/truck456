shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform sampler2D view_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float rainfall = 0.0;
uniform float airflow = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(37.19,116.7)))*1624.6);
}
// Each glass cell holds one bead. It forms quickly, sticks, then slips.
vec3 bead(vec2 uv, float t, float scale) {
	vec2 grid = uv * vec2(2.44,1.) * scale;
	vec2 id = floor(grid);
	float seed = hash(id);
	float age = fract(t*(.45+.7*seed)+seed*91.);
	vec2 p = fract(grid)-vec2(.21+.58*hash(id+7.), .24+.45*age*age*age);
	p.x += .048*sin(seed*81.+age*4.);
	p.y *= .86-age*.33;
	float radius = (.055+.11*hash(id-3.))*smoothstep(0.,.06,age)*(1.-smoothstep(.77,1.,age));
	float edge = (1.-smoothstep(radius*.71,radius+.002,length(p)))*step(seed, rainfall);
	return vec3(p*edge,edge);
}
void fragment(){
	float time = TIME*(.39+airflow*.38+rainfall*.25);
	vec3 drops = bead(UV,time,18.)+bead(UV+.37,time*1.35,38.);
	vec2 streak_uv = UV*vec2(112.,6.);
	streak_uv.y -= TIME*(3.+airflow*2.);
	float streak = step(hash(floor(streak_uv)),rainfall*.16)*(1.-smoothstep(.01,.055,abs(fract(streak_uv.x)-.5)))*smoothstep(.66,.98,fract(streak_uv.y));
	vec3 road = texture(view_tex,SCREEN_UV+drops.xy*.096).rgb;
	ALBEDO = road + vec3(.64,.79,1.)*(max(0.,drops.y*3.2)+streak*.32+.042*drops.z);
	ALPHA = clamp(drops.z*.84+streak*.54,0.,1.)*smoothstep(.0,.13,rainfall);
}
