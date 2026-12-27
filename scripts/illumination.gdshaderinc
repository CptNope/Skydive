// Shared by the overhead canvas, terrain, moving water and exterior panels.
uniform sampler2D radiance : filter_linear, repeat_disable;
vec3 illuminate(vec3 paint,vec2 pos,float wet){
	vec3 light=texture(radiance,pos/49.).rgb*3.;
	vec3 hot=max(light-vec3(.99),vec3(0.));
	return paint*light+hot*(.042+.12*wet)+vec3(.018,.026,.064)*max(0.,1.-light.r);
}
