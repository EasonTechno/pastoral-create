shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

// One camera-facing stamp per lamp. Only the front glass and its local
// penumbra glow. Keep depth testing so trees and buildings occlude them.
uniform float night=0.;
uniform float clock=0.;
uniform bool gate=true;
varying float strength;
varying float glint;
void vertex(){
 vec3 p=MODELVIEW_MATRIX[3].xyz;
 float phase=INSTANCE_CUSTOM.x;
 float post=INSTANCE_CUSTOM.y;
 float scale=mix(3.14,2.73,post);
 strength=night*smoothstep(.94,2.32,-p.z)*(.915+.078*sin(phase*23.+clock*2.73));
 strength*=mix(.75,1.,post);
 if(!gate && INSTANCE_CUSTOM.z>.5){strength=0.;}
 glint=post*(.78+.22*sin(phase*57.+clock*1.48));
 p.xy+=VERTEX.xy*scale;
 p.y-=post*(.038+.162*max(VIEW_MATRIX[1].z,0.));
 p.z+=mix(.294,.64,post);
 POSITION=PROJECTION_MATRIX*vec4(p,1.);
}
void fragment(){
 vec2 q=abs(UV-.5)*2.;
 float r2=dot(q,q);
 float fall=1.-smoothstep(.00,.97,r2);
 float pool=.23*fall*fall;
 float core=1.-smoothstep(.029,.246,r2);
 float shoulder=1.-smoothstep(.025,.044,r2);
 float spark=1.-smoothstep(.036,.065,max(q.x,q.y)*.094+min(q.x,q.y));
 vec3 glow=vec3(1.,.482,.122)*(pool+.247*core);
 glow+=vec3(.412,.309,.132)*(shoulder+.37*glint*spark);
 ALBEDO=glow;
 ALPHA=strength;
}
