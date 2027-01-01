//! his crows bring the big weapon he takes and fetch the one he had, at the change and the swap

const Bearers = @This();

comes: Coming = .{},
fetched: Fetched = .{},
/// what he had in hand last tick
had: Set = .sword,

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const form_pack = @import("form_pack");
const stored = @import("../../../art/base/stored.zig");
const Player = @import("../../../Player.zig");
const player_look = @import("../../../player/look.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const bearing = @import("../../../player/form/zombie/bearing.zig");
const Scene = @import("../../Scene.zig");
const system_weapon = @import("../../weapon.zig");
const system_fx_particle = @import("../../fx/particle.zig");

const Set = fight_form_zombie.Set;
const Runs = system_weapon.Runs;

const Coming = struct {
    set: Set = .sword,
    /// ticks of its way to him
    age: u8 = bearing.comes_ticks,
    /// it comes from his right
    left: bool = false,
    /// the tick of its way they let go of it on, ticks since, where he stood
    freed: u8 = 0,
    since: u8 = bearing.parts_ticks,
    at: [2]f32 = .{ 0, 0 },

    /// it is still in the air
    pub fn is_up(self: *const Coming) bool {
        return self.age < bearing.comes_ticks;
    }

    pub fn holds(self: *const Coming) bool {
        return self.is_up() and self.age < bearing.lets_go_at;
    }

    pub fn off(self: *const Coming) bearing.Off {
        return bearing.coming(self.age);
    }

    fn step(self: *Coming, scene: Scene, runs: *const Runs) void {
        if (!self.is_up()) {
            if (self.since < bearing.parts_ticks) self.since += 1;
            return;
        }
        const held = self.holds();
        if (!held) self.since += 1;
        // nobody waits for it: as he strikes it is simply there
        const at_once = scene.player.mode == .attack;
        if (held and (at_once or self.age + 1 == bearing.lets_go_at)) {
            self.freed = if (at_once) self.age else bearing.lets_go_at;
            self.since = 0;
            self.at = fixed.to_float(scene.player.feet_middle());
        }
        self.age = if (at_once) bearing.comes_ticks else self.age + 1;
        if (!self.is_up()) lands(scene, runs, self.set);
    }
};

/// what they carry off, from where he let go of it
pub const Fetched = struct {
    set: Set = .sword,
    /// ticks of its way off
    age: u8 = bearing.fetched_ticks,
    left: bool = false,
    facing: form_pack.Facing = .right,
    /// where his feet were and where they were drawn
    stood: [2]f32 = .{ 0, 0 },
    feet: [2]f32 = .{ 0, 0 },
    /// his arm was not in his hand: they take it up where it lies
    apart: bool = false,

    pub fn off(self: *const Fetched) bearing.Off {
        return bearing.leaving(self.age);
    }
};

pub fn reset(self: *Bearers, player: *Player) void {
    self.* = .{};
    player.zombie.borne = false;
}

/// what they carry off now, null: nothing
pub fn carried_off(self: *const Bearers) ?*const Fetched {
    return if (self.fetched.age < bearing.fetched_ticks) &self.fetched else null;
}

/// after the player's update, before his weapons: what he had is still as he had it
pub fn step(self: *Bearers, scene: Scene, runs: *const Runs) void {
    const player = scene.player;
    const had = self.had;
    const has: Set = fight_form_zombie.set_of(player.fighter()) orelse .sword;
    self.had = has;
    if (self.carried_off() != null) self.fetched.age += 1;
    if (player.form != .zombie) {
        self.comes.step(scene, runs);
        player.zombie.borne = false;
        return;
    }
    if (player.events.morphing) {
        self.fetches(player, has);
        self.comes.age = bearing.comes_ticks;
    } else if (player.events.morphed) {
        self.brings(player, has);
    } else if (player.events.swapped and has != had) {
        self.fetches(player, had);
        self.brings(player, has);
    }
    self.comes.step(scene, runs);
    player.zombie.borne = self.comes.is_up();
}

fn brings(self: *Bearers, player: *const Player, set: Set) void {
    // the one he was born with is in him
    if (set == .sword) {
        self.comes.age = bearing.comes_ticks;
        return;
    }
    if (self.fetched.set == set) self.fetched.age = bearing.fetched_ticks;
    self.comes = .{ .set = set, .age = 0, .left = player.dir == .left };
}

fn fetches(self: *Bearers, player: *const Player, set: Set) void {
    if (set == .sword) return;
    const up = self.comes.off().up;
    // of two they carry off he sees the one that is lower
    if (self.carried_off()) |lower| if (lower.off().up <= up) return;
    self.fetched = .{
        .set = set,
        .age = bearing.leaves_from(up),
        .left = player.dir == .left,
        .facing = player_form_zombie.facing(player),
        .stood = fixed.to_float(player.feet_middle()),
        .feet = stored.stand(player_look.sprite(player)),
        .apart = set == .arm and player.zombie.arm.where != .in_hand,
    };
}

// how hard it comes down: what falls into his hands shakes nothing
fn jolt_of(set: Set) u8 {
    return switch (set) {
        .sword, .arm => 0,
        .shovel => 1,
        .door, .telly, .irons => 2,
        .gallows, .candelabra, .plough, .casket => 3,
    };
}

fn stands_at(player: *const Player, runs: *const Runs, set: Set) @Vector(2, i32) {
    const at: [2]f64 = switch (set) {
        .sword, .door, .shovel, .arm, .gallows => return player.feet_middle(),
        .telly => {
            const foot = runs.telly.foot(player);
            return fixed.from_floats(foot);
        },
        .irons => .{ runs.irons.hung.load.at[0], runs.irons.hung.load.seen_y() },
        .candelabra => .{ runs.candelabra.stand.foot[0], runs.candelabra.stand.foot[1] },
        .plough => .{ runs.plough.share.at[0], runs.plough.share.at[1] },
        .casket => .{ runs.casket.chest.at[0], runs.casket.chest.at[1] },
    };
    return fixed.from_floats(.{ @floatCast(at[0]), @floatCast(at[1]) });
}

fn lands(scene: Scene, runs: *const Runs, set: Set) void {
    const at = stands_at(scene.player, runs, set);
    const jolt = jolt_of(set);
    scene.juice.shake = @max(scene.juice.shake, jolt);
    // a feather or two each of them lost there comes down after it
    const player = scene.player;
    const level = @max(1, player.zombie.held.levels.get(set));
    const grip = bearing.grip_of(set, player_form_zombie.facing(player), level);
    const side: f32 = if (player.dir == .left) -1 else 1;
    for (0..bearing.birds) |nth| {
        const spot = bearing.spot(grip, nth);
        const under = player.feet_middle() + fixed.from_floats(.{ side * spot[0], 2 });
        scene.parts.burst(.plume, under, @max(4, spot[1] + 6), 1 + nth % 2, 0.5, 0.4);
    }
    if (jolt == 0) return;
    // the earth flies out from under its edges
    for ([_]f32{ 0, std.math.pi }, [_]f32{ 1, -1 }) |way, out| {
        const edge = at + fixed.from_floats(.{ out * 9, 2 });
        const spread = 0.8;
        system_fx_particle.kick_up_ground(scene.parts, scene.wetness, edge, way, spread, jolt + 1);
        if (scene.wetness.is_water(fixed.px(edge))) continue;
        scene.parts.spray(.clod, edge, 1, 2 * jolt, way, spread, 1.5, 1.5);
    }
}

test {
    _ = bearing;
    _ = @import("test_bearers.zig");
}
