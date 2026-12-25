// SPDX-License-Identifier: GPL-3.0-or-later
// Port of Aurora.java: which gas glows at which height.
#include "spacemath.h"
#include <algorithm>
#include <cmath>

namespace wpe::space {
namespace {
constexpr double LOW = 85, HIGH = 500;
double peakHeight(double keV) { return 80 + 75 * std::pow(keV, -0.47); }
double above(double h, double at, double over) { return 1 / (1 + std::exp((at - h) / over)); }
double hitAt(double h, double keV) {
    double sum = 0;
    for (int i = -2; i <= 2; i++) {
        const double peak = peakHeight(keV * std::pow(1.9, i)), up = peak - 80;
        const double x = (h - peak) / (h < peak ? 3.5 + 0.20 * up : 10 + 0.55 * up);
        sum += (i == 0 ? 0.34 : std::abs(i) == 1 ? 0.22 : 0.11) * std::exp(1 - x - std::exp(-x)) / (8 + 0.42 * up);
    }
    return sum;
}
using Rgb = std::array<double, 3>;
Rgb glowAt(double h, double keV, const std::array<double, 6> &gas) {
    const double hit = hitAt(h, keV), peak = peakHeight(keV), ratio = std::exp((h - 185) / 45), o = ratio / (1 + ratio), n = 1 - o;
    const double green = hit * std::sqrt(0.06 + 0.94 * o) * above(h, 95, 2.5) * (1 - above(h, 205, 26)) * 1.7 * gas[0];
    const double red = hit * o * above(h, 205, 20) * 2.3 * gas[0];
    const double violet = (hit * (0.15 + 0.85 * n) * 0.42 + 0.0022 * above(h, 215, 30) * (1 - above(h, 420, 30))) * gas[1];
    const double pink = hit * n * (1 - above(h, 100, 3)) * 1.5 * gas[1];
    const double hydrogen = hit * 0.9 * gas[2];
    const double helium = hit * above(h, peak, 12) * 1.3 * gas[3];
    const double neon = hit * 0.9 * gas[4];
    const double sodium = hit * (1 - above(h, peak + 8, 10)) * 1.6 * gas[5];
    return {0.16 * green + 1.00 * red + 0.46 * violet + 1.00 * pink + 1.00 * hydrogen + 1.00 * helium + 1.00 * neon + 1.00 * sodium,
            1.00 * green + 0.07 * red + 0.10 * violet + 0.16 * pink + 0.14 * hydrogen + 0.74 * helium + 0.24 * neon + 0.50 * sodium,
            0.20 * green + 0.13 * red + 1.00 * violet + 0.42 * pink + 0.40 * hydrogen + 0.16 * helium + 0.04 * neon + 0.02 * sodium};
}
}

AuroraSettings usualAurora(Look look) {
    static const AuroraSettings usual[LookCount] = {{65, 61, 100, 100, 100, 100, 0, 0, 0, 0},
                                                    {70, 26, 0, 25, 50, 180, 10, 0, 0, 0},
                                                    {68, 15, 0, 40, 120, 120, 0, 0, 0, 0}};
    return usual[std::clamp(int(look), 0, int(LookCount) - 1)];
}

AuroraData makeAurora(Look look, const AuroraSettings &set, int detail) {
    AuroraData out;
    const double keV = 0.1 * std::pow(300, set[Energy] / 100.0), kp = set[Storm] / 10.0;
    std::array<double, 6> gas{}, air{1, 1, 0, 0, 0, 0};
    for (int i = 0; i < 6; i++) gas[i] = set[Oxygen + i] / 100.0;
    double total = 0, most = 0;
    for (double h = LOW; h < HIGH; h += 5) for (double v : glowAt(h, keV, air)) total += v * 5;
    const double k = 6 * (0.10 + 0.012 * kp * kp) / total;
    std::array<double, AuroraLevels> bright{};
    for (int i = 0; i < AuroraLevels; i++) {
        const double u = i / (AuroraLevels - 1.0);
        const Rgb g = glowAt(LOW + (HIGH - LOW) * u * u, keV, gas);
        bright[i] = g[0] + g[1] + g[2];
        most = std::max(most, bright[i]);
        out.colour[i] = {float(g[0] * k), float(g[1] * k), float(g[2] * k)};
    }
    int from = 0, to = AuroraLevels - 1;
    while (from < to - 1 && bright[from + 1] < 0.02 * most) from++;
    while (to > from + 1 && bright[to - 1] < 0.02 * most) to--;
    const double u0 = std::max(0.0, from / (AuroraLevels - 1.0) - 0.05), u1 = std::min(1.0, to / (AuroraLevels - 1.0) + 0.08);
    out.strength = float(most > 0 ? std::min(1.0, kp) : 0);
    out.twist = float(set[Twist] / 100.0);
    out.distance = float(620 - 175 * kp);
    out.steps = float(std::round((look == Curtains ? 14 + 1.5 * detail : 9 + 1.2 * detail) * (0.55 + 0.45 * (u1 - u0))));
    out.from = float(u0);
    out.span = float(u1 - u0);
    return out;
}
}
