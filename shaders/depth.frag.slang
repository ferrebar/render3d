[shader("fragment")]
float main(float4 fragCoord : SV_Position) : SV_Target0 {
  return fragCoord.z;
}
