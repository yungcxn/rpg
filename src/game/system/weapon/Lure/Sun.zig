//! the great lamp all his light runs into: in his hand, heaved, a bait on the land, then taken

const Sun = @This();

part: Part = .none,
level: u2 = 1,
/// ticks in that part, ticks since it left his hand
ticks: u16 = 0,
flown: u16 = 0,
/// px on the ground, and its middle over it
at: [2]f32 = .{ 0, 0 },
up: f32 = 0,
from: [2]f32 = .{ 0, 0 },
from_up: f32 = 0,
to: [2]f32 = .{ 0, 0 },
/// the skins it is made of
skins: u2 = 0,
flip: bool = false,
/// where it was seen each other tick, newest last
past: [great_lamp.places][2]f32 = @splat(.{ 0, 0 }),
known: u8 = 0,

const std = @import("std");
const trig = @import("engine:trig.zig");
const great_lamp = @import("../../../art/form/alien/lure/great_lamp.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const fight_form_alien_lure = @import("../../../fight/form/alien/lure.zig");

const Fx = alien_pack.Tables.Of(.lurefx);
const Tables = alien_pack.Tables;
pub const Part = enum { none, grows, flies, lands, lies, tugs, sinks };

/// px from its middle to its edge
pub const radius = [alien_pack.levels]f32{ 8.5, 9.5, 11 };
/// px from it a foe sees nothing else
pub const draws_from = [alien_pack.levels]f32{ 80, 130, 190 };

pub const News = enum { none, lands, tugs, calls };

pub fn grows(self: *Sun, level: u2, skins: u2) void {
    self.* = .{ .part = .grows, .level = level, .skins = skins };
}

/// out of his hand, `to` px on the ground
pub fn heave(self: *Sun, to: [2]f32, flip: bool) void {
    if (self.part != .grows) return;
    self.from = self.at;
    self.from_up = self.up;
    self.to = to;
    self.flip = flip;
    self.known = 0;
    self.begins(.flies);
}

fn begins(self: *Sun, part: Part) void {
    self.part = part;
    self.ticks = 0;
}

pub fn lures(self: *const Sun) bool {
    return switch (self.part) {
        .none, .grows, .flies => false,
        .lands, .lies, .tugs, .sinks => true,
    };
}

fn hangs(self: *const Sun) f32 {
    return radius[self.level - 1] - 2;
}

pub fn frame(self: *const Sun) ?*const Tables.Frame {
    const move: Fx.Move = switch (self.part) {
        .none => return null,
        .grows => .sun_in,
        .flies => .sun_fly,
        .lands => .sun_land,
        .lies => .sun_fish,
        .tugs => .sun_tug1,
        .sinks => .sun_sink,
    };
    const strip = Fx.strip(move, self.level, .right);
    var tick = self.ticks;
    const round = Fx.ticks(move, self.level, .right);
    if (self.part == .lies) while (tick >= round) {
        tick -= round;
    };
    return &Tables.frames[strip.first + Tables.frame_at(strip, @min(tick, round - 1))];
}

/// it goes fast: its light is torn off it
pub fn tears(self: *const Sun) bool {
    if (self.known < great_lamp.places) return false;
    const now = self.past[great_lamp.places - 1];
    const before = self.past[great_lamp.places - 2];
    return self.part == .flies and trig.hypot(now[0] - before[0], now[1] - before[1]) > 3.5;
}

const flies_for = 24;

pub fn step(self: *Sun) News {
    if (self.part == .none) return .none;
    self.ticks += 1;
    if (self.part == .grows) return .none;
    self.flown += 1;
    const gain = self.level - 1;
    const left_at = fight_form_alien_lure.heaves_at(gain);
    switch (self.part) {
        .none, .grows => {},
        .flies => {
            self.goes_on();
            if (self.ticks < flies_for) return .none;
            self.at = self.to;
            self.up = self.hangs();
            self.begins(.lands);
            return .lands;
        },
        .lands => if (self.ticks == Fx.ticks(.sun_land, self.level, .right)) self.begins(.lies),
        .lies => if (self.flown >= fight_form_alien_lure.tugs_at(gain) - left_at) {
            self.begins(.tugs);
            return .tugs;
        },
        .tugs => if (self.ticks == Fx.ticks(.sun_tug1, self.level, .right)) self.begins(.sinks),
        .sinks => {
            if (self.flown == fight_form_alien_lure.great_at(gain) - left_at) {
                self.begins(.none);
                return .calls;
            }
        },
    }
    return .none;
}

// slow at its height, down hard
fn goes_on(self: *Sun) void {
    const share = @as(f32, @floatFromInt(self.ticks)) / flies_for;
    const left = 1 - share;
    const gone = 1 - left * @sqrt(left) * @sqrt(@sqrt(left));
    for (&self.at, self.from, self.to) |*own, from, to| own.* = std.math.lerp(from, to, gone);
    const arc: f32 = @floatCast(trig.sin(@min(1, share * 1.05) * std.math.pi));
    self.up = std.math.lerp(self.from_up, self.hangs(), share * share * share) +
        17 * arc * (1 - share * 0.4);
    if (self.ticks % 2 != 0) return;
    std.mem.copyForwards([2]f32, self.past[0 .. great_lamp.places - 1], self.past[1..]);
    self.past[great_lamp.places - 1] = .{ self.at[0], self.at[1] - self.up };
    self.known = @min(self.known + 1, great_lamp.places);
}

test "lure: the great lamp flies, lies, is tugged and taken as the great one comes" {
    const t = std.testing;
    for (1..alien_pack.levels + 1) |level| {
        var own: Sun = .{};
        own.grows(@intCast(level), 1);
        for (0..200) |_| try t.expectEqual(News.none, own.step());
        own.heave(.{ 60, 0 }, false);
        var news: [3]News = undefined;
        var n: usize = 0;
        for (0..400) |_| {
            try t.expect(own.part == .none or own.frame() != null);
            const one = own.step();
            if (one == .none) continue;
            news[n] = one;
            n += 1;
        }
        try t.expectEqualSlices(News, &.{ .lands, .tugs, .calls }, news[0..n]);
        const gain = level - 1;
        const heaved = fight_form_alien_lure.heaves_at(gain);
        const whole = fight_form_alien_lure.great_at(gain) - heaved;
        try t.expectEqual(whole, own.flown);
    }
}
