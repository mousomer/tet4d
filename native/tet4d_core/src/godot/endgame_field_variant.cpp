#include "tet4d_core_api.h"
#include <cmath>
#include <limits>
#include <new>
#include <stdexcept>
namespace godot {
namespace {
bool number(const Variant& value) {
    return (value.get_type() == Variant::INT || value.get_type() == Variant::FLOAT) &&
           std::isfinite(static_cast<double>(value));
}
bool integer(const Variant& value) {
    if (!number(value))
        return false;
    const double n = static_cast<double>(value);
    return std::floor(n) == n && n >= std::numeric_limits<int>::min() &&
           n <= std::numeric_limits<int>::max();
}
} // namespace
Dictionary Tet4DCoreApi::endgame_begin(const Array& dims, const Array& source,
                                       const Dictionary& policy) {
    endgame_field_.cancel();
    Dictionary failure;
    failure["ok"] = false;
    try {
        if (dims.size() < 2 || dims.size() > 4)
            return failure;
        std::vector<int> shape;
        for (int i = 0; i < dims.size(); ++i) {
            if (!integer(dims[i]))
                return failure;
            shape.push_back(static_cast<int>(static_cast<int64_t>(dims[i])));
        }
        const char* keys[] = {"fixed_step_seconds",  "launch_speed",          "radial_weight",
                              "damping_per_second",  "restitution",           "cell_half_extent",
                              "max_steps_per_frame", "max_contacts_per_axis", "presentation_seed",
                              "retained_volume_fraction", "minimum_escaping_fraction",
                              "escape_retire_distance",   "escape_speed_scale"};
        for (const char* key : keys)
            if (!policy.has(key) || !number(policy[key]))
                return failure;
        for (const char* key :
             {"max_steps_per_frame", "max_contacts_per_axis", "presentation_seed"})
            if (!integer(policy[key]))
                return failure;
        if (static_cast<int64_t>(policy["presentation_seed"]) < 0)
            return failure;
        tet4d::core::ReleaseConfig config{policy[keys[0]],
                                          policy[keys[1]],
                                          policy[keys[2]],
                                          policy[keys[3]],
                                          policy[keys[4]],
                                          policy[keys[5]],
                                          static_cast<int>(static_cast<int64_t>(policy[keys[6]])),
                                          static_cast<int>(static_cast<int64_t>(policy[keys[7]])),
                                          policy[keys[9]],
                                          policy[keys[10]],
                                          policy[keys[11]],
                                          policy[keys[12]]};
        std::vector<tet4d::core::ReleaseCell> cells;
        for (int i = 0; i < source.size(); ++i) {
            if (source[i].get_type() != Variant::DICTIONARY)
                return failure;
            const Dictionary cell = source[i];
            if (!cell.has("position") || cell["position"].get_type() != Variant::ARRAY ||
                !cell.has("color_id") || !integer(cell["color_id"]))
                return failure;
            const Array position = cell["position"];
            tet4d::core::ReleaseCell value{
                {}, {}, static_cast<int>(static_cast<int64_t>(cell["color_id"])), false, 0};
            for (int axis = 0; axis < position.size(); ++axis) {
                if (!integer(position[axis]))
                    return failure;
                value.position.push_back(static_cast<double>(position[axis]));
            }
            cells.push_back(std::move(value));
        }
        if (!endgame_field_.begin(
                shape, cells, config,
                static_cast<std::uint32_t>(static_cast<int64_t>(policy["presentation_seed"]))))
            return failure;
        return endgame_snapshot();
    } catch (const std::bad_alloc&) {
        endgame_field_.cancel();
        return failure;
    } catch (const std::length_error&) {
        endgame_field_.cancel();
        return failure;
    }
}
Dictionary Tet4DCoreApi::endgame_snapshot() const {
    Dictionary result;
    result["ok"] = endgame_field_.active;
    Array cells;
    for (std::size_t i = 0; i < endgame_field_.cells.size(); ++i) {
        const auto& cell = endgame_field_.cells[i];
        Dictionary row;
        Array position, velocity;
        for (double value : cell.position)
            position.push_back(value);
        for (double value : cell.velocity)
            velocity.push_back(value);
        row["id"] = cell.id;
        row["escaping"] = cell.escaping;
        row["position"] = position;
        row["velocity"] = velocity;
        row["color_id"] = cell.color;
        cells.push_back(row);
    }
    result["cells"] = cells;
    return result;
}
Dictionary Tet4DCoreApi::endgame_advance(double seconds) {
    if (!endgame_field_.advance(seconds))
        endgame_field_.cancel();
    return endgame_snapshot();
}
Dictionary Tet4DCoreApi::endgame_retire(const Array& ids) {
    std::vector<std::int64_t> values;
    for (int i = 0; i < ids.size(); ++i)
        if (integer(ids[i]))
            values.push_back(static_cast<int64_t>(ids[i]));
    endgame_field_.retire(values);
    return endgame_snapshot();
}
void Tet4DCoreApi::endgame_cancel() {
    endgame_field_.cancel();
}
} // namespace godot
