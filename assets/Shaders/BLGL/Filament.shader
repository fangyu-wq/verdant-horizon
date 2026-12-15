shader_type spatial;
render_mode shading_model_pbr, cull_disabled, world_vertex_coords;
#include "Lustre.shaderinc"

void vertex() {
    // Rotate each ribbon about its centreline. Keep the authored tangent
    // frame for lighting, so a head turn doesn't move the highlight with us.
    if (COLOR.b>.9) {
        float radius=.001*COLOR.a;
        float side=2.*UV.x-1.;
        vec3 centre=VERTEX-side*radius*TANGENT;
        vec3 ray=CAMERA_POSITION_WORLD-centre;
        vec3 across=cross(cross(NORMAL,TANGENT),ray);
        across*=inversesqrt(.000001+dot(across,across));
        float pixel=2.*length(ray)/(VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1][1]));
        // Keep a sample on the finest wisps, tapering back to the original
        // point at the tip. The world-space cap keeps distant strands fine.
        float width=min(.55*pixel,min(sqrt(.00058*radius),.00018));
        width=mix(max(radius,width),radius,smoothstep(.935,1.,UV.y));
        VERTEX=centre+side*width*across;
    }
}

void fragment() {
    float seam=abs(UV.x-.5);
    float fibre=sin(UV.x*27.+sin(UV.y*5.))*(1.-smoothstep(.028,.15,fwidth(UV.x)));
    float halo=1.-abs(dot(VIEW,NORMAL));
    if (COLOR.b>.9) {
        float root=smoothstep(0.,.22,UV.y);
        float pigment=COLOR.r*COLOR.r*(.58+.56*COLOR.g)*(.68+.32*root);
        float fine=1.-smoothstep(.075,.32,COLOR.a);
        ALBEDO=vec3(.038,.024,.019)*pigment*(1.+.23*fibre);
        ROUGHNESS=.62-.082*COLOR.g+.062*halo;
        SPECULAR=.13+.067*COLOR.g;
        BACKLIGHT=vec3(.034,.024,.018)*(.27+pigment)*(.41+.51*halo+.45*fine);
        vec3 eye=normalize(CAMERA_POSITION_WORLD-VERTEX);
        vec3 shine=silk_return(NORMAL,BINORMAL,eye,MAIN_LIGHT_DIRECTION,MAIN_LIGHT_COLOR,COLOR.g);
        float through=smoothstep(.16,.93,-dot(eye,MAIN_LIGHT_DIRECTION));
        shine+=vec3(.007,.005,.0036)*MAIN_LIGHT_COLOR*through*fine;
        EMISSION=shine*(.52+.48*root)*(.5+.59*COLOR.r)*(1.-.37*seam);
    } else {
        // The original Neris flyaways use a different vertex palette.
        float glint=(.43+COLOR.r)*(1.-.82*seam);
        float fine=1.-smoothstep(.21,.76,COLOR.g);
        ALBEDO=vec3(.036,.020,.014)*glint*(1.+.33*fibre+.23*fine);
        SPECULAR=.244+.137*glint;
        ROUGHNESS=.59-.096*glint-.053*fibre+.074*halo;
        BACKLIGHT=vec3(.16,.084,.035)*glint*(.48+.68*fine+.61*halo);
    }
}
