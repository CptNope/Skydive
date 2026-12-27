shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D terrain : filter_nearest, repeat_disable;
uniform sampler2D earth : source_color, filter_nearest_mipmap, repeat_disable;
uniform float span;
#include "res://scripts/illumination.gdshaderinc"
#include "res://scripts/deposition.gdshaderinc"
#include "res://scripts/char.gdshaderinc"

void fragment() {
	vec2 world = UV * span;
	vec2 p = floor(world*128.0)/128.0;
	vec2 edge = vec2(sin(p.y*19.0)+sin(p.y*54.0),cos(p.x*22.0)+sin(p.x*57.0));
	float k = round(texture(terrain, (world+edge*.024)/span).r*255.0);
	vec2 tile = vec2(mod(k,3.0),floor(k/3.0));
	vec2 st = world*.5;
	vec2 grid = vec2(3.0,2.0);
	vec2 uv = (tile+fract(st))/grid;
	vec3 soil = textureGrad(earth,uv,dFdx(st/grid),dFdy(st/grid)).rgb;
	ALBEDO=illuminate(deposit(scorch(soil,world),world,false),world,0.);
}
