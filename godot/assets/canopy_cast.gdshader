shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

// Each species casts the outline of its own three leaves, unified on
// a small matte. The key moves in world space regardless of camera yaw.
uniform sampler2D silhouettes : filter_linear_mipmap, repeat_disable;
uniform vec4 pigment : source_color = vec4(.15,.21,.32,.42);
uniform vec2 axis = vec2(.8,-.6);
uniform float reach = 2.;
uniform float span = 2.63;
uniform float row = 0.;
uniform float clock = 0.;
varying vec2 tile;
varying vec3 mask;
varying vec2 root;
varying vec2 stencil;
varying vec2 sheet;

void vertex(){
 tile=VERTEX.xz;
 mask=floor(INSTANCE_CUSTOM.xyz*255.+.5);
 float code=floor(INSTANCE_CUSTOM.w*255.+.5);
 sheet=vec2(floor(code/32.),row);
 float size=.41+.73*mod(code,32.)/31.;
 vec2 anchor=MODEL_MATRIX[3].xz;
 float seed=dot(anchor,vec2(1.61,.943));
 float reverse_side=sin(seed*1.87)<0.?-1.:1.;
 float sway=.019*sin(clock*1.68+seed);
 vec2 cross_axis=vec2(-axis.y,axis.x);
 root=vec2(dot(tile,cross_axis),dot(tile,axis))/size;
 stencil=vec2(.5+(root.x+sway*root.y)*reverse_side/span,.927-root.y/reach);
}

void fragment(){
 // Each of the 24 bits corresponds to one adjoining tile at this
 // elevation. The middle square always supports the trunk.
 vec2 cell=clamp(floor(tile+vec2(2.5)),vec2(0.),vec2(4.));
 float cell_id=cell.x+5.*cell.y;
 float address=cell_id-step(12.5,cell_id);
 float bits=mix(mix(mask.x,mask.y,step(8.,address)),mask.z,step(16.,address));
 float support=mod(floor(bits*exp2(-mod(address,8.))),2.);
 if(cell_id==12.){support=1.;}
 vec2 uv=(sheet+clamp(stencil,vec2(.007),vec2(.993)))/vec2(8.,4.);
 float silhouette=texture(silhouettes,uv).r;
 float contact=1.-smoothstep(.087,.35,length(root*vec2(1.,.86)));
 float edge=1.-smoothstep(.25,.95,silhouette);
 ALBEDO=pigment.rgb+.063*edge*(1.-contact);
 ALPHA=pigment.a*support*max(silhouette,contact);
}
