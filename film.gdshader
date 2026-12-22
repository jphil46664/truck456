shader_type canvas_item;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength : hint_range(0.0,1.0) = 0.55;

void fragment(){
    vec2 uv = SCREEN_UV;
    vec3 base = texture(frame,uv).rgb;
    float luma = dot(base,vec3(.299,.587,.114));
    vec3 print_color = mix(vec3(luma), base, .88);
    print_color += mix(vec3(.006,.026,.037),vec3(.092,.012,-.075),luma);
    vec2 from_center = uv - .5;
    print_color *= 1.05 - .53 * dot(from_center,from_center);
    vec2 pixel = floor(FRAGCOORD.xy) + floor(TIME*16.0);
    float grain = fract(52.982 * fract(dot(pixel,vec2(.06711,.005837))));
    print_color += (grain-.5)*.043;
    COLOR = vec4(mix(base,print_color,strength),1.);
}
