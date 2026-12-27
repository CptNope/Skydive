// One byte per tile, shared between the overhead and perspective ground.
uniform sampler2D soot : filter_nearest, repeat_disable;
vec3 scorch(vec3 soil,vec2 p){
	vec2 q=floor(p*48.)/48.;
	float grain=fleck(q*48.);
	float noise=bank(q*8.)+.32*grain;
	vec2 uv=(p+vec2(noise-.62,grain-.5)*.16)/49.;
	float burn=texture(soot,uv).r;
	if(burn<.005) return soil;
	vec3 charcoal=mix(vec3(.067,.058,.099),vec3(.28,.22,.24),noise*.68);
	charcoal+=soil*.15;
	if(grain>.954) charcoal+=vec3(.18,.15,.13);
	if(burn<.95 && grain>.86) charcoal+=vec3(.57,.12,.014);
	return mix(soil,charcoal,smoothstep(.03,.84,burn));
}
