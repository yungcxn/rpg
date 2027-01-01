//! the chains he drags as drawn: link by link, each at its own place on the ground, its shade there

const std = @import("std");
const Sorted = @import("engine:Sorted.zig");
const Chains = @import("../../../system/form/zombie/Chains.zig");
const shackles = @import("../../../player/form/zombie/shackles.zig");
const number = @import("../../../art/base/number.zig");
const stored = @import("../../../art/base/stored.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const Layer = @import("../../fight/Layer.zig");
const TellySeen = @import("TellySeen.zig");

const Tables = zombie_pack.Tables;
const Pieces = Tables.Of(.chain);
const Fetter = Chains.Fetter;

pub const max_sprites = shackles.chains_most * (Fetter.links_most + 1);
/// a shade a row at most for every link, its iron's in two
pub const max_ground = 2 * max_sprites;

/// px the second joint of a link on its edge is off its first, each way (chain_moves.py)
const wide = 3;
const tall = 5;
const ends = [shackles.chains_most]Link{ .ring, .bolt };

pub const Seen = struct {
    chains: *const Chains,
    /// where his picture stands on this frame, `key` its row
    feet: [2]f32,
    key: f32,
    cam: [2]f32,
};

pub fn add(sorted: *Sorted, seen: Seen) void {
    if (seen.chains.count == 0) return;
    const stage = seen.chains.stage();
    // let go of they lie where they fell, wherever he is
    const lag: [2]f64 = if (stage > 0) .{ 0, 0 } else .{
        seen.feet[0] - seen.chains.feet[0],
        seen.feet[1] - seen.chains.feet[1],
    };
    // rows of the world against his own
    const row = seen.key - seen.feet[1];
    var ground: Layer = undefined;
    ground.begin(seen.cam);
    const pen = ground.pen();
    for (seen.chains.of(), ends[0..seen.chains.count]) |*chain, end| {
        const joints = chain.joints();
        const links = joints.len - 1;
        var from = shown(joints[0], lag, 1);
        for (joints[1..], 0..) |joint, i| {
            const share = 1 - @as(f64, @floatFromInt(i + 1)) / @as(f64, @floatFromInt(links));
            const to = shown(joint, lag, share);
            const flat = i % 2 == 1;
            add_link(sorted, pen, from, to, flat, row, gone(stage, i));
            from = to;
        }
        const half_wide: f64 = if (end == .ring) 2 else 3;
        // the iron stands half a px over its joint
        add_piece(sorted, aged(end, stage), 0, .{ from[0], from[1] - 0.5, from[2] }, from[1] + row);
        shade(pen, from[0] - half_wide, from[0] + half_wide, from[1]);
    }
    ground.put(sorted, TellySeen.on_ground);
}

// a joint as he stands on this frame: its first end goes with him, the last lies
fn shown(joint: [3]f64, lag: [2]f64, share: f64) [3]f64 {
    return .{ joint[0] + lag[0] * share, joint[1] + lag[1] * share, joint[2] };
}

fn add_link(
    sorted: *Sorted,
    pen: Layer.Pen,
    a: [3]f64,
    b: [3]f64,
    flat: bool,
    row: f64,
    stage: usize,
) void {
    const middle = [3]f64{ (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2 };
    const key = middle[1] + row;
    if (flat) {
        add_piece(sorted, aged(.flat, stage), 0, middle, key);
        return shade(pen, middle[0] - 1, middle[0] + 1, middle[1]);
    }
    const nth = edge(a, b);
    add_piece(sorted, aged(.edge, stage), nth, a, key);
    shade(pen, @min(a[0], b[0]), @max(a[0], b[0]), middle[1]);
}

// no two links beside each other rust alike
fn gone(stage: usize, nth: usize) usize {
    return if (stage == 0) 0 else @min(stage + nth % 3 / 2, Chains.stages);
}

const Link = enum { flat, edge, ring, bolt };
// each as it is whole, then a stage of its rust after the other
const rusting = blk: {
    var out: std.EnumArray(Link, [Chains.stages + 1]Pieces.Move) = undefined;
    for (std.enums.values(Link)) |link| {
        const moves = out.getPtr(link);
        moves[0] = @field(Pieces.Move, @tagName(link));
        for (moves[1..], 1..) |*move, stage| {
            const name = std.fmt.comptimePrint("{s}r{d}", .{ @tagName(link), stage });
            move.* = @field(Pieces.Move, name);
        }
    }
    break :blk out;
};

fn aged(link: Link, stage: usize) Pieces.Move {
    return rusting.get(link)[stage];
}

/// which picture goes from joint to joint: by columns, as they are drawn
fn edge(a: [3]f64, b: [3]f64) usize {
    const across = number.half_even(b[0]) - number.half_even(a[0]);
    const down = number.half_even(b[1] - b[2]) - number.half_even(a[1] - a[2]);
    const column: usize = @intFromFloat(std.math.clamp(across, -wide, wide) + wide);
    const line: usize = @intFromFloat(std.math.clamp(down, -tall, tall) + tall);
    return column * (2 * tall + 1) + line;
}

fn add_piece(sorted: *Sorted, move: Pieces.Move, nth: usize, at: [3]f64, key: f64) void {
    const strip = Pieces.strip(move, 1, .right);
    const spot = [2]f32{
        @floatCast(number.half_even(at[0])),
        @floatCast(number.half_even(at[1] - at[2])),
    };
    const high: u8 = @intFromFloat(std.math.clamp(number.half_even(at[2]), 0, 120));
    for (Tables.pieces(&Tables.frames[strip.first + nth])) |piece| {
        const drawn = player_form_zombie.placed_piece(piece, spot, false);
        sorted.add_keyed(stored.aloft(drawn, high), @floatCast(key));
    }
}

fn shade(pen: Layer.Pen, from: f64, to: f64, y: f64) void {
    var x = number.half_even(from);
    while (x <= number.half_even(to)) : (x += 1) pen.shade(x, number.half_even(y) + 2);
}

test "chains drawn: a link on its edge ends where the next one begins" {
    const t = std.testing;
    try t.expectEqual((2 * wide + 1) * (2 * tall + 1), Pieces.strip(.edge, 1, .right).count);
    const from = [3]f64{ 100.4, 80.2, 0 };
    const straight = edge(from, .{ 103.4, 80.2, 0 });
    try t.expectEqual(2 * wide * (2 * tall + 1) + tall, straight);
    const up = edge(from, .{ 100.4, 80.2, 3 });
    try t.expectEqual(wide * (2 * tall + 1) + tall - 3, up);
}
