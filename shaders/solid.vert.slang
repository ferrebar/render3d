struct View {
  float4x4 clip;
  float4x4 sun;
};

[[vk::push_constant]] View view;

struct VertexIn {
  [[vk::location(0)]] float3 position : POSITION;
  [[vk::location(1)]] float3 normal : NORMAL;
  [[vk::location(2)]] float4 model0 : TEXCOORD0;
  [[vk::location(3)]] float4 model1 : TEXCOORD1;
  [[vk::location(4)]] float4 model2 : TEXCOORD2;
  [[vk::location(5)]] float4 model3 : TEXCOORD3;
  [[vk::location(6)]] float4 material : COLOR0;
};

struct VertexOut {
  float4 position : SV_Position;
  [[vk::location(0)]] float3 n : TEXCOORD0;
  [[vk::location(1)]] float4 tint : COLOR0;
  [[vk::location(2)]] float3 shadow : TEXCOORD1;
  [[vk::location(3)]] nointerpolation float3 light : TEXCOORD2;
};

[shader("vertex")]
VertexOut main(VertexIn input) {
  float4 p = input.model0 * input.position.x
           + input.model1 * input.position.y
           + input.model2 * input.position.z
           + input.model3;
  float3 c0 = input.model0.xyz;
  float3 c1 = input.model1.xyz;
  float3 c2 = input.model2.xyz;
  float3 cof0 = cross(c1, c2);
  float3 cof1 = cross(c2, c0);
  float3 cof2 = cross(c0, c1);
  float det = dot(c0, cof0);

  VertexOut out;
  out.n = (cof0 * input.normal.x + cof1 * input.normal.y + cof2 * input.normal.z) / det;
  out.tint = input.material;
  out.shadow = mul(view.sun, p).xyz;
  out.light = normalize(-view.sun[2].xyz);
  out.position = mul(view.clip, p);
  return out;
}
