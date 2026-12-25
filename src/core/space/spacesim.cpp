// SPDX-License-Identifier: GPL-3.0-or-later
// Port of SpaceSim.java: real 1/r^2 gravity between every body, leapfrog stepped.
#include "spacemath.h"
#include <algorithm>
#include <cmath>
#include <numbers>

namespace wpe::space {
namespace {
constexpr double PI = std::numbers::pi, STEP = 0.05, GM = 4 * PI * PI * 64 / (110.0 * 110.0);
constexpr double BELT_INNER = 10.2, BELT_OUTER = 12.6, HERO_ORBIT = 26.5;
constexpr double FROM_STAR = 27, BELOW = 52 * PI / 180, AHEAD = -24 * PI / 180, PARALLAX = 0.012;
constexpr double HOLE_AROUND = 1.75, HOLE_DISTANCE = 44;
constexpr int LAVA = 0, CLOUDY = 1, EARTH = 2, GAS = 3, ICE = 4, MOON = 5, HERO = 6, FROZEN = 7;

Vec3 operator+(const Vec3 &a, const Vec3 &b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
Vec3 operator-(const Vec3 &a, const Vec3 &b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
Vec3 operator*(const Vec3 &a, double k) { return {a.x * k, a.y * k, a.z * k}; }
double dot(const Vec3 &a, const Vec3 &b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
double length(const Vec3 &a) { return std::sqrt(dot(a, a)); }
Vec3 unit(const Vec3 &a) { return a * (1 / length(a)); }
Vec3 cross(const Vec3 &a, const Vec3 &b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
Vec3 lerp(const Vec3 &a, const Vec3 &b, double k) { return a + (b - a) * k; }
const Vec3 VIEWER{FROM_STAR * std::cos(BELOW) * std::cos(AHEAD), -FROM_STAR * std::sin(BELOW), FROM_STAR * std::cos(BELOW) * std::sin(AHEAD)};
}

SpaceSim::SpaceSim(int64_t seed) : m_random(seed) {
    auto body = [](int type, int parent, double mass, double radius, double spread, double day, double tilt, float s) {
        Body b;
        b.type = type; b.parent = parent; b.mass = mass; b.radius = radius; b.spread = spread; b.seed = s;
        b.spinRate = 2 * PI / day;
        const double lean = tilt * PI / 180;
        b.axis = {std::sin(lean) * std::cos(double(s)), std::cos(lean), std::sin(lean) * std::sin(double(s))};
        return b;
    };
    m_bodies = {
        body(-1, -1, 1.0, 1.60, 1, 60, 0, 0.f),
        body(HERO, 0, 4.0e-3, 2.70, 1, 75, 24, 1.7f), body(LAVA, 0, 2.0e-5, 0.62, 1, 50, 5, 3.1f),
        body(CLOUDY, 0, 8.0e-5, 0.88, 1, 120, 3, 5.9f), body(EARTH, 0, 3.0e-4, 1.10, 1, 48, 22, 2.4f),
        body(GAS, 0, 9.0e-4, 1.95, 1, 40, 6, 8.3f), body(ICE, 0, 1.5e-4, 1.90, 1, 55, 60, 4.2f),
        body(MOON, 1, 4.0e-9, 0.34, 11.6, 90, 0, 11.0f), body(MOON, 1, 9.0e-9, 0.50, 11.6, 90, 0, 12.6f),
        body(FROZEN, 1, 6.0e-9, 0.44, 11.6, 90, 0, 13.9f), body(MOON, 4, 3.0e-6, 0.30, 16.0, 60, 0, 15.2f),
        body(MOON, 5, 5.0e-9, 0.26, 10.5, 60, 0, 16.8f), body(LAVA, 5, 8.0e-9, 0.32, 10.5, 60, 0, 18.1f),
        body(CLOUDY, 1, 5.0e-9, 0.26, 11.6, 90, 0, 20.7f)};
    orbit(1, HERO_ORBIT, 0, 0, 0); orbit(2, 4.0, 2.3, 0.05, 0.03); orbit(3, 5.9, 5.1, 0.01, 0.02);
    orbit(4, 8.3, 0.4, 0.015, 0.0); orbit(5, 15.4, 3.5, 0.02, 0.015); orbit(6, 42.0, 0.9, 0.01, 0.03);
    orbit(7, 0.68, 0.6, 0.01, 0.10); orbit(8, 0.86, 2.9, 0.01, 0.06); orbit(9, 1.06, 4.6, 0.01, 0.08);
    orbit(10, 0.12, 1.0, 0.0, 0.1); orbit(11, 0.24, 2.0, 0.0, 0.05); orbit(12, 0.35, 4.4, 0.0, 0.08);
    orbit(13, 0.52, 1.9, 0.0, 0.05);
    for (int i = 0; i < Comets; i++) m_comets[i] = newComet(i == 0 ? 0.62 : 0.2);
    // Take out the drift of the whole system, so the star stays put.
    double mass = 0;
    Vec3 momentum;
    for (const auto &b : m_bodies) { mass += b.mass; momentum = momentum + b.v * b.mass; }
    for (auto &b : m_bodies) b.v = b.v - momentum * (1 / mass);
    for (auto &b : m_comets) b.v = b.v - momentum * (1 / mass);
    for (auto &b : m_bodies) pull(b);
    for (auto &b : m_comets) pull(b);
    for (auto &b : m_bodies) b.prev = b.p;
    for (auto &b : m_comets) b.prev = b.p;
    for (int i = 0; i < Meteors; i++) m_meteorAge[i] = -2 - 5 * m_random.nextDouble();
    m_fromTop = -1;
    setStarFromTop(20);
}

void SpaceSim::orbit(int i, double distance, double angle, double eccentricity, double tilt) {
    Body &b = m_bodies[i];
    const Body &p = m_bodies[b.parent];
    const double r = distance * (1 - eccentricity);
    const double v = std::sqrt(GM * (p.mass + b.mass) * (1 + eccentricity) / r);
    const double c = std::cos(angle), s = std::sin(angle), ct = std::cos(tilt), st = std::sin(tilt);
    b.p = {p.p.x + r * c, p.p.y, p.p.z + r * s};
    b.v = {p.v.x - v * s * ct, p.v.y + v * st, p.v.z + v * c * ct};
}

SpaceSim::Body SpaceSim::newComet(double along) {
    Body c;
    c.type = -2; c.parent = 0; c.radius = 0.06;
    const double near = 2.2 + 1.6 * m_random.nextDouble();
    const double far = 21 + 7 * m_random.nextDouble();
    const double a = (near + far) / 2, e = (far - near) / (far + near);
    const double nu = PI * (1 - 0.62 * along), r = a * (1 - e * e) / (1 + e * std::cos(nu));
    const double h = std::sqrt(GM * a * (1 - e * e));
    double vr = GM / h * e * std::sin(nu);
    const double vt = h / r;
    const double turn = 2 * PI * m_random.nextDouble();
    const double tilt = 0.25 + 0.5 * m_random.nextDouble();
    const double ang = nu + turn, ca = std::cos(ang), sa = std::sin(ang), ct = std::cos(tilt), st = std::sin(tilt);
    vr = -std::abs(vr);
    const double x = r * ca, z = r * sa, vx = vr * ca - vt * sa, vz = vr * sa + vt * ca;
    const Body &star = m_bodies[0];
    c.p = {star.p.x + x, star.p.y + z * st, star.p.z + z * ct};
    c.v = {star.v.x + vx, star.v.y + vz * st, star.v.z + vz * ct};
    c.prev = c.p;
    return c;
}

void SpaceSim::pull(Body &b) const {
    Vec3 a;
    for (const auto &o : m_bodies) {
        if (&o == &b) continue;
        const Vec3 d = o.p - b.p;
        const double r2 = dot(d, d) + 1e-6;
        a = a + d * (GM * o.mass / (r2 * std::sqrt(r2)));
    }
    b.a = a;
}

void SpaceSim::step() {
    auto each = [this](auto &&f) { for (auto &b : m_bodies) f(b); for (auto &b : m_comets) f(b); };
    each([](Body &b) { b.prev = b.p; });
    each([](Body &b) { b.v = b.v + b.a * (STEP / 2); b.p = b.p + b.v * STEP; });
    each([this](Body &b) { pull(b); });
    each([](Body &b) { b.v = b.v + b.a * (STEP / 2); });
    for (int i = 0; i < Comets; i++) {
        const double r = length(m_comets[i].p - m_bodies[0].p);
        if (r > 60 || r < m_bodies[0].radius) m_comets[i] = newComet(0);
    }
}

void SpaceSim::advance(double seconds) {
    const double dt = std::clamp(seconds, 0.0, 1.0);
    m_time += dt;
    m_behind += dt;
    while (m_behind >= STEP) { step(); m_behind -= STEP; }
    for (int i = 0; i < Meteors; i++) {
        m_meteorAge[i] += dt;
        if (m_meteorAge[i] > m_meteorLife[i] && m_meteorLife[i] > 0) { m_meteorLife[i] = 0; m_meteorAge[i] = -3 - 9 * m_random.nextDouble(); }
        if (m_meteorAge[i] >= 0 && m_meteorLife[i] == 0) newMeteor(i);
    }
}

void SpaceSim::newMeteor(int i) {
    const double az = 2 * PI * m_random.nextDouble();
    const double el = (35 + 40 * m_random.nextDouble()) * PI / 180;
    const Vec3 from{std::cos(el) * std::cos(az), std::sin(el), std::cos(el) * std::sin(az)};
    const double turn = 2 * PI * m_random.nextDouble();
    const double len = 0.35 + 0.35 * m_random.nextDouble();
    const Vec3 to{from.x + len * std::cos(turn), from.y - 0.25 * len, from.z + len * std::sin(turn)};
    m_meteorFrom[i] = unit(from);
    m_meteorTo[i] = unit(to);
    m_meteorLife[i] = 0.55 + 0.7 * m_random.nextDouble();
}

void SpaceSim::setStarFromTop(double degrees) {
    if (degrees == m_fromTop) return;
    m_fromTop = degrees;
    const double height = (90 - degrees) * PI / 180, lean = height - BELOW;
    const Vec3 up{0, 1, 0}, star = unit(VIEWER * -1), worldStar{-std::cos(height), std::sin(height), 0}, worldUp{std::sin(lean), std::cos(lean), 0};
    auto frame = [](const Vec3 &u, const Vec3 &towards) {
        const Vec3 flat = unit(towards - u * dot(u, towards));
        return std::array<Vec3, 3>{u, flat, cross(u, flat)};
    };
    const auto from = frame(up, star), to = frame(worldUp, worldStar);
    auto at = [](const Vec3 &v, int i) { return i == 0 ? v.x : i == 1 ? v.y : v.z; };
    for (int r = 0; r < 3; r++)
        for (int c = 0; c < 3; c++) {
            m_toWorld[r][c] = 0;
            for (int k = 0; k < 3; k++) m_toWorld[r][c] += at(to[k], r) * at(from[k], c);
        }
}

Vec3 SpaceSim::world(const Vec3 &v) const {
    auto row = [&](int r) { return m_toWorld[r][0] * v.x + m_toWorld[r][1] * v.y + m_toWorld[r][2] * v.z; };
    return {row(0), row(1), row(2)};
}

void SpaceSim::write(std::array<float, SimFloats> &out, const Vec3 &origin, const Vec3 &walked, float fade, const Style &style) const {
    auto vec = [&out](int i, double x, double y, double z, double w) {
        out[i * 4] = float(x); out[i * 4 + 1] = float(y); out[i * 4 + 2] = float(z); out[i * 4 + 3] = float(w);
    };
    const double f = m_behind / STEP;
    const Body &star = m_bodies[0], &hero = m_bodies[1];
    const Vec3 s0 = lerp(star.prev, star.p, f), heroAt = lerp(hero.prev, hero.p, f);
    const double turn = std::atan2(heroAt.z - s0.z, heroAt.x - s0.x), c = std::cos(turn), s = std::sin(turn);
    auto view = [&](const Vec3 &p) { return world(p - VIEWER) - walked * PARALLAX; };
    auto spun = [&](const Vec3 &d) { return Vec3{c * d.x + s * d.z, d.y, -s * d.x + c * d.z}; };
    auto turned = [&](const Vec3 &d) { return world(spun(d)); };

    out.fill(0);
    vec(0, origin.x, origin.y, origin.z, m_time);
    vec(1, fade, style.stars, double(m_bodies.size()) - 1, style.brightness);
    vec(2, style.startY, 1 / std::max(1.0, style.blocks), style.detail, style.nebulas);
    const double low = (style.detail - 1) / 9.0, stepSize = 0.30 * std::pow(0.17, low);
    vec(3, std::ceil(11 / stepSize), stepSize, style.detail >= 10 ? 4 : style.detail >= 9 ? 3 : style.detail >= 7 ? 2 : 1, 3.4 + 0.6 * style.detail);
    for (int k = 0; k < 3; k++) {
        const double x = m_toWorld[k][0], y = m_toWorld[k][1], z = m_toWorld[k][2];
        out[16 + k] = float(c * x - s * z);
        out[20 + k] = float(y);
        out[24 + k] = float(s * x + c * z);
    }
    out[23] = 1; // how much of space shows

    const Vec3 starAt = view({0, 0, 0});
    vec(7, starAt.x, starAt.y, starAt.z, star.radius);
    const Vec3 hole = turned(unit({std::cos(HOLE_AROUND) * 0.79, 0.61, std::sin(HOLE_AROUND) * 0.79}));
    const Vec3 holeAxis = turned(unit({0.35, 0.80, 0.52})), normal = world({0, 1, 0}), flat = world({1, 0, 0});
    vec(8, hole.x, hole.y, hole.z, HOLE_DISTANCE);
    vec(9, holeAxis.x, holeAxis.y, holeAxis.z, 0);
    vec(10, normal.x, normal.y, normal.z, std::sqrt(GM));
    vec(11, BELT_INNER, BELT_OUTER, turn, hero.radius * 1.32);
    vec(12, flat.x, flat.y, flat.z, hero.radius * 2.15);

    for (int i = 0; i < Comets; i++) {
        const Body &b = m_comets[i];
        const Vec3 p = lerp(b.prev, b.p, f) - s0;
        const double r = length(p), heat = std::min(1.0, 16 / (r * r + 6)) * 1.6;
        const Vec3 at = view(spun(p)), away = world(spun(p) * (1 / r));
        vec(13 + i, at.x, at.y, at.z, heat);
        vec(15 + i, away.x, away.y, away.z, 0.8 + 4.2 * heat);
    }
    for (int i = 0; i < Meteors; i++) {
        const double k = m_meteorLife[i] > 0 && m_meteorAge[i] >= 0 ? m_meteorAge[i] / m_meteorLife[i] : -1;
        const double head = std::max(0.0, k), tail = std::max(0.0, head - 0.35);
        const bool any = dot(m_meteorFrom[i], m_meteorFrom[i]) > 0;
        const Vec3 a = any ? unit(lerp(m_meteorFrom[i], m_meteorTo[i], head)) : Vec3{0, 1, 0};
        const Vec3 b = any ? unit(lerp(m_meteorFrom[i], m_meteorTo[i], tail)) : Vec3{0, 1, 0};
        vec(17 + i, a.x, a.y, a.z, k < 0 ? 0 : std::sin(PI * k));
        vec(19 + i, b.x, b.y, b.z, 0);
    }

    const int count = int(m_bodies.size());
    for (int i = 0; i < MaxBodies; i++) {
        if (i + 1 >= count) {
            vec(21 + i, 0, -1000, 0, 0);
            vec(21 + 2 * MaxBodies + i, 0, 1, 0, 0);
            continue;
        }
        const Body &b = m_bodies[i + 1];
        Vec3 p = lerp(b.prev, b.p, f) - s0;
        if (b.parent > 0) {
            const Body &parent = m_bodies[b.parent];
            const Vec3 o = lerp(parent.prev, parent.p, f) - s0;
            p = o + (p - o) * b.spread;
        }
        const Vec3 at = view(spun(p)), axis = i == 0 ? world(b.axis) : turned(b.axis);
        vec(21 + i, at.x, at.y, at.z, b.radius);
        vec(21 + MaxBodies + i, b.type, b.seed, std::fmod(m_time * b.spinRate, 2 * PI), 0);
        const double far = length(at), angle = std::asin(std::min(1.0, b.radius * 1.12 / far)) + 0.01;
        vec(21 + 2 * MaxBodies + i, axis.x, axis.y, axis.z, far * std::cos(std::min(angle, PI / 2)));
    }
}
}
