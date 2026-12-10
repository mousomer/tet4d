#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <limits>
#include <random>
#include <vector>
namespace tet4d::core {
// Values are supplied by the versioned config owner; time is seconds and distance is cells.
struct ReleaseConfig {
    double step, speed, radial, damping, restitution, half_extent;
    int max_steps, max_contacts;
    // At most this fraction of the board's cell positions stays confined; at least
    // min_escaping of the cells is released. Escaping cells ignore the board planes and
    // are dropped beyond retire_distance cells from the board centre (0 keeps them).
    double retained_fraction = 1.0, min_escaping = 0.0, retire_distance = 0.0;
    // Launch speed multiplier applied to escaping cells only.
    double escape_speed = 1.0;
};
struct ReleaseCell {
    std::vector<double> position, velocity;
    int color;
    bool escaping = false;
    std::int64_t id = 0;
};
// Main-thread detached presentation state; owns all vectors, never gameplay pointers or RNG.
class EndgameField {
  public:
    std::vector<int> shape;
    std::vector<ReleaseCell> cells;
    ReleaseConfig config{};
    long double debt = 0;
    long double compensation = 0;
    void add_time(long double value) {
        const long double adjusted = value - compensation;
        const long double total = debt + adjusted;
        compensation = (total - debt) - adjusted;
        debt = total;
    }
    double time_scale = 0;
    bool active = false;
    std::size_t source_count = 0;
    // Sweeps one center inside extent-adjusted planes. False rejects the field; no clamping
    // fallback.
    static bool sweep(double& position, double& velocity, double extent, double seconds,
                      double half, double restitution, int contacts) {
        const double lower = -0.5 + half, upper = extent - 0.5 - half;
        if (!std::isfinite(position) || !std::isfinite(velocity) || !std::isfinite(seconds) ||
            seconds < 0 || lower > upper || position < lower || position > upper)
            return false;
        if (lower == upper) {
            position = lower;
            velocity = 0;
            return true;
        }
        while (seconds > 0 && velocity != 0) {
            const double wall = velocity > 0 ? upper : lower;
            const double hit = (wall - position) / velocity;
            if (hit > seconds) {
                position += velocity * seconds;
                return std::isfinite(position);
            }
            if (contacts-- <= 0)
                return false;
            position = wall;
            seconds -= hit;
            velocity = -restitution * velocity;
        }
        return std::isfinite(position) && std::isfinite(velocity);
    }
    // Copies/canonicalizes sources; replaces the field only with valid owned cells. Failure is
    // inactive.
    bool begin(const std::vector<int>& dims, const std::vector<ReleaseCell>& source,
               const ReleaseConfig& policy, std::uint32_t seed) {
        active = false;
        cells.clear();
        source_count = 0;
        debt = 0;
        compensation = 0;
        if (dims.size() < 2 || dims.size() > 4 || source.empty() || !std::isfinite(policy.step) ||
            policy.step <= 0 || !std::isfinite(policy.speed) || policy.speed < 0 ||
            !std::isfinite(policy.radial) || policy.radial < 0 || policy.radial > 1 ||
            !std::isfinite(policy.damping) || policy.damping < 0 ||
            !std::isfinite(policy.restitution) || policy.restitution < 0 ||
            policy.restitution > 1 || !std::isfinite(policy.half_extent) ||
            policy.half_extent <= 0 || policy.half_extent > 0.5 || policy.max_steps <= 0 ||
            policy.max_contacts <= 0 || !std::isfinite(policy.retained_fraction) ||
            policy.retained_fraction < 0 || policy.retained_fraction > 1 ||
            !std::isfinite(policy.min_escaping) || policy.min_escaping < 0 ||
            policy.min_escaping > 1 || !std::isfinite(policy.retire_distance) ||
            policy.retire_distance < 0 || !std::isfinite(policy.escape_speed) ||
            policy.escape_speed <= 0 ||
            std::any_of(dims.begin(), dims.end(), [](int n) { return n <= 0; }))
            return false;
        shape = dims;
        config = policy;
        time_scale = policy.step;
        // Validate before ordering: nonfinite coordinates cannot define a strict ordering.
        for (const auto& cell : source) {
            if (cell.position.size() != dims.size())
                return false;
            for (std::size_t axis = 0; axis < dims.size(); ++axis) {
                const double value = cell.position[axis];
                if (!std::isfinite(value) || value < -0.5 + policy.half_extent ||
                    value > dims[axis] - 0.5 - policy.half_extent)
                    return false;
            }
        }
        std::mt19937 rng(seed);
        auto ordered = source;
        std::sort(ordered.begin(), ordered.end(),
                  [](const auto& a, const auto& b) { return a.position < b.position; });
        for (std::size_t i = 1; i < ordered.size(); ++i)
            if (ordered[i - 1].position == ordered[i].position)
                return false;
        std::vector<ReleaseCell> candidate;
        for (auto cell : ordered) {
            if (cell.position.size() != dims.size())
                return false;
            std::vector<double> radial(dims.size()), random(dims.size());
            double rn = 0, nn = 0;
            for (std::size_t axis = 0; axis < dims.size(); ++axis) {
                const double p = cell.position[axis];
                if (!std::isfinite(p) || p < -0.5 + policy.half_extent ||
                    p > dims[axis] - 0.5 - policy.half_extent)
                    return false;
                radial[axis] = p - (dims[axis] - 1.0) / 2.0;
                random[axis] = 2.0 * static_cast<double>(rng()) / std::mt19937::max() - 1.0;
                rn += radial[axis] * radial[axis];
                nn += random[axis] * random[axis];
            }
            rn = std::sqrt(rn);
            nn = std::sqrt(nn);
            cell.velocity.resize(dims.size());
            double norm = 0;
            for (std::size_t axis = 0; axis < dims.size(); ++axis) {
                cell.velocity[axis] =
                    dims[axis] == 1 ? 0
                                    : policy.radial * (rn > 0 ? radial[axis] / rn : 0) +
                                          (1 - policy.radial) * (nn > 0 ? random[axis] / nn : 0);
                norm += cell.velocity[axis] * cell.velocity[axis];
            }
            norm = std::sqrt(norm);
            for (double& value : cell.velocity)
                value = norm > 0 ? value * policy.speed / norm : 0;
            candidate.push_back(std::move(cell));
        }
        // Escape selection draws only after every launch draw, so launch velocities do not
        // depend on the retention policy. Modulo selection keeps the order identical across
        // standard libraries; its bias is irrelevant to a presentation effect.
        double volume = 1;
        for (int n : dims)
            volume *= n;
        const double count = static_cast<double>(candidate.size());
        const double keep = std::min(
            {count, std::floor(volume * policy.retained_fraction),
             count - std::ceil(count * policy.min_escaping)});
        std::vector<std::size_t> order(candidate.size());
        for (std::size_t i = 0; i < order.size(); ++i) {
            order[i] = i;
            candidate[i].id = static_cast<std::int64_t>(i);
        }
        for (std::size_t i = order.size(); i > 1; --i)
            std::swap(order[i - 1], order[rng() % i]);
        for (std::size_t i = static_cast<std::size_t>(std::max(keep, 0.0)); i < order.size();
             ++i) {
            candidate[order[i]].escaping = true;
            for (double& value : candidate[order[i]].velocity)
                value *= policy.escape_speed;
        }
        source_count = candidate.size();
        cells = std::move(candidate);
        active = true;
        return true;
    }
    // Runs at most the configured step budget and retains elapsed-time debt. False requires
    // cancellation.
    bool advance(double seconds) {
        if (!active || !std::isfinite(seconds) || seconds < 0 || !std::isfinite(debt + seconds))
            return false;
        add_time(seconds);
        time_scale = std::max(time_scale, seconds);
        // Account only for floating representation error, not a gameplay timestep tolerance.
        const long double tolerance = std::numeric_limits<double>::epsilon() * time_scale;
        int steps = 0;
        while (debt > 0 && debt + tolerance >= config.step && steps++ < config.max_steps) {
            for (auto& cell : cells)
                for (std::size_t axis = 0; axis < shape.size(); ++axis) {
                    cell.velocity[axis] *= std::exp(-config.damping * config.step);
                    if (cell.escaping) {
                        cell.position[axis] += cell.velocity[axis] * config.step;
                        if (!std::isfinite(cell.position[axis])) {
                            active = false;
                            return false;
                        }
                        continue;
                    }
                    if (!sweep(cell.position[axis], cell.velocity[axis], shape[axis], config.step,
                               config.half_extent, config.restitution, config.max_contacts)) {
                        active = false;
                        return false;
                    }
                }
            if (config.retire_distance > 0)
                cells.erase(std::remove_if(cells.begin(), cells.end(),
                                           [this](const ReleaseCell& cell) {
                                               if (!cell.escaping)
                                                   return false;
                                               double far = 0;
                                               for (std::size_t axis = 0; axis < shape.size();
                                                    ++axis) {
                                                   const double d = cell.position[axis] -
                                                                    (shape[axis] - 1.0) / 2.0;
                                                   far += d * d;
                                               }
                                               return far > config.retire_distance *
                                                                config.retire_distance;
                                           }),
                            cells.end());
            add_time(-config.step);
            if (debt < 0) {
                debt = 0;
                compensation = 0;
            }
        }
        return true;
    }
    // Drops escaping cells the presentation reports as no longer visible; confined cells and
    // unknown identities are left alone.
    void retire(const std::vector<std::int64_t>& ids) {
        if (ids.empty() || cells.empty())
            return;
        // IDs occupy the original source domain even after removals. A mark table
        // bounds bulk retirement work without an O(cells * ids) membership scan.
        std::vector<bool> retiring(source_count, false);
        for (auto id : ids)
            if (id >= 0 && static_cast<std::uint64_t>(id) < source_count)
                retiring[static_cast<std::size_t>(id)] = true;
        cells.erase(std::remove_if(cells.begin(), cells.end(),
                                   [&retiring](const ReleaseCell& cell) {
                                       return cell.escaping && cell.id >= 0 &&
                                              static_cast<std::uint64_t>(cell.id) < retiring.size() &&
                                              retiring[static_cast<std::size_t>(cell.id)];
                                   }),
                    cells.end());
    }
    void cancel() {
        active = false;
        source_count = 0;
        cells.clear();
        debt = 0;
        compensation = 0;
    }
};
} // namespace tet4d::core
