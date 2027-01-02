//! the crab's heavy: the shell is shut round him, he rolls and rebounds from one foe to the next

const Shell = @This();

live: bool = false,
/// along the way he looks, 1, or back
way: f32 = 1,
/// px a frame of two ticks
speed: f32 = 0,
/// radians it has turned, px it hops
turned: f32 = 0,
up: f32 = 0,
rises: f32 = 0,
bounces: u8 = 0,
ticks: u16 = 0,
/// whom it hit since it last turned round
met: Mobs.Set = .empty,
was_at: @Vector(2, i32) = .{ 0, 0 },

const fixed = @import("engine:fixed.zig");
const Scene = @import("../../Scene.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const fight_hit = @import("../../fight/hit.zig");
const fight_form_alien_shard = @import("../../../fight/form/alien/shard.zig");

/// px of the shell by the weapon's level
pub const radius = [fight_form_alien_shard.most]f32{ 12, 13, 14.5 };
const fastest = 6;
const faster = 0.6;
const slows = 0.9875;
const slowest = 3.3;
const deep = 14;

pub fn begins(self: *Shell, scene: Scene) void {
    self.* = .{ .live = true, .was_at = scene.player.pos };
    scene.sounds.insert(.swing);
}

/// a tick of it; false: it has run out and opens
pub fn step(self: *Shell, scene: Scene, harm: u16) bool {
    const player = scene.player;
    const pos = player.pos;
    const gone: f32 = @floatFromInt(fixed.len(pos - self.was_at));
    const stuck = self.ticks > 1 and gone < self.speed / 4 * fixed.one;
    self.was_at = pos;
    self.ticks += 1;
    self.speed = if (self.bounces == 0)
        @min(fastest, self.speed + faster)
    else
        self.speed * slows;
    const r = radius[player.gain];
    self.turned += self.way * self.speed / 2 / r;
    if (self.bounces > 0) {
        self.rises -= 0.125;
        self.up = @max(0, self.up + self.rises / 2);
    }
    const struck = self.strikes(scene, harm, @intFromFloat(r));
    if (struck or stuck) self.turns(scene);
    if (self.bounces > 2 and self.speed < slowest) return false;
    player.alien.shard.drives = @intFromFloat(self.way * self.speed / 2 * fixed.one);
    return true;
}

fn turns(self: *Shell, scene: Scene) void {
    self.way = -self.way;
    self.bounces +|= 1;
    self.rises = 2.2;
    self.up = 0.1;
    self.speed = @max(3.6, self.speed * 0.86);
    scene.juice.shake = @max(scene.juice.shake, 4);
    scene.sounds.insert(.boulder_hoop_clang);
}

fn strikes(self: *Shell, scene: Scene, harm: u16, r: i32) bool {
    const from = scene.player.feet_middle();
    const feet = fixed.px(from);
    const box = [4]i32{ feet[0] - r - 2, feet[1] - deep, 2 * r + 4, 2 * deep };
    var struck = false;
    // a foe in the shell's reach is hit once until it has turned round on another
    var met = self.met;
    var each = scene.mobs.meet(box, .body, &met);
    while (each.next()) |i| {
        if (!struck) self.met = .empty;
        self.met.set(i);
        _ = fight_hit.hit_mob(scene, i, .light, harm, 2, from, .boulder_hoop_clang);
        struck = true;
    }
    fight_hit.hit_objects(scene, box, .light);
    return struck;
}

/// it stands in the air so high, px
pub fn height(self: *const Shell) f32 {
    return if (self.live) self.up else 0;
}
