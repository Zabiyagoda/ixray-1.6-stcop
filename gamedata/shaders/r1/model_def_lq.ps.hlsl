#include "common.hlsli"
#include "lowpoly.hlsli"
#include "shared\dxt1.hlsli"

struct v2p
{
    float2 tc0 : TEXCOORD0; // base
    float lp_dist : TEXCOORD1; // distance to the camera (the lmap coordinate was never written here)
    float3 c0 : COLOR0; // sun
    float fog : FOG;
};

// Pixel
float4 main(v2p I) : COLOR
{
    float4 t_base = CorrectDXT1Alpha(tex2D(s_base, I.tc0));
    t_base.rgb = LowPolyBase(t_base.rgb, I.tc0, I.lp_dist, lowpoly_levels.w);

    float3 light = I.c0;
    float3 final = light * t_base * 2.0f;
    final = lerp(fog_color.xyz, final, I.fog);

    // out
    return float4(final.r, final.g, final.b, t_base.a);
}
