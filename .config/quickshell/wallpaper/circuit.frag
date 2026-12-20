#version 440
// Light pulses running along the circuit traces (quickshell/Wallpaper.qml).
// traceData and traceGlow come from generate.py. Rebuild circuit.frag.qsb after a change:
//   /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o circuit.frag.qsb circuit.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;      // seconds
    float speed;     // cells per second
    float density;   // share of traces carrying pulses
    vec2 cropScale;  // visible part of the picture, as PreserveAspectCrop shows it
    vec2 cropOffset;
};

layout(binding = 1) uniform sampler2D picture;
layout(binding = 2) uniform sampler2D traceData; // sampled without filtering: it holds numbers
layout(binding = 3) uniform sampler2D traceGlow;

const vec3 BLUE = vec3(0.369, 0.631, 1.0);
const vec3 PURPLE = vec3(0.741, 0.369, 1.0);
const vec3 CYAN = vec3(0.369, 0.945, 1.0);
const float SPACING = 18.0; // cells between two pulses on a trace
const float TAIL = 1.3;     // cells
const float CYCLE = 9.0;    // seconds before a trace may switch on or off

float hash(float n) {
    return fract(sin(n * 91.345) * 47453.5453);
}

// Same ramp as the picture: blue, purple at 0.6, cyan
vec3 tint(float level) {
    float t = level / 3.0;
    return t < 0.6 ? mix(BLUE, PURPLE, t / 0.6) : mix(PURPLE, CYAN, (t - 0.6) / 0.4);
}

void main() {
    vec2 uv = cropOffset + qt_TexCoord0 * cropScale;
    vec3 col = texture(picture, uv).rgb;
    float glow = texture(traceGlow, uv).r;
    if (glow > 0.0) {
        vec3 d = floor(texture(traceData, uv).rgb * 255.0 + 0.5);
        float arc = (d.r * 256.0 + d.g) / 128.0; // cells along the trace
        float level = floor(d.b / 64.0);
        float id = mod(d.b, 64.0);
        // each trace id is on or off for a cycle, fading in and out at its edges
        float phase = time / CYCLE + hash(id);
        float on = step(hash(id * 13.1 + floor(phase)), density)
                 * smoothstep(0.0, 0.12, fract(phase)) * smoothstep(1.0, 0.88, fract(phase));
        // sharp front, exponential tail behind it
        float behind = fract((time * speed - arc) / SPACING);
        float k = on * exp(-behind * SPACING / TAIL) * glow;
        col += tint(level) * k * 0.95 + vec3(1.0) * k * step(0.97, glow) * 0.25;
    }
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
