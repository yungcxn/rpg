//! the middle giant wood: slanted shafts of light, and the treecreeper that climbs through them

const std = @import("std");
const quick = @import("engine:quick.zig");
const layout = @import("engine:shader/layout.zig");
const Rng = @import("engine:Rng.zig");
const cell = @import("engine:sheet/cell.zig");
const ease = @import("engine:ease.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const ambience_place = @import("../../../world/ambience/place.zig");
const place_middle = @import("../../../world/ambience/place/middle.zig");
const giant_shade = @import("../giant_shade.zig");
const game_overworld = @import("../../../overworld.zig");
const AirMark = @import("AirMark.zig");

/// a giant has one bird at a time
pub const max_sprites = place_middle.trunks.len;

// the sun is over the crowns between these hours, an hour of dusk at each end
const shines = [2]f32{ 7, 18.5 };

// where one meets the ground, px from its giant's foot, and half its width
const Shaft = struct { off: [2]f32, half: f32 };

fn wide_shaft(trunk: usize) Shaft {
    const bits = Rng.hash(@intCast(trunk), 429);
    return .{
        .off = .{ @floatFromInt(38 + bits % 22), @floatFromInt(24 + (bits >> 8) % 20) },
        .half = @floatFromInt(10 + (bits >> 16) % 6),
    };
}

// a narrower one beside it on some giants, over the other half of the bark
fn thin_shaft(trunk: usize) ?Shaft {
    const bits = Rng.hash(@intCast(trunk), 428);
    if (bits % 100 >= 60) return null;
    const across: f32 = @floatFromInt((bits >> 8) % 18);
    const before: f32 = @floatFromInt(30 + (bits >> 16) % 24);
    return .{ .off = .{ across - 14, before }, .half = @floatFromInt(5 + (bits >> 24) % 4) };
}

/// a shaft is a light of no radius: its foot, and half its width as the height
pub fn shafts(out: []layout.Light, game: *const Game, cam: [2]f32, view: [2]f32) usize {
    const hour = game.hour();
    const sun = std.math.clamp(@min(hour - shines[0], shines[1] - hour), 0, 1) *
        (1 - @min(1, game.weather_now().rain() * 3));
    var n: usize = 0;
    for (place_middle.trunks, 0..) |trunk, i| {
        const foot = ambience_place.foot_of(trunk);
        // and goes with its giant's trunk
        const open = sun * giant_shade.left_of(@intFromFloat(foot[1] - @floor(cam[1] + view[1])));
        for ([_]?Shaft{ wide_shaft(i), thin_shaft(i) }) |one| {
            const beam = one orelse continue;
            // it opens and closes with the sun, from a line to its whole width
            const half = beam.half * open;
            if (half < 0.5) continue;
            if (n == out.len) return n;
            const at = [2]f32{ foot[0] + beam.off[0], foot[1] + beam.off[1] };
            const up = at[1] - cam[1];
            const is_seen = up > -10 and at[0] + half > cam[0] and
                at[0] - @max(0, up) * layout.shaft_lean - half < cam[0] + view[0];
            if (!is_seen) continue;
            out[n] = .{ .x = at[0], .y = at[1], .radius = 0, .height = half, .color = 0xffffff };
            n += 1;
        }
    }
    return n;
}

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    const past = place_middle.creeper.off;
    var mark = AirMark.over(sorted, cam, view, place_middle.box, past, max_sprites) orelse return;
    if (!place_middle.creeper.is_out(game.hour(), game.weather_now().rain())) return;
    for (place_middle.trunks, 0..) |trunk, i| {
        climb(&mark, game.tick, ambience_place.foot_of(trunk), i);
    }
}

// the treecreeper from its side
const Pose = enum(u8) { looks_up, looks_back, picks, hops };
const Wing = enum(u8) { up, half, down };

fn sits_art(pose: Pose) AirMark.Art {
    return .{ .tx = 21 + @backingInt(pose), .ty = 96, .h = 2 };
}

fn wing_art(wing: Wing) AirMark.Art {
    return .{ .tx = 5 + @backingInt(wing), .ty = 96 };
}

const run_px = 9;

// it comes and goes with its giant's trunk, in its own colours whatever the light
fn put(
    mark: *AirMark,
    art: AirMark.Art,
    at: [2]f32,
    foot: [2]f32,
    key: f32,
    faces_left: bool,
) void {
    var drawn = cell.unlit(AirMark.drawing(art, at));
    var turned: layout.Cell = @bitCast(drawn.cell);
    turned.flip = faces_left;
    drawn.cell = @bitCast(turned);
    mark.add(mark.at_trunk(drawn, foot[1]), key);
}

// on the wing: three beats, then a short glide, its head the way it goes. `aside` px from its
// giant: once it is clear of the bark it passes behind the giants of its row
fn fly(mark: *AirMark, tick: u32, at: [2]f32, foot: [2]f32, aside: f32, goes_left: bool) void {
    const beat = tick / 3 % 16;
    const pose: Wing = if (beat >= 12) .half else switch (beat % 4) {
        0 => .up,
        1, 3 => .half,
        else => .down,
    };
    const key = if (aside > clear) foot[1] - 20 else foot[1] + 1;
    put(mark, wing_art(pose), .{ at[0] - 8, at[1] - 8 }, foot, key, !goes_left);
}

// px from a giant's middle to well past its roots
const clear = 58.0;

fn climb(mark: *AirMark, tick: u32, foot: [2]f32, trunk: usize) void {
    const now = place_middle.creeper.of(tick, trunk) orelse return;
    const aside: f32 = @floatFromInt(now.bits % 26);
    const base = [2]f32{ foot[0] + aside - 16, foot[1] - 16 };
    const side: f32 = if (now.bits >> 21 & 1 == 0) 1 else -1;
    if (now.age < place_middle.creeper.lands) {
        // from past the view, low, slower and slower, up onto the bark
        const left = 1 - @as(f32, @floatFromInt(now.age)) / place_middle.creeper.lands;
        const aside_px = place_middle.creeper.off * left * @sqrt(left);
        const dips = 22 * quick.sin(@sqrt(left) * std.math.pi) + 3 * quick.sin(aside_px * 0.09);
        const at = [2]f32{ base[0] + side * aside_px, base[1] - 20 + dips };
        return fly(mark, tick, at, foot, aside_px, side > 0);
    }
    var high: f32 = 0;
    var across: f32 = 0;
    var moving = false;
    var faces_left = now.bits >> 20 & 1 == 0;
    const since = @min(now.age, place_middle.creeper.leaves - 1) - place_middle.creeper.lands;
    for (0..since / place_middle.creeper.run + 1) |n| {
        const number: u32 = @intCast(n);
        if (place_middle.creeper.rests(now.bits, number)) continue;
        const begins = place_middle.creeper.begins(now.bits, number);
        if (since < begins) continue;
        const into = since - begins;
        const t = @min(1, @as(f32, @floatFromInt(into)) / place_middle.creeper.moves);
        moving = t < 1;
        high += run_px * ease.smoothstep(t);
        const right = Rng.hash(now.bits, number + 50) % 2 == 0;
        across += (if (right) @as(f32, 3) else -3) * t;
        faces_left = !right;
    }
    const at = [2]f32{ base[0] + across, base[1] - high };
    if (now.age < place_middle.creeper.leaves) {
        // as it stands it looks about: up, over its back, into a crack; it turns round with the
        // way it goes on
        const look = Rng.hash(now.bits, since / 23 + 120) % 8;
        const pose: Pose = if (moving) .hops else switch (look) {
            0...3 => .looks_up,
            4...5 => .looks_back,
            else => if (since / 5 % 2 == 0) .picks else .looks_up,
        };
        const stretch: f32 = if (moving) 1 else 0;
        const spot = [2]f32{ at[0] - 8, at[1] - 30 - stretch };
        return put(mark, sits_art(pose), spot, foot, foot[1] + 0.5, faces_left);
    }
    // it lets go, drops, catches itself and is gone past the view, on the other side
    const off: f32 = @floatFromInt(now.age - place_middle.creeper.leaves);
    const t = off / place_middle.creeper.flees;
    const aside_px = place_middle.creeper.off * t * @sqrt(t);
    const drops = 30 * ease.smoothstep(@min(1, t * 2.4)) + 3 * quick.sin(aside_px * 0.09);
    const spot = [2]f32{ at[0] - side * aside_px, at[1] - 16 + drops };
    fly(mark, tick, spot, foot, aside_px, side > 0);
}

test "shafts shine by day only, a light of no radius each, and close as the trunk goes" {
    const t = std.testing;
    var game = Game.init();
    game.weather_forced = .{};
    const view = [2]f32{ 320, 180 };
    const foot = ambience_place.foot_of(place_middle.trunks[3]);
    const cam = [2]f32{ foot[0] - view[0] / 2, foot[1] - view[1] };
    var out: [layout.max_lights]layout.Light = undefined;
    game.counters.set_hour(12);
    const n = shafts(&out, &game, cam, view);
    try t.expect(n > 0);
    for (out[0..n]) |one| try t.expectEqual(0, one.radius);
    try t.expectEqual(0, shafts(&out, &game, .{ cam[0], cam[1] - 48 }, view));
    game.counters.set_hour(22);
    try t.expectEqual(0, shafts(&out, &game, cam, view));
}

test "every trunk of the list is a giant in the land" {
    for (place_middle.trunks) |trunk| {
        const use = game_overworld.grids.woods[trunk[1] + 1][trunk[0] + 2].use;
        try std.testing.expect(use == .giant or use == .giant_far or use == .trunk);
    }
}
