//! the grave where the bone went in: a hand, ribs, a brow come up and shut, or its arm falls

state: State = .none,
/// the hole
at: @Vector(2, i32) = .{ 0, 0 },
dir: SheetStrip.Dir = .right,
level: u2 = 1,
/// how sharp the bone went in, and the parts that answer: no more than his level has
fed: u2 = 1,
parts: u2 = 1,
/// the part that comes now, from 0
part: u2 = 0,
age: u16 = 0,
/// the bone is out of it again
taken: bool = false,
/// ticks of the brow's own strip while he tugs, it goes under again with the arm
brow: u8 = 0,
brow_sinks: u8 = 0,

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const fight_form_wolf_bone = @import("../../../fight/form/wolf/bone.zig");

const Grave = @This();
const Strips = wolf_pack.Of(.grave);

pub const State = enum {
    none,
    // the hole with the bone in it; tugged at nothing comes by itself
    open,
    tugged,
    rises,
    shuts,
    stands,
    sinks,
    arm_up,
    arm_falls,
    arm_lies,
    arm_back,
    closes,
};
/// what happened this tick: a part begins to come, they meet, the arm is down, all goes under
pub const News = enum { none, comes, shut, arm_down, sinks, gone };

/// the brow's middle: px ahead of the hole and behind it
const brow_ahead = 14;
const brow_behind = 33;
const closes_ticks = 24;
/// the tick of `arm_back` its fingers begin to draw, and the brow goes under
const draws_from = 4;

pub fn enter(self: *Grave, state: State) void {
    self.state = state;
    self.age = 0;
}

pub fn opens(self: *Grave, state: State, at: @Vector(2, i32), dir: SheetStrip.Dir) void {
    self.at = at;
    self.dir = dir;
    self.enter(state);
}

/// a tick of tug `nth`: the first shows nothing of him, the second half his brow, the third all
pub fn tug(self: *Grave, nth: usize) void {
    self.brow = switch (nth) {
        0 => self.brow,
        1 => @min(self.brow + @as(u8, @intCast(self.age & 1)), brow_half),
        else => @min(self.brow +| 2, brow_whole),
    };
}
/// he let go of it without a heave: it closes
pub fn lets_go(self: *Grave) void {
    if (self.brow > 0) self.brow_sinks = 1;
    self.enter(.closes);
}

const brow_half = 6;
const brow_whole = 21;

pub fn step(self: *Grave) News {
    if (self.state == .none) return .none;
    self.age +|= 1;
    if (self.brow_sinks > 0) self.brow_sinks +|= 1;
    switch (self.state) {
        .none, .tugged => return .none,
        .open => if (self.age >= fight_form_wolf_bone.waits_below) {
            self.part = 0;
            self.enter(.rises);
            return .comes;
        },
        .rises => if (self.age >= fight_form_wolf_bone.comes_ticks[self.part]) {
            if (self.part + 1 >= self.parts) {
                self.enter(.shuts);
                return .none;
            }
            self.part += 1;
            self.enter(.rises);
            return .comes;
        },
        .shuts => {
            if (self.over()) self.enter(.stands);
            if (self.state == .shuts and self.age == fight_form_wolf_bone.shuts_after) return .shut;
        },
        .stands => if (self.taken) {
            self.enter(.sinks);
            return .sinks;
        },
        .sinks => if (self.over()) self.enter(.closes),
        .arm_up => if (self.over()) self.enter(.arm_falls),
        .arm_falls => if (self.over()) {
            self.enter(.arm_lies);
        } else if (self.age == Strips.lands(.arm_fall, self.level, self.facing()).?) {
            return .arm_down;
        },
        .arm_lies => if (self.over()) {
            self.enter(.arm_back);
            return .sinks;
        },
        .arm_back => {
            if (self.age == draws_from and self.brow > 0) self.brow_sinks = 1;
            if (self.over()) self.enter(.closes);
        },
        .closes => if (self.age >= closes_ticks) {
            self.* = .{};
            return .gone;
        },
    }
    return .none;
}

fn over(self: *const Grave) bool {
    return self.age >= Strips.ticks(self.strip_name(), self.level, self.facing());
}

/// all of his brow is out
pub fn brow_up(self: *const Grave) bool {
    const by_itself = self.parts == 3 and (self.state == .shuts or self.state == .stands);
    return by_itself or (self.brow == brow_whole and self.brow_sinks == 0);
}

/// the middle of the ground line before it
pub fn brow_at(self: *const Grave) @Vector(2, i32) {
    const ahead: i32 = if (self.mirrored()) -brow_ahead else brow_ahead;
    return self.at + fixed.from_px(.{ ahead, -brow_behind });
}

/// foes in reach are held: from the first part on until they meet
pub fn holds(self: *const Grave) bool {
    return self.state == .rises or
        (self.state == .shuts and self.age < fight_form_wolf_bone.shuts_after);
}

/// px to each side of the hole they reach, and up and down the field
pub fn reach(self: *const Grave) [2]i32 {
    return .{ 20 + 5 * @as(i32, self.parts), 15 };
}

/// how far the first part is up, 0 to 1
pub fn risen(self: *const Grave) f32 {
    if (self.state != .rises or self.part > 0) return 1;
    return @min(1, @as(f32, @floatFromInt(self.age)) / 10);
}

/// the share of the arm that is out of the ground as its fingers draw it back
pub fn out(self: *const Grave) f32 {
    if (self.state != .arm_back) return 1;
    return drawn_out[@min(drawn_out.len - 1, self.age -| draws_from)];
}
// by the ticks it is drawn, the strip's own ease
const drawn_out = shares: {
    @setEvalBranchQuota(10_000);
    var out_by: [23]f32 = undefined;
    for (&out_by, 0..) |*share, tick| {
        share.* = 1 - std.math.pow(f32, @as(f32, @floatFromInt(tick)) / (out_by.len - 1), 2.4);
    }
    break :shares out_by;
};

fn strip_name(self: *const Grave) Strips.Move {
    const sinks = [_]Strips.Move{ .sink1, .sink2, .sink3 };
    return switch (self.state) {
        .none, .open, .tugged, .closes => .hole,
        .rises => ([_]Strips.Move{ .hand, .ribs, .brow })[self.part],
        .shuts, .stands => ([_]Strips.Move{ .hand_shut, .ribs_shut, .brow_shut })[self.parts - 1],
        .sinks => sinks[self.parts - 1],
        .arm_up => .arm_up,
        .arm_falls => .arm_fall,
        .arm_lies => .arm_lie,
        .arm_back => .arm_back,
    };
}

pub fn arm_out(self: *const Grave) bool {
    return switch (self.state) {
        .arm_up, .arm_falls, .arm_lies, .arm_back => true,
        .none, .open, .tugged, .rises, .shuts, .stands, .sinks, .closes => false,
    };
}

// upright it looks alike from every side
fn facing(self: *const Grave) wolf_pack.Facing {
    if (!self.arm_out()) return .right;
    return switch (self.dir) {
        .down => .down,
        .up => .up,
        .left, .right => .right,
    };
}

pub fn mirrored(self: *const Grave) bool {
    return self.dir == .left;
}

pub fn frame(self: *const Grave) *const wolf_pack.Frame {
    return self.frame_of(self.strip_name(), self.facing(), if (self.state == .closes)
        std.math.maxInt(u16)
    else
        self.age);
}

/// the brow he tugged up, null: none
pub fn brow_frame(self: *const Grave) ?*const wolf_pack.Frame {
    if (self.brow_sinks > 0) {
        if (self.brow_sinks >= Strips.ticks(.sink3, self.level, .right)) return null;
        return self.frame_of(.sink3, .right, self.brow_sinks);
    }
    return if (self.brow == 0) null else self.frame_of(.brow, .right, self.brow);
}

fn frame_of(
    self: *const Grave,
    name: Strips.Move,
    side: wolf_pack.Facing,
    tick: u32,
) *const wolf_pack.Frame {
    const strip = Strips.strip(name, self.level, side);
    return &wolf_pack.frames[strip.first + wolf_pack.frame_at(strip, tick)];
}

test "each part comes, they meet once, and it goes under only when the bone is out of it" {
    const t = std.testing;
    for (1..wolf_pack.levels + 1) |level| for (1..level + 1) |parts| {
        var grave: Grave = .{ .level = @intCast(level), .parts = @intCast(parts) };
        grave.opens(.open, .{ 0, 0 }, .left);
        var came: usize = 0;
        var met: usize = 0;
        for (1..200) |tick| switch (grave.step()) {
            .comes => came += 1,
            .shut => {
                try t.expectEqual(fight_form_wolf_bone.shut_at(parts), tick);
                met += 1;
            },
            .none => {},
            .arm_down, .sinks, .gone => return error.TestUnexpectedResult,
        };
        try t.expectEqual(parts, came);
        try t.expectEqual(1, met);
        try t.expectEqual(.stands, grave.state);
        grave.taken = true;
        for (0..60) |_| _ = grave.step();
        try t.expectEqual(.none, grave.state);
    };
}

test "the arm is down once, on the tick his blow lands, and draws itself back under" {
    const t = std.testing;
    for (0..wolf_pack.levels) |gain| for ([_]SheetStrip.Dir{ .right, .down, .up }) |dir| {
        var grave: Grave = .{ .level = @intCast(gain + 1) };
        grave.opens(.arm_up, .{ 0, 0 }, dir);
        var down: usize = 0;
        for (1..100) |tick| if (grave.step() == .arm_down) {
            try t.expectEqual(0, down);
            down = tick;
        };
        try t.expectEqual(fight_form_wolf_bone.lands_at(.heave, gain), down);
        try t.expectEqual(.none, grave.state);
    };
}
