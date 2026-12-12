#version 450
layout(location=0) in vec3 n;
layout(location=1) in vec4 tint;
layout(location=2) in vec3 shadow;
layout(location=3) flat in vec3 light;
layout(set=0, binding=0) uniform sampler2D depths;
layout(location=0) out vec4 color;
float visibility(float slope) {
    if (any(greaterThan(abs(shadow.xy), vec2(1.0))) || shadow.z < 0.0 || shadow.z > 1.0) return 1.0;
    ivec2 size = textureSize(depths, 0);
    vec2 pixel = (shadow.xy * 0.5 + 0.5) * size - 0.5;
    vec2 f = fract(pixel);
    float lit = 0.0;
    float bias = (0.65 + 1.7 * slope) / float(size.x);
    for(int y=-1; y<=2; ++y) for(int x=-1; x<=2; ++x) {
        ivec2 offset = ivec2(x,y);
        vec2 w = max(vec2(0), 2.0 - abs(vec2(offset)-f));
        ivec2 at = clamp(ivec2(floor(pixel))+offset, ivec2(0), size-1);
        lit += w.x*w.y*step(shadow.z - bias, texelFetch(depths, at, 0).r);
    }
    return lit / 16.0;
}
void main() {
    vec3 N = normalize(n);
    float lambert = max(0.0, dot(N,light));
    vec3 sky = mix(vec3(0.23,0.19,0.20), vec3(0.36,0.47,0.60), N.y*0.5+0.5);
    vec3 direct = vec3(1.15,1.0,0.75) * lambert * visibility(1.0-lambert);
    color = vec4(tint.rgb * (sky + direct + tint.a),1.0);
}
