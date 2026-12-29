//! the glass on the pipe: the short hot breath, the bubble round one to three foes, the carried one

live: bool = false,
near: bool = false,
level: u2 = 1,
// scene tick it began to swell, and when he let go of it
born: u32 = 0,
freed: ?u32 = null,
count: u8 = 0,
// null: it got out or died, its lobe is empty
foes: [3]?u8 = @splat(null),
strays: [3]u8 = @splat(0),
// each lobe's middle on the ground, and when it began
spots: [3][2]f32 = @splat(.{ 0, 0 }),
births: [3]u32 = @splat(0),
// the scene tick he last began to blow, null as he draws breath or is done, and how long it swells
blown: ?u32 = null,
swells_for: u32 = 1,

const Bubble = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Held = @import("engine:audio/Held.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const fight_form_cyborg_pipe = @import("../../../fight/form/cyborg/pipe.zig");
const Scene = @import("../../Scene.zig");
const foe = @import("../foe.zig");
const Pipe = @import("../Pipe.zig");
const arm_sound = @import("../arm_sound.zig");
const fight_hit = @import("../../fight/hit.zig");

/// the pipe's mouth ahead of him; a foe's middle so far before it is near as he starts to blow: two
/// tiles of grass and half a foe
pub const mouth_px = 22;
const near_px = 44;
const puff_tick = 24;
const hop_ticks = 14;
/// the lobes' middles one behind the other
const first_px = mouth_px + 19;
const next_px = [2]f32{ 26, 30 };
const swells = [3]u32{ 1, 19, 47 };
/// so long a lobe grows, a ball off the pipe, a small one
const lobe_ticks = 24;
const ball_ticks = 40;
const small_ticks = 12;
/// level 3 draws breath as a lobe begins, or so late in a ball's swelling
const breath_ticks = 10;
const breath_from = 12;
/// let go, the bubble has gone blue; he steps up to it
const sets_tick = 11;
const step_tick = 16;
pub const touch_tick = 20;
/// round three foes the line runs on into the next lobe
const runs_on_tick = 26;
const break_tick = 32;
/// the pipe swings so long before it meets the ball
const swing_lead = 4;
const flattens_tick = 14;
const roar_voice = 0;
/// semitones his blowing climbs as the glass swells
const roar_bend = 5;
const simmer = 0.35;
const simmers_after = 90;
/// a carried bubble more each so many ticks (level 3)
pub const blown_ticks = 20;
const pull = fixed.sub(2);

pub fn step(self: *Bubble, pipe: *Pipe, scene: Scene, tick: u32) void {
    self.moves(pipe, scene, tick);
    if (self.blown) |from| scene.sounds.held[roar_voice] = roar(scene.tick - from, self.swells_for);
}

// it swells to full, then a ball he only carries simmers: he may hold it for half a minute
fn roar(age: u32, over: u32) Held.Want {
    const swelled = @as(f32, @floatFromInt(@min(age, over))) / @as(f32, @floatFromInt(over));
    const carried = @as(f32, @floatFromInt(@min(age -| over, simmers_after)));
    const fades = 1 - (1 - simmer) * carried / simmers_after;
    return .{
        .loop = @backingInt(arm_sound.id("cyborg_pipe_blow_hold", 0, 0)),
        .gain = @intFromFloat(@as(f32, arm_sound.set_gain) * fades),
        .pitch = Mixer.pitch_of(roar_bend * swelled),
    };
}

fn blow(self: *Bubble, scene: Scene, over: u32) void {
    Pipe.own_sound(scene, "blow", self.count);
    self.blown = scene.tick;
    self.swells_for = over;
}

fn breathe(self: *Bubble, scene: Scene) void {
    Pipe.own_sound(scene, "breath", self.count);
    self.blown = null;
}

fn moves(self: *Bubble, pipe: *Pipe, scene: Scene, tick: u32) void {
    const player = scene.player;
    switch (player.move) {
        fight_form_cyborg_pipe.puffs => self.puffs(pipe, scene, tick),
        fight_form_cyborg_pipe.blows => self.blows(pipe, scene, tick),
        fight_form_cyborg_pipe.taps => self.taps(pipe, scene, tick),
        fight_form_cyborg_pipe.carries => {
            const most: u32 = if (self.level == 3) 3 else 1;
            self.count = @intCast(@min(most, 1 + tick / blown_ticks));
            if (self.level == 3 and tick < most * blown_ticks) {
                const into = tick % blown_ticks;
                if (self.count > 1 and into == 0) self.blow(scene, lobe_ticks);
                if (self.count < most and into == breath_from) self.breathe(scene);
            }
            // they hang in the air, his pipe is free
            if (self.level == 3 and tick == most * blown_ticks) self.blown = null;
            if (!player.hold) {
                self.freed = scene.tick;
                player.follow(fight_form_cyborg_pipe.bats);
            }
        },
        fight_form_cyborg_pipe.bats => {
            const row = [3]u32{ 16, 52, 86 };
            const strikes: []const u32 = if (self.level == 3) &row else &.{26};
            for (strikes, 0..) |at, k| if (k < self.count) {
                if (tick + swing_lead == at) Pipe.own_sound(scene, "lash", k);
                if (tick != at) continue;
                self.blown = null;
                pipe.ball.launch(pipe, scene, .{ .nth = @intCast(k), .of = self.count });
                if (k + 1 == self.count) self.live = false;
            };
            // fewer blown than the row is long: he stands free after the last
            if (!self.live and self.level == 3 and self.count < 3 and
                tick == strikes[self.count - 1] + 12) player.set_mode(.idle);
        },
        fight_form_cyborg_pipe.bats_small => {
            if (tick == 1) self.blow(scene, small_ticks);
            if (tick == small_ticks) self.blown = null;
            if (tick + swing_lead == 22) Pipe.own_sound(scene, "lash", 0);
            if (tick == 22) pipe.ball.launch(pipe, scene, .{ .small = true });
        },
        else => {},
    }
}

fn is_near(scene: Scene) ?usize {
    return Pipe.next_on(scene, 0, mouth_px + near_px);
}

fn puffs(self: *Bubble, pipe: *Pipe, scene: Scene, tick: u32) void {
    if (tick == 0) self.live = false;
    if (tick == 1) {
        self.* = .{ .level = Pipe.level_of(scene) };
        self.breathe(scene);
    }
    const spec = scene.player.spec();
    if (tick == spec.windup) {
        if (is_near(scene) == null) return scene.player.follow(fight_form_cyborg_pipe.bats_small);
        self.blow(scene, puff_tick - spec.windup);
    }
    if (tick == puff_tick) self.blown = null;
    const hops = self.level == 3 and tick == puff_tick + hop_ticks;
    if (tick != puff_tick and !hops) return;
    const first = is_near(scene) orelse return;
    const i = if (!hops) first else on: {
        const from = Pipe.on_line(scene, first)[0];
        break :on Pipe.next_on(scene, from, from + 44) orelse return;
    };
    pipe.hot(scene, i, spec.damage, spec.poise, 15, "hotburst");
}

fn blows(self: *Bubble, pipe: *Pipe, scene: Scene, tick: u32) void {
    const player = scene.player;
    if (tick <= 1) {
        const near = is_near(scene);
        self.* = .{
            .live = true,
            .near = near != null,
            .born = scene.tick,
            .blown = self.blown,
            .swells_for = self.swells_for,
        };
        self.level = Pipe.level_of(scene);
        const whole = near == null and self.level < 3;
        if (tick == 0) self.blow(scene, if (whole) ball_ticks else lobe_ticks);
        if (near == null) {
            player.follow(fight_form_cyborg_pipe.carries);
            player.hold = true;
            player.hold_heavy = true;
            self.count = 1;
            return;
        }
    }
    // never round a big one: it flattens on its front and bursts there, he springs free
    if (is_near(scene)) |i| if (self.count == 0 and !Pipe.closes(scene.mobs, i)) {
        if (tick < flattens_tick) return;
        self.live = false;
        self.blown = null;
        pipe.hot(scene, i, 28, 6, 15, "hotburst");
        return player.set_mode(.idle);
    };
    for (swells[0..self.level], 0..) |at, k| if (self.count == k) {
        // the first one may have to end what it is about
        if (tick != at and (k > 0 or tick < at)) continue;
        const last = if (k == 0) 0 else self.lobe_ahead(scene, k - 1);
        const to: f32 = if (k == 0) mouth_px + near_px else last + 56;
        const i = Pipe.next_on(scene, last, to) orelse continue;
        if (!Pipe.closes(scene.mobs, i) or !foe.takes(scene, i)) continue;
        self.foes[k] = @intCast(i);
        // where the foe stands, never on him, one lobe grown on the last
        const stands = Pipe.on_line(scene, i)[0];
        const far = if (k == 0) @max(first_px, stands) else before: {
            const way = Pipe.on_line_at(scene, self.spots[k - 1])[0];
            break :before std.math.clamp(stands, way + next_px[0], way + next_px[1]);
        };
        self.spots[k] = Pipe.ahead_of(scene, far);
        self.births[k] = scene.tick;
        self.count += 1;
        if (k == 0) continue;
        if (self.level == 3) self.breathe(scene) else self.blow(scene, lobe_ticks);
    };
    const breathes = self.level == 3 and self.count > 1;
    if (breathes and scene.tick == self.births[self.count - 1] + breath_ticks) {
        self.blow(scene, lobe_ticks);
    }
    self.holds(scene);
}

fn lobe_ahead(self: *const Bubble, scene: Scene, k: usize) f32 {
    if (self.foes[k]) |i| return Pipe.on_line(scene, i)[0];
    return Pipe.on_line_at(scene, self.spots[k])[0];
}

// who is in the glass stands still in its middle
fn holds(self: *Bubble, scene: Scene) void {
    const n = self.count;
    for (self.foes[0..n], self.strays[0..n], 0..) |*held, *strays, k| if (held.*) |i| {
        if (!hold_at(scene, i, self.spots[k], strays, foe.strays_most)) held.* = null;
    };
}

/// foe i drawn with its feet to `ground` (px); false: it is not in the glass (foe.keeps)
pub fn hold_at(scene: Scene, i: usize, ground: [2]f32, strays: *u8, most: u8) bool {
    const to = Pipe.subpixels(ground) + scene.mobs.middle(i) - scene.mobs.feet(i);
    return foe.keeps(scene, i, to, pull, strays, most);
}

// it sets, he steps up and touches it, the line runs through, it breaks: one sound for all lobes
fn cools(self: *Bubble, scene: Scene, tick: u32) void {
    const middle = self.spots[self.count / 2];
    switch (tick) {
        sets_tick => {
            self.blown = null;
            arm_sound.play_tuned(scene.sounds, "cyborg_pipe_sets", self.level - 1);
        },
        step_tick => Pipe.own_sound(scene, "step", 0),
        touch_tick => Pipe.sound(scene, "crack", self.spots[0], 0),
        runs_on_tick => if (self.count == 3) Pipe.sound(scene, "crack", middle, 1),
        break_tick => Pipe.sound(scene, "burst_great", middle, 0),
        else => {},
    }
}

fn taps(self: *Bubble, pipe: *Pipe, scene: Scene, tick: u32) void {
    if (!self.live) return;
    if (tick <= 1) self.freed = scene.tick;
    self.holds(scene);
    // round no foe there is no bubble
    if (self.count == 0) self.blown = null;
    if (tick != break_tick) return if (self.count > 0) self.cools(scene, tick);
    self.live = false;
    const spec = scene.player.spec();
    for (0..self.count) |k| {
        pipe.show(scene, .{
            .kind = .ball,
            .at = self.spots[k],
            .high = 15,
            .size = 16,
            .seed = @intCast(k),
        });
        const at = fixed.box_about(Pipe.subpixels(self.spots[k]), @splat(32));
        fight_hit.hit_objects(scene, at, .flown);
        const i = self.foes[k] orelse continue;
        Pipe.strike(scene, i, spec.damage, spec.poise, "burst_great", 0);
    }
    if (self.count > 0) self.cools(scene, tick);
}

test "the roar climbs as the glass swells, then simmers under a ball he only carries" {
    const t = std.testing;
    const begun = roar(0, ball_ticks);
    const full = roar(ball_ticks, ball_ticks);
    const carried = roar(ball_ticks + simmers_after, ball_ticks);
    try t.expect(full.pitch > begun.pitch and full.gain == begun.gain);
    try t.expect(carried.gain > 0 and carried.gain * 2 < full.gain);
    try t.expectEqual(carried.gain, roar(ball_ticks + 1800, ball_ticks).gain);
}
