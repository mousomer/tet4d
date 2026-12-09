#include "tet4d_core/endgame_field.hpp"
#include <cassert>
#include <cmath>
#include <iomanip>
#include <iostream>
int main(int argc, char**) {
    using namespace tet4d::core;
    if (argc > 1) {
        double p, v, extent, dt, half, e;
        int contacts;
        if (!(std::cin >> p >> v >> extent >> dt >> half >> e >> contacts))
            return 1;
        if (!EndgameField::sweep(p, v, extent, dt, half, e, contacts))
            return 2;
        std::cout << std::setprecision(17) << p << " " << v << "\n";
        return 0;
    }
    ReleaseConfig policy{1.0 / 60, 4, 0.65, 0, 1, 0.5, 8, 64};
    for (int rank : {2, 3, 4}) {
        std::vector<int> dims(rank, 4);
        ReleaseCell source{std::vector<double>(rank, 1), {}, 3};
        EndgameField a, b;
        assert(a.begin(dims, {source}, policy, 17));
        assert(b.begin(dims, {source}, policy, 17));
        for (int i = 0; i < 60; ++i)
            assert(a.advance(policy.step));
        for (int i = 0; i < 120; ++i)
            assert(b.advance(policy.step / 2));
        assert(a.cells[0].position == b.cells[0].position);
        assert(a.cells[0].velocity == b.cells[0].velocity);
        for (int axis = 0; axis < rank; ++axis) {
            assert(a.cells[0].position[axis] >= 0);
            assert(a.cells[0].position[axis] <= 3);
        }
        EndgameField catchup;
        assert(catchup.begin(dims, {source}, policy, 17));
        assert(catchup.advance(1.0));
        for (int i = 0; i < 10; ++i)
            assert(catchup.advance(0));
        assert(catchup.cells[0].position == a.cells[0].position);
        assert(catchup.cells[0].velocity == a.cells[0].velocity);
        EndgameField corner;
        assert(corner.begin(dims, {source}, policy, 17));
        corner.cells[0].position.assign(rank, 3.0);
        corner.cells[0].velocity.assign(rank, 2.0);
        for (int i = 0; i < 30; ++i)
            assert(corner.advance(policy.step));
        for (int axis = 0; axis < rank; ++axis) {
            assert(std::abs(corner.cells[0].position[axis] - 2.0) < 1e-12);
            assert(corner.cells[0].velocity[axis] == -2.0);
        }
        assert(!a.advance(std::numeric_limits<double>::quiet_NaN()));
        a.cancel();
        assert(a.cells.empty() && !a.active);
    }
    double p = 3, v = 2;
    assert(EndgameField::sweep(p, v, 4, 0.5, 0.5, 0.5, 64));
    assert(p == 2.5 && v == -1);
    p = 1;
    v = 1000;
    assert(!EndgameField::sweep(p, v, 4, 1, 0.5, 1, 1));
    std::cout << "AV6 native endgame boundary/determinism tests passed\n";
}
