#include "common.hlsli"

// PS1-style look for the R1 renderer, reworked to avoid the grid pattern.
// Pixel snapping is kept small, colour quantisation and ordered dither are off by default,
// and scanline darkening was removed (it produced the visible grid). Animated grain replaces it.
// It runs on the 3D frame before the interface is drawn, so dialogues and small text stay sharp.
// ps1_params:  x = pixel block size (px), y = colour levels per channel (<= 1 disables), z = dither amount, w = grain amount
// ps1_params2: x = vignette amount, y = desaturation, z = blend strength with the original frame
// ps1_seed:    x = frame counter (changes every frame, drives the grain animation)
// screen_res:  x = render target width, y = render target height, zw = 1/size (set by the render target)
uniform float4 screen_res;
uniform float4 ps1_params;
uniform float4 ps1_params2;
uniform float4 ps1_seed;
uniform sampler2D s_image;

struct v2p
{
    float2 tc0 : TEXCOORD0;
    float4 HPos : POSITION;
};

// 4x4 Bayer threshold in [0, 1). Arithmetic only, so it compiles for SM 3.0.
float Bayer2(float2 a)
{
    a = floor(a);
    return frac(a.x * 0.5f + a.y * a.y * 0.75f);
}

float Bayer4(float2 a)
{
    return Bayer2(0.5f * a) * 0.25f + Bayer2(a);
}

// Hash noise in [0, 1). Unlike a regular pattern it does not repeat on a grid.
float Hash(float2 p)
{
    return frac(sin(dot(p, float2(12.9898f, 78.233f))) * 43758.5453f);
}

float4 main(v2p I) : COLOR
{
    const float2 screen = screen_res.xy;
    const float pixel = max(ps1_params.x, 1.0f);
    const float levels = ps1_params.y;
    const float dither = ps1_params.z;
    const float grain = saturate(ps1_params.w);
    const float vignette = saturate(ps1_params2.x);
    const float desat = saturate(ps1_params2.y);
    const float strength = saturate(ps1_params2.z);

    // Snap to the centre of the pixel block that contains this screen pixel
    const float2 pixelPos = I.tc0 * screen;
    const float2 block = floor(pixelPos / pixel);
    const float2 snappedUV = (block + 0.5f) * pixel / screen;

    const float3 original = tex2D(s_image, I.tc0).rgb;
    float3 col = tex2D(s_image, snappedUV).rgb;

    // Desaturate towards luminance
    const float lum = dot(col, float3(0.299f, 0.587f, 0.114f));
    col = lerp(col, float3(lum, lum, lum), desat);

    // Optional colour quantisation with ordered dithering (off by default)
    if (levels > 1.0f)
    {
        const float threshold = Bayer4(block) - 0.5f;
        col = floor(col * levels + 0.5f + threshold * dither) / levels;
    }

    // Animated film grain: zero-mean, per screen pixel, changes every frame
    const float n = Hash(floor(pixelPos) + ps1_seed.x * float2(17.0f, 31.0f)) - 0.5f;
    col += n * grain * 0.2f;

    // Vignette: no darkening in the centre, full effect in the corners
    const float edge = saturate(distance(I.tc0, float2(0.5f, 0.5f)) * 1.41421f);
    col *= 1.0f - vignette * edge * edge;

    return float4(lerp(original, saturate(col), strength), 1.0f);
}
