//! his sword hand closed over what it holds, and a layer that goes with him between two ticks

const Player = @import("../../../Player.zig");
const Layer = @import("../../fight/Layer.zig");
const body_ink = @import("../../../art/form/pirate/body_ink.zig");
const pirate_pack = @import("../../../art/form/pirate/pack.zig");
const player_form_pirate = @import("../../../player/form/pirate.zig");

/// a clean layer, all drawn on it `off` px from where it is
pub fn begin_off(layer: *Layer, cam: [2]f32, off: [2]f32) void {
    layer.begin(.{ cam[0] - off[0], cam[1] - off[1] });
    layer.corner[0] += @intFromFloat(off[0]);
    layer.corner[1] += @intFromFloat(off[1]);
}

/// taken from his own body, its middle at `at`
pub fn fist(layer: *Layer, player: *const Player, at: [2]f64) void {
    const one = player_form_pirate.shown(player);
    const frame = one.frame();
    const table = &pirate_pack.table;
    var px: body_ink.Px = undefined;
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
