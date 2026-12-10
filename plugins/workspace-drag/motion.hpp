#pragma once
#include <algorithm>
#include <cmath>
namespace PlutoDrag {
inline int adjacent(int origin, double position) {
    return ((origin - 1 + (position < 0 ? 1 : -1) + 10) % 10) + 1;
}
inline double neighborSide(int origin, int neighbor) {
    return neighbor == adjacent(origin, 1) ? -1.0 : 1.0;
}
inline double settle(double from, double to, double elapsedMs) {
    const double t = std::clamp(elapsedMs / 180.0, 0.0, 1.0);
    return from + (to - from) * (1 - std::pow(1 - t, 3));
}
}
