shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D earth : source_color, filter_nearest, repeat_disable;
uniform vec4 state; // depth, bank mask NESW, current direction, source
uniform vec4 cell; // cell x,z, frame, excavated
uniform bool storm;

#include "res://scripts/current.gdshaderinc"

#include "res://scripts/illumination.gdshaderinc"
#include "res://scripts/deposition.gdshaderinc"
void fragment() {
	vec4 sample_color=current_color(UV,state,cell,storm);
	vec2 pos=cell.xy+UV;
	float ripple=sin(floor(pos.y*84.)*2.9+cell.z*.392699);
	vec2 reflect_at=pos+vec2(.07*ripple,.12*sin(pos.x*48.+ripple));
	vec3 wet=illuminate(deposit(sample_color.rgb,pos,state.x>0.),reflect_at,state.x>0.?.86:0.);
	if(state.w>0. && length(UV-.5)<.11) wet=max(wet,sample_color.rgb);
	ALBEDO=wet;
	ALPHA=sample_color.a;
}
