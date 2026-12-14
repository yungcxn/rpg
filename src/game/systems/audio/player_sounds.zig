//! the player's own body sounds: footfalls, turns, growls and breath (the recipes:
// audio/recipes/player.zig)

const std = @import("std");
const particles = @import("../fx/particles.zig");
const combat = @import("../../fight/combat.zig");
const kit = @import("../../audio/kit.zig");
const Game = @import("../../Game.zig");
const engine = @import("engine");
const game_sound = @import("sound.zig");
const player_look = @import("../../player/look.zig");
const test_util = @import("../test_util.zig");
const overworld = @import("../../world/overworld.zig");

const wander_salt = 0x500;
const growl_salt = 0x600;
const step_pan = 6;
const foot_b_pitch = 6;
const turn_gain = 170;
const settle_gain = 140;
const pivot_gain = 90;
const charge_step_gain = 150;
const growl_every = 30;
const growl_rise = 10;
pub const growl_top = 40;
const growl_gain = 200;
const idle_growl_odds = 6;
const idle_growl_gain = 110;
const idle_growl_pitch = -20;
const pant_every = 18;
pub const step_wander = 5;
pub const step_quiet = 6;
pub const wet_ground = 0.3;
pub const winded_ticks = 3 * engine.layout.ticks_per_second;
pub const winded_after = 3 * engine.layout.ticks_per_second;

pub fn step_sound(self: *Game, foot: u1, scale: u8) void {
    self.stepped_at = self.tick;
    self.foot_next = ~foot;
    const t = self.tile_under_feet();
    const wet = self.vitals.wetness > wet_ground;
    const g = kit.ground_of(overworld.baked.surface[t], wet, overworld.baked.shallow[t]);
    const c = game_sound.sound_kit(self).step.get(g);
    const off: i16 = wander(self, step_wander);
    const pan = body_pan(self, if (foot == 0) -step_pan else step_pan);
    const pitch: i8 = @intCast(std.math.clamp(c.pitch + off, -127, 127));
    const gain: u8 = @intCast(@as(u16, c.gain) * scale / engine.Mixer.full);
    if (gain > 0) game_sound.put(self, c.own orelse kit.steps.get(g)[foot], gain, pan, pitch);
    const low = @as(i16, foot) * foot_b_pitch;
    if (c.layer) |l| game_sound.put(self, l, scale, pan, @intCast(off - low));
}

pub fn body_pan(self: *const Game, p: i8) i8 {
    return switch (self.player.dir) {
        .up => p,
        .down => -p,
        .left, .right => 0,
    };
}

pub fn wander(self: *const Game, comptime most: u8) i8 {
    const v = engine.Rng.hash(self.tick, wander_salt +% @as(u32, @intCast(self.sounds.count())));
    return @intCast(@as(i16, @intCast(v % (2 * most + 1))) - most);
}

pub fn charge_growl(self: *Game) void {
    const p = &self.player;
    const growl = game_sound.sound_kit(self).growl orelse return;
    if (p.mode != .attack or p.move != .charge) return;
    const held = p.mode_ticks - combat.spec(p.fighter(), p.charge_from).windup;
    if (held % growl_every != 0) return;
    game_sound.put(
        self,
        growl,
        growl_gain,
        0,
        @intCast(@min(held / growl_every * growl_rise, growl_top)),
    );
}

// a blade's held charge comes full: a small ring (the view glints its tip)
pub fn charge_ready(self: *Game) void {
    if (self.player.charge_full_for() == 0) self.sounds.insert(.blade_ready);
}

pub fn breathe(self: *Game, ran: u16) void {
    const k = game_sound.sound_kit(self);
    if (self.player.mode != .idle) {
        self.vitals.winded = 0;
        return;
    }
    if (k.pants and ran >= winded_after) self.vitals.winded = winded_ticks;
    if (self.vitals.winded > 0) {
        self.vitals.winded -= 1;
        if (self.vitals.winded % pant_every == 0) game_sound.cue(self, .tired, k.tired, 0);
        return;
    }
    const t = self.player.mode_ticks;
    const per = self.player.shape().idle_ticks;
    if (t == 0 or t % per != 0) return;
    const out = t / per % 2 == 1;
    if (!out and engine.Rng.hash(self.tick, growl_salt) % idle_growl_odds == 0) if (k.growl) |g|
        return game_sound.put(self, g, idle_growl_gain, 0, idle_growl_pitch);
    if (k.breath[@intFromBool(out)]) |b| game_sound.put(self, b, engine.Mixer.full, 0, 0);
}

pub fn footfalls(self: *Game, frame: u32, strode: bool, was_facing: engine.Strip.Dir) void {
    const k = game_sound.sound_kit(self);
    const moving = self.player.mode == .walk or self.player.mode == .run;
    const now = player_look.frame(&self.player);
    const contacts = self.player.shape().look.steps;
    // a striding move's frame 0 is its stance, the run's frames follow it (Reach's run)
    const striding = self.player.mode == .attack and player_look.pose(&self.player).strides;
    const stride = if (striding) now -% 1 else now;
    const footfall = ((moving and strode) or striding) and now != frame and
        (stride == contacts[0] or stride == contacts[1]);
    const quiet = self.tick -% self.stepped_at >= step_quiet;
    if (!footfall and quiet and moving and strode and self.player.dir != was_facing) {
        step_sound(self, self.foot_next, turn_gain);
        if (k.pivot) |p| game_sound.put(
            self,
            p,
            pivot_gain,
            body_pan(self, 0),
            wander(self, step_wander),
        );
    }
    if (!footfall and quiet and strode and !moving and self.player.mode == .idle)
        step_sound(self, self.foot_next, settle_gain);
    if (self.player.charge_footfall()) |foot| {
        step_sound(self, foot, charge_step_gain);
        const pl = &self.player;
        const at = particles.dust_at(pl.feet(), pl.feet_middle(), pl.dir, foot == 1);
        const back = pl.prev_pos - pl.pos;
        particles.kick_up_ground(self, at, std.math.atan2(back[1], back[0]), 0.4, 1);
    }
    if (footfall) {
        const second = stride == contacts[1];
        step_sound(self, @intFromBool(second), engine.Mixer.full);
        const pl = &self.player;
        const foot = particles.dust_at(pl.feet(), pl.feet_middle(), pl.dir, second);
        const back = self.player.dir.angle() + std.math.pi;
        const n: usize = if (self.player.mode == .walk) 1 else 2;
        particles.kick_up_ground(self, foot, back, 0.6, n);
    }
}

test "step dust kicks from the side the foot is on, mirrored for walking down" {
    const f = [4]f32{ 0, 0, 4, 4 };
    const m = @Vector(2, f32){ 10, 2 };
    try std.testing.expectEqual(@as(f32, 8), particles.dust_at(f, m, .up, false)[0]);
    try std.testing.expectEqual(@as(f32, 12), particles.dust_at(f, m, .up, true)[0]);
    try std.testing.expectEqual(@as(f32, 12), particles.dust_at(f, m, .down, false)[0]);
    try std.testing.expectEqual(@as(f32, 8), particles.dust_at(f, m, .down, true)[0]);
}

test "a blade's charge rings once, on the tick it comes full; a scroll's hold never" {
    const t = std.testing;
    var g = Game.init();
    var rang_at: ?u32 = null;
    for (0..combat.charge_full + 20) |_| {
        g.step(test_util.press(.heavy));
        if (!g.sounds.contains(.blade_ready)) continue;
        try t.expectEqual(@as(?u32, null), rang_at);
        rang_at = g.player.mode_ticks;
    }
    try t.expectEqual(@as(?u32, combat.charge_full), rang_at);

    var scroll = Game.init();
    scroll.player.weapon = .fire;
    for (0..combat.charge_full + 20) |_| {
        scroll.step(test_util.press(.attack));
        try t.expect(!scroll.sounds.contains(.blade_ready));
    }
}
