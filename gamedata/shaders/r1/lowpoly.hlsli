#ifndef LOWPOLY_HLSLI
#define LOWPOLY_HLSLI

// Low poly look for R1 textures: environment, trees, props, characters and items.
// The texture is split into triangular facets in UV space. Each facet takes the average colour of
// its area and its own brightness, so the surface looks faceted. The effect is applied to the
// texture only, before lighting, so lightmaps and fog are unchanged. There is no screen-space overlay.
// Strength depends on the distance to the camera: near gets near_strength, far gets far_strength.
// Values come from configs/ixray_postprocess.ltx, section [lowpoly], and the console variables r2_lowpoly_*.
// lowpoly_params: x = facet size in texture UV units (0 disables), y = distance where the effect starts (m),
//                 z = distance of full strength (m), w = facet brightness variation
// lowpoly_levels: x = strength near, y = strength far, z = overall scale (0 disables), w = unused
uniform float4 lowpoly_params;
uniform float4 lowpoly_levels;

float LowPolyHash(float2 p)
{
    return frac(sin(dot(p, float2(12.9898f, 78.233f))) * 43758.5453f);
}

// Distance to the camera, recovered from the fog factor of calc_fogging(). The fog is linear in
// distance between fog_params.y (near) and fog_params.z (far), so the distance is exact inside that range
// and clamps to it outside. This works for every shader that already has the FOG input.
float LowPolyDistance(float fogFactor)
{
    return lerp(fog_params.y, fog_params.z, saturate(1.0f - fogFactor));
}

float LowPolyStrength(float dist)
{
    const float t = saturate((dist - lowpoly_params.y) / max(lowpoly_params.z - lowpoly_params.y, 0.01f));
    return lerp(lowpoly_levels.x, lowpoly_levels.y, t);
}

// Average colour of the facet under uv. The cell is split along its anti-diagonal.
// Each facet is averaged over its centroid and the three points halfway between the centroid and the corners.
float3 LowPolyFacetColor(float2 uv, float cell, out float shade)
{
    const float2 p = uv / cell;
    const float2 g = floor(p);
    const float2 local = p - g;

    float2 v0;
    float2 v1;
    float2 v2;
    float2 key;
    if ((local.x + local.y) > 1.0f)
    {
        v0 = float2(1.0f, 0.0f);
        v1 = float2(1.0f, 1.0f);
        v2 = float2(0.0f, 1.0f);
        key = g + float2(0.37f, 0.71f);
    }
    else
    {
        v0 = float2(0.0f, 0.0f);
        v1 = float2(1.0f, 0.0f);
        v2 = float2(0.0f, 1.0f);
        key = g + float2(0.13f, 0.29f);
    }

    const float2 c = (v0 + v1 + v2) / 3.0f;
    const float2 origin = g * cell;
    float3 col = tex2D(s_base, origin + c * cell).rgb;
    col += tex2D(s_base, origin + (c + v0) * 0.5f * cell).rgb;
    col += tex2D(s_base, origin + (c + v1) * 0.5f * cell).rgb;
    col += tex2D(s_base, origin + (c + v2) * 0.5f * cell).rgb;

    shade = LowPolyHash(key);
    return col * 0.25f;
}

// Base colour with the low poly look applied.
// orig: texture sample at uv, fogFactor: the I.fog value of the shader (distance to the camera).
float3 LowPolyBase(float3 orig, float2 uv, float fogFactor)
{
    if (lowpoly_params.x <= 0.0f || lowpoly_levels.z <= 0.0f)
        return orig;

    const float s = saturate(LowPolyStrength(LowPolyDistance(fogFactor)) * lowpoly_levels.z);
    if (s <= 0.0f)
        return orig;

    float shade;
    float3 facet = LowPolyFacetColor(uv, lowpoly_params.x, shade);
    facet *= 1.0f + (shade - 0.5f) * 2.0f * lowpoly_params.w;
    // Never brighter than the texel itself, so no facet stands out as a light spot.
    facet = min(facet, orig * 1.1f + 0.02f);
    return lerp(orig, facet, s);
}

#endif
