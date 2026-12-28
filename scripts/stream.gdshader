shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D earth : source_color, filter_nearest, repeat_disable;
uniform float flow_frame;
uniform bool storm;
varying flat vec4 state;
varying flat vec4 cell;

void vertex() {
	// Per-tile depth, bank mask, current and source. Bit 2 marks a cut.
	state=INSTANCE_CUSTOM;
	float cut=step(4.0,state.w);
	state.w-=4.0*cut;
	cell=vec4(floor(MODEL_MATRIX[3].xz),flow_frame,cut);
}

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
