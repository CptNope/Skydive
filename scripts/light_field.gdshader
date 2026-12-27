shader_type canvas_item;
render_mode unshaded;
// A district-space light map. RGB stores incident light at one third
// intensity so a flash can be much brighter than sunlit ground.
uniform sampler2D obstacles : filter_nearest, repeat_disable;
uniform vec3 daylight;
uniform vec2 focus;
uniform vec2 cast_direction;
uniform float reach;
uniform float shade;
uniform float clock;
uniform float rainfall;
uniform int count;
uniform vec4 lamps[12]; // x, z, radius, height
uniform vec4 energies[12]; // red, green, blue, type

float barrier(vec2 p,float height){
	float code=textureLod(obstacles,p/49.,0.).r*255.;
	if(code<.5) return 0.;
	vec2 local=fract(p)-.5;
	if(code>4.5){
		// A narrow trunk and a tapering crown. The silhouette is broken
		// into tiers, with the tips moving most in high winds.
		local.x+=sin(clock*1.7+p.y)*height*.018*(1.+rainfall);
		float r=length(local);
		float crown=.51-.155*(height-.72)+.056*sin(height*18.+p.x*9.);
		if(height>.73 && height<2.9) return (1.-smoothstep(crown-.085,crown,r))*.91;
		return 1.-smoothstep(.12,.2,r);
	}
	if(code>3.5) return (1.-smoothstep(.3,.5,length(local)))*(1.-smoothstep(.49,.78,height));
	float h=code>2.5?2.0:(code>1.5?1.1:.54);
	return (1.-smoothstep(h-.12,h+.06,height))*(1.-smoothstep(.43,.53,max(abs(local.x),abs(local.y))));
}

float blocked(vec2 p,vec2 delta,float h){
	float shadow=0.;
	for(int j=1;j<=12;j++){
		float k=float(j)/13.;
		shadow=max(shadow,barrier(p+delta*k,.05+h*k));
		if(shadow>.96) break;
	}
	return shadow;
}

void fragment(){
	vec2 pos=UV*49.;
	vec3 c=daylight;
	vec2 off=abs(pos-focus);
	if(shade>0. && max(off.x,off.y)<18. && max(pos.x,pos.y)>.12){
		float penumbra=blocked(pos,-cast_direction*reach*2.9,2.9);
		float cloud=sin(pos.x*.57+pos.y*.41+clock*.23)*cos(pos.y*.73-clock*.18);
		c*=1.+cloud*(.033+.044*rainfall);
		c*=mix(vec3(1.),vec3(.39,.5,.72),shade*penumbra);
		for(int i=0;i<12;i++){
			if(i>=count) break;
			vec4 lamp=lamps[i];
			vec2 v=lamp.xy-pos;
			float r=length(v)/lamp.z;
			if(r>=1.) continue;
			float cover=blocked(pos,v,lamp.w);
			float falloff=(1.-r)*(1.-r)*(1.+r*.55);
			c+=energies[i].rgb*(falloff*(1.-cover*.96));
		}
	}
	c-=max(c-vec3(1.35),vec3(0.))*.42;
	COLOR=vec4(c/3.,1.);
}
