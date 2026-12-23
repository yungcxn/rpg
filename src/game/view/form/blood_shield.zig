//! the vampire's blood shield (kb/design/forms.txt): an airy sphere, its ground circle, by stacks

// as agreed: an airy sphere round the body, a green heart going red to its rim, its circle in
// perspective on the ground; its size the stacks held

const std = @import("std");
const palette = @import("palette");
const Player = @import("../../Player.zig");
const Blood = @import("../../player/Blood.zig");
const Sorted = @import("engine:Sorted.zig");
const dither = @import("engine:shader/dither.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const game_fx_particle = @import("../../fx/particle.zig");

// the most dots a frame: the sphere's kept share at five stacks round the third coat, the ground
// ring, a gain's pop
pub const max_sprites = 330;

// the ring's dots, about seven a px of radius at five stacks (the dither keeps its share)
const ring_steps = 119;
// the ring turns a step every this many ticks; the dither shimmers on these beats
const ring_turn_ticks = 7;
const shimmer_x_ticks = 3;
const shimmer_y_ticks = 5;
// the sphere stands over the feet by this, rising a little a stack; its rows 1.08 its columns
const middle_up = 11.0;
const rise_a_stack = 0.3;
const tall = 1.08;
const ring_squash = 0.34;
// px from the body's cell bottom to its feet
const feet_up = 2;
// the back half behind the body, the sphere and the near half over it
const behind: f32 = -0.6;
const over: f32 = 0.6;

// the unit circle at the ring's steps (no trig at run time)
const circle = blk: {
    var out: [ring_steps][2]f32 = undefined;
    for (&out, 0..) |*at, i| {
        const turn = @as(f32, @floatFromInt(i)) / ring_steps * std.math.tau;
        at.* = .{ @cos(turn), @sin(turn) };
    }
    break :blk out;
};

// a gain's sparks: eight ways round, flying out a few frames
const pop_ways = blk: {
    var out: [8][2]f32 = undefined;
    for (&out, 0..) |*at, k| {
        const turn = @as(f32, @floatFromInt(k)) / 8 * std.math.tau + 0.3;
        at.* = .{ @cos(turn), @sin(turn) * 0.7 };
    }
    break :blk out;
};
const pop_frames = 6;

// each body level's coat stands wider: the sphere keeps round it
const wider_a_level = 1.5;

fn radius(stacks: u3, level: usize) f32 {
    const wider = wider_a_level * @as(f32, @floatFromInt(level));
    return 9 + wider + 1.5 * @as(f32, @floatFromInt(stacks));
}

// a share of the 4x4 dither kept at a px
fn kept(x: f32, y: f32, share: f32) bool {
    const column: u32 = @intCast(@mod(@as(i32, @intFromFloat(x)), 4));
    const row: u32 = @intCast(@mod(@as(i32, @intFromFloat(y)), 4));
    return @as(f32, @floatFromInt(dither.bayer4(column, row))) < share * 16;
}

// the sphere's ramp by the distance from its middle (0..1): a dense red rim lit pink up left, a
// thin red band, sparse pink, the green heart
const Zone = struct { color: palette.Color, keep: f32 };

fn zone(d: f32, lit: bool) Zone {
    if (d > 0.88) return .{ .color = if (lit) .pink else .red, .keep = 0.3 };
    if (d > 0.7) return .{ .color = .red, .keep = 0.1 };
    if (d > 0.42) return .{ .color = .pink, .keep = 0.05 };
    return .{ .color = .lime, .keep = 0.07 };
}

fn put(sorted: *Sorted, x: f32, y: f32, color: palette.Color, key: f32) void {
    const origin = game_fx_particle.origin;
    const sheet_cell = game_fx_particle.shape_cell(.dot, color, false);
    const corner = [2]f32{ @floor(x) - origin[0], @floor(y) - origin[1] };
    sorted.add_keyed(cell.sprite(corner[0], corner[1], sheet_cell, 1, 1), key);
}

/// the shield round `body` (the drawn figure, its lift in it) for the stacks the player holds
pub fn add(
    sorted: *Sorted,
    player: *const Player,
    tick: u32,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const blood = player.blood;
    if (blood.stacks == 0) return;
    const size: layout.Size = @bitCast(body.size);
    const cx = body.x + @as(f32, @floatFromInt(size.w)) * layout.tile_px / 2;
    const gy = body.y + @as(f32, @floatFromInt(size.h)) * layout.tile_px - feet_up;
    const stacks: f32 = @floatFromInt(blood.stacks);
    const r = radius(blood.stacks, player.coat_index());
    const vr = r * tall;
    const mid_y = gy - middle_up - rise_a_stack * stacks;
    const shimmer: f32 = @floatFromInt(tick / shimmer_x_ticks % 4);
    const shimmer_y: f32 = @floatFromInt(tick / shimmer_y_ticks % 4);

    const turned = tick / ring_turn_ticks;
    for (0..ring_steps) |i| {
        const way = circle[(i + turned) % ring_steps];
        const near = way[1] > 0;
        const x = cx + way[0] * r;
        const y = gy + way[1] * r * ring_squash;
        const density: f32 = if (near) 0.75 else 0.45;
        if (!kept(x + shimmer, y, density)) continue;
        const color: palette.Color = if (near and way[0] < -0.4) .pink else .red;
        put(sorted, x, y, color, feet_key + if (near) over else behind);
    }

    var y = @floor(mid_y - vr);
    while (y <= mid_y + vr) : (y += 1) {
        var x = @floor(cx - r);
        while (x <= cx + r) : (x += 1) {
            const dx = (x - cx) / r;
            const dy = (y - mid_y) / vr;
            const d = @sqrt(dx * dx + dy * dy);
            if (d > 1) continue;
            const ramp = zone(d, dx < -0.2 and dy < -0.2);
            if (!kept(x + shimmer, y + shimmer_y, ramp.keep)) continue;
            put(sorted, x, y, ramp.color, feet_key + over);
        }
    }
    const glint = [2]f32{ -0.82, -0.57 };
    put(sorted, cx + glint[0] * r * 0.78, mid_y + glint[1] * vr * 0.78, .snow, feet_key + over);
    if (blood.stacks >= 3) {
        put(sorted, cx + glint[0] * r * 0.66, mid_y + glint[1] * vr * 0.7, .snow, feet_key + over);
    }

    if (blood.gained_ago >= pop_frames) return;
    const age: f32 = @floatFromInt(blood.gained_ago);
    const color: palette.Color = switch (blood.gained_ago) {
        0...1 => .snow,
        2...3 => .pink,
        else => .red,
    };
    const neck_y = mid_y - vr * 0.35;
    for (pop_ways) |way| {
        const reach = 2 + age * 2.2;
        put(sorted, cx + way[0] * reach, neck_y + way[1] * reach, color, feet_key + over);
    }
}

test "the shield's dots stay within its budget at five stacks, on every beat" {
    var buffers: Sorted.Buffers(2 * max_sprites, 0) = .{};
    for (0..60) |tick| {
        var sorted = buffers.sorted();
        var player: Player = .{ .pos = .{ 0, 0 }, .prev_pos = .{ 0, 0 } };
        player.blood = .{ .stacks = Blood.max, .gained_ago = 0 };
        player.coat = 3;
        const body = cell.sprite(100, 100, cell.at(0, 136), 2, 3);
        add(&sorted, &player, @intCast(tick), body, 0);
        errdefer std.debug.print("shield: {d} dots\n", .{sorted.n});
        try std.testing.expect(sorted.n <= max_sprites);
        try std.testing.expect(sorted.n > 40);
    }
}
