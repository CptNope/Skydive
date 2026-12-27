shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://scripts/illumination.gdshaderinc"
#include "res://scripts/deposition.gdshaderinc"
uniform sampler2D pigment : source_color, filter_nearest, repeat_disable;
uniform vec3 tint=vec3(1.);
uniform bool windows=false;
varying vec3 spot;
varying vec3 outward;
void vertex(){
	spot=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	outward=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
}
void fragment(){
	vec4 ink=texture(pigment,UV);
	if(ink.a<.5) discard;
	vec2 edge=spot.xz+outward.xz*.17;
	vec3 paint=ink.rgb*tint;
	if(outward.y>.4) paint=deposit(paint,spot.xz,false);
	vec3 lit=illuminate(paint,edge,0.);
	// The top-left texel is open sky. High roofs catch moonlight
	// without picking up a fire on the ground underneath the eaves.
	vec3 sky=texture(radiance,vec2(.0005)).rgb*3.;
	lit=mix(lit,paint*sky,smoothstep(1.15,2.35,spot.y)*.86);
	// Windows and the lamp over the lintel stay incandescent under moonlight.
	if(windows && ink.r>.91 && ink.g>.53 && ink.b<.84) lit=max(lit,paint);
	ALBEDO=lit;
}
