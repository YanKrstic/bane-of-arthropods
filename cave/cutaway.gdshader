shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform vec4 subjects[8];
uniform vec3 hollow;
uniform int count = 0;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	// Cut away only stone above the subject and between it and the
	// fixed isometric camera. Keep terrain under the feet intact.
	vec3 sight = normalize(vec3(14.0,21.0,14.0));
	for (int i=0; i<count; i++) {
		vec3 delta = world - subjects[i].xyz;
		float front = dot(delta,sight);
		if (front > 0.18 && delta.y > -0.38) {
			float dist = length(delta-front*sight);
			float edge = clamp((dist-subjects[i].w)*3.0,0.0,1.0);
			if (edge < fract(dot(floor(FRAGCOORD.xy),vec2(0.754877,0.56984)))) {
				discard;
			}
		}
	}
	// The top of the perimeter falls into shadow beyond the walkable rock.
	float first = length(world.xz)-14.9;
	float second = length(world.xz-hollow.xy)-hollow.z;
	float passage = length(world.xz-vec2(0.0, clamp(world.z, 11.0, 23.0)))-6.2;
	float rim = smoothstep(-1.4, 2.2, min(min(first,second),passage));
	ALBEDO = COLOR.rgb * (1.0 - 0.985 * rim);
	ROUGHNESS = 0.91;
}
