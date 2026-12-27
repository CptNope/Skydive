shader_type canvas_item;
render_mode unshaded;
uniform sampler2D earth : source_color, filter_nearest_mipmap, repeat_disable;
uniform sampler2D district : filter_nearest, repeat_disable;
uniform vec2 origin;
uniform float zoom;
uniform float span;
uniform float frame;
uniform bool tempest;
#include "res://scripts/current.gdshaderinc"

#include "res://scripts/illumination.gdshaderinc"
#include "res://scripts/deposition.gdshaderinc"
#include "res://scripts/char.gdshaderinc"
void fragment(){
	vec2 screen=UV*vec2(640.,360.);
	vec2 world=(origin+(screen-vec2(320.,177.))/zoom+vec2(320.,177.))/32.;
	vec2 cell=floor(world);
	vec2 coord=(cell+.5)/span;
	vec4 info=round(texture(district,coord)*255.);
	vec2 p=floor(world*128.)/128.;
	vec2 wav=vec2(sin(p.y*19.)+sin(p.y*54.),cos(p.x*22.)+sin(p.x*57.));
	float k=round(texture(district,(world+wav*.029)/span).r*255.);
	vec2 tile=vec2(mod(k,3.),floor(k/3.));
	vec2 st=world*.5;
	vec2 grid=vec2(3.,2.);
	vec2 uv=(tile+fract(st))/grid;
	vec3 soil=textureGrad(earth,uv,dFdx(st/grid),dFdy(st/grid)).rgb;
	soil=scorch(soil,world);
	vec3 color=soil;
	if (info.b>=128.) {
		float mask=mod(info.b,16.);
		float spring=floor(mod(info.b,128.)/32.);
		float cut=mod(floor(info.b/16.),2.);
		vec4 water=current_color(fract(world),vec4(info.g,mask,info.a,spring),vec4(cell,frame,cut),tempest);
		color=mix(soil,water.rgb,water.a);
	}
	bool wet=info.b>=128. && info.g>0.;
	vec2 shift=wet?vec2(.084*sin(floor(world.y*84.)*2.9+frame*.392699),0.):vec2(0.);
	vec3 lit=illuminate(deposit(color,world,wet),world+shift,wet?.85:0.);
	if(info.b>=160. && length(fract(world)-.5)<.11) lit=max(lit,color);
	color=lit;
	if (min(cell.x,cell.y)<0. || max(cell.x,cell.y)>=span) color=vec3(.086,.137,.173);
	COLOR=vec4(color,1.);
}
