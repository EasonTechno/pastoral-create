shader_type spatial;
#include "res://assets/paper.gdshaderinc"
render_mode unshaded;

uniform float sunlight=1.;
uniform float cloud=0.;
uniform float snow=0.;
uniform float clock=0.;
varying vec2 course;
varying float side;
varying float air;

void vertex(){
 // UVs are measured along each pitch. Adjacent courses share one
 // tangent at both edges, including all eight faces of the mill.
 vec3 ridge=normalize(cross(vec3(0.,1.,0.),NORMAL));
 float cross_span=dot(VERTEX,ridge);
 float fall_span=dot(VERTEX.xz,normalize(NORMAL.xz));
 course=vec2(cross_span*1.81,fall_span*2.82);
 air=paper_sky((MODEL_MATRIX*vec4(VERTEX,1.)).xz,clock);
 side=dot(NORMAL,vec3(-.74,.53,.44));
}

void fragment(){
 // Overlap rows by a half-tile and lift a half-moon of reflected sky
 // from the raised lip. Incisions stay visible when zoomed all the way out.
 vec2 q=course;
 float w=clamp(max(fwidth(q.x),fwidth(q.y)),.023,.36);
 float row=floor(q.y);
 float x=fract(q.x-.5*row)-.5;
 float scallop=.245-.98*x*x;
 if(fract(q.y)<scallop){row-=1.;}
 x=fract(q.x-.5*row)-.5;
 float hem=1.245-.98*x*x-(q.y-row);
 float channel=min(hem,.515-abs(x));
 vec2 id=vec2(floor(q.x-.5*row),row);
 float stain=fract(dot(id,vec2(.1861,.6814)));
 float hollow=smoothstep(-.012,.108+w,channel);
 vec3 hue=COLOR.rgb;
 hue*=.86+stain*.224;
 hue+=vec3(.021,.055,.07)*sin(row*1.83);
 hue=mix(hue,vec3(.792,.851,.905),snow*.92);
 float gloss=smoothstep(.4,.6,1.-abs(hem-.21)*4.47)*smoothstep(-.22,.37,-x);
 hue=mix(hue,vec3(.874,.989,.881),gloss*(.29+.15*stain));
 vec2 fleck=vec2((x+.22)*1.2,hem-.42);
 float dot_radius=length(fleck*vec2(.86,1.14));
 hue+=vec3(.21,.19,.15)*(1.-smoothstep(.062,.123+w*.26,dot_radius))*step(.67,stain);
 hue=mix(hue*(snow>.5?.676:.496)+vec3(.022,.032,.067),hue,hollow);
 // Gold-leaf slip trailed by hand across every fourth course, then
 // punched with a lozenge. The second line is reflected sky in the glaze.
 float gilded=step(.5,mod(row,4.))*step(mod(row,4.),1.5);
 float lip=1.-smoothstep(.017,.051+w*.64,abs(hem-.277));
 float inlay=1.-smoothstep(.071,.129+w*.46,abs(x)+.72*abs(hem-.432));
 float frame=1.-smoothstep(.108,.161+w*.46,abs(x)+.72*abs(hem-.432));
 float on=gilded*(1.-.82*snow);
 vec3 copper=mix(vec3(.877,.416,.174),vec3(1.,.895,.487),.5-.44*sin(x*6.+stain));
 hue=mix(hue,vec3(.137,.131,.261),on*frame);
 hue=mix(hue,copper,on*max(.84*lip,inlay));
 hue+=vec3(.048,.084,.128)*(1.-smoothstep(.015,.07+w*.41,abs(hem-.62)))*hollow;
 float shine=.058+.035*sin(q.x*1.47+clock*.412+q.y);
 hue=mix(hue,hue+vec3(shine),smoothstep(.63,.94,side));
 hue*=paper_light(air,.49*sunlight*(1.-cloud));
 float dusk=4.*sunlight*(1.-sunlight)*(1.-cloud);
 hue+=vec3(.138,.012,-.054)*dusk*hue;
 hue=print_stock(hue,sunlight,side);
 ALBEDO=hue*(.91+.147*side)*mix(vec3(.315,.43,.684),vec3(1.113,1.141,1.093),sunlight)*mix(vec3(1.),vec3(.868,.912,1.),cloud)+vec3(.018,.025,.04);
 ALBEDO+=vec3(.983,.57,.101)*inlay*on*(1.-sunlight)*.53;
}
