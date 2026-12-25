#version 440
// SPDX-License-Identifier: GPL-3.0-or-later
// Marches up through the heights Aurora.java's table covers. Additive (alpha 0).
#extension GL_GOOGLE_include_directive : require
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    float aspect, tanFov, seconds, look, from, span, peak;
    vec4 camR, camU, camF, shape; // shape: strength, twist, distance north (km), steps
};
layout(binding = 1) uniform sampler2D table;
#include "common.glsl"

float density(vec2 g) {
    float t = seconds * 0.05, twist = shape.y;
    float centre = -shape.z;
    vec2 q = g / 100.0;
    q += twist * 0.9 * vec2(noise(vec3(q * 0.45, t)) - 0.5, noise(vec3(q * 0.45 + 7.0, t)) - 0.5);
    float z = q.y * 100.0;
    if (look < 0.5) { // curtains: a few folded sheets running east to west
        float sum = 0.0;
        for (int k = 0; k < 3; k++) {
            float fk = float(k);
            float at = centre + (fk - 1.0) * 230.0 + 150.0 * (noise(vec3(q.x * 0.35, fk * 3.1, t)) - 0.5) + 40.0 * sin(q.x * 2.1 + t * 6.0 + fk * 2.0);
            float off = (z - at) / 16.0;
            sum += exp(-off * off) * (0.25 + 1.5 * pow(noise(vec3(q.x * 5.5, fk * 9.0, t * 4.0)), 2.0));
        }
        return sum;
    }
    float band = exp(-pow((z - centre) / 420.0, 2.0));
    if (look < 1.5) return band * smoothstep(0.62, 0.86, noise(vec3(q * 1.7, t * 2.0))) * 2.6; // pillars
    return band * pow(noise(vec3(q * 4.5, t * 3.0)), 5.0) * 5.0 * smoothstep(0.3, 0.7, noise(vec3(q * 0.8, t))); // rays
}

void main() {
    vec2 s = qt_TexCoord0 * 2.0 - 1.0;
    vec3 d = normalize(camF.xyz + camR.xyz * s.x * tanFov * aspect - camU.xyz * s.y * tanFov);
    vec3 sum = vec3(0);
    if (d.y > 0.02 && shape.x > 0.0) {
        int steps = int(shape.w) * 2;
        float jitter = hash(vec3(qt_TexCoord0 * 733.0, 2.0));
        for (int i = 0; i < 64; i++) {
            if (i >= steps) break;
            float u = from + span * (float(i) + jitter) / float(steps);
            float h = 85.0 + 415.0 * u * u, R = 6371.0;
            float t = sqrt(R * R * d.y * d.y + 2.0 * R * h + h * h) - R * d.y;
            float dh = 830.0 * u * span / float(steps);
            vec3 c = texture(table, vec2((u * 23.0 + 0.5) / 24.0, 0.5)).rgb;
            sum += c * c * peak * density(d.xz * t) * dh;
        }
        sum = (1.0 - exp(-0.55 * sum)) * shape.x * smoothstep(0.02, 0.2, d.y);
    }
    fragColor = vec4(sum, 0.0) * qt_Opacity;
}
