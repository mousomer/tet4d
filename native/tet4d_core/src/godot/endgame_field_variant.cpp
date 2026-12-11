#include "tet4d_core_api.h"
#include <cmath>
#include <unordered_map>
#include <limits>
#include <new>
#include <stdexcept>
namespace godot {
PackedFloat32Array Tet4DCoreApi::endgame_instance_buffer(const Array& copies, const Basis& basis,
                                                       const Transform3D& part, bool resize,
                                                       int64_t capacity) const {
    // MultiMesh TRANSFORM_3D uses three row-major vec4s; per-instance RGBA is
    // the fourth vec4. These 16 floats are an engine format, not a tuning limit.
    constexpr int stride = 16;
    PackedFloat32Array buffer;
    if (!endgame_field_.active || capacity < copies.size() || capacity < 0 ||
        static_cast<uint64_t>(capacity) > endgame_field_.source_count * 2 ||
        capacity > std::numeric_limits<int32_t>::max() / stride ||
        !basis.is_finite() || !part.is_finite())
        return buffer;
    if (buffer.resize(capacity * stride) != 0)
        return {};
    buffer.fill(0);
    float* data = buffer.ptrw();
    for (int64_t index = 0; index < copies.size(); ++index) {
        if (copies[index].get_type() != Variant::DICTIONARY)
            return {};
        const Dictionary copy = copies[index];
        if (!copy.has("world_position") || copy["world_position"].get_type() != Variant::VECTOR3 ||
            !copy.has("weight") || (copy["weight"].get_type() != Variant::FLOAT &&
                                   copy["weight"].get_type() != Variant::INT))
            return {};
        const Vector3 position = copy["world_position"];
        const double weight = copy["weight"];
        if (!position.is_finite() || !std::isfinite(weight) || weight < 0 || weight > 1)
            return {};
        const Transform3D transform = Transform3D(basis * (resize ? weight : 1.0), position) * part;
        if (!transform.is_finite())
            return {};
        float* row = data + index * stride;
        for (int axis = 0; axis < 3; ++axis) {
            for (int column = 0; column < 3; ++column)
                row[axis * 4 + column] = transform.basis.get_column(column)[axis];
            row[axis * 4 + 3] = transform.origin[axis];
        }
        row[12] = row[13] = row[14] = 1.0f;
        row[15] = resize ? 1.0f : static_cast<float>(weight);
    }
    return buffer;
}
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

namespace godot {
bool Tet4DCoreApi::endgame_active() const { return endgame_field_.active; }
bool Tet4DCoreApi::endgame_advance_in_place(double seconds) {
    if (!endgame_field_.advance(seconds)) endgame_field_.cancel();
    return endgame_field_.active;
}
void Tet4DCoreApi::endgame_retire_in_place(const PackedInt64Array& ids) {
    try {
        std::vector<std::int64_t> values;
        values.reserve(ids.size());
        for (int64_t i = 0; i < ids.size(); ++i) values.push_back(ids[i]);
        endgame_field_.retire(values);
    } catch (const std::bad_alloc&) {
        endgame_field_.cancel();
    } catch (const std::length_error&) {
        endgame_field_.cancel();
    }
}
Array Tet4DCoreApi::endgame_instance_buffers(const PackedVector3Array& positions,
    const PackedFloat64Array& weights, const Basis& basis, const Array& parts,
    const Array& capacities, bool resize) const {
    constexpr int stride = 16; // Godot TRANSFORM_3D plus RGBA, not tuning.
    Array result;
    try {
    if (!endgame_field_.active || positions.size() != weights.size() ||
        parts.size() != capacities.size() || !basis.is_finite() ||
        static_cast<uint64_t>(positions.size()) > endgame_field_.source_count * 2) return result;
    for (int64_t i = 0; i < positions.size(); ++i)
        if (!positions[i].is_finite() || !std::isfinite(weights[i]) || weights[i] < 0 || weights[i] > 1) return {};
    for (int64_t p = 0; p < parts.size(); ++p) {
        if (parts[p].get_type() != Variant::TRANSFORM3D || capacities[p].get_type() != Variant::INT) return {};
        const Transform3D part = parts[p];
        const int64_t capacity = capacities[p];
        if (!part.is_finite() || capacity < positions.size() || capacity < 0 ||
            static_cast<uint64_t>(capacity) > endgame_field_.source_count * 2 ||
            capacity > std::numeric_limits<int32_t>::max() / stride) return {};
        PackedFloat32Array buffer;
        if (buffer.resize(capacity * stride) != 0) return {};
        buffer.fill(0);
        float* data = buffer.ptrw();
        const auto* points = positions.ptr();
        const auto* gains = weights.ptr();
        // Fade/simple copies share the same mesh-part basis. Preserve the exact
        // multiplication order of the single-part API, but evaluate it once.
        Vector3 part_origin;
        float shared_basis[3][3] = {};
        if (!resize) {
            const Basis copy_basis = basis * 1.0;
            const Basis part_basis = copy_basis * part.basis;
            part_origin = copy_basis.xform(part.origin);
            if (!part_basis.is_finite() || !part_origin.is_finite()) return {};
            for (int axis = 0; axis < 3; ++axis)
                for (int column = 0; column < 3; ++column)
                    shared_basis[axis][column] = part_basis.get_column(column)[axis];
        }
        for (int64_t i = 0; i < positions.size(); ++i) {
            float* row = data + i * stride;
            if (resize) {
                const Transform3D transform = Transform3D(basis * gains[i], points[i]) * part;
                if (!transform.is_finite()) return {};
                for (int axis = 0; axis < 3; ++axis) {
                    for (int column = 0; column < 3; ++column)
                        row[axis * 4 + column] = transform.basis.get_column(column)[axis];
                    row[axis * 4 + 3] = transform.origin[axis];
                }
            } else {
                const Vector3 origin = part_origin + points[i];
                if (!origin.is_finite()) return {};
                for (int axis = 0; axis < 3; ++axis) {
                    for (int column = 0; column < 3; ++column)
                        row[axis * 4 + column] = shared_basis[axis][column];
                    row[axis * 4 + 3] = origin[axis];
                }
            }
            row[12] = row[13] = row[14] = 1.0f;
            row[15] = resize ? 1.0f : static_cast<float>(gains[i]);
        }
        result.push_back(buffer);
    }
    return result;
    } catch (const std::bad_alloc&) { return {}; }
      catch (const std::length_error&) { return {}; }
}
Dictionary Tet4DCoreApi::endgame_render_groups(const Dictionary& context, Camera3D* camera,
    const Rect2& view_rect, const Transform3D& global) const {
    Dictionary failure;
    failure["ok"] = false;
    try {
    if (!endgame_field_.active || !global.is_finite() ||
        (camera != nullptr && !camera->is_inside_tree())) return failure;
    for (const char* key : {"slots", "shape", "center", "scale", "basis", "anchors", "travel", "simple"})
        if (!context.has(key)) return failure;
    if (context["slots"].get_type() != Variant::PACKED_INT32_ARRAY ||
        context["shape"].get_type() != Variant::PACKED_INT32_ARRAY ||
        context["center"].get_type() != Variant::VECTOR3 ||
        context["basis"].get_type() != Variant::BASIS ||
        context["anchors"].get_type() != Variant::PACKED_VECTOR3_ARRAY ||
        context["travel"].get_type() != Variant::VECTOR3 ||
        context["simple"].get_type() != Variant::BOOL || !number(context["scale"])) return failure;
    const PackedInt32Array slots = context["slots"], shape = context["shape"];
    const PackedVector3Array anchors = context["anchors"];
    const Vector3 center = context["center"], travel = context["travel"];
    const Basis basis = context["basis"];
    const double scale = context["scale"];
    const bool simple = context["simple"];
    const int dimension = static_cast<int>(endgame_field_.shape.size());
    if (shape.size() != dimension || slots.size() != (dimension == 4 ? 4 : 3) ||
        anchors.size() < 1 || !center.is_finite() || !travel.is_finite() || !basis.is_finite() || scale <= 0) return failure;
    int seen = 0;
    for (int axis = 0; axis < dimension; ++axis)
        if (shape[axis] != endgame_field_.shape[axis]) return failure;
    for (int axis = 0; axis < slots.size(); ++axis) {
        const int slot = slots[axis];
        if (dimension == 2 && axis == 2 && slot == 0) continue;
        if (slot < -dimension || slot > dimension || slot == 0 || (seen & (1 << (std::abs(slot) - 1)))) return failure;
        seen |= 1 << (std::abs(slot) - 1);
    }
    if (anchors.size() != (dimension == 4 ? shape[std::abs(slots[3]) - 1] : 1)) return failure;
    if (dimension == 4 && anchors.size() == 1 && travel.length_squared() == 0) return failure;
    for (int64_t i = 0; i < anchors.size(); ++i) if (!anchors[i].is_finite()) return failure;
    if (camera != nullptr && (!std::isfinite(view_rect.position.x) || !std::isfinite(view_rect.position.y) ||
        !std::isfinite(view_rect.size.x) || !std::isfinite(view_rect.size.y) || view_rect.size.x < 0 || view_rect.size.y < 0)) return failure;
    struct Group { int color; std::vector<Vector3> points; std::vector<double> weights; };
    std::vector<Group> groups;
    std::unordered_map<int, std::size_t> color_indices;
    PackedInt64Array gone;
    for (const auto& cell : endgame_field_.cells) {
        double visible[3] = {0, 0, 0};
        for (int axis = 0; axis < 3; ++axis) {
            const int slot = slots[axis];
            if (slot != 0) visible[axis] = slot > 0 ? cell.position[slot - 1] : static_cast<double>(shape[-slot - 1]) - 1.0 - cell.position[-slot - 1];
        }
        const Vector3 local = basis.xform(Vector3(visible[0] - center.x, -(visible[1] - center.y), visible[2] - center.z) * scale);
        Vector3 points[2];
        double weights[2];
        int copies = 0;
        if (dimension == 4) {
            const int slot = slots[3];
            const double scalar = slot > 0 ? cell.position[slot - 1] : static_cast<double>(shape[-slot - 1]) - 1.0 - cell.position[-slot - 1];
            if (anchors.size() == 1) {
                points[0] = local + (anchors[0] + travel * scalar);
                weights[0] = 1.0;
                copies = 1;
            } else {
                // The field's finite/distance guards bound these coordinates. Avoid
                // converting an out-of-range double to an integer even on bad data.
                if (!std::isfinite(scalar) || scalar < std::numeric_limits<int>::min() || scalar > std::numeric_limits<int>::max() - 1.0) return failure;
                const int lower = static_cast<int>(std::floor(scalar));
                for (int layer = lower; layer <= lower + 1; ++layer) {
                    const double weight = 1.0 - std::abs(scalar - layer);
                    if (layer >= 0 && layer < anchors.size() && weight > 0) {
                        points[copies] = local + anchors[layer]; weights[copies] = weight; ++copies;
                    }
                }
            }
        } else { points[0] = local; weights[0] = 1.0; copies = 1; }
        bool visible_in_view = camera == nullptr || !cell.escaping;
        for (int i = 0; i < copies; ++i) {
            if (!points[i].is_finite()) return failure;
            if (camera != nullptr && cell.escaping) {
                const Vector3 world = global.xform(points[i]);
                visible_in_view = visible_in_view || (!camera->is_position_behind(world) && view_rect.has_point(camera->unproject_position(world)));
            }
        }
        if (!visible_in_view) { gone.append(cell.id); continue; }
        auto color = color_indices.find(cell.color);
        if (color == color_indices.end()) {
            color = color_indices.emplace(cell.color, groups.size()).first;
            groups.push_back({cell.color, {}, {}});
        }
        const std::size_t group = color->second;
        for (int i = 0; i < copies; ++i) {
            if (simple && weights[i] < 0.5) continue;
            groups[group].points.push_back(points[i]);
            groups[group].weights.push_back(simple ? 1.0 : weights[i]);
            if (simple) break;
        }
    }
    Dictionary packed;
    for (const auto& group : groups) {
        PackedVector3Array points;
        PackedFloat64Array weights;
        if (points.resize(group.points.size()) != 0 || weights.resize(group.weights.size()) != 0) return failure;
        std::copy(group.points.begin(), group.points.end(), points.ptrw());
        std::copy(group.weights.begin(), group.weights.end(), weights.ptrw());
        Dictionary row;
        row["positions"] = points; row["weights"] = weights; packed[group.color] = row;
    }
    Dictionary result;
    result["ok"] = true; result["groups"] = packed; result["gone"] = gone;
    return result;
    } catch (const std::bad_alloc&) { return failure; }
      catch (const std::length_error&) { return failure; }
}
} // namespace godot
