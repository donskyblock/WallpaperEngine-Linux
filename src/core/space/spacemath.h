// SPDX-License-Identifier: GPL-3.0-or-later
// C++ port of the space sky's maths: java.util.Random, SkyBaker, SpaceSim and Aurora.
#pragma once
#include <array>
#include <cstdint>
#include <vector>
namespace wpe::space {

struct Vec3 { double x = 0, y = 0, z = 0; };

// Bit-for-bit java.util.Random, so seeds give the same sky and comets as the original.
class JavaRandom {
public:
    explicit JavaRandom(int64_t seed) : m_seed((uint64_t(seed) ^ 0x5DEECE66DULL) & Mask) {}
    int nextInt(int bound) {
        if ((bound & -bound) == bound) return int((int64_t(bound) * next(31)) >> 31);
        int bits, value;
        do { bits = next(31); value = bits % bound; } while (int64_t(bits) - value + (bound - 1) > INT32_MAX);
        return value;
    }
    double nextDouble() { const int64_t high = int64_t(next(26)) << 27; return double(high + next(27)) * 0x1.0p-53; }
private:
    static constexpr uint64_t Mask = (1ULL << 48) - 1;
    int next(int bits) { m_seed = (m_seed * 0x5DEECE66DULL + 0xBULL) & Mask; return int(int32_t(m_seed >> (48 - bits))); }
    uint64_t m_seed;
};

// ── The unmoving sky, as an octahedral picture ──
int skySizeFor(int detail);
void skyColour(double x, double y, double z, float c[4]);
void bakeSky(int size, uint8_t *rgba, int threads); // size*size*4 bytes

// ── The star system ──
constexpr int MaxBodies = 16, Comets = 2, Meteors = 2;
constexpr int SimFloats = 4 * (21 + 3 * MaxBodies);
struct Style { double detail, stars, nebulas, brightness, startY, blocks; };

class SpaceSim {
public:
    explicit SpaceSim(int64_t seed = 7);
    void advance(double seconds);
    void setStarFromTop(double degrees);
    void write(std::array<float, SimFloats> &out, const Vec3 &origin, const Vec3 &walked, float fade, const Style &style) const;
private:
    struct Body {
        double mass = 0, radius = 0, spread = 1, spinRate = 0;
        int type = 0, parent = -1;
        float seed = 0;
        Vec3 axis, p, v, a, prev;
    };
    Body newComet(double along);
    void orbit(int i, double distance, double angle, double eccentricity, double tilt);
    void step();
    void pull(Body &b) const;
    void newMeteor(int i);
    Vec3 world(const Vec3 &v) const;
    std::vector<Body> m_bodies;
    std::array<Body, Comets> m_comets;
    JavaRandom m_random;
    double m_time = 0, m_behind = 0, m_fromTop = 20;
    double m_toWorld[3][3] = {};
    Vec3 m_meteorFrom[Meteors], m_meteorTo[Meteors];
    double m_meteorAge[Meteors] = {}, m_meteorLife[Meteors] = {};
};

// ── Aurora ──
enum Look { Curtains, Pillars, Rays, LookCount };
enum Setting { Storm, Energy, Twist, Move, Oxygen, Nitrogen, Hydrogen, Helium, Neon, Sodium, SettingCount };
constexpr int AuroraLevels = 24;
using AuroraSettings = std::array<int, SettingCount>;
AuroraSettings usualAurora(Look look);
struct AuroraData {
    float strength = 0, twist = 0, distance = 0, steps = 0, from = 0, span = 1;
    std::array<std::array<float, 3>, AuroraLevels> colour{};
};
AuroraData makeAurora(Look look, const AuroraSettings &set, int detail);
}
