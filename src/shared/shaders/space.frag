#version 440
// SPDX-License-Identifier: GPL-3.0-or-later
// Draws the numbers SpaceSim writes: stars, black hole, planets, ring, belt, comets, meteors.
#extension GL_GOOGLE_include_directive : require
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    float aspect, tanFov, spaceShown, pixel;
    vec4 camR, camU, camF;
    vec4 head, opts, style, march, row0, row1, row2, star, hole, holeAxis, normal, belt, flatAxis;
    vec4 comet0, comet1, away0, away1, met0, met1, tail0, tail1;
    vec4 b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12;
    vec4 m0, m1, m2, m3, m4, m5, m6, m7, m8, m9, m10, m11, m12;
    vec4 a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12;
};
layout(binding = 1) uniform sampler2D skyMap;
#include "common.glsl"

vec3 toStars(vec3 d) { return vec3(dot(row0.xyz, d), dot(row1.xyz, d), dot(row2.xyz, d)); }

vec3 starField(vec3 d, float scale, float density) {
    vec3 p = d * scale, cell = floor(p);
    float h = hash(cell);
    if (h > density) return vec3(0);
    vec3 at = cell + 0.2 + 0.6 * vec3(hash(cell + 1.3), hash(cell + 2.7), hash(cell + 4.1));
    float size = max(0.05, pixel * scale * 0.8);
    float light = exp(-dot(p - at, p - at) / (size * size)) * (0.25 + 1.6 * pow(hash(cell + 7.9), 6.0));
    light *= 0.85 + 0.15 * sin(head.w * (1.0 + 3.0 * hash(cell + 9.1)) + h * 600.0);
    return light * mix(vec3(1.0, 0.8, 0.65), vec3(0.7, 0.82, 1.0), hash(cell + 5.5));
}

vec3 background(vec3 worldDir) {
    vec3 d = toStars(worldDir);
    vec3 o = d / (abs(d.x) + abs(d.y) + abs(d.z));
    vec2 uv = o.y >= 0.0 ? o.xz : (1.0 - abs(o.zx)) * vec2(o.x >= 0.0 ? 1.0 : -1.0, o.z >= 0.0 ? 1.0 : -1.0);
    vec4 t = texture(skyMap, uv * 0.5 + 0.5);
    float amount = opts.y;
    return t.rgb * t.rgb * style.w
         + amount * (starField(d, 90.0, 0.10 * t.a) * 1.4 + starField(d, 260.0, 0.22 * t.a) * 0.5);
}

// Light bending around the hole, in units of its radius; picks up the disk on the way.
vec3 sky(vec3 d) {
    float toward = dot(d, hole.xyz);
    if (toward < 0.90) return background(d);
    vec3 p = -hole.xyz * hole.w;
    p += d * max(0.0, -dot(p, d) - 18.0);
    vec3 v = d, c = cross(p, v), glow = vec3(0);
    float h2 = dot(c, c), through = 1.0, side = dot(p, holeAxis.xyz);
    int steps = int(march.x);
    for (int i = 0; i < 240; i++) {
        if (i >= steps) break;
        float r = length(p);
        if (r < 1.0) return glow;
        if (r > 20.0 && dot(p, v) > 0.0) break;
        float dt = march.y * r;
        v += -1.5 * h2 * p / pow(r, 5.0) * dt;
        vec3 next = p + v * dt;
        float nextSide = dot(next, holeAxis.xyz);
        if (nextSide * side < 0.0) {
            vec3 q = mix(p, next, side / (side - nextSide));
            float rq = length(q);
            if (rq > 2.6 && rq < 12.0) {
                vec3 e1 = normalize(cross(holeAxis.xyz, vec3(0.0, 0.0, 1.0))), e2 = cross(holeAxis.xyz, e1);
                float ang = atan(dot(q, e2), dot(q, e1)) - head.w * 3.0 / pow(rq, 1.5);
                float grain = fbm(vec3(cos(ang) * 3.0, sin(ang) * 3.0, rq * 2.2));
                float edge = smoothstep(2.6, 3.4, rq) * (1.0 - smoothstep(7.0, 12.0, rq));
                float beam = 1.0 + 0.6 * dot(normalize(cross(holeAxis.xyz, q)), -normalize(v));
                vec3 hot = mix(vec3(1.0, 0.35, 0.08), vec3(1.0, 0.88, 0.7), clamp((5.5 - rq) / 3.0, 0.0, 1.0));
                float a = edge * clamp(grain * 1.8, 0.0, 1.0);
                glow += through * hot * a * beam * beam * 1.1;
                through *= 1.0 - 0.8 * a;
            }
        }
        p = next;
        side = nextSide;
    }
    // Fade the bending out towards the edge of the region, so there is no visible circle.
    return glow + through * background(normalize(mix(d, normalize(v), smoothstep(0.90, 0.965, toward))));
}

vec3 spin(vec3 v, vec3 axis, float a) { return v * cos(a) + cross(axis, v) * sin(a) + axis * dot(axis, v) * (1.0 - cos(a)); }

vec3 surface(int type, float seed, vec3 n, vec3 axis) {
    float lat = dot(n, axis);
    vec3 q = n * 3.0 + seed;
    float f = fbm(q);
    if (type == 0) return mix(vec3(0.07, 0.04, 0.04), vec3(0.25, 0.12, 0.08), f);
    if (type == 1) return mix(vec3(0.55, 0.38, 0.18), vec3(0.95, 0.83, 0.55), fbm(q + 2.0 * f));
    if (type == 2) {
        vec3 land = mix(vec3(0.02, 0.09, 0.30), vec3(0.12, 0.30, 0.08), smoothstep(0.47, 0.52, f));
        return mix(land, vec3(0.9), smoothstep(0.50, 0.70, fbm(q * 1.7 + 5.0)));
    }
    if (type == 3) return mix(vec3(0.45, 0.25, 0.15), vec3(0.92, 0.75, 0.52), 0.5 + 0.5 * sin(lat * 19.0 + f * 4.0));
    if (type == 4) return mix(vec3(0.20, 0.50, 0.65), vec3(0.62, 0.85, 0.90), 0.5 + 0.5 * sin(lat * 9.0 + f * 3.0));
    if (type == 6) return mix(vec3(0.55, 0.30, 0.22), vec3(0.98, 0.84, 0.62), 0.5 + 0.35 * sin(lat * 22.0 + f * 5.0) + 0.3 * (fbm(q * 4.0) - 0.5));
    if (type == 7) return mix(vec3(0.55, 0.68, 0.80), vec3(0.95), f);
    return vec3(0.12 + 0.38 * f) * (0.8 + 0.4 * noise(q * 6.0));
}

struct Hit { vec3 colour; float cover, t; };

void body(vec3 d, vec4 at, vec4 meta, vec4 ax, inout Hit best, inout vec3 air) {
    float along = dot(d, at.xyz);
    if (along < ax.w) return;
    float miss2 = dot(at.xyz, at.xyz) - along * along, r2 = at.w * at.w;
    int type = int(meta.x + 0.5);
    if (type == 2 || type == 4 || type == 6) {
        float over = sqrt(max(miss2, 0.0)) / at.w - 1.0;
        if (over > 0.0) air += (type == 6 ? vec3(0.5, 0.35, 0.2) : vec3(0.15, 0.35, 0.7)) * exp(-over * 40.0) * 0.5;
    }
    float soft = pixel * along * 1.2;
    float cover = clamp((at.w - sqrt(max(miss2, 0.0))) / soft + 0.5, 0.0, 1.0);
    if (cover <= 0.0) return;
    float t = along - sqrt(max(r2 - miss2, 0.0));
    if (t >= best.t) return;
    vec3 n = normalize(d * t - at.xyz), axis = normalize(ax.xyz), toStar = normalize(star.xyz - d * t);
    vec3 base = surface(type, meta.y, spin(n, axis, -meta.z), axis);
    float day = smoothstep(-0.12, 0.35, dot(n, toStar));
    vec3 colour = base * (0.015 + 1.15 * day);
    if (type == 0) colour += vec3(1.0, 0.28, 0.02) * pow(1.0 - abs(2.0 * fbm(spin(n, axis, -meta.z) * 6.0 + meta.y) - 0.95), 12.0);
    best = Hit(colour, cover, t);
}

// How far along the ray a disk around "centre" is, and how far from the centre it is hit.
vec2 plane(vec3 d, vec3 centre) {
    float down = dot(d, normal.xyz);
    if (abs(down) < 0.0005) return vec2(-1.0);
    float t = dot(centre, normal.xyz) / down;
    return vec2(t, length(d * t - centre));
}

float toSegment(vec3 d, vec3 a, vec3 b, out float along) {
    vec3 ab = b - a;
    float best = 1e9;
    along = 0.0;
    float k = 0.5;
    for (int i = 0; i < 4; i++) { // nearest point of the segment to the line of sight
        vec3 q = a + ab * k;
        vec3 off = q - d * max(dot(q, d), 0.0);
        k = clamp(k - dot(off, ab - d * dot(ab, d)) / max(1e-6, dot(ab, ab) - dot(ab, d) * dot(ab, d)), 0.0, 1.0);
    }
    vec3 q = a + ab * k;
    float front = dot(q, d);
    if (front <= 0.0) return best;
    along = k;
    return length(q - d * front) / front; // as an angle
}

void main() {
    vec2 s = qt_TexCoord0 * 2.0 - 1.0;
    vec3 d = normalize(camF.xyz + camR.xyz * s.x * tanFov * aspect - camU.xyz * s.y * tanFov);
    vec3 colour;
    if (spaceShown > 0.5) {
        colour = sky(d);
        Hit best = Hit(vec3(0), 0.0, 1e9);
        vec3 air = vec3(0);
        body(d, b0, m0, a0, best, air); body(d, b1, m1, a1, best, air); body(d, b2, m2, a2, best, air);
        body(d, b3, m3, a3, best, air); body(d, b4, m4, a4, best, air); body(d, b5, m5, a5, best, air);
        body(d, b6, m6, a6, best, air); body(d, b7, m7, a7, best, air); body(d, b8, m8, a8, best, air);
        body(d, b9, m9, a9, best, air); body(d, b10, m10, a10, best, air); body(d, b11, m11, a11, best, air);
        body(d, b12, m12, a12, best, air);

        // The star and its glow, hidden behind anything nearer.
        float along = dot(d, star.xyz), miss = length(star.xyz - d * along);
        if (along > 0.0) {
            float over = max(0.0, miss / star.w - 1.0);
            if (over == 0.0 && along < best.t) colour = vec3(3.0, 2.6, 2.0) * (0.85 + 0.3 * fbm(normalize(d * along - star.xyz) * 8.0 + head.w * 0.1));
            colour += vec3(1.0, 0.72, 0.42) * (0.55 * exp(-over * 2.2) + 0.12 * exp(-over * 0.35)) * (best.t < along ? 1.0 - 0.8 * best.cover : 1.0);
        }
        // Asteroid belt: a faint grainy band in the system's plane.
        vec2 bp = plane(d, star.xyz);
        if (bp.x > 0.0 && bp.x < best.t && bp.y > belt.x && bp.y < belt.y) {
            vec3 q = d * bp.x - star.xyz;
            float ang = atan(dot(q, cross(normal.xyz, flatAxis.xyz)), dot(q, flatAxis.xyz)) - belt.z - head.w * normal.w / pow(bp.y, 1.5);
            float rock = smoothstep(0.78, 0.95, noise(vec3(ang * 90.0, bp.y * 14.0, 1.0)));
            colour += vec3(0.45, 0.36, 0.28) * rock * smoothstep(belt.x, belt.x + 0.5, bp.y) * (1.0 - smoothstep(belt.y - 0.5, belt.y, bp.y));
        }
        colour = mix(colour, best.colour, best.cover) + air;
        // The giant's ring.
        vec2 rp = plane(d, b0.xyz);
        if (rp.x > 0.0 && rp.x < best.t && rp.y > belt.w && rp.y < flatAxis.w) {
            float k = (rp.y - belt.w) / (flatAxis.w - belt.w);
            float a = (0.35 + 0.55 * noise(vec3(k * 42.0, 0.5, 0.5))) * smoothstep(0.0, 0.05, k) * (1.0 - smoothstep(0.9, 1.0, k));
            a *= 1.0 - 0.85 * smoothstep(0.60, 0.63, k) * (1.0 - smoothstep(0.67, 0.70, k));
            vec3 q = d * rp.x, l = normalize(star.xyz - q);
            float behind = dot(b0.xyz - q, l);
            float shade = behind > 0.0 && length(b0.xyz - q - l * behind) < b0.w ? 0.12 : 1.0;
            colour = mix(colour, mix(vec3(0.62, 0.48, 0.36), vec3(0.92, 0.82, 0.64), k) * shade, a * 0.85);
        }
        vec4 comets[2] = vec4[2](comet0, comet1), aways[2] = vec4[2](away0, away1), heads[2] = vec4[2](met0, met1), tails[2] = vec4[2](tail0, tail1);
        for (int i = 0; i < 2; i++) {
            float k;
            float a = toSegment(d, comets[i].xyz, comets[i].xyz + aways[i].xyz * aways[i].w, k);
            float width = 0.0015 + 0.008 * k;
            colour += vec3(0.55, 0.75, 1.0) * comets[i].w * exp(-a * a / (width * width)) * (1.0 - k) * (1.0 - k) * 0.7;
            vec3 h = normalize(comets[i].xyz);
            colour += vec3(0.85, 0.93, 1.0) * comets[i].w * exp(-dot(d - h, d - h) / 0.000012);
            // Meteors are directions, not places.
            vec3 ab = tails[i].xyz - heads[i].xyz;
            float m = clamp(dot(d - heads[i].xyz, ab) / max(1e-6, dot(ab, ab)), 0.0, 1.0);
            vec3 off = d - heads[i].xyz - ab * m;
            colour += vec3(1.0, 0.92, 0.8) * heads[i].w * (1.0 - m) * exp(-dot(off, off) / 0.000003) * 1.5;
        }
        colour = 1.0 - exp(-1.35 * opts.w * colour);
    } else {
        // A plain night sky.
        vec3 night = mix(vec3(0.034, 0.053, 0.096), vec3(0.006, 0.010, 0.026), clamp(d.y * 1.4, 0.0, 1.0));
        night += opts.y * (starField(toStars(d), 130.0, 0.12) + starField(toStars(d), 300.0, 0.15) * 0.4) * smoothstep(0.0, 0.25, d.y);
        colour = 1.0 - exp(-1.35 * opts.w * night);
    }
    colour += (hash(vec3(qt_TexCoord0 * 911.0, 1.0)) - 0.5) / 255.0;
    fragColor = vec4(colour, 1.0) * qt_Opacity;
}
