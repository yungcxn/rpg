//! the planted tree: it stands, shakes, falls the way it was struck, lies until he takes it up

state: State = .none,
/// the foot of it
at: @Vector(2, i32) = .{ 0, 0 },
/// the lumps in its foot, and those it fell with
load: u2 = 0,
fell_with: u2 = 0,
dir: SheetStrip.Dir = .right,
level: u2 = 1,
age: u16 = 0,

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const fight_form_wolf_tree = @import("../../../fight/form/wolf/tree.zig");

const Stood = @This();
const Strips = wolf_pack.Of(.stand);
pub const State = enum { none, stands, shakes, falls, ridden, lies };

/// px it lies long from its foot by level, and to each side
pub const lengths = [wolf_pack.levels]i32{ 38 + 9, 43 + 9, 53 + 9 };
pub const half_wide = 12;

pub fn upright(self: *const Stood) bool {
    return self.state == .stands or self.state == .shakes;
}

pub fn enter(self: *Stood, state: State) void {
    self.state = state;
    self.age = 0;
}

pub fn falls(self: *Stood, state: State, dir: SheetStrip.Dir, load: u2) void {
    self.dir = dir;
    self.fell_with = @min(load, fight_form_wolf_tree.most[self.level - 1]);
    self.enter(state);
}

/// true on the tick it strikes the ground
pub fn step(self: *Stood) bool {
    if (self.state == .none) return false;
    self.age +|= 1;
    const move = self.strip_name();
    const over = self.age >= Strips.ticks(move, self.level, self.facing());
    switch (self.state) {
        .none, .lies, .stands => return false,
        .shakes => {
            if (over) self.enter(.stands);
            return false;
        },
        .falls, .ridden => {
            const lands = self.age == Strips.lands(move, self.level, self.facing()).?;
            if (over) self.enter(.lies);
            return lands;
        },
    }
}

fn strip_name(self: *const Stood) Strips.Move {
    return switch (self.state) {
        .none, .lies => .lie,
        .stands => ([_]Strips.Move{ .stand0, .stand1, .stand2, .stand3 })[self.load],
        .shakes => ([_]Strips.Move{ .shake0, .shake1, .shake2, .shake3 })[self.load],
        .falls => ([_]Strips.Move{ .fall0, .fall1, .fall2, .fall3 })[self.fell_with],
        .ridden => .rode,
    };
}

// upright it looks alike from every side
fn facing(self: *const Stood) wolf_pack.Facing {
    if (self.upright()) return .right;
    return switch (self.dir) {
        .down => .down,
        .up => .up,
        .left, .right => .right,
    };
}

pub fn mirrored(self: *const Stood) bool {
    return !self.upright() and self.dir == .left;
}

pub fn frame(self: *const Stood) *const wolf_pack.Frame {
    const strip = Strips.strip(self.strip_name(), self.level, self.facing());
    // floats: the release lib takes no runtime divide
    const whole: f32 = @floatFromInt(wolf_pack.ticks_of(strip));
    const age: f32 = @floatFromInt(self.age);
    const loops = self.state == .stands or self.state == .lies;
    const tick: u32 = if (loops)
        @intFromFloat(age - @floor(age / whole) * whole)
    else
        self.age;
    return &wolf_pack.frames[strip.first + wolf_pack.frame_at(strip, tick)];
}

test "struck it falls, strikes the ground once and lies; the heavier the sooner" {
    const t = std.testing;
    var last: usize = 1000;
    for ([_]u2{ 0, 1, 2, 3 }) |load| {
        var stood: Stood = .{ .level = 3, .load = load };
        stood.enter(.shakes);
        for (0..40) |_| try t.expect(!stood.step());
        try t.expectEqual(.stands, stood.state);
        stood.falls(.falls, .left, load);
        try t.expect(stood.mirrored());
        var landed: usize = 0;
        for (1..60) |tick| if (stood.step()) {
            try t.expectEqual(0, landed);
            landed = tick;
        };
        try t.expect(landed > 0 and landed < last);
        last = landed;
        try t.expectEqual(.lies, stood.state);
    }
}
