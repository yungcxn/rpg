//! Driven Through as drawn: the blade through him by the pen, its cuts, where it meets a foe, barbs

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const sunk_sword = @import("../../../art/form/zombie/sunk_sword.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const stored = @import("../../../art/base/stored.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const Driven = @import("../../../system/weapon/Driven.zig");
const Layer = @import("../../fight/Layer.zig");
const dug = @import("dug.zig");
const sword_smear = @import("sword_smear.zig");
const key_bias = @import("../../key_bias.zig");

const Tables = zombie_pack.Tables;
const Fx = Driven.Fx;

/// the most runs the blade comes to (the test below), and its smear
const max_runs = 600;
const max_smear = 400;
// a wound of the second level is two pieces
const pieces_most: usize = 2;
pub const max_sprites = max_runs + max_smear + pieces_most * Driven.marks_most + Driven.barbs_most;
pub const max_ground = pieces_most * Driven.marks_most;

pub fn add(sorted: *Sorted, run: *const Driven) void {
    for (&run.marks) |*mark| {
        const frame = mark.frame() orelse continue;
        const at = [2]f32{ @floatFromInt(mark.at[0]), @floatFromInt(mark.at[1]) };
        const up: f32 = @floatFromInt(mark.up);
        for (Tables.pieces(frame)) |piece| {
            switch (mark.move) {
                .scar1, .scar2, .scar3, .chasm1, .chasm2 => {
                    const drawn = player_form_zombie.placed_piece(
                        dug.piece(piece, at),
                        at,
                        mark.flip,
                    );
                    sorted.add_ground(cell.flat(drawn));
                },
                .wound, .woundbig, .barb => {
                    const raised = [2]f32{ at[0], at[1] - up };
                    const drawn = player_form_zombie.placed_piece(piece, raised, mark.flip);
                    sorted.add_keyed(cell.unlit(drawn), at[1] + key_bias.shot);
                },
            }
        }
    }
    for (&run.barbs) |*barb| {
        if (!barb.shown()) continue;
        const strip = Fx.strip(.barb, barb.level, .right);
        const frame = &Tables.frames[strip.first + barb.quarter()];
        const up = @round(barb.at[2]);
        // its middle, it lies on its lowest px
        const lies = 2;
        const at = [2]f32{ @round(barb.at[0]), @round(barb.at[1]) - up - lies };
        for (Tables.pieces(frame)) |piece| {
            const drawn = player_form_zombie.placed_piece(piece, at, false);
            sorted.add_keyed(stored.aloft(drawn, @intFromFloat(up)), barb.at[1]);
        }
    }
}

pub const Held = struct {
    blade: sunk_sword.Now,
    /// where his feet stand
    feet: [2]f32,
    flip: bool,
    /// a blow has just met him
    white: bool,
    cam: [2]f32,
    key: f32,
    /// where it was in the frames it smears itself in, frames since the last of them
    lines: []const sword_smear.Line = &.{},
    since: u8 = 0,
};

pub fn add_blade(sorted: *Sorted, held: Held) void {
    const back: f32 = if (held.blade.hilt_before()) 1 else -1;
    var shape: ZombieShape = undefined;
    var layer: Layer = undefined;
    shape.clear();
    held.blade.draw_hilt(&shape);
    lay(&shape, &layer, held);
    layer.put(sorted, held.key + back * nudge);
    shape.clear();
    held.blade.draw_front(&shape);
    lay(&shape, &layer, held);
    layer.put(sorted, held.key - back * nudge);
    if (held.lines.len == 0) return;
    shape.clear();
    sword_smear.draw(&shape, held.lines, held.blade.level, held.since);
    lay(&shape, &layer, held);
    layer.put(sorted, held.key + smear_nudge);
}
const smear_nudge = 0.3;
// between him and the thorn that grows out of him
const nudge = 0.03;

fn lay(shape: *const ZombieShape, layer: *Layer, held: Held) void {
    layer.begin(held.cam);
    const pen = layer.lit_pen();
    var each = shape.drawn();
    while (each.next()) |own| {
        const x: f64 = @floatFromInt(if (held.flip) -own.x else own.x);
        const y: f64 = @floatFromInt(own.y);
        const white = held.white and own.color != .ink;
        const color: palette.Color = if (white) .snow else own.color;
        pen.put(@as(f64, held.feet[0]) + x, @as(f64, held.feet[1]) + y, color);
    }
}

test "sword drawn: the blade keeps to its sprites at every level, side and length" {
    const driven = @import("../../../fight/form/zombie/driven.zig");
    const places = @import("../../../art/form/zombie/places.zig");
    const facings = std.enums.values(@import("form_pack").Facing);
    var most: usize = 0;
    var buffers: Sorted.Buffers(max_runs + 1, 0) = .{};
    for (1..zombie_pack.levels + 1) |level| for (facings) |facing| {
        const own: u2 = @intCast(level);
        const strip = driven.Strips.strip(.topple, own, facing);
        const first = driven.Strips.strip(.chest, own, .down).first;
        for (0..strip.count) |nth| for ([_]f64{ 1, driven.hauled[level - 1] }) |out| {
            const row = places.row(.sword, own, strip.first + nth - first);
            var sorted = buffers.sorted();
            add_blade(&sorted, .{
                .blade = .{ .level = own, .facing = facing, .out = out, .place = .{
                    .at = row.at,
                    .lean = row.lean,
                    .turn = row.turn,
                    .high = row.high,
                    .dug = row.dug,
                    .notch = row.notch,
                    .stood = row.stood,
                    .sheer = row.sheer,
                } },
                .feet = .{ 200, 120 },
                .flip = false,
                .white = false,
                .cam = .{ 0, 0 },
                .key = 0,
            });
            most = @max(most, sorted.n);
        };
    };
    if (most > max_runs or most * 5 < max_runs * 3) {
        std.debug.print("the blade comes to {d} runs\n", .{most});
        return error.RunsMeasured;
    }
}
