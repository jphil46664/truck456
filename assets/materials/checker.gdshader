shader_type spatial;
uniform sampler2D tile : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 room;
void vertex(){room=VERTEX.xz;}
void fragment(){
	vec2 p = (room+vec2(7.5,6.0))/.375;
	float dark = mod(floor(p.x)+floor(p.y),2.0);
	vec2 seam = abs(fract(p)-.5);
	vec3 wear = texture(tile,room*.42).rgb;
	ALBEDO = mix(vec3(.43,.285,.169),vec3(.055,.078,.079),dark)*(.24+wear)*mix(1.,.51,smoothstep(.48,.50,max(seam.x,seam.y)));
	ROUGHNESS = .47+wear.r*.22;
}
