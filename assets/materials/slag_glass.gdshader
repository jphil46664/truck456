shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){
	float a=atan(p.x,p.z)*3.81972;
	float y=p.y+.009*cos(a*6.283);
	float band=abs(y-.059);
	float upper=abs(y-.181-.022*cos(a*1.571));
	vec3 hue=mix(vec3(1.,.51,.155),vec3(1.,.74,.34),p.y*3.);
	if (band<.018 || upper<.014) hue=vec3(.69,.051,.016);
	if(abs(fract(a)-.5)>.476 || abs(band-.018)<.0026 || abs(upper-.014)<.0026 || abs(y-.126)<.002 || y<.009) hue=vec3(.049,.016,.009);
	ALBEDO=hue;
}
