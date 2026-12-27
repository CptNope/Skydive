shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D earth : source_color, filter_nearest, repeat_disable;
uniform vec4 state; // depth, bank mask NESW, current direction, source
uniform vec4 cell; // cell x,z, frame, excavated
uniform bool storm;

#include "res://scripts/current.gdshaderinc"

void fragment() {
	vec4 sample_color=current_color(UV,state,cell,storm);
	ALBEDO=sample_color.rgb;
	ALPHA=sample_color.a;
}
