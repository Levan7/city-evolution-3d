// SPDX-License-Identifier: GPL-2.0-or-later
// One drifting cloud layer, shaded from its density gradient. No volumetric
// ray marching, screen copies or per-cloud lights (GL Compatibility friendly).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_mix;

uniform sampler2D cloud_map : repeat_enable, filter_linear_mipmap;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.0;
uniform float storm : hint_range(0.0, 1.0) = 0.0;
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float view_opacity : hint_range(0.0, 1.0) = 1.0;
uniform vec2 drift = vec2(0.0);
uniform float camera_near = 0.035;
uniform float near_fade_width = 6.0;
varying vec3 cloud_world;

void vertex(){
	cloud_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

void fragment(){
	vec2 p=cloud_world.xz*0.018-drift;
	float broad=texture(cloud_map,p).r;
	float fine=texture(cloud_map,p*2.13+vec2(0.31,0.57)).r;
	float field=broad*0.79+fine*0.21;
	float threshold=mix(0.77,0.30,cloud_cover);
	float density=smoothstep(threshold,threshold+0.17,field);
	// Sample towards the light for a sculpted-looking illuminated rim and
	// a softer, darker body. Deliberately only three noise texture reads.
	float lit=texture(cloud_map,p+vec2(0.015,-0.010)).r;
	float rim=clamp(0.50+(broad-lit)*4.0,0.0,1.0);
	float shading=clamp(rim*0.62+(1.0-density)*0.38,0.0,1.0);
	vec3 base=mix(vec3(0.63,0.70,0.75),vec3(0.27,0.34,0.44),storm);
	vec3 top=mix(vec3(0.95,0.96,0.96),vec3(0.64,0.71,0.80),storm);
	vec3 tint=mix(base,top,shading);
	tint=mix(tint,vec3(0.15,0.20,0.31)*mix(0.70,1.25,shading),night);
	ALBEDO=OUTPUT_IS_SRGB ? tint : mix(tint/12.92,pow((tint+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),tint));
	// Soft fade at the finite cloud layer edge; the mesh follows the camera
	// while the cloud coordinates remain fixed in world space.
	float edge=1.0-smoothstep(180.0,250.0,length(cloud_world.xz-CAMERA_POSITION_WORLD.xz));
	// A horizontal plane can intersect the camera's near clip plane at
	// certain isometric zooms. Fade using view-space depth instead of
	// drawing an abrupt horizontal cut. Also soften fragments at grazing
	// distances as the camera crosses the layer during free flight.
	// Derivative-based minimum feather keeps the transition soft even
	// at steep viewing angles and unusual window resolutions.
	float feather=max(near_fade_width,36.0*fwidth(VERTEX.z));
	float near_fade=smoothstep(0.0,feather,max(0.0,-VERTEX.z-camera_near));
	ALPHA=density*view_opacity*edge*near_fade;
}
