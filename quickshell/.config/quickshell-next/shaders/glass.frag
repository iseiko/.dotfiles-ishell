#version 440
// Frosted pane: the wallpaper behind this item, blurred and clipped to a rounded rect.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec2 screen;
    vec2 origin;
    vec2 texSize;
    float radius;
    float blur;
};
layout(binding = 1) uniform sampler2D source;

vec2 coverUv(vec2 screenPx) {
    vec2 tex = max(texSize, vec2(1.0));
    float scale = max(screen.x / tex.x, screen.y / tex.y);
    vec2 drawn = tex * scale;
    vec2 offset = (screen - drawn) * 0.5;
    vec2 img = (screenPx - offset) / max(scale, 0.0001);
    return clamp(img / tex, 0.0, 1.0);
}

void main() {
    vec2 p = qt_TexCoord0 * size;
    vec2 h = size * 0.5;
    float r = min(radius, min(h.x, h.y));
    vec2 q = abs(p - h) - h + r;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    float aa = max(fwidth(d), 0.0001);
    float mask = clamp(0.5 - d / aa, 0.0, 1.0);

    vec2 screenPx = origin + p;
    vec4 c = vec4(0.0);
    float total = 0.0;
    for (int i = -2; i <= 2; i++) {
        for (int j = -2; j <= 2; j++) {
            vec2 tap = vec2(float(i), float(j));
            float w = exp(-dot(tap, tap) / 4.0);
            c += texture(source, coverUv(screenPx + tap * blur)) * w;
            total += w;
        }
    }
    c /= total;
    fragColor = c * mask * qt_Opacity;
}
