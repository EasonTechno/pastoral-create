shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, depth_draw_opaque;
// A welded extrusion direction at the eight box corners avoids open seams
// on hard edges. Grow in view space so the nib stays thin when zooming.
global uniform int valley_medium;
uniform bool curved=false;
uniform float nib = 1.;
void vertex(){
 vec3 view=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 dir=normalize(mat3(normalize(MODELVIEW_MATRIX[0].xyz),
                         normalize(MODELVIEW_MATRIX[1].xyz),
                         normalize(MODELVIEW_MATRIX[2].xyz))*sign(VERTEX));
 if(curved){ dir=normalize(mat3(MODELVIEW_MATRIX)*NORMAL); }
 float world_per_px=2.*(PROJECTION_MATRIX[3][3]>.5?1.:abs(view.z))/(720.*PROJECTION_MATRIX[1][1]);
 // A tilted nib leaves the underside of a form heavier than its crown.
 float weight=clamp(1.+.166*dir.x-.187*dir.y,.791,1.224);
 float width=min(curved?.009:.025,world_per_px*nib)*weight;
 if(valley_medium==1){width*=.60;}
 if(valley_medium==2){width*=1.31;}
 if(valley_medium==3){width*=.57;}
 if(valley_medium==4){width*=.74;}
 view.xy+=dir.xy*width*1.51;
 view.z-=width*(curved?1.75:1.24);
 POSITION=PROJECTION_MATRIX*vec4(view,1.);
}
void fragment(){
 ALBEDO=vec3(.083,.051,.139)+COLOR.rgb*vec3(.185,.138,.21);
 if(valley_medium==1){ALBEDO=vec3(.184,.173,.278)+COLOR.rgb*.31;}
 if(valley_medium==2){ALBEDO=vec3(.031,.094,.151);}
 if(valley_medium==3){ALBEDO=vec3(.094,.042,.186)+COLOR.rgb*.215;}
}
