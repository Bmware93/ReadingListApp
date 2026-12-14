//
//  Shelf.metal
//  ReadingListApp
//
//  PROTOTYPE shaders for the shelf direction. Used only by ShelfPrototypeView.
//

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

static float shelfHash(float2 p) {
    return fract(sin(dot(p, float2(127.1, 311.7))) * 43758.5453);
}

static float shelfNoise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float a = shelfHash(i);
    float b = shelfHash(i + float2(1, 0));
    float c = shelfHash(i + float2(0, 1));
    float d = shelfHash(i + float2(1, 1));
    float2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Turns a flat spine color into cloth: a rounded spine that falls off
// at the edges, light from above, fine grain, and a soft sheen whose
// position comes from device tilt / scroll (sheen is -1...1).
[[ stitchable ]] half4 shelfSpineMaterial(float2 position, half4 color,
                                          float2 size, float sheen, float seed) {
    if (color.a == 0.0h) { return color; }

    float x = position.x / size.x;
    float y = position.y / size.y;

    // Rounded spine: darker toward both edges
    float curve = pow(max(sin(x * M_PI_F), 0.0), 0.55);  // max() avoids NaN at the edges
    float shade = mix(0.5, 1.04, curve);

    // Light from above the shelf
    float top = mix(1.06, 0.88, y);

    // Cloth: a faint weave plus low-frequency mottling
    float weave = sin(position.x * 2.6) * sin(position.y * 2.6) * 0.018;
    float grain = (shelfNoise(position * 0.9 + seed * 37.0) - 0.5) * 0.08
                + (shelfNoise(position * 0.12 + seed * 11.0) - 0.5) * 0.06;

    // Sheen: a soft vertical highlight that slides across the spine
    float center = 0.5 + sheen * 0.45;
    float band = exp(-pow((x - center) * 4.5, 2.0)) * 0.16 * (1.0 - abs(sheen) * 0.4);

    half3 rgb = color.rgb * half(shade * top) + half(grain + weave + band) * color.a;
    return half4(clamp(rgb, half3(0.0h), half3(1.0h)), color.a);
}

// Shockwave when a finished book lands. Adapted from Apple's WWDC24
// "Create custom visual effects with SwiftUI" ripple.
[[ stitchable ]] half4 shelfRipple(float2 position, SwiftUI::Layer layer,
                                   float2 origin, float time, float amplitude,
                                   float frequency, float decay, float speed) {
    float distance = length(position - origin);
    float t = max(0.0, time - distance / speed);
    float amount = amplitude * sin(frequency * t) * exp(-decay * t);
    float2 direction = distance > 0.0 ? normalize(position - origin) : float2(0.0);
    half4 color = layer.sample(position + amount * direction);
    color.rgb += 0.18 * (amount / amplitude) * color.a;
    return color;
}
