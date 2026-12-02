// invariants that must hold after every simulation tick, shared by all headless runs
const std = @import("std");
const sim = @import("sim");
const engine = @import("engine");

pub const Error = error{
    FeetInSolid,
    OffMap,
    NotFinite,
    OutOfRange,
    BadBag,
    TooManySounds,
};

pub fn all(g: *const sim.Game) Error!void {
    try finite(g);
    try on_map(g);
    try feet_clear(g);
    try stats(g);
    try bag(g);
    try robots(g);
    try sounds(g);
}

pub fn finite(g: *const sim.Game) Error!void {
    for (g.player.pos) |v| if (!std.math.isFinite(v)) return error.NotFinite;
    for (sim.scene.focus(g)) |v| if (!std.math.isFinite(v)) return error.NotFinite;
    for (g.bits) |b| for (b.pos) |v| if (!std.math.isFinite(v)) return error.NotFinite;
    for (g.drops) |d| for (d.pos) |v| if (!std.math.isFinite(v)) return error.NotFinite;
}

fn map_px() [2]f32 {
    return .{ sim.world.w * sim.art.tile_px, sim.world.h * sim.art.tile_px };
}

pub fn on_map(g: *const sim.Game) Error!void {
    if (!inside(g.player.feet())) return error.OffMap;
}

fn inside(r: [4]f32) bool {
    const m = map_px();
    return r[0] >= 0 and r[1] >= 0 and r[0] + r[2] <= m[0] and r[1] + r[3] <= m[1];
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

// every gauge within its range
pub fn stats(g: *const sim.Game) Error!void {
    const ok = g.health <= sim.Game.max_health and
        in(g.stamina, sim.Game.max_stamina) and
        in(g.mana, sim.combat.max_mana) and
        in(g.wolf_time, sim.Game.wolf_max);
    if (!ok) {
        std.log.err("tick {d}: hp {d} stamina {d} mana {d} wolf {d}", .{
            g.tick, g.health, g.stamina, g.mana, g.wolf_time,
        });
        return error.OutOfRange;
    }
}

fn in(v: f32, max: f32) bool {
    return std.math.isFinite(v) and v >= 0 and v <= max;
}

// used slots hold at least one and at most a stack, unused ones nothing
pub fn bag(g: *const sim.Game) Error!void {
    const inv = &g.inventory;
    if (inv.len > sim.items.bag_slots) return error.BadBag;
    for (inv.count, 0..) |c, i| {
        const used = i < inv.len;
        if (used and (c == 0 or c > sim.items.info.get(inv.item[i]).stack)) return error.BadBag;
        if (!used and c != 0) return error.BadBag;
    }
}

// every robot finite, on the map, its hp at most full
pub fn robots(g: *const sim.Game) Error!void {
    const r = &g.robots;
    for (0..r.n) |i| {
        for (r.pos[i]) |v| if (!std.math.isFinite(v)) return error.NotFinite;
        if (!inside(r.body_of(i))) return error.OffMap;
        if (r.hp[i] > sim.robots.max_hp) return error.OutOfRange;
    }
}

// one tick never asks for more sounds than the mixer has voices
pub fn sounds(g: *const sim.Game) Error!void {
    if (g.sounds.count() > engine.Mixer.voices) return error.TooManySounds;
}

test "a fresh game holds every invariant" {
    var g = sim.Game.init(&sim.world.overworld);
    try all(&g);
    try std.testing.expect(!in(-1, 1) and !in(2, 1) and !in(std.math.nan(f32), 1));
}
