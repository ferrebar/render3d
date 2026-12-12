#version 450
layout(location=0) in vec3 position;
layout(location=1) in vec3 normal;
layout(location=2) in mat4 model;
layout(location=6) in vec4 material;
layout(push_constant) uniform View { mat4 clip; mat4 sun; } view;
layout(location=0) out vec3 n;
layout(location=1) out vec4 tint;
layout(location=2) out vec3 shadow;
layout(location=3) flat out vec3 light;
void main() {
    vec4 p = model * vec4(position, 1.0);
    n = transpose(inverse(mat3(model))) * normal;
    tint = material;
    shadow = (view.sun * p).xyz;
    light = normalize(-transpose(mat3(view.sun))[2]);
    gl_Position = view.clip * p;
}
