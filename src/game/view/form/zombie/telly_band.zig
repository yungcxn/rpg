//! the old screen's picture stays behind in the air as he slings it: lines that come apart

const Sorted = @import("engine:Sorted.zig");
const palette = @import("palette");
const number = @import("../../../art/base/number.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const Telly = @import("../../../system/weapon/Telly.zig");
const fight_form_zombie_telly = @import("../../../fight/form/zombie/telly.zig");
const Layer = @import("../../fight/Layer.zig");
const laid = @import("laid.zig");

/// the runs both halves of it come to
pub const most = 600;

pub const Seen = struct {
    run: *const Telly,
    /// its level
    tall: u2,
    feet: [2]f32,
    shift: [2]f32,
    cam: [2]f32,
    key: f32,
    frame: u32,
};

pub fn add(sorted: *Sorted, layer: *Layer, seen: Seen) void {
    const path = seen.run.path[0..seen.run.path_n];
    if (path.len < 2) return;
    var before: ZombieShape = undefined;
    var behind: ZombieShape = undefined;
    before.clear();
    behind.clear();
    for (path[0 .. path.len - 1], path[1..]) |newer, older| {
        draw(&before, &behind, seen, older, newer);
    }
    for ([_]*const ZombieShape{ &behind, &before }, [_]f32{ -0.3, 0.13 }) |shape, nudge| {
        layer.begin(seen.cam);
        laid.lay(shape, layer.pen(), seen.feet, false);
        layer.put(sorted, seen.key + nudge);
    }
}

// what it leaves is gone after so many frames
const stays: f64 = Telly.path_most - 1;
const grain_seed = 3;

fn draw(
    before: *ZombieShape,
    behind: *ZombieShape,
    seen: Seen,
    older: Telly.Spot,
    newer: Telly.Spot,
) void {
    const a = older.at;
    const b = newer.at;
    const across = b[0] - a[0];
    const down = (b[1] - b[2]) - (a[1] - a[2]);
    const far = @sqrt(across * across + down * down);
    if (far < 3) return;
    const steps = @max(1, number.count_of(far));
    const tall: f64 = @floatFromInt(fight_form_zombie_telly.tall[seen.tall - 1]);
    const lines: i32 = @intFromFloat(@round(tall * 0.8));
    const feet = seen.feet;
    for (0..steps) |step| {
        const share = @as(f64, @floatFromInt(step)) / @as(f64, @floatFromInt(steps));
        const age = number.mix(@floatFromInt(older.age), @floatFromInt(newer.age), share) / 2;
        const old = age / stays;
        if (old < 0.1) continue;
        const x = number.mix(a[0], b[0], share) + seen.shift[0] - feet[0];
        const y = number.mix(a[1], b[1], share) + seen.shift[1] - feet[1];
        const low = number.mix(a[2], b[2], share);
        const shape = if (y > 0) before else behind;
        var line: i32 = 0;
        while (line < lines) : (line += 1) {
            const gap = @mod(line, 3) == 2;
            if (old > 0.3 + 0.75 * number.noise(@divFloor(line, 3), grain_seed, 3)) continue;
            if (gap and old > 0.42) continue;
            const high = @as(
                f64,
                @floatFromInt(line),
            ) / @as(f64, @floatFromInt(lines)) * 0.9 + 0.05;
            const px: i32 = @intFromFloat(number.half_even(x));
            const py: i32 = @intFromFloat(number.half_even(y - low - tall * high));
            const grain = number.noise(@divFloor(px, 3), @divFloor(line, 3), seen.frame / 2);
            shape.put(px, py, if (gap) .ink else color_of(grain, old));
        }
    }
}

fn color_of(grain: f64, old: f64) palette.Color {
    if (grain > 0.74 and old < 0.6) return .snow;
    if (grain > 0.42) return .green;
    return if (old < 0.75 or grain < 0.2) .ink else .navy;
}
