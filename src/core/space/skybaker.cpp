// SPDX-License-Identifier: GPL-3.0-or-later
// Port of SkyBaker.java.
#include "spacemath.h"
#include <algorithm>
#include <cmath>
#include <numbers>
#include <thread>

namespace wpe::space {
namespace {
Vec3 unit(double x, double y, double z) { const double l = std::sqrt(x * x + y * y + z * z); return {x / l, y / l, z / l}; }
const Vec3 BAND = unit(0.52, 0.42, -0.74), CORE = unit(-0.62, 0.70, -0.03), SHELL = unit(0.62, 0.74, 0.25);

const std::array<int, 512> &perm() {
    static const auto table = [] {
        std::array<int, 512> out{};
        std::array<int, 256> p{};
        JavaRandom r(20112011LL);
        for (int i = 0; i < 256; i++) p[i] = i;
        for (int i = 255; i > 0; i--) std::swap(p[i], p[r.nextInt(i + 1)]);
        for (int i = 0; i < 512; i++) out[i] = p[i & 255];
        return out;
    }();
    return table;
}
double mix(double a, double b, double t) { return a + (b - a) * t; }
double grad(int h, double x, double y, double z) {
    switch (h & 15) {
    case 0: case 12: return x + y; case 1: case 14: return -x + y; case 2: return x - y; case 3: return -x - y;
    case 4: return x + z; case 5: return -x + z; case 6: return x - z; case 7: return -x - z;
    case 8: return y + z; case 9: case 13: return -y + z; case 10: return y - z; default: return -y - z;
    }
}
double noise(double x, double y, double z) {
    const auto &P = perm();
    int xi = int(std::floor(x)), yi = int(std::floor(y)), zi = int(std::floor(z));
    const double fx = x - xi, fy = y - yi, fz = z - zi;
    const double u = fx * fx * fx * (fx * (fx * 6 - 15) + 10), v = fy * fy * fy * (fy * (fy * 6 - 15) + 10), w = fz * fz * fz * (fz * (fz * 6 - 15) + 10);
    xi &= 255; yi &= 255; zi &= 255;
    const int a = P[xi] + yi, b = P[xi + 1] + yi, aa = P[a & 511] + zi, ab = P[(a + 1) & 511] + zi, ba = P[b & 511] + zi, bb = P[(b + 1) & 511] + zi;
    const double x0 = mix(grad(P[aa & 511], fx, fy, fz), grad(P[ba & 511], fx - 1, fy, fz), u);
    const double x1 = mix(grad(P[ab & 511], fx, fy - 1, fz), grad(P[bb & 511], fx - 1, fy - 1, fz), u);
    const double x2 = mix(grad(P[(aa + 1) & 511], fx, fy, fz - 1), grad(P[(ba + 1) & 511], fx - 1, fy, fz - 1), u);
    const double x3 = mix(grad(P[(ab + 1) & 511], fx, fy - 1, fz - 1), grad(P[(bb + 1) & 511], fx - 1, fy - 1, fz - 1), u);
    return mix(mix(x0, x1, v), mix(x2, x3, v), w);
}
double fbm(double x, double y, double z, int octaves) {
    double sum = 0, amp = 0.5;
    for (int i = 0; i < octaves; i++) {
        sum += amp * noise(x, y, z);
        x = x * 2.03 + 11.7; y = y * 2.03 + 4.3; z = z * 2.03 + 8.9;
        amp *= 0.5;
    }
    return sum;
}
double smooth(double a, double b, double v) {
    const double t = std::clamp((v - a) / (b - a), 0.0, 1.0);
    return t * t * (3 - 2 * t);
}
struct Galaxy { Vec3 d; double size, tilt, bright; };
}

int skySizeFor(int detail) { return detail <= 2 ? 1024 : detail <= 4 ? 2048 : detail <= 7 ? 3072 : 4096; }

void skyColour(double x, double y, double z, float c[4]) {
    const double wx = fbm(x * 1.7 + 3.1, y * 1.7, z * 1.7, 3), wy = fbm(x * 1.7, y * 1.7 + 7.7, z * 1.7, 3), wz = fbm(x * 1.7, y * 1.7, z * 1.7 + 5.3, 3);
    const double px = x + 0.55 * wx, py = y + 0.55 * wy, pz = z + 0.55 * wz;

    const double off = x * BAND.x + y * BAND.y + z * BAND.z + 0.10 * wx;
    const double toCore = std::max(0.0, x * CORE.x + y * CORE.y + z * CORE.z);
    const double width = 0.13 + 0.12 * std::pow(toCore, 4);
    const double band = std::exp(-off * off / (2 * width * width));
    const double grain = fbm(px * 5.5, py * 5.5, pz * 5.5, 5);
    const double lane = smooth(-0.05, 0.42, fbm(px * 3.2 + 9, py * 3.2, pz * 3.2, 5) + 0.42 * std::exp(-off * off / 0.0035) - 0.06);
    double milk = band * (0.55 + 0.9 * grain) * (0.42 + 1.25 * std::pow(toCore, 3));
    milk = std::max(0.0, milk) * (1 - 0.86 * lane * band);

    double r = 0.185 * milk, g = 0.180 * milk, b = 0.265 * milk;
    const double warm = milk * std::pow(toCore, 5);
    r += 0.27 * warm; g += 0.150 * warm; b += 0.055 * warm;

    const double where1 = smooth(0.02, 0.50, fbm(x * 1.15 + 20, y * 1.15, z * 1.15, 3) + 0.22);
    const double where2 = smooth(0.05, 0.52, fbm(x * 1.05, y * 1.05 + 41, z * 1.05, 3) + 0.20);
    const double where3 = smooth(0.10, 0.50, fbm(x * 1.25, y * 1.25, z * 1.25 + 63, 3) + 0.14);
    const double gas = smooth(-0.28, 0.62, fbm(px * 2.6, py * 2.6, pz * 2.6, 7));
    const double thread = std::pow(std::max(0.0, 1 - std::abs(fbm(px * 3.4 + 13, py * 3.4, pz * 3.4, 6)) * 2.6), 5);
    const double wisp = std::pow(std::max(0.0, 1 - std::abs(fbm(px * 8.1 + 5, py * 8.1, pz * 8.1 + wx * 3, 5)) * 3.0), 4);
    const double dust = smooth(0.02, 0.40, fbm(px * 4.6 + 31, py * 4.6, pz * 4.6, 6) + 0.05);
    const double lit = gas * gas * (1 - 0.80 * dust), glow = 0.35 * thread * wisp + 0.10 * wisp;
    const double n1 = where1 * (lit * (0.50 + 1.5 * thread) + gas * glow * 0.5);
    const double n2 = where2 * (lit * (0.35 + 1.4 * thread) + gas * glow * 0.6);
    const double n3 = where3 * (lit * (0.30 + 1.7 * thread) + gas * glow * 0.7);
    r += 0.205 * n1 + 0.025 * n2 + 0.300 * n3;
    g += 0.040 * n1 + 0.140 * n2 + 0.130 * n3;
    b += 0.250 * n1 + 0.230 * n2 + 0.050 * n3;
    const double hot = std::pow(where1 * gas, 3) * thread, edge = std::max(0.0, 1 - std::abs(dust - 0.45) * 5) * gas * gas * (where1 + 0.7 * where3);
    r += 0.42 * hot + 0.085 * edge; g += 0.17 * hot + 0.045 * edge; b += 0.22 * hot + 0.040 * edge;
    const double sd = std::acos(std::min(1.0, x * SHELL.x + y * SHELL.y + z * SHELL.z)) / 0.105;
    if (sd < 1.6) {
        const double torn = fbm(x * 13, y * 13, z * 13 + 7, 5), rimAt = (sd - 0.95 - 0.75 * torn) * 6.5;
        const double threads = std::pow(std::max(0.0, 1 - std::abs(fbm(x * 21, y * 21 + 3, z * 21, 5)) * 3.2), 3);
        const double shell = std::exp(-rimAt * rimAt) * (0.10 + 1.25 * threads) * smooth(-0.35, 0.35, torn + 0.15);
        const double inside = std::exp(-sd * sd * 1.7) * (0.25 + 1.1 * threads);
        r += 0.38 * shell + 0.03 * inside; g += 0.15 * shell + 0.09 * inside; b += 0.15 * shell + 0.15 * inside;
    }
    r += 0.0035; g += 0.0045; b += 0.0100;

    static const Galaxy galaxies[] = {
        {unit(0.35, 0.80, 0.50), 0.060, 0.42, 0.62}, {unit(-0.30, 0.55, -0.78), 0.018, 0.75, 0.45},
        {unit(0.80, 0.52, -0.10), 0.013, 0.30, 0.45}, {unit(-0.75, 0.35, 0.55), 0.015, 0.55, 0.40},
        {unit(0.05, 0.62, 0.78), 0.009, 0.22, 0.42}, {unit(-0.52, 0.80, -0.35), 0.010, 0.70, 0.36},
        {unit(0.60, 0.40, 0.70), 0.007, 0.85, 0.40}, {unit(-0.10, 0.90, 0.42), 0.006, 0.40, 0.38}};
    for (const auto &gal : galaxies) {
        const Vec3 n = gal.d;
        const double d = x * n.x + y * n.y + z * n.z;
        if (d < 0.985) continue;
        const Vec3 t = unit(n.y, n.z, n.x);
        const double td = t.x * n.x + t.y * n.y + t.z * n.z;
        const Vec3 e1 = unit(t.x - n.x * td, t.y - n.y * td, t.z - n.z * td);
        const double ex = x * e1.x + y * e1.y + z * e1.z;
        const double ez = x * (n.y * e1.z - n.z * e1.y) + y * (n.z * e1.x - n.x * e1.z) + z * (n.x * e1.y - n.y * e1.x);
        const double gx = ex / gal.size, gz = ez / (gal.size * gal.tilt);
        const double q = std::sqrt(gx * gx + gz * gz);
        if (q > 3) continue;
        double arm = 0.5 + 0.5 * std::cos(2 * std::atan2(gz, gx) - 5.5 * std::log(q + 0.12));
        arm *= 0.65 + 0.9 * (0.5 + fbm(gx * 5 + n.x * 40, gz * 5, 3, 4));
        const double disk = std::exp(-q * 1.9) * (0.25 + 1.0 * arm * smooth(0.12, 0.5, q)), bulge = std::exp(-q * q * 22);
        r += gal.bright * (0.42 * disk + 1.0 * bulge); g += gal.bright * (0.46 * disk + 0.82 * bulge); b += gal.bright * (0.72 * disk + 0.55 * bulge);
    }
    c[0] = float(r); c[1] = float(g); c[2] = float(b);
    c[3] = float(std::min(1.0, 0.28 + 0.75 * milk + 0.12 * grain));
}

void bakeSky(int size, uint8_t *rgba, int threads) {
    auto work = [=](int first) {
        float c[4];
        for (int y = first; y < size; y += threads) {
            uint64_t grain = uint64_t(y) * 7919u;
            auto dither = [&grain] { // splitmix64; hides banding in dark shades
                uint64_t z = (grain += 0x9e3779b97f4a7c15ULL);
                z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ULL; z = (z ^ (z >> 27)) * 0x94d049bb133111ebULL;
                return double((z ^ (z >> 31)) >> 11) * 0x1.0p-53;
            };
            auto pack = [](double v, double round) { return uint8_t(std::clamp(int(v * 255 + round), 0, 255)); };
            for (int x = 0; x < size; x++) {
                const double u = (x + 0.5) / size * 2 - 1, v = (y + 0.5) / size * 2 - 1;
                double dy = 1 - std::abs(u) - std::abs(v), dx = u, dz = v;
                if (dy < 0) { dx = (1 - std::abs(v)) * (u > 0 ? 1 : u < 0 ? -1 : 0); dz = (1 - std::abs(u)) * (v > 0 ? 1 : v < 0 ? -1 : 0); }
                const double l = std::sqrt(dx * dx + dy * dy + dz * dz);
                skyColour(dx / l, dy / l, dz / l, c);
                uint8_t *p = rgba + (size_t(y) * size + x) * 4;
                for (int k = 0; k < 3; k++) p[k] = pack(std::sqrt(std::max(0.f, c[k])), dither());
                p[3] = pack(c[3], 0.5);
            }
        }
    };
    std::vector<std::thread> pool;
    for (int i = 0; i < threads; i++) pool.emplace_back(work, i);
    for (auto &t : pool) t.join();
}
}
