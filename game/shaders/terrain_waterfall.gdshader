shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
void fragment() {
	float streak = sin(UV.x * 91.0 + sin(UV.y * 9.0) * 1.8 + TIME * 2.0);
	float flow = sin(UV.y * 36.0 - TIME * 11.0 + streak * 2.7);
	float foam = smoothstep(0.80, 1.0, UV.y) + 1.0 - smoothstep(0.0, 0.13, UV.y);
	ALBEDO = mix(vec3(0.18,0.48,0.62),vec3(0.86,0.95,0.97),clamp(0.36+streak*0.18+flow*0.13+foam*0.55,0.0,1.0));
	ROUGHNESS=0.45;
}
