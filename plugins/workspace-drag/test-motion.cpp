#include "motion.hpp"
#include <cassert>
int main() {
    using namespace PlutoDrag;
    assert(adjacent(1, 0.1) == 10);
    assert(adjacent(10, -0.1) == 1);
    assert(adjacent(5, -0.1) == 6);
    assert(adjacent(5, 0.1) == 4);
    assert(neighborSide(1, 10) == -1);
    assert(neighborSide(10, 1) == 1);
    assert(settle(-0.4, -1, 0) == -0.4);
    assert(settle(-0.4, -1, 180) == -1);
    assert(settle(0.4, 0, 180) == 0);
    assert(settle(0.4, 0, 900) == 0);
    assert(settle(0.4, 0, 90) > 0 && settle(0.4, 0, 90) < 0.4);
}
