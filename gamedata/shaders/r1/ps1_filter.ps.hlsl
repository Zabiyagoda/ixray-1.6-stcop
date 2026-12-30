#include "common.hlsli"

// PS1-style look for the R1 renderer.
// Effects, in the order they are applied:
//   1. Low poly facets (ps1_params3.x = facet size in px, 0 disables). Every cell is split into two
//      triangles, each triangle gets the average colour of its area and its own brightness.
//      There are no lines between facets, so it does not look like a screen overlay.
//   2. Optional pixel snapping (ps1_params.x), colour quantisation with dither (ps1_params.y/z).
//   3. Optional animated film grain (ps1_params.w). Off by default.
//   4. Desaturation and vignette.
// It runs on the 3D frame before the interface is drawn, so dialogues and small text stay sharp.
// ps1_params:  x = pixel block size (px), y = colour levels per channel (<= 1 disables), z = dither amount, w = grain amount
// ps1_params2: x = vignette amount, y = desaturation, z = blend strength with the original frame
// ps1_params3: x = low poly facet size (px, 0 disables), y = facet brightness variation
// ps1_seed:    x = frame counter (drives the grain animation)
// screen_res:  x = render target width, y = render target height, zw = 1/size (set by the render target)
uniform float4 screen_res;
uniform float4 ps1_params;
uniform float4 ps1_params2;
uniform float4 ps1_params3;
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

float3 SamplePixel(float2 pixel, float2 screen)
{
    return tex2D(s_image, pixel / screen).rgb;
}

// Colour of the low poly facet under pixel position p (in screen pixels).
// The cell is split along its anti-diagonal. Each facet is averaged over its centroid and the
// three points halfway between the centroid and each corner.
float3 FacetColor(float2 p, float cell, float2 screen, out float facetBrightness)
{
    const float2 g = floor(p / cell);
    const float2 local = p - g * cell;
    const float2 origin = g * cell;
    const bool upper = (local.x + local.y) > cell;

    float2 v0;
    float2 v1;
    float2 v2;
    float2 key;
    if (upper)
    {
        v0 = float2(cell, 0.0f);
        v1 = float2(cell, cell);
        v2 = float2(0.0f, cell);
        key = g + float2(0.37f, 0.71f);
    }
    else
    {
        v0 = float2(0.0f, 0.0f);
        v1 = float2(cell, 0.0f);
        v2 = float2(0.0f, cell);
        key = g + float2(0.13f, 0.29f);
    }

    const float2 c = (v0 + v1 + v2) / 3.0f;
    float3 col = SamplePixel(origin + c, screen);
    col += SamplePixel(origin + (c + v0) * 0.5f, screen);
    col += SamplePixel(origin + (c + v1) * 0.5f, screen);
    col += SamplePixel(origin + (c + v2) * 0.5f, screen);
    col *= 0.25f;

    facetBrightness = Hash(key);
    return col;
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
    const float facetSize = ps1_params3.x;
    const float facetShade = saturate(ps1_params3.y);

    const float2 pixelPos = I.tc0 * screen;
    const float3 original = tex2D(s_image, I.tc0).rgb;

    float3 col;
    if (facetSize >= 2.0f)
    {
        float brightness;
        col = FacetColor(pixelPos, facetSize, screen, brightness);
        // Each facet is slightly lighter or darker than its neighbours
        col *= 1.0f + (brightness - 0.5f) * 2.0f * facetShade;
    }
    else
    {
        // Snap to the centre of the pixel block that contains this screen pixel
        const float2 block = floor(pixelPos / pixel);
        const float2 snappedUV = (block + 0.5f) * pixel / screen;
        col = tex2D(s_image, snappedUV).rgb;
    }

    // Desaturate towards luminance
    const float lum = dot(col, float3(0.299f, 0.587f, 0.114f));
    col = lerp(col, float3(lum, lum, lum), desat);

    // Optional colour quantisation with ordered dithering (off by default)
    if (levels > 1.0f)
    {
        const float threshold = Bayer4(floor(pixelPos / pixel)) - 0.5f;
        col = floor(col * levels + 0.5f + threshold * dither) / levels;
    }

    // Optional animated film grain (off by default)
    if (grain > 0.0f)
    {
        const float n = Hash(floor(pixelPos) + ps1_seed.x * float2(17.0f, 31.0f)) - 0.5f;
        col += n * grain * 0.2f;
    }

    // Vignette: no darkening in the centre, full effect in the corners
    const float edge = saturate(distance(I.tc0, float2(0.5f, 0.5f)) * 1.41421f);
    col *= 1.0f - vignette * edge * edge;

    return float4(lerp(original, saturate(col), strength), 1.0f);
}
