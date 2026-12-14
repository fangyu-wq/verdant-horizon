// A flexing carpometacarpus follows the upper arm. One material for the entire flock.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform float tide = 0.0;
void vertex() {
    float offset=INSTANCE_CUSTOM.x;
    float stride=tide*INSTANCE_CUSTOM.y+offset;
    float sweep=abs(VERTEX.x);
    if (sweep>.071 && VERTEX.z>-.38) {
        float reach=max(0.0,sweep-.068);
        float pulse=.043+.67*smoothstep(.28,.88,sin(offset*.81+tide*1.78));
        float a=.142+pulse*sin(stride);
        float b=-.064+pulse*1.285*sin(stride-.836);
        float radius=min(reach,.506);
        float arm=max(reach-.506,0.0);
        float side=sign(VERTEX.x);
        VERTEX.x=side*(.068+radius*cos(a)+arm*cos(b));
        VERTEX.y+=radius*sin(a)+arm*sin(b);
        VERTEX.z+=arm*.156*pulse*cos(stride);
        float tilt=side*mix(a,b,smoothstep(.43,.57,reach));
        NORMAL.xy=vec2(cos(tilt)*NORMAL.x-sin(tilt)*NORMAL.y,sin(tilt)*NORMAL.x+cos(tilt)*NORMAL.y);
    }
}
void fragment() {
    ALBEDO=COLOR.rgb;
    METALLIC=0.0;
    ROUGHNESS=.759;
    SPECULAR=.315;
    BACKLIGHT=ALBEDO*.454;
}
