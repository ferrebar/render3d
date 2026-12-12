#version 450
layout(location=0) in vec3 position;
layout(location=2) in mat4 model;
layout(push_constant) uniform View { mat4 clip; } view;
void main() { gl_Position = view.clip * model * vec4(position,1.0); }
