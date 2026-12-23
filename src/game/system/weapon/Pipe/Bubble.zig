//! the glass on the pipe: the short hot breath, the bubble round one to three foes, the carried one

live: bool = false,
near: bool = false,
level: u2 = 1,
// scene tick it began to swell, and when he let go of it
born: u32 = 0,
freed: ?u32 = null,
count: u8 = 0,
foes: [3]u8 = @splat(0),
// each lobe's middle on the ground, and when it began
spots: [3][2]f32 = @splat(.{ 0, 0 }),
births: [3]u32 = @splat(0),

const Bubble = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const fight_form_cyborg_pipe = @import("../../../fight/form/cyborg/pipe.zig");
const Scene = @import("../../Scene.zig");
const foe = @import("../foe.zig");
const Pipe = @import("../Pipe.zig");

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
pub const touch_tick = 20;
const break_tick = 32;
/// a carried bubble more each so many ticks (level 3)
pub const blown_ticks = 20;
const pull = fixed.sub(2);

pub fn step(self: *Bubble, pipe: *Pipe, scene: Scene, tick: u32) void {
    const player = scene.player;
    switch (player.move) {
        fight_form_cyborg_pipe.puffs => self.puffs(pipe, scene, tick),
        fight_form_cyborg_pipe.blows => self.blows(pipe, scene, tick),
        fight_form_cyborg_pipe.taps => self.taps(pipe, scene, tick),
        fight_form_cyborg_pipe.carries => {
            const most: u32 = if (self.level == 3) 3 else 1;
            self.count = @intCast(@min(most, 1 + tick / blown_ticks));
            if (self.count > 1 and tick % blown_ticks == 0 and tick < most * blown_ticks) {
                scene.sounds.insert(.cyborg_pipe_blow_1);
            }
            if (!player.hold) {
                self.freed = scene.tick;
                player.follow(fight_form_cyborg_pipe.bats);
            }
        },
        fight_form_cyborg_pipe.bats => {
            const row = [3]u32{ 16, 52, 86 };
            const strikes: []const u32 = if (self.level == 3) &row else &.{26};
            for (strikes, 0..) |at, k| if (tick == at and k < self.count) {
                pipe.ball.launch(pipe, scene, .{ .nth = @intCast(k), .of = self.count });
                if (k + 1 == self.count) self.live = false;
            };
            // fewer blown than the row is long: he stands free after the last
            if (!self.live and self.level == 3 and self.count < 3 and
                tick == strikes[self.count - 1] + 12) player.set_mode(.idle);
        },
        fight_form_cyborg_pipe.bats_small => {
            if (tick == 1) scene.sounds.insert(.cyborg_pipe_blow_1);
            if (tick == 22) pipe.ball.launch(pipe, scene, .{ .small = true });
        },
        else => {},
    }
}

fn is_near(scene: Scene) ?usize {
    return Pipe.next_on(scene, 0, mouth_px + near_px);
}

fn puffs(self: *Bubble, pipe: *Pipe, scene: Scene, tick: u32) void {
    if (tick == 1) {
        self.* = .{ .level = Pipe.level_of(scene) };
        scene.sounds.insert(.cyborg_pipe_breath_1);
    }
    const spec = scene.player.spec();
    if (tick == spec.windup) {
        if (is_near(scene) == null) return scene.player.follow(fight_form_cyborg_pipe.bats_small);
        scene.sounds.insert(.cyborg_pipe_blow_1);
    }
    const hops = self.level == 3 and tick == puff_tick + hop_ticks;
    if (tick != puff_tick and !hops) return;
    const first = is_near(scene) orelse return;
    const i = if (!hops) first else on: {
        const from = Pipe.on_line(scene, first)[0];
        break :on Pipe.next_on(scene, from, from + 44) orelse return;
    };
    pipe.hot(scene, i, spec.damage, spec.poise, 15);
}

fn blows(self: *Bubble, pipe: *Pipe, scene: Scene, tick: u32) void {
    const player = scene.player;
    if (tick <= 1) {
        const near = is_near(scene);
        self.* = .{ .live = true, .near = near != null, .born = scene.tick };
        self.level = Pipe.level_of(scene);
        scene.sounds.insert(.cyborg_pipe_blow_1);
        if (near == null) {
            player.follow(fight_form_cyborg_pipe.carries);
            player.hold = true;
            player.hold_heavy = true;
            self.count = 1;
            return;
        }
    }
    // never round a big one: it flattens on its front and bursts there, he springs free
    if (is_near(scene)) |i| if (self.count == 0 and !Pipe.fits(scene.mobs, i)) {
        if (tick < 14) return;
        self.live = false;
        pipe.hot(scene, i, 28, 6, 15);
        return player.set_mode(.idle);
    };
    for (swells[0..self.level], 0..) |at, k| if (tick == at and self.count == k) {
        const last = if (k == 0) 0 else Pipe.on_line(scene, self.foes[k - 1])[0];
        const to: f32 = if (k == 0) mouth_px + near_px else last + 56;
        const i = Pipe.next_on(scene, last, to) orelse continue;
        if (!Pipe.fits(scene.mobs, i)) continue;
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
        if (k > 0) scene.sounds.insert(.cyborg_pipe_blow_1);
    };
    self.holds(scene);
}

// who is in the glass stands still in its middle
fn holds(self: *const Bubble, scene: Scene) void {
    for (self.foes[0..self.count], self.spots[0..self.count]) |i, spot| {
        if (scene.mobs.alive(i)) hold_at(scene, i, spot);
    }
}

/// foe i drawn with its feet to `ground` (px)
pub fn hold_at(scene: Scene, i: usize, ground: [2]f32) void {
    const to = fixed.from_px(.{ @intFromFloat(ground[0]), @intFromFloat(ground[1]) });
    foe.hold(scene, i, to + scene.mobs.middle(i) - scene.mobs.feet(i), pull);
}

fn taps(self: *Bubble, pipe: *Pipe, scene: Scene, tick: u32) void {
    if (!self.live) return;
    if (tick <= 1) {
        self.freed = scene.tick;
        scene.sounds.insert(.cyborg_pipe_sets_1);
    }
    self.holds(scene);
    if (tick == touch_tick) scene.sounds.insert(.cyborg_pipe_crack_1);
    if (tick != break_tick) return;
    self.live = false;
    const spec = scene.player.spec();
    for (0..self.count) |k| {
        const i = self.foes[k];
        pipe.show(scene, .{
            .kind = .ball,
            .at = self.spots[k],
            .high = 15,
            .size = 16,
            .seed = @intCast(k),
        });
        const crashes = [3]@import("recipe").Id{
            .cyborg_pipe_crash_1, .cyborg_pipe_crash_2, .cyborg_pipe_crash_3,
        };
        if (scene.mobs.alive(i)) Pipe.strike(scene, i, spec.damage, spec.poise, crashes[k]);
    }
}
