shader_type spatial;
varying vec2 cloth;
void vertex(){ cloth=VERTEX.xz; }
void fragment(){
	vec2 bands=step(vec2(.5),fract(cloth*10.));
	float fade=.12*sin(cloth.x*97.+sin(cloth.y*26.));
	ALBEDO=mix(vec3(.68,.53,.355),vec3(.31,.013,.008),.49*(bands.x+bands.y))*(.86+fade);
	ROUGHNESS=.79;
}
