#include "tet4d_core/endgame_field.hpp"
#include "tet4d_core/generated/board_extent_contract_v1.hpp"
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
    std::vector<ReleaseCell> dense;
    for (int x = 0; x < 12; ++x)
        for (int y = 0; y < 24; ++y)
            for (int z = 0; z < 8; ++z)
                dense.push_back({{double(x), double(y), double(z)}, {}, 3});
    auto escaping = policy;
    escaping.retained_fraction = 0;
    escaping.min_escaping = 1;
    EndgameField field;
    assert(field.begin({12, 24, 8}, dense, escaping, 17));
    const auto count = field.source_count;
    std::vector<std::int64_t> ids{-1, std::numeric_limits<std::int64_t>::max()};
    for (std::size_t id = 0; id < count; id += 2) {
        ids.push_back(static_cast<std::int64_t>(id));
        ids.push_back(static_cast<std::int64_t>(id));
    }
    field.retire(ids);
    assert(field.cells.size() == count / 2);
    for (std::size_t i = 0; i < field.cells.size(); ++i)
        assert(field.cells[i].id == static_cast<std::int64_t>(2 * i + 1));
    field.retire(ids);
    assert(field.cells.size() == count / 2);
    field.cancel();
    assert(field.source_count == 0);
    assert(field.begin({4, 4}, {{{1, 1}, {}, 3}}, escaping, 17));
    field.retire({1}); // A previous generation's identity is not in this domain.
    assert(field.cells.size() == 1);
    field.retire({0});
    assert(field.cells.empty());
    assert(field.begin({12, 24, 8}, dense, policy, 17));
    ids.clear();
    for (std::size_t id = 0; id < field.source_count; ++id)
        ids.push_back(static_cast<std::int64_t>(id));
    field.retire(ids);
    assert(field.cells.size() == dense.size()); // Confined identities cannot retire.
    for (const auto& mode : generated::BOARD_EXTENT_MODE_SPECS) {
        std::vector<int> dims;
        for (int axis = 0; axis < mode.rank; ++axis)
            dims.push_back(static_cast<int>(mode.axis_maxima[axis]));
        std::vector<ReleaseCell> full;
        for (std::int64_t index = 0; index < mode.native_maximum_cells; ++index) {
            std::vector<double> position(mode.rank);
            auto coordinate = index;
            for (int axis = static_cast<int>(mode.rank) - 1; axis >= 0; --axis) {
                position[axis] = static_cast<double>(coordinate % dims[axis]);
                coordinate /= dims[axis];
            }
            full.push_back({std::move(position), {}, 3});
        }
        assert(field.begin(dims, full, escaping, 17));
        assert(field.cells.size() == static_cast<std::size_t>(mode.native_maximum_cells));
        ids.clear();
        for (std::int64_t id = 0; id < mode.native_maximum_cells; id += 2)
            ids.push_back(id);
        field.retire(ids);
        assert(field.cells.size() == static_cast<std::size_t>(mode.native_maximum_cells / 2));
        assert(field.advance(policy.step));
        for (const auto& cell : field.cells)
            for (double value : cell.position)
                assert(std::isfinite(value));
        field.cancel();
        assert(field.source_count == 0 && field.cells.empty());
    }
    std::cout << "AV6 native endgame boundary/determinism tests passed\n";
}
