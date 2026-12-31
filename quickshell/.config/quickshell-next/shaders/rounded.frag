#version 440
// Image cropped to fill, with rounded corners and an optional soft blur, in a single pass.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec2 crop;      // visible fraction of the texture on each axis
    float radius;
    float bottomRadius;
    float blur;
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 p = qt_TexCoord0 * size;
    vec2 h = size * 0.5;
    float r = min(p.y < h.y ? radius : bottomRadius, min(h.x, h.y));
    vec2 q = abs(p - h) - h + r;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    float aa = max(fwidth(d), 0.0001);
    float mask = clamp(0.5 - d / aa, 0.0, 1.0);

    vec2 uv = (qt_TexCoord0 - 0.5) * crop + 0.5;
    vec4 c;
    if (blur > 0.0) {
        // Tent-filtered 5x5 taps over a pre-shrunk, linearly filtered texture
        c = vec4(0.0);
        float total = 0.0;
        for (int i = -2; i <= 2; i++) {
            for (int j = -2; j <= 2; j++) {
                vec2 o = vec2(float(i), float(j));
                float w = exp(-dot(o, o) / 4.0);
                c += texture(source, clamp(uv + o * blur * 0.5, 0.0, 1.0)) * w;
                total += w;
            }
        }
        c /= total;
    } else {
        c = texture(source, uv);
    }
    fragColor = c * mask * qt_Opacity;
}
