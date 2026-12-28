//! his sword hand closed over what it holds, and a layer that goes with him between two ticks

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const Layer = @import("../../fight/Layer.zig");
const Ground = @import("Ground.zig");
const base_run = @import("../../../art/base/run.zig");
const stored = @import("../../../art/base/stored.zig");
const pirate_pack = @import("../../../art/form/pirate/pack.zig");
const player_form_pirate = @import("../../../player/form/pirate.zig");

/// a clean layer, all drawn on it is shown `off` px from there
pub fn begin_off(layer: *Layer, cam: [2]f32, off: [2]f32) void {
    layer.begin(.{ cam[0] - off[0], cam[1] - off[1] });
    layer.off = .{ @intFromFloat(off[0]), @intFromFloat(off[1]) };
}

/// the same for what he holds: it goes under and comes up with him, the water closes over it
pub fn begin_held(layer: *Layer, cam: [2]f32, off: [2]f32, game: *const Game) void {
    const player = &game.player;
    const feet = player_form_pirate.ground(player.pos);
    // what the sea hides of him his own water need not
    const sea: Ground.Sea = .at(game, .{ feet[0], feet[1] });
    const dips = @max(0, game.under.held_dips(player) - sea.dip);
    if (dips == 0) return begin_off(layer, cam, off);
    begin_off(layer, cam, .{ off[0], off[1] + dips });
    layer.below = @intFromFloat(@round(player_form_pirate.ground(player.pos)[1] + off[1]));
}

/// by_water: some of it is in view, what he holds may be in it or over it
pub const Where = enum { on_land, by_water };

/// what is drawn stands on the field's line `line`: it is lit and thrown a shadow from there, not
/// from where each of its rows is; water hides of it what it hides of a body
pub fn stand_on(drawn: []Sorted.Keyed, line: f64, where: Where) void {
    // two rows would lie on half a px
    var foot = if (where == .by_water) @round(line) else line;
    var nearest = -std.math.inf(f64);
    for (drawn) |*item| {
        const under = @as(f64, item.s.y) + layout.tile_px;
        nearest = @max(nearest, under);
        // a sprite is lit from 32 px under it at most: what reaches higher is lit as one all the
        // same. in water its foot has to be true
        if (where == .on_land) foot = @min(foot, under + 32);
    }
    // it is held out towards us, as high as his hands: over the water, not in it
    const reaches_out = where == .by_water and nearest - base_run.row > line + layout.max_dip;
    for (drawn) |*item| {
        const over = @as(f64, item.s.y) + layout.tile_px - foot;
        item.s = cell.feet_up(item.s, @intFromFloat(std.math.clamp(over, -32, 31)));
        if (reaches_out) item.s = cell.flat(item.s);
    }
}

/// the layer put out as what stands on `line` where water is in view; else each of its rows is lit
/// where it is
pub fn put_standing(
    layer: *const Layer,
    sorted: *Sorted,
    key: f32,
    line: f64,
    has_water: bool,
) void {
    const from = sorted.n;
    layer.put(sorted, key);
    if (has_water) stand_on(sorted.items[from..sorted.n], line, .by_water);
}

/// taken from his own body, its middle at `at`
pub fn fist(layer: *Layer, player: *const Player, at: [2]f64) void {
    const one = player_form_pirate.shown(player);
    const frame = one.frame();
    const table = &pirate_pack.table;
    var px: stored.Px = undefined;
    px.read(table.body[frame], table.foot[frame]);
    const hand = table.hand[frame];
    const pen = layer.lit_pen();
    var y: i32 = -2;
    while (y <= 2) : (y += 1) {
        var x: i32 = -2;
        while (x <= 1) : (x += 1) {
            const corner = (x == -2 or x == 1) and @abs(y) == 2;
            if (corner) continue;
            const color = px.at(hand[0] + x, hand[1] + y);
            const across: f64 = @floatFromInt(if (one.dir == .left) -x - 1 else x);
            pen.put(at[0] + across, at[1] + @as(f64, @floatFromInt(y)), color);
        }
    }
}

test "pirate hand: drawn in its place, shown off it, at the view's edge too" {
    const t = std.testing;
    var layer: Layer = .{};
    var buffers: Sorted.Buffers(8, 0) = .{};
    var sorted = buffers.sorted();
    var still: [2]f32 = undefined;
    for ([_][2]f32{ .{ 0, 0 }, .{ -3, 2 } }, 0..) |off, which| {
        sorted.n = 0;
        begin_off(&layer, .{ 100.6, 50.2 }, off);
        layer.pen().put(110, 60, .red);
        layer.put(&sorted, 0);
        const shown = sorted.items[0].s;
        if (which == 0) still = .{ shown.x, shown.y };
        try t.expectEqual([2]f32{ still[0] + off[0], still[1] + off[1] }, .{ shown.x, shown.y });
    }
    // drawn left of the view, shown at its edge
    begin_off(&layer, .{ 100, 50 }, .{ 3, 0 });
    layer.pen().put(98, 60, .red);
    sorted.n = 0;
    layer.put(&sorted, 0);
    try t.expectEqual(1, sorted.n);
    layer.begin(.{ 100, 50 });
    try t.expectEqual([2]i32{ 0, 0 }, layer.off);
}

test "pirate hand: a pole in water is under as far as he is, held out towards us it is over it" {
    const t = std.testing;
    var layer: Layer = .{};
    var buffers: Sorted.Buffers(64, 0) = .{};
    // its foot on his line, then 40 px nearer to us than that
    for ([2]f64{ 100, 60 }) |line| {
        var sorted = buffers.sorted();
        layer.begin(.{ 0, 0 });
        for (40..100) |y| layer.pen().put(50, @floatFromInt(y), .rust);
        layer.put(&sorted, 0);
        stand_on(sorted.items[0..sorted.n], line, .by_water);
        var under: usize = 0;
        for (sorted.items[0..sorted.n]) |item| {
            const size: layout.Size = @bitCast(item.s.size);
            const up = layout.tile_px - @as(i32, size.feet_up) - base_run.row;
            under += @intFromBool(!size.flat and up <= layout.max_dip);
        }
        try t.expectEqual(@as(usize, if (line == 100) layout.max_dip else 0), under);
    }
}
