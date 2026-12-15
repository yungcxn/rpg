//! invariants that must hold after every simulation tick, shared by all headless runs

const std = @import("std");
const sim = @import("sim");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");

pub const Error = error{
    FeetInSolid,
    OffMap,
    NotFinite,
    OutOfRange,
    BadBag,
    TooManySounds,
};

pub fn all(game: *const sim.Game) Error!void {
    try finite(game);
    try on_map(game);
    try feet_clear(game);
    try stats(game);
    try bag(game);
    try mobs(game);
    try sounds(game);
    try lights(game);
}

pub fn finite(game: *const sim.Game) Error!void {
    try finite_xy(game.player.pos);
    try finite_xy(sim.view_camera.focus(&game.player, .{}));
    for (game.carry.drops.items) |drop| try finite_xy(drop.pos);
}

fn finite_xy(point: [2]f32) Error!void {
    if (!std.math.isFinite(point[0]) or !std.math.isFinite(point[1])) return error.NotFinite;
}

fn map_px() [2]f32 {
    return .{
        sim.world_grid.w * engine_shaders_layout.tile_px,
        sim.world_grid.h * engine_shaders_layout.tile_px,
    };
}

pub fn on_map(game: *const sim.Game) Error!void {
    if (!inside(game.player.feet())) return error.OffMap;
}

fn inside(box: [4]f32) bool {
    const map = map_px();
    return box[0] >= 0 and box[1] >= 0 and box[0] + box[2] <= map[0] and box[1] + box[3] <= map[1];
}

pub fn feet_clear(game: *const sim.Game) Error!void {
    if (game.player.ledge_hop != null) return;
    if (sim.world_grid.Tiles.first_solid_in(&game.solid, game.player.feet())) |t| {
        std.log.err("tick {d}: feet {any} overlap solid tile {d},{d}", .{
            game.tick, game.player.feet(), t[0], t[1],
        });
        return error.FeetInSolid;
    }
}

pub fn stats(game: *const sim.Game) Error!void {
    const ok = game.vitals.health <= game.skilltree.max_health and
        in(game.vitals.stamina, @floatFromInt(game.skilltree.vessel)) and
        in(game.vitals.mana, @floatFromInt(game.skilltree.vessel)) and
        in(game.vitals.wolf_time, sim.player_health.wolf_max);
    if (!ok) {
        std.log.err("tick {d}: hp {d} stamina {d} mana {d} wolf {d}", .{
            game.tick,
            game.vitals.health,
            game.vitals.stamina,
            game.vitals.mana,
            game.vitals.wolf_time,
        });
        return error.OutOfRange;
    }
}

fn in(value: f32, max: f32) bool {
    return std.math.isFinite(value) and value >= 0 and value <= max;
}

pub fn bag(game: *const sim.Game) Error!void {
    try bag_of(&game.inventory);
}

fn bag_of(inv: *const sim.PlayerInventory) Error!void {
    if (!inv.sound()) return error.BadBag;
}

pub fn mobs(game: *const sim.Game) Error!void {
    const table = &game.mobs;
    for (0..table.n) |i| {
        const whole = table.row(i).poise;
        try finite_xy(table.pos[i]);
        try finite_xy(table.face[i]);
        const guarded = @intFromBool(table.row(i).guard != null);
        if (table.pick[i] >= table.row(i).attacks.len + guarded) return error.OutOfRange;
        if (!inside(table.body_of(i))) return error.OffMap;
        if (table.hp[i] > table.row(i).hp) return error.OutOfRange;
        if (table.poise[i] == 0 or table.poise[i] > whole) return error.OutOfRange;
        if ((table.poise[i] < whole) != (table.poise_rest[i] > 0)) return error.OutOfRange;
        if (sim.world_grid.Tiles.first_solid_in(&game.solid, table.base_of(i)) != null) {
            return error.FeetInSolid;
        }
    }
}

pub fn lights(game: *const sim.Game) Error!void {
    var buf: [engine_shaders_layout.max_lights]engine_shaders_layout.Light = undefined;
    const view = [2]f32{ 320, 180 };
    const focus = sim.view_camera.focus(&game.player, .{});
    const cam = [2]f32{ focus[0] - view[0] / 2, focus[1] - view[1] / 2 };
    for (sim.view_world_lights.lights(&buf, game, .{}, cam, view)) |light| {
        const all_finite = std.math.isFinite(light.x) and std.math.isFinite(light.y) and
            std.math.isFinite(light.height) and std.math.isFinite(light.radius);
        const ok = all_finite and light.radius > 0;
        if (!ok) return error.NotFinite;
    }
}

pub fn sounds(game: *const sim.Game) Error!void {
    if (game.sounds.count() > EngineAudioMixer.voices) return error.TooManySounds;
}

test "a fresh game holds every invariant" {
    var game = sim.Game.init();
    try all(&game);
    try std.testing.expect(!in(-1, 1) and !in(2, 1) and !in(std.math.nan(f32), 1));
}

test "a mob pushed into a wall is caught" {
    var game = sim.Game.init();
    try std.testing.expect(game.mobs.n > 0);
    var wall: usize = 0;
    for (game.solid, 0..) |solid, i| {
        const x = i % sim.world_grid.w;
        const y = i / sim.world_grid.w;
        if (solid and x > 2 and y > 2 and x + 3 < sim.world_grid.w and y + 3 < sim.world_grid.h) {
            wall = i;
            break;
        }
    }
    const tile: f32 = engine_shaders_layout.tile_px;
    const at = [2]f32{
        @as(f32, @floatFromInt(wall % sim.world_grid.w)) * tile,
        @as(f32, @floatFromInt(wall / sim.world_grid.w)) * tile,
    };
    const base = game.mobs.base_of(0);
    const pos = game.mobs.pos[0];
    game.mobs.pos[0] = .{ at[0] - (base[0] - pos[0]), at[1] - (base[1] - pos[1]) };
    try std.testing.expectError(error.FeetInSolid, mobs(&game));
}
