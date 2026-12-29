//! the irons' smear: lanes of their own way, each torn off at a length of its own, no edge behind

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../art/base/number.zig");
const guest = @import("../../../art/form/zombie/guest.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const Irons = @import("../../../system/weapon/Irons.zig");

// the rule is Load.smear in agent/workfiles/art/zombie/irons.py
const points_most = 6;
const highs = [3]f64{ 3.6, 6.5, 9.5 };
/// how far along each lane is torn off
const torn_small = [_]f64{ 0.2, 0.62, 0.4 };
const torn = [_]f64{ 0.52, 0.2, 0.6, 0.08, 0.66, 0.36 };
const cold = [_]palette.Color{ .blue, .sky, .navy, .blue, .ink, .navy };
const hot = [_]palette.Color{ .orange, .sand, .snow, .orange, .red, .wine };
const seed = 3;

/// round `at`, px as seen, where the iron is now
pub fn draw(
    shape: *ZombieShape,
    trail: []const Irons.Trace,
    at: [2]f64,
    load: *const Irons.Hung.Load,
) void {
    var points: [points_most][2]f64 = undefined;
    var count: usize = 0;
    for (trail) |*trace| {
        if (!trace.smears) continue;
        if (count == points_most) {
            std.mem.copyForwards([2]f64, points[0 .. points_most - 1], points[1..]);
            count -= 1;
        }
        points[count] = .{ trace.at[0] - at[0], trace.at[1] - at[1] - trace.at[2] };
        count += 1;
    }
    if (count < 3) return;
    const from = points[count - 3];
    const to = points[count - 1];
    const least = 5;
    if (trig.hypot(to[0] - from[0], to[1] - from[1]) < least) return;
    var room: [512][2]f64 = undefined;
    const way = guest.curve(points[0..count], &room);
    if (load.level == 3) return lay(shape, way, load, false);
    // its young end has a line round it, the rest none
    var young: ZombieShape = undefined;
    young.clear();
    lay(&young, way, load, true);
    young.outline(.ink);
    shape.lay(&young);
    lay(shape, way, load, false);
}

fn lay(
    shape: *ZombieShape,
    way: []const [2]f64,
    load: *const Irons.Hung.Load,
    only_young: bool,
) void {
    const long: f64 = @floatFromInt(way.len);
    var gone: f64 = 0;
    for (way, 0..) |spot, i| {
        const place = @as(f64, @floatFromInt(i + 1)) / long;
        const a = way[i -| 1];
        const b = way[@min(way.len - 1, i + 1)];
        const far = trig.hypot(b[0] - a[0], b[1] - a[1]);
        const goes = if (far > 0) far else 1;
        const side = [2]f64{ -(b[1] - a[1]) / goes, (b[0] - a[0]) / goes };
        gone += goes / 2;
        const young_from = 0.74;
        if (only_young and place <= young_from) continue;
        const swells = if (load.level < 3) 0.62 + 0.38 * place else number.power(0.8, place);
        const high = highs[load.level - 1] * swells;
        var off = -high;
        while (off <= high) : (off += 0.5) {
            const y = number.half_even(spot[1] + side[1] * off);
            const grass = 3;
            if (y > grass) continue;
            const share = off / high;
            const color = if (load.level == 3)
                striped(@floatFromInt(i), share, place)
            else
                laned(gone, share, place, load);
            shape.put_at(spot[0] + side[0] * off, y, color orelse continue);
        }
    }
}

// the light through the bars drawn out into stripes
fn striped(i: f64, share: f64, place: f64) ?palette.Color {
    const out = @abs(share);
    const white = out < 0.22 or out > 0.52 and out < 0.64;
    const between = out >= 0.4 and out <= 0.52 or out >= 0.8;
    if (between) return null;
    const color: palette.Color = if (white) .snow else .sky;
    return if (number.soft_noise_at(i * 0.3, share * 4 + 9, 6) < place * 1.35) color else null;
}

fn laned(gone: f64, share: f64, place: f64, load: *const Irons.Hung.Load) ?palette.Color {
    const small = load.level == 1;
    const lanes: f64 = if (small) 3 else 6;
    const across = (share + 1) / 2 * lanes;
    const lane: usize = @intFromFloat(@min(lanes - 1, @floor(across)));
    const nth: f64 = @floatFromInt(lane);
    const ends = if (small) torn_small[lane] else torn[lane];
    const ragged = 0.5 * (number.soft_noise_at(gone * 0.35 + seed * 7, nth * 9, 4) - 0.4);
    if (place <= ends + ragged) return null;
    const holes = number.soft_noise_at(gone * 0.5 + seed, share * 5 + 20, 6) >= place * 1.05;
    if (place <= 0.8 and holes) return null;
    const edge = number.half_even(across);
    const between = @abs(across - edge) <= 0.2 and
        number.soft_noise_at(gone * 0.3, edge * 5, 9) >= place * 1.2 - 0.5;
    if (place <= 0.84 and between) return null;
    if (small) {
        if (lane > 0) return if (place > 0.55) .orange else .rust;
        if (place > 0.74) return .snow;
        return if (place > 0.5) .sand else .orange;
    }
    const own = (if (load.heat >= 1.7) &hot else &cold)[lane];
    if (place > 0.45 or lane > 3) return own;
    // old it is dull
    return switch (own) {
        .snow, .sand => .orange,
        .orange => .red,
        .sky => .blue,
        .blue => .navy,
        .clear, .ink, .wine, .navy, .red, .rust, .green, .lime => own,
        .purple, .pink, .peach => own,
    };
}

test "iron smear: a thrown one leaves lanes behind it, a slow one none" {
    const t = std.testing;
    for (1..4) |level| for ([_]f64{ 9, 0.5 }) |goes| {
        var trail: [Irons.trail_most]Irons.Trace = undefined;
        for (&trail, 0..) |*trace, i| {
            const x = goes * @as(f64, @floatFromInt(i));
            trace.* = .{ .at = .{ x, 40, 6 }, .smears = true };
        }
        var shape: ZombieShape = undefined;
        shape.clear();
        const load: Irons.Hung.Load = .{ .level = @intCast(level), .heat = 2 };
        draw(&shape, &trail, .{ trail[trail.len - 1].at[0], 40 }, &load);
        var each = shape.drawn();
        var count: usize = 0;
        while (each.next()) |_| count += 1;
        try t.expectEqual(goes > 1, count > 40);
        if (goes < 1) try t.expectEqual(0, count);
    };
}
