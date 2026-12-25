//! the werewolf's iron jaw as drawn: the layer of the notch it stands at, the chain at his neck

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const Sorted = @import("engine:Sorted.zig");
const palette = @import("palette");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const base_run = @import("../../../art/base/run.zig");
const Chain = @import("../../../system/weapon/Jaw/Chain.zig");

const by_notch = blk: {
    var out: [4]u8 = undefined;
    for ([_][]const u8{ "jaw0", "jaw1", "jaw2", "jaw3" }, &out) |name, *layer| {
        layer.* = wolf_pack.layer_named(.jaw, name).?;
    }
    break :blk out;
};

/// whether a layer of his frame is seen at `notches`: of the jaw's own only one, the nearest
/// under it the frame has, or its lowest
pub fn shows(pieces: []const wolf_pack.Piece, layer: u8, notches: u2) bool {
    const own = notch_of(layer) orelse return true;
    var best: ?u2 = null;
    for (pieces) |piece| {
        const notch = notch_of(piece.layer) orelse continue;
        const had = best orelse {
            best = notch;
            continue;
        };
        const nearer = notch <= notches and (had > notches or notch > had);
        if (nearer or (had > notches and notch < had)) best = notch;
    }
    return own == best;
}

fn notch_of(layer: u8) ?u2 {
    return @intCast(std.mem.indexOfScalar(u8, &by_notch, layer) orelse return null);
}

const tones = [wolf_pack.levels][2]palette.Color{
    .{ .rust, .orange }, .{ .navy, .sky }, .{ .navy, .blue },
};
// dots from one link to the next
const dots = 3;

pub fn add_chain(sorted: *Sorted, chain: *const Chain, level: u2, key: f32) void {
    const links = chain.all();
    if (links.len == 0) return;
    for (links[0 .. links.len - 1], links[1..], 0..) |a, b, i| {
        for (0..dots) |nth| {
            const share = @as(f32, @floatFromInt(nth)) / (dots - 1);
            const x = std.math.lerp(a[0], b[0], share);
            const y = std.math.lerp(a[1] - a[2], b[1] - b[2], share);
            put(sorted, x, y, tones[level - 1][(i + nth) % 2], key);
            // every other link lies broad
            if (i % 2 == 1 and nth == 1) put(sorted, x + 1, y, tones[level - 1][i / 2 % 2], key);
        }
    }
}

fn put(sorted: *Sorted, x: f32, y: f32, color: palette.Color, key: f32) void {
    const row: f32 = @floatFromInt(base_run.row);
    const dot = cell.sprite(
        @round(x),
        @round(y) - row,
        cell.at(base_run.tx, base_run.ty),
        1,
        1,
    );
    sorted.add_keyed(cell.flat(cell.tinted(dot, @backingInt(color))), key);
}

test "every frame shows one jaw, that of the notch where the frame has it" {
    const t = std.testing;
    const Strips = wolf_pack.Of(.jaw);
    for (1..wolf_pack.levels + 1) |level| for (std.enums.values(Strips.Move)) |move| {
        for (std.enums.values(wolf_pack.Facing)) |facing| {
            // a level has no strip of a notch it cannot hold
            const strip = Strips.strip(move, @intCast(level), facing);
            for (wolf_pack.frames[strip.first..][0..strip.count]) |*frame| for (0..4) |notches| {
                var seen: usize = 0;
                var has = false;
                for (wolf_pack.pieces(frame)) |piece| {
                    const notch = notch_of(piece.layer) orelse continue;
                    has = has or notch == notches;
                    if (!shows(wolf_pack.pieces(frame), piece.layer, @intCast(notches))) continue;
                    seen += 1;
                    if (has) try t.expect(notch <= notches);
                }
                try t.expect(seen <= 1);
            };
        }
    };
}

test "the chain is drawn dot by dot from his neck" {
    const t = std.testing;
    var chain: Chain = .{};
    for (0..40) |i| chain.step(.{ @floatFromInt(200 + i), 300, 15 }, 0);
    var room: Sorted.Buffers(128, 4) = .{};
    var sorted = room.sorted();
    add_chain(&sorted, &chain, 1, 0);
    try t.expect(sorted.n > 20);
}
