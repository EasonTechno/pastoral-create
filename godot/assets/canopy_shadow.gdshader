shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

// A shared, two-tone woodblock on the ground. Holes let the grass and each
// field's own brush marks through. No shadow map or screen read on mobile.
uniform sampler2D block : filter_linear_mipmap, repeat_disable;
uniform vec4 wash : source_color = vec4(.13,.2,.29,.36);
uniform vec2 direction = vec2(.8,.6);
uniform float reach = 1.;
uniform float clock = 0.;
varying vec2 tile;
varying vec2 mask;
varying vec2 local;
varying vec2 plate;

void vertex(){
 tile=VERTEX.xz;
 mask=floor(INSTANCE_CUSTOM.xy*255.+.5);
 float size=.48+.68*INSTANCE_CUSTOM.z;
 float fir=step(.5,INSTANCE_CUSTOM.w);
 float seed=fract(INSTANCE_CUSTOM.w*2.);
 vec2 drift=vec2(-direction.y,direction.x);
 local=vec2(dot(tile,drift),dot(tile,direction))/size;
 float sway=sin(clock*1.83+seed*6.28);
 float shear=.046*sway+.11*(seed-.5);
 vec2 p=vec2(local.x+shear*local.y,local.y-reach);
 p.x*=mix(1.,1.31,fir);
 p.y*=1.12-.17*reach;
 plate=.5+p/vec2(3.18,2.6);
 if(seed<.5){plate.x=1.-plate.x;}
}

void fragment(){
 // Bits describe the sixteen patches at trunk elevation under this print.
 // Never project onto open air above a river or the lip of a cliff.
 vec2 cell=clamp(floor(tile+vec2(1.5)),vec2(0.),vec2(3.));
 float address=cell.x+cell.y*4.;
 float byte_value=mix(mask.x,mask.y,step(8.,address));
 float supported=mod(floor(byte_value*exp2(-mod(address,8.))),2.);
 float canopy=texture(block,plate).r;
 vec2 root=vec2(local.x, max(abs(local.y-.36)-.41,0.));
 float bark=1.-smoothstep(.021,.049,dot(root,root));
 // The inner impression is cooler than the diluted second strike.
 float edge=1.-smoothstep(.53,.926,canopy);
 ALBEDO=wash.rgb+vec3(.096,.087,.031)*edge;
 ALPHA=wash.a*supported*max(canopy,.88*bark);
}
