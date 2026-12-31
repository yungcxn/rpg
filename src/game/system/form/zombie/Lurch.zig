//! the zombie's lurch on the world: who he falls onto, the blots and furrows it leaves

/// who this fall has met
met: Mobs.Set = .empty,
met_dummy: bool = false,
marks: [marks_most]Mark = @splat(.{}),
next: u8 = 0,
/// a big foe on its way back, its heels in the ground
heaved: ?Heaved = null,

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const form_pack = @import("form_pack");
const Scene = @import("../../Scene.zig");
const Player = @import("../../../Player.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Dummy = @import("../../../entity/Dummy.zig");
const Knocks = @import("../../weapon/Knocks.zig");
const foe = @import("../../weapon/foe.zig");
const fight_hit = @import("../../fight/hit.zig");
const system_fx_particle = @import("../../fx/particle.zig");
const game_overworld = @import("../../../overworld.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");
const own_sounds = @import("own_sounds.zig");

const Lurch = @This();
pub const Fx = zombie_pack.Tables.Of(.himfx);
const lurch = fight_form_zombie.lurch;
pub const marks_most = 8;

pub const Mark = struct {
    move: Fx.Move = .blot,
    level: u2 = 1,
    facing: form_pack.Facing = .right,
    flip: bool = false,
    /// the ground px in the world it is on; the blot's picture holds its height
    at: [2]i16 = .{ 0, 0 },
    age: u16 = gone,

    const gone = std.math.maxInt(u16);

    /// null: nothing of it is left
    pub fn frame(self: *const Mark) ?*const zombie_pack.Tables.Frame {
        if (self.age >= Fx.ticks(self.move, self.level, self.facing)) return null;
        const strip = Fx.strip(self.move, self.level, self.facing);
        return &zombie_pack.Tables.frames[
            strip.first + zombie_pack.Tables.frame_at(strip, self.age)
        ];
    }
};

const Heaved = struct { mob: u8, left: u8 };

const kicks_at = 14;
const lands_at = lurch.falls - 1;
/// his chains come after him
const chains_at = 16;
/// a foot only just catches him, twice; a while after he lies he gets up
const catches_at = [2]u32{ 24, 32 };
const rises_at = 64;
/// ticks a big foe is on its way till its heels hold
const heave_ticks = 24;

pub fn reset(self: *Lurch) void {
    self.* = .{};
}

/// after the player's update, every tick
pub fn step(self: *Lurch, scene: Scene, knocks: *Knocks) void {
    for (&self.marks) |*mark| mark.age +|= 1;
    self.heels_hold(scene);
    const player = scene.player;
    if (player.form != .zombie or player.mode != .roll) return;
    if (player.events.rolled) {
        self.met = .empty;
        self.met_dummy = false;
        own_sounds.says(scene, "lean");
    }
    const tick = player.mode_ticks;
    if (tick == kicks_at) {
        kick(scene, 6);
        own_sounds.says(scene, "fall");
    }
    if (tick == chains_at) own_sounds.chains(scene, "lurch_chain");
    if (tick == catches_at[0] or tick == catches_at[1]) own_sounds.says(scene, "catch");
    if (tick == rises_at) own_sounds.says(scene, "rise");
    if (tick >= lurch.meets_from and tick < lurch.falls) self.meets(scene, knocks);
    if (tick == lands_at) self.lands(scene);
}

fn meets(self: *Lurch, scene: Scene, knocks: *Knocks) void {
    const player = scene.player;
    const box = box_of(player);
    const level = player_form_zombie.body_level(player);
    const harm = lurch.harm[level - 1];
    const from = player.feet_middle();
    const dummy = game_overworld.built.dummy;
    if (!self.met_dummy and fixed.overlaps(box, Dummy.body(dummy))) {
        self.met_dummy = true;
        own_sounds.says(scene, "meet");
        player.zombie.stopped = true;
        fight_hit.hit_dummy(scene, if (player.dir == .left) -1 else 1, harm, .heavy);
        const middle = fixed.px(Dummy.hit_point(dummy))[0];
        self.blot(player, .{ middle, fixed.px(.{ 0, Dummy.ground(dummy) })[1] });
    }
    fight_hit.hit_objects(scene, box, .heavy);
    var met = scene.mobs.meet(box, .base, &self.met);
    while (met.next()) |i| {
        own_sounds.says(scene, "meet");
        const ground = fixed.px(.{ scene.mobs.feet(i)[0], scene.mobs.foot_y(i) });
        const small = foe.light(scene.mobs, i);
        const gives_way = small or level == zombie_pack.levels;
        const poise = if (gives_way) scene.mobs.row(i).poise else lurch.poise;
        const went_in = fight_hit.hit_mob(scene, i, .heavy, harm, poise, from, null);
        self.blot(player, ground);
        if (!gives_way) player.zombie.stopped = true;
        if (!went_in or !gives_way or !scene.mobs.alive(i)) continue;
        const far = if (small) lurch.throws[level - 1] else lurch.heaves;
        const speed = Mobs.push_for(far * fixed.one);
        knocks.hurl(scene, i, way_of(player), speed, Knocks.slam_harm(harm));
        if (!small) self.heaved = .{ .mob = @intCast(i), .left = heave_ticks };
    }
}

// the ground he falls over: ahead of his feet, a little behind them, as wide as he is
fn box_of(player: *const Player) [4]i32 {
    const at = fixed.px(player.feet_middle());
    return switch (player.dir) {
        .right => .{ at[0] - 4, at[1] - 9, 19, 18 },
        .left => .{ at[0] - 15, at[1] - 9, 19, 18 },
        .down => .{ at[0] - 9, at[1] - 3, 18, 15 },
        .up => .{ at[0] - 9, at[1] - 12, 18, 15 },
    };
}

// the way he goes, `one` long
fn way_of(player: *const Player) @Vector(2, i32) {
    const looks = player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
    return fixed.unit_or(player.roll_vel, looks);
}

// on the side of a foe that he meets, `ground` under it
fn blot(self: *Lurch, player: *const Player, ground: @Vector(2, i32)) void {
    const short = 6;
    const way = player.dir.way() * @as(@Vector(2, i32), @splat(short));
    self.leave(player, .blot, ground - way);
}

fn lands(self: *Lurch, scene: Scene) void {
    const player = scene.player;
    const level = player_form_zombie.body_level(player);
    scene.juice.shake = @max(scene.juice.shake, 3 + 2 * @as(u8, level));
    kick(scene, 8);
    own_sounds.says(scene, "slam_great");
    const at = fixed.px(player.feet_middle());
    if (!tears(scene, at)) return;
    const back = player.dir.way() * @as(@Vector(2, i32), @splat(8));
    self.leave(player, .furrow1, .{ at[0] - back[0], at[1] - back[1] + 1 });
}

// its heels plough as it goes back: the furrow lies behind it once it stands
fn heels_hold(self: *Lurch, scene: Scene) void {
    const heaved = if (self.heaved) |*heaved| heaved else return;
    heaved.left -= 1;
    if (heaved.left > 0) return;
    defer self.heaved = null;
    const at = fixed.px(scene.mobs.feet(heaved.mob));
    if (scene.mobs.alive(heaved.mob) and tears(scene, at)) {
        self.leave(scene.player, .furrow2, .{ at[0], at[1] + 1 });
    }
}

fn leave(self: *Lurch, player: *const Player, move: Fx.Move, at: @Vector(2, i32)) void {
    self.marks[self.next] = .{
        .move = move,
        .level = player_form_zombie.body_level(player),
        .facing = switch (player.dir) {
            .down => .down,
            .up => .up,
            .right, .left => .right,
        },
        .flip = player.dir == .left,
        .at = .{ @intCast(at[0]), @intCast(at[1]) },
        .age = 0,
    };
    self.next = (self.next + 1) % marks_most;
}

// wood does not tear, water closes
fn tears(scene: Scene, at: @Vector(2, i32)) bool {
    const surface = game_overworld.grids.surface[game_overworld.tile_index(at)];
    return surface != .wood and !scene.wetness.is_water(at);
}

fn kick(scene: Scene, count: usize) void {
    const behind = system_fx_particle.behind_roll(scene.player);
    const feet = scene.player.feet_middle();
    system_fx_particle.kick_up_ground(scene.parts, scene.wetness, feet, behind, 0.7, count);
}

test {
    _ = @import("test_lurch.zig");
}
