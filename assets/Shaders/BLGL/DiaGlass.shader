shader_type spatial;
render_mode shading_model_pbr, blend_mix, depth_draw_never;
uniform sampler2D patina : repeat_enable,filter_linear_mipmap;
void fragment() {
    float fres=pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),3.0);
    vec3 dust=texture(patina,UV*vec2(.64,.3)).rgb;
    float salts=smoothstep(.47,.9,dust.r*.71+dust.g*.29);
    vec2 uv=abs(fract(UV*3.5)-.5);
    float seam=smoothstep(.489,.5,max(uv.x,uv.y));
    ALBEDO=mix(vec3(.021,.152,.201),vec3(.131,.461,.465),fres+salts*.24)*COLOR.rgb;
    ROUGHNESS=.097+salts*.197;
    METALLIC=.27;
    SPECULAR=.85;
    EMISSION=vec3(.019,.063,.080)*(.66+seam*.35+fres*1.4);
    ALPHA=.32+.48*fres+.14*salts+.06*seam;
}
