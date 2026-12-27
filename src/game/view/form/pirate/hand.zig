//! his sword hand closed over what it holds, and a layer that goes with him between two ticks

const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const Layer = @import("../../fight/Layer.zig");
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
    const dips = game.under.held_dips(player);
    if (dips == 0) return begin_off(layer, cam, off);
    begin_off(layer, cam, .{ off[0], off[1] + dips });
    layer.below = @intFromFloat(@round(player_form_pirate.ground(player.pos)[1] + off[1]));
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
    const t = @import("std").testing;
    const Sorted = @import("engine:Sorted.zig");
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
