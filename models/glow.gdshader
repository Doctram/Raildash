shader_type spatial;
// Shows a boss the way the game does: the colour painted on each point, plus light where the 4th number is above 0.
render_mode cull_disabled;
void fragment() {
	vec3 paint = pow(COLOR.rgb, vec3(2.2));       // the game's colours, turned into the kind Godot expects
	ALBEDO = paint;
	ROUGHNESS = 0.7;
	EMISSION = vec3(1.0, 0.16, 0.02) * COLOR.a * 2.0 + vec3(1.0, 0.55, 0.12) * COLOR.a * COLOR.a * 1.5;
}
