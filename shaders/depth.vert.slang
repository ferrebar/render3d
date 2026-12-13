struct View {
  float4x4 clip;
};

[[vk::push_constant]] View view;

struct VertexIn {
  [[vk::location(0)]] float3 position : POSITION;
  [[vk::location(2)]] float4 model0 : TEXCOORD0;
  [[vk::location(3)]] float4 model1 : TEXCOORD1;
  [[vk::location(4)]] float4 model2 : TEXCOORD2;
  [[vk::location(5)]] float4 model3 : TEXCOORD3;
};

[shader("vertex")]
float4 main(VertexIn input) : SV_Position {
  float4 p = input.model0 * input.position.x
           + input.model1 * input.position.y
           + input.model2 * input.position.z
           + input.model3;
  return mul(view.clip, p);
}
