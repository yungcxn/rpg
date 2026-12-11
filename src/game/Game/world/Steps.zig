//! the player's own sounds: footfalls, growls, breath, and where the world is heard from
// FIXME: named Steps but a grab bag: the player's sounds (footfalls, growls, breath), the
// listener's inputs for the ambience (scared, nearest, forest_side) and step dust (dust_at): the
// sounds as PlayerSounds.zig (audio/recipes/player.zig keeps the recipes), the listener's three
// beside the ambience call in Game, dust_at with Particles

const std = @import("std");
const art = @import("../../art/art.zig");
const overworld = @import("../../world/overworld.zig");
const Particles = @import("Particles.zig");
const sfx = @import("../../audio/sfx.zig");
const combat = @import("../../fight/combat.zig");
const kit_mod = @import("../../audio/kit.zig");
const Mobs = @import("../fight/Mobs.zig");
const Game = @import("../../Game.zig");
const step_wander = Game.step_wander;
const step_quiet = Game.step_quiet;
const facing_angle = Game.facing_angle;
const wet_ground = Game.wet_ground;
const winded_after = Game.winded_after;
const winded_ticks = Game.winded_ticks;
// FIXME: thirteen pub tuning constants with no user outside this file (growl_top only in
// tests): private, and the six Game aliases above move here as Game.zig's FIXME says
pub const step_pan = 6;
pub const foot_b_pitch = 6;
pub const turn_gain = 170;
pub const settle_gain = 140;
pub const pivot_gain = 90;
pub const growl_every = 30;
pub const growl_rise = 10;
pub const growl_top = 40;
pub const growl_gain = 200;
pub const idle_growl_odds = 6;
pub const idle_growl_gain = 110;
pub const idle_growl_pitch = -20;
pub const pant_every = 18;

pub fn step_sound(self: *Game, foot: u1, scale: u8) void {
    self.stepped_at = self.tick;
    self.foot_next = ~foot;
    const t = self.tile_under_feet();
    const wet = self.wetness > wet_ground;
    const g = kit_mod.ground_of(self.world.surface[t], wet, self.world.shallow[t]);
    const c = self.kit().step.get(g);
    const off: i16 = wander(self, step_wander);
    const pan = body_pan(self, if (foot == 0) -step_pan else step_pan);
    const pitch: i8 = @intCast(std.math.clamp(c.pitch + off, -127, 127));
    const gain: u8 = @intCast(@as(u16, c.gain) * scale / sfx.full);
    if (gain > 0) self.put(c.own orelse kit_mod.steps.get(g)[foot], gain, pan, pitch);
    const low = @as(i16, foot) * foot_b_pitch;
    if (c.layer) |l| self.put(l, scale, pan, @intCast(off - low));
}

pub fn body_pan(self: *const Game, p: i8) i8 {
    return switch (self.player.dir) {
        .up => p,
        .down => -p,
        .left, .right => 0,
    };
}

pub fn wander(self: *const Game, comptime most: u8) i8 {
    const v = std.hash.int(self.tick *% 31 +% @as(u32, @intCast(self.sounds.count())));
    return @intCast(@as(i16, @intCast(v % (2 * most + 1))) - most);
}

pub fn charge_growl(self: *Game) void {
    const p = &self.player;
    const growl = self.kit().growl orelse return;
    if (p.mode != .attack or p.move != .charge) return;
    const held = p.mode_ticks - combat.spec(p.fighter(), p.charge_from).windup;
    if (held % growl_every != 0) return;
    self.put(growl, growl_gain, 0, @intCast(@min(held / growl_every * growl_rise, growl_top)));
}

pub fn breathe(self: *Game, ran: u16) void {
    const k = self.kit();
    if (self.player.mode != .idle) {
        self.winded = 0;
        return;
    }
    if (k.pants and ran >= winded_after) self.winded = winded_ticks;
    if (self.winded > 0) {
        self.winded -= 1;
        if (self.winded % pant_every == 0) self.cue(.tired, k.tired, 0);
        return;
    }
    const t = self.player.mode_ticks;
    const per = self.player.shape().idle_ticks;
    if (t == 0 or t % per != 0) return;
    const out = t / per % 2 == 1;
    if (!out and std.hash.int(self.tick) % idle_growl_odds == 0) if (k.growl) |g|
        return self.put(g, idle_growl_gain, 0, idle_growl_pitch);
    if (k.breath[@intFromBool(out)]) |b| self.put(b, sfx.full, 0, 0);
}

pub fn scared(self: *const Game, at: [2]f32) bool {
    const dx = at[0] - self.hush.at[0];
    const dy = at[1] - self.hush.at[1];
    const r = Mobs.banger_blast.hush_px;
    return self.hush.age < Mobs.banger_blast.hush_ticks and dx * dx + dy * dy < r * r;
}

pub fn nearest(points: []const [2]f32, from: [2]f32) ?[2]f32 {
    var best: ?[2]f32 = null;
    var best_d: f32 = std.math.floatMax(f32);
    for (points) |p| {
        const d = [2]f32{ p[0] - from[0], p[1] - from[1] };
        const dd = d[0] * d[0] + d[1] * d[1];
        if (dd < best_d) {
            best_d = dd;
            best = d;
        }
    }
    return best;
}

pub fn forest_side(tx: usize, ty: usize) i8 {
    const to_side = @min(tx, overworld.w - 1 - tx);
    const to_end = @min(ty, overworld.h - 1 - ty);
    if (to_end <= to_side) return 0;
    return sfx.pan_of(if (tx < overworld.w / 2) -1000 else 1000);
}

pub fn dust_at(f2: [4]f32, middle: [2]f32, dir: art.Dir, second: bool) [2]f32 {
    var side: f32 = if (second) 2 else -2;
    if (dir == .down) side = -side;
    const across = dir == .up or dir == .down;
    return .{
        middle[0] + (if (across) side else 0),
        f2[1] + f2[3] - 1 + (if (across) 0 else side / 2),
    };
}

pub fn footfalls(self: *Game, frame: u32, strode: bool, was_facing: art.Dir) void {
    const k = self.kit();
    const moving = self.player.mode == .walk or self.player.mode == .run;
    const now = self.player.frame();
    const contacts = self.player.shape().look.steps;
    // a striding move's frame 0 is its stance, the run's frames follow it (Reach's run)
    const striding = self.player.mode == .attack and self.player.pose().strides;
    const stride = if (striding) now -% 1 else now;
    const footfall = ((moving and strode) or striding) and now != frame and
        (stride == contacts[0] or stride == contacts[1]);
    const quiet = self.tick -% self.stepped_at >= step_quiet;
    if (!footfall and quiet and moving and strode and self.player.dir != was_facing) {
        step_sound(self, self.foot_next, turn_gain);
        if (k.pivot) |p| self.put(p, pivot_gain, body_pan(self, 0), wander(self, Game.step_wander));
    }
    if (!footfall and quiet and strode and !moving and self.player.mode == .idle)
        step_sound(self, self.foot_next, settle_gain);
    if (footfall) {
        const second = stride == contacts[1];
        step_sound(self, @intFromBool(second), sfx.full);
        const pl = &self.player;
        const foot = dust_at(pl.feet(), pl.feet_middle(), pl.dir, second);
        const back = facing_angle(self.player.dir) + std.math.pi;
        const n: usize = if (self.player.mode == .walk) 1 else 2;
        Particles.kick_up_ground(self, foot, back, 0.6, n);
    }
}

test "step dust kicks from the side the foot is on, mirrored for walking down" {
    const f = [4]f32{ 0, 0, 4, 4 };
    const m = [2]f32{ 10, 2 };
    try std.testing.expectEqual(@as(f32, 8), dust_at(f, m, .up, false)[0]);
    try std.testing.expectEqual(@as(f32, 12), dust_at(f, m, .up, true)[0]);
    try std.testing.expectEqual(@as(f32, 12), dust_at(f, m, .down, false)[0]);
    try std.testing.expectEqual(@as(f32, 8), dust_at(f, m, .down, true)[0]);
}
