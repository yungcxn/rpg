// invariants that must hold after every simulation tick, shared by all headless runs
const std = @import("std");
const sim = @import("sim");

pub const Error = error{ FeetInSolid, OffMap, NotFinite };

pub fn all(g: *const sim.Game) Error!void {
    try finite(g);
    try on_map(g);
    try feet_clear(g);
}

pub fn finite(g: *const sim.Game) Error!void {
    for (g.player.pos) |v| if (!std.math.isFinite(v)) return error.NotFinite;
}

pub fn on_map(g: *const sim.Game) Error!void {
    const f = g.player.feet();
    const w: f32 = sim.world.w * sim.art.tile_px;
    const h: f32 = sim.world.h * sim.art.tile_px;
    if (f[0] < 0 or f[1] < 0 or f[0] + f[2] > w or f[1] + f[3] > h) return error.OffMap;
}

// against the game's grid (pots and rocks block until lifted); mid hop a ledge is passed
pub fn feet_clear(g: *const sim.Game) Error!void {
    if (g.player.hop > 0) return;
    if (sim.world.first_solid_in(&g.solid, g.player.feet())) |t| {
        std.log.err("tick {d}: feet {any} overlap solid tile {d},{d}", .{
            g.tick, g.player.feet(), t[0], t[1],
        });
        return error.FeetInSolid;
    }
}
