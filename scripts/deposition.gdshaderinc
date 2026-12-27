// Rain, settled snow, thaw and the shared clock. Use world coordinates so
// banks, puddles and individual ripples survive a change of projection.
uniform vec4 front;
float fleck(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float bank(vec2 p){
	vec2 i=floor(p);
	vec2 t=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(fleck(i),fleck(i+vec2(1.,0.)),t.x),mix(fleck(i+vec2(0.,1.)),fleck(i+1.),t.x),t.y);
}
float drops(vec2 p){
	vec2 grid=p*3.;
	float seed=fleck(floor(grid));
	vec2 loc=fract(grid)-.5+vec2(seed-.5,fract(seed*17.)-.5)*.32;
	float age=fract(front.w*2.16+seed*19.);
	float ring=1.-smoothstep(.018,.076,abs(length(loc)-.32*age));
	return step(seed,.6*front.x)*ring*(1.-age);
}
vec3 deposit(vec3 soil,vec2 world,bool river){
	if(front.x+front.y+front.z<.005) return soil;
	vec2 p=floor(world*64.)/64.;
	float rain=max(front.x,front.z*.46);
	float puddle=river?1.:0.;
	if(!river){
		float grain=fleck(p*64.);
		float height=bank(p*1.31)*.5+bank(p*4.3)*.22+bank(p*14.)*.13+grain*.15;
		puddle=smoothstep(.57,.615,height)*rain;
		float shine=bank(vec2(p.x*5.,p.y*57.)+front.w*.86);
		soil=mix(soil,soil*vec3(.58,.72,.91),rain);
		soil=mix(soil,vec3(.31,.56,.71)*(.52+shine*.6),puddle*.75);
		if(front.y>.0){
			float cap=smoothstep(.27,.36,front.y*1.14-height+.13);
			float relief=clamp(.56+grain*.14+height*.24+soil.g*.36,0.,1.);
			vec3 snow=mix(vec3(.46,.68,.86),vec3(.99,1.,1.),relief);
			soil=mix(soil,snow,cap*.91);
		}
	}
	if(front.x>.05) soil+=vec3(.54,.79,.95)*drops(world)*(.32+puddle*.88);
	return soil;
}
