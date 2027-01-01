//! the old gate that listens: it stays shut to who has a heart, and opens to the dead man

bars: Bars = .down,
/// ticks in it
age: u16 = 0,
/// ticks since each beat it has drawn, the next one due in
beats: [pulse.beats_most]u8 = @splat(pulse.beat_ticks),
due: u8 = 0,
/// ticks it has heard nothing from who stands there
silent: u8 = 0,
/// times he shook it since he came, ticks it still shakes
shaken: u8 = 0,
shakes: u8 = 0,
/// somebody is near, with a heart or without one
near: bool = false,
at_it: bool = false,

const PulseGate = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const ease = @import("engine:ease.zig");
const layout = @import("engine:shader/layout.zig");
const shambles = @import("../../../overworld/things/shambles.zig");
const pulse = @import("../../../art/form/zombie/pulse.zig");
const Scene = @import("../../Scene.zig");
const form_gate = @import("../gate.zig");

pub const Bars = enum { down, rise, up, fall };

const box = shambles.way.box;
/// px: wall, posts and bars stand on this row
pub const foot: [2]i32 = .{ shambles.way.middle[0], box[1] + box[3] - 3 };
/// px the bars go up
pub const up_px = 33;

// px of ground between it and his feet: its glass wakes, it listens to him
const near_px = 46;
const at_px = 14;
// he went on: it need not stay up; a living man is let out, no more
const gone_px = 24;
// farther off nothing of it is seen or heard
const asleep_px = 420;

const listens = 48;
const nods = 16;
const rise_ticks = 32;
const fall_ticks = 10;
// ticks from beat to beat with him at it, and as far off as it hears him
const beat_near = 18;
const beat_far = 34;
const shake_ticks = 6;
const shake_every = 36;
/// so often shaken its line is red
const refused_after = 2;
const falls_shake = 2;

/// shut, as at the start
pub fn reset(self: *PulseGate, scene: Scene) void {
    self.* = .{};
    shambles.way.close(scene.solid, true);
}

/// after the player and the mobs, every tick
pub fn step(self: *PulseGate, scene: Scene) void {
    const player = scene.player;
    const off = fixed.px(player.feet_middle()) - @as(@Vector(2, i32), foot);
    const far = @reduce(.Max, @abs(off)) > asleep_px;
    if (far and self.bars == .down) return;

    const gap = form_gate.gap_to(box, player.feet());
    const is_dead = player.form == .zombie and player.mode != .morph;
    self.near = gap <= near_px;
    self.at_it = gap <= at_px;
    if (!self.near) self.shaken = 0;
    self.hears(gap, is_dead);
    const goes = player.mode == .walk or player.mode == .run;
    const faces = if (off[1] > 0) player.dir == .up else player.dir == .down;
    self.pushed(gap == 0 and goes and faces and !is_dead);

    self.age +|= 1;
    switch (self.bars) {
        // a card's way back may put anybody into it: it can not lie on him
        .down => if (gap < 0) {
            self.enter(.up);
        } else if (self.silent >= listens + nods) self.enter(.rise),
        .rise => if (self.age >= rise_ticks) self.enter(.up),
        .up => {
            const gone = gap >= @as(i32, if (is_dead) gone_px else 1);
            if (gone and !form_gate.crowded(scene, box)) self.enter(.fall);
        },
        .fall => if (self.age >= fall_ticks) {
            self.enter(.down);
            if (self.near) scene.juice.shake = @max(scene.juice.shake, falls_shake);
        },
    }
    shambles.way.close(scene.solid, self.is_shut());
}

fn enter(self: *PulseGate, bars: Bars) void {
    self.bars = bars;
    self.age = 0;
    if (bars == .up) self.silent = 0;
}

/// nobody gets under the bars
pub fn is_shut(self: *const PulseGate) bool {
    return switch (self.bars) {
        .down, .fall => true,
        .rise => self.up() < layout.tile_px * 3 / 2,
        .up => false,
    };
}

/// px the bars are up
pub fn up(self: *const PulseGate) u8 {
    const share: f32 = switch (self.bars) {
        .down => 0,
        .up => 1,
        .rise => ease.smoothstep(self.way_gone(rise_ticks)),
        .fall => blk: {
            const gone = self.way_gone(fall_ticks);
            break :blk 1 - gone * gone * gone;
        },
    };
    return @intFromFloat(@round(up_px * share));
}

fn way_gone(self: *const PulseGate, comptime ticks: u16) f32 {
    return @min(1, @as(f32, @floatFromInt(self.age)) * (1.0 / @as(f32, ticks)));
}

fn hears(self: *PulseGate, gap: i32, is_dead: bool) void {
    for (&self.beats) |*beat| beat.* = @min(beat.* + 1, pulse.beat_ticks);
    self.due -|= 1;
    if (self.at_it and is_dead and self.bars == .down) self.silent += 1 else self.silent -|= 2;
    if (!self.near or is_dead or self.due > 0) return;
    std.mem.copyBackwards(u8, self.beats[1..], self.beats[0 .. self.beats.len - 1]);
    self.beats[0] = 0;
    const share = @as(f32, @floatFromInt(@max(gap, 0))) * (1.0 / @as(f32, near_px));
    self.due = @intFromFloat(ease.lerp(beat_near, beat_far, share));
}

// who has a heart leans on it: it shakes, it does not give
fn pushed(self: *PulseGate, leans: bool) void {
    self.shakes -|= 1;
    if (!leans) return;
    if (self.shakes > 0) return;
    self.shakes = shake_every;
    self.shaken +|= 1;
}

/// as it is drawn
pub fn look(self: *const PulseGate) pulse.Look {
    const knows = self.silent >= listens or self.bars == .rise or self.bars == .up;
    const lamp: pulse.Lamp = if (self.at_it and self.silent == 0) .no else .dark;
    return .{
        .lit = self.near,
        .hot = self.shaken >= refused_after,
        .lamp = if (knows) .yes else lamp,
        .beats = self.beats,
        .rises = switch (self.bars) {
            .rise => self.age,
            .up => if (self.age < pulse.rust_ticks) rise_ticks + self.age else null,
            .down, .fall => null,
        },
    };
}

/// px the bars stand aside as he shakes them
pub fn aside(self: *const PulseGate) i2 {
    if (self.shakes <= shake_every - shake_ticks) return 0;
    return if (self.shakes % 4 < 2) 1 else -1;
}

test {
    _ = @import("test_pulse_gate.zig");
}
