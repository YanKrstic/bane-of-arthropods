shader_type spatial;
render_mode depth_draw_never;
uniform int count;
uniform vec4 centers[24];
uniform vec4 colors[24];
varying vec3 rest;

void vertex() {
	rest = vec3(UV, UV2.x);
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX,1.);
	POSITION.z += 0.000002 * POSITION.w;
}

void fragment() {
	vec3 tint = vec3(0.);
	float alpha = 0.;
	for (int i=0; i<count; i++) {
		vec3 d = (rest - centers[i].xyz) / centers[i].w;
		if (dot(d,d)<1.8) {
			// Distort each spot in bind space so the uneven edges move with it.
			vec3 warp = sin(rest.yzx*134. + rest.zxy*73.);
			d += warp*.14;
			d.x *= 1.25;
			float r = length(d) + .08*sin(15.*(d.y+d.z));
			float drops = min(length(d-vec3(.74,.58,0.)),length(d+vec3(.47,.81,0.)));
			float ink = max(1.-smoothstep(.54,.68,r),1.-smoothstep(.10,.19,drops));
			float a = colors[i].w*ink;
			tint = mix(tint,colors[i].rgb,a);
			alpha = mix(alpha,1.,a);
		}
	}
	if (alpha<0.01) { discard; }
	ALBEDO = tint / alpha;
	ALPHA = alpha;
	ROUGHNESS = 0.44;
}
