#version 440
// Pill track with a flat-edged fill clipped to the pill, in a single pass.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float fill;
    vec4 track;
    vec4 ink;
};

void main() {
    vec2 p = qt_TexCoord0 * size;
    vec2 h = size * 0.5;
    float r = min(h.x, h.y);
    vec2 q = abs(p - h) - h + r;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    float aa = max(fwidth(d), 0.0001);
    float mask = clamp(0.5 - d / aa, 0.0, 1.0);
    float f = clamp((fill * size.x - p.x) / aa + 0.5, 0.0, 1.0);
    fragColor = mix(track, ink, f) * mask * qt_Opacity;
}
