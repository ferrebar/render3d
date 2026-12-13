[[vk::binding(0, 0)]] Sampler2D depths;

struct FragmentIn {
  [[vk::location(0)]] float3 n : TEXCOORD0;
  [[vk::location(1)]] float4 tint : COLOR0;
  [[vk::location(2)]] float3 shadow : TEXCOORD1;
  [[vk::location(3)]] nointerpolation float3 light : TEXCOORD2;
};

float visibility(float3 shadow, float slope) {
  if (any(abs(shadow.xy) > float2(1.0)) || shadow.z < 0.0 || shadow.z > 1.0) {
    return 1.0;
  }
  uint w, h;
  depths.GetDimensions(w, h);
  int2 size = int2(w, h);
  float2 pixel = (shadow.xy * 0.5 + 0.5) * float2(size) - 0.5;
  float2 f = frac(pixel);
  float lit = 0.0;
  float bias = (0.65 + 1.7 * slope) / float(size.x);
  for (int y = -1; y <= 2; ++y) {
    for (int x = -1; x <= 2; ++x) {
      int2 offset = int2(x, y);
      float2 weight = max(float2(0.0), 2.0 - abs(float2(offset) - f));
      int2 at = clamp(int2(floor(pixel)) + offset, int2(0), size - 1);
      lit += weight.x * weight.y * step(shadow.z - bias, depths.Load(int3(at, 0)).r);
    }
  }
  return lit / 16.0;
}

[shader("fragment")]
float4 main(FragmentIn input) : SV_Target0 {
  float3 N = normalize(input.n);
  float lambert = max(0.0, dot(N, input.light));
  float3 sky = lerp(float3(0.23, 0.19, 0.20), float3(0.36, 0.47, 0.60), N.y * 0.5 + 0.5);
  float3 direct = float3(1.15, 1.0, 0.75) * lambert * visibility(input.shadow, 1.0 - lambert);
  return float4(input.tint.rgb * (sky + direct + input.tint.a), 1.0);
}
