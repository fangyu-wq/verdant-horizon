shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
void fragment() {
    float seam=abs(UV.x-.5);
    float glint=(.43+COLOR.r)*(1.-.82*seam);
    float fibre=sin(UV.x*27.+sin(UV.y*5.))*(1.-smoothstep(.028,.15,fwidth(UV.x)));
    float fine=1.-smoothstep(.21,.76,COLOR.g);
    float halo=1.-abs(dot(VIEW,NORMAL));
    ALBEDO=vec3(.036,.020,.014)*glint*(1.+.33*fibre+.23*fine);
    SPECULAR=.244+.137*glint;
    ROUGHNESS=.59-.096*glint-.053*fibre+.074*halo;
    BACKLIGHT=vec3(.16,.084,.035)*glint*(.48+.68*fine+.61*halo);
}
