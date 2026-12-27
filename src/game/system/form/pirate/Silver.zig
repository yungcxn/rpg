//! the silver that falls out of his coat now and then, however he moves: where it lies, its sounds

drops: [most]Drop = @splat(.{}),
/// ticks till the next one, and how many fell: no two are alike
waits: u16 = gap_least,
fell: u16 = 0,

const Silver = @This();

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Rng = @import("engine:Rng.zig");
const art_form_pirate_silver = @import("../../../art/form/pirate/silver.zig");
const player_form_pirate_under = @import("../../../player/form/pirate/under.zig");
const Scene = @import("../../Scene.zig");
const FormStood = @import("../Stood.zig");
const Under = @import("Under.zig");

pub const frame_ticks = player_form_pirate_under.frame_ticks;

/// a piece about every five seconds, two in ten (the user 2026-12-27)
pub const gap_least = 2 * layout.ticks_per_second;
pub const gap_wander = 6 * layout.ticks_per_second;

/// more never lie there at once: one is gone before the second after it falls
pub const most = 2;

pub const Drop = struct {
    /// ticks since it left his coat
    age: u16 = std.math.maxInt(u16),
    piece: art_form_pirate_silver.Piece = .{},
    /// px on the field
    at: [2]i16 = .{ 0, 0 },
    take: u1 = 0,

    pub fn frame(drop: *const Drop) u32 {
        return drop.age / frame_ticks;
    }

    pub fn is_seen(drop: *const Drop) bool {
        return drop.frame() < drop.piece.gone_at();
    }

    fn sound_at(drop: *const Drop, now: u32) ?recipe.Id {
        const spins = drop.piece.spins;
        if (now == 0) return if (spins) .pirate_walk_whirl else falls[drop.take];
        if (now == art_form_pirate_silver.rolls and !spins) return .pirate_walk_tip;
        return if (now == drop.piece.fetch_at()) .pirate_walk_fetch else null;
    }

    fn says(drop: *const Drop, scene: Scene) void {
        if (drop.age % frame_ticks != 0) return;
        const now = drop.frame();
        const sound = drop.sound_at(now) orelse return;
        scene.play_pitched(sound, fixed.from_px(drop.at)[0], Under.set_gain, 0);
    }
};

const falls = [2]recipe.Id{ .pirate_walk_fall1, .pirate_walk_fall2 };

pub fn reset(self: *Silver) void {
    self.* = .{};
}

/// after the player's update, every tick
pub fn step(self: *Silver, scene: Scene) void {
    for (&self.drops) |*drop| {
        if (!drop.is_seen()) continue;
        drop.age += 1;
        drop.says(scene);
    }
    if (scene.player.form != .pirate) return;
    self.waits -|= 1;
    if (self.waits > 0 or !drops_now(scene)) return;
    const stood: FormStood = .here(scene);
    // on planks and in water no sod closes over it
    if (!stood.earth) return;
    self.fall(scene, stood.at);
}

fn drops_now(scene: Scene) bool {
    const player = scene.player;
    if (player.grip != null or player.flinching() or player.ledge_hop != null) return false;
    if (player_form_pirate_under.skim_frame(player) != null) return false;
    return switch (player.mode) {
        .idle, .walk, .run => true,
        .roll, .attack, .morph, .swap => false,
    };
}

fn fall(self: *Silver, scene: Scene, feet: [2]i16) void {
    const player = scene.player;
    var rng: Rng = .init(@as(u32, self.fell) *% 2654435761 +% 31);
    for (0..4) |_| _ = rng.next();
    const drawn = rng.next();
    self.waits = @intCast(gap_least + rng.next() % gap_wander);
    const runs = player.mode == .run;
    // it goes back where he came from, with him where he runs, to a side as he looks up or down
    const behind: i16 = switch (player.dir) {
        .right => -1,
        .left => 1,
        .up, .down => if (drawn & 1 == 0) -1 else 1,
    };
    const upright = player.dir == .up or player.dir == .down;
    const spins = player.mode == .idle;
    const beside: i16 = if (upright) 8 else 12;
    const off = if (spins) 4 else beside;
    const rows = [_]i16{ 3, 4, -2, -1 };
    const with_him = runs and !upright;
    const chance = @as(f64, @floatFromInt(rng.next() % 1024)) / 1024;
    const drop = &self.drops[self.fell % most];
    drop.* = .{
        .age = 0,
        .piece = .{
            .side = @floatFromInt(if (with_him) -behind else behind),
            .speed = if (runs) 2 * (0.7 + 1.1 * chance) else 0.9 * (0.7 + 0.5 * chance),
            .runs = runs,
            .fetched = drawn >> 1 & 3 == 0,
            .spins = spins,
        },
        .at = .{ feet[0] + behind * off, feet[1] + if (spins) 3 else rows[drawn >> 3 & 3] },
        .take = @truncate(self.fell),
    };
    self.fell +%= 1;
    drop.says(scene);
}

test {
    _ = @import("test_silver.zig");
}
