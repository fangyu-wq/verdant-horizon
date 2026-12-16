// The searchlight stirs a shaft of plankton. Clip the integral against opaque rock and fronds.
shader_type spatial;
render_mode shading_model_unlit, blend_add, depth_draw_never, cull_front, fog_disabled;
uniform highp sampler2D depth_tex : hint_depth_texture;
#include "SurveyBeam.shaderinc"
varying vec3 emitter;
varying vec3 shaft;
varying vec3 horizontal;
void vertex() {
    // Rasterise the exit face even from inside the shaft. Its world position
    // is unchanged; the depth texture below clips the light at the first hit.
    Z_CLIP_SCALE=0.;
    emitter=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz;
    shaft=normalize((MODEL_MATRIX*vec4(0.0,0.0,1.0,0.0)).xyz);
    horizontal=normalize(MODEL_MATRIX[0].xyz);
}
void fragment() {
    float raw=texture(depth_tex,SCREEN_UV).r;
    vec4 s=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,raw,1.0);
    float viewZ=abs((VIEW_MATRIX*vec4(VERTEX,1.0)).z);
    vec3 dir=normalize(VERTEX-CAMERA_POSITION_WORLD);
    float endM=length(VERTEX-CAMERA_POSITION_WORLD);
    float receiver=abs(s.z/s.w)*endM/max(.001,viewZ);
    ALBEDO=survey_beam(CAMERA_POSITION_WORLD,dir,receiver,emitter,shaft,horizontal,TIME);
    ALPHA=1.;
}
