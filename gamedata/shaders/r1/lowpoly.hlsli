#ifndef LOWPOLY_HLSLI
#define LOWPOLY_HLSLI

// PS1 look for R1, after the PSX-Core shader (Minecraft). Two parts, both controlled from configs/ixray_postprocess.ltx, section [lowpoly]:
// 1. Colour (pixel shaders, LowPolyBase): every texel is rounded to `colors` levels per channel (31 = 5 bit, like the PlayStation).
//    The rounding is dithered per pixel with interleaved gradient noise. The dither is unbiased, so the average brightness
//    of the texture is kept: grass and foliage get banded, not darker. There is no grid and no screen-space overlay.
// 2. Geometry (vertex shaders, PsxSnapWorld): world vertices snap to a grid that is 0 close to the camera and grows with the
//    distance up to `snap` metres. The geometry jitters slightly while the camera moves, as PS1 geometry does.
// Strength of the colour part depends on the distance: near gets near_strength, far gets far_strength.
// lowpoly_params: x = colour levels per channel (0 disables), y = distance where the effect starts (m),
//                 z = distance of full strength (m), w = dither amount (0..1)
// lowpoly_levels: x = colour strength near, y = colour strength far, z = overall scale (0 disables), w = snap cell at full distance (m, 0 disables)
uniform float4 lowpoly_params;
uniform float4 lowpoly_levels;

// Interleaved gradient noise in [0,1). Unlike a Bayer matrix it has no visible grid.
float LowPolyNoise(float2 p)
{
    return frac(52.9829189f * frac(dot(p, float2(0.06711056f, 0.00583715f))));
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

// Base colour with the PS1 colour look applied.
// orig: texture sample at uv, fogFactor: the I.fog value of the shader (distance to the camera).
float3 LowPolyBase(float3 orig, float2 uv, float fogFactor)
{
    if (lowpoly_params.x <= 0.0f || lowpoly_levels.z <= 0.0f)
        return orig;

    const float s = saturate(LowPolyStrength(LowPolyDistance(fogFactor)) * lowpoly_levels.z);
    if (s <= 0.0f)
        return orig;

    const float levels = lowpoly_params.x;
    // Dither 0 rounds to nearest, dither 1 uses the full noise range. Both average to the original colour.
    const float noise = lerp(0.5f, LowPolyNoise(floor(uv * 256.0f)), saturate(lowpoly_params.w));
    const float3 q = floor(orig * levels + noise) / levels;
    return lerp(orig, q, s);
}

// World space vertex snapping for the static world vertex shaders (input P in world coordinates).
// The grid is 0 up to the start distance and grows linearly to lowpoly_levels.w metres at the full strength distance.
// The cell depends only on the vertex position, so shared vertices snap the same way and do not crack.
float4 PsxSnapWorld(float4 P)
{
    if (lowpoly_levels.w <= 0.0f)
        return P;

    const float t = saturate((distance(P.xyz, eye_position) - lowpoly_params.y) / max(lowpoly_params.z - lowpoly_params.y, 0.01f));
    const float cell = lowpoly_levels.w * t;
    if (cell < 0.001f)
        return P;

    P.xyz = floor(P.xyz / cell + 0.5f) * cell;
    return P;
}

#endif
