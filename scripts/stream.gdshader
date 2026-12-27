shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D earth : source_color, filter_nearest, repeat_disable;
uniform vec4 state; // depth, bank mask NESW, current direction, source
uniform vec4 cell; // cell x,z, frame, excavated
uniform bool storm;

float noise_at(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

void fragment() {
	vec2 px = floor(UV*128.)+.5;
	vec2 p = px+cell.xy*128.;
	float t = cell.z/16.;
	float cycle = t*6.283185;
	int banks = int(state.y);
	vec4 gap = vec4(px.y,128.-px.x,128.-px.y,px.x);
	float shore = 160.;
	for(int i=0; i<4; i++){
		if ((banks & (1 << i))!=0) {
			float along = i%2==0 ? p.x : p.y;
			shore = min(shore,gap[i]-3.*sin(along*.14)-2.*cos(along*.51));
		}
	}
	float flow = state.z;
	vec2 dir = flow==1. ? vec2(0.,-1.) : flow==2. ? vec2(1.,0.) :
		flow==3. ? vec2(0.,1.) : flow==4. ? vec2(-1.,0.) : vec2(0.);
	vec2 a = p-dir*t*128.;
	float light = sin(.11*p.x+.053*p.y+cycle)+cos(.44*p.y-.045*p.x-cycle)+
		.63*sin(.049087385*a.x+.09817477*a.y+sin(.14*p.y+cycle));
	float n = noise_at(floor(p/vec2(9.,3.)));
	float edge = shore+sin(cycle+p.y*.16)*1.8+2.*n;
	vec3 mud = texture(earth,(vec2(2.,1.)+fract(p/256.))/vec2(3.,2.)).rgb;
	vec3 deep = mix(vec3(.12,.48,.49),vec3(.068,.20,.34),smoothstep(3.,38.,state.x));
	vec3 c = mix(deep,vec3(.12,.65,.61),.13+floor(2.*light+n)*.056);
	c += n*.037;
	if (storm) c*=vec3(.79,.83,.92);
	if (light+n>2.16) c+=vec3(.12,.24,.21);
	if (light+n>2.85) c=vec3(.69,.91,.82);
	if (light+n>3.15) c=vec3(1.,.91,.62);
	if (edge<23.) c=mix(c,vec3(.27,.76,.67),.46);
	if (edge<14. && n>.19) c=vec3(.65,.95,.84);
	if (edge<11.) c=mud*vec3(.91,1.43,1.67);
	if (shore<6. || state.x==0.) c=mud*1.25;
	if (shore<12.) {
		vec2 chip = mod(p,vec2(11.,9.))-vec2(5.,4.);
		if (noise_at(floor(p/vec2(11.,9.)))>.59 && length(chip)<4.5) {
			c = vec3(.13,.14,.2);
			if (length(chip+vec2(.6,.9))<3.8) c = vec3(.31,.31,.39);
			if (length(chip+vec2(1.4,2.))<2.) c = vec3(.65,.54,.48);
		}
	}
	float alpha=1.;
	if (cell.w<.5) alpha=smoothstep(6.,17.,edge)*min(.89,.32+state.x*.081);
	if (flow>0. && edge>13.) {
		vec2 run=vec2(dot(a,dir),dot(a,vec2(-dir.y,dir.x)));
		float row=floor(run.y/32.);
		vec2 streak=mod(run+vec2(noise_at(vec2(row,5.))*64.,0.),vec2(64.,32.));
		float v=abs(streak.y-16.);
		if (abs(streak.x+v-41.)<1.1 && v<4.5) c=vec3(.63,.9,.8);
		if (streak.x>26. && streak.x<39. && v<1.) c=vec3(.48,.86,.81);
	}
	if (storm) {
		vec2 drop=mod(p,32.)-16.;
		float age=fract(noise_at(floor(p/32.))+t);
		if (abs(length(drop)-age*11.)<1. && age<.7 && edge>14.) c+=.15;
	}
	if (state.w>0.) {
		float d=length(px-64.);
		vec3 beacon=state.w>1. ? vec3(1.,.65,.18) : vec3(.43,1.,1.);
		if (mod(d-t*48.,24.)<2. && d<50.) c=beacon;
		if (d<14.) c=vec3(.08,.19,.28);
		if (d<10.) c=beacon;
		if (d<5.) c=vec3(1.);
	}
	ALBEDO=c;
	ALPHA=alpha;
}
