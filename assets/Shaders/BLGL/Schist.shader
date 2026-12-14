// Photographic clay inspection. Lighting, surface normals and shadows still come from the live scene.
shader_type spatial;
render_mode gbuffer_postprocess;
void fragment() {
    ALBEDO=vec3(.636,.666,.69);
    EMISSION=vec3(0.0);
    METALLIC=0.0;
    ROUGHNESS=.63;
    SPECULAR=.36;
}
