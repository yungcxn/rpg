//! the hill the load ends in: the ground takes it, swells, bursts, stands in the way, sinks back

const fixed = @import("engine:fixed.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const Mound = @import("../../../entity/Mound.zig");
const fight_form_zombie_shovel = @import("../../../fight/form/zombie/shovel.zig");

const Fx = zombie_pack.Tables.Of(.spadefx);
const Tables = zombie_pack.Tables;
const hill = fight_form_zombie_shovel.hill;

/// px in the world, its middle on the ground
at: [2]i16 = .{ 0, 0 },
level: u2 = 1,
stage: u2 = 1,
/// ticks since he let go: the load is on its way
age: u16 = gone,
/// ticks it still shivers
shivers: u8 = 0,

const Hill = @This();

const gone = std.math.maxInt(u16);
const std = @import("std");

/// the blade goes in and the load after it, so many ticks till all of it is
const opens_at = fight_form_zombie_shovel.drives_at;
const fills = 24;
/// the ground swells and cracks
pub const heaves_at = opens_at + fills;
pub const bursts_at = heaves_at + Fx.ticks(.heave, 1, .right);
/// the tick of the burst that throws them
pub const throws_at = bursts_at + 2;
const stands_at = bursts_at + Fx.ticks(.burst, 1, .right);
/// the second level's: the boards of the coffin in it stand up, then they slam down
pub const boards_at = stands_at + 92;
pub const boards_land = boards_at + 22;
const settles_at = boards_at + 16;

/// ticks it is on its way back into the ground, what is left of it lies a while
pub fn sinks_at(level: u2) u16 {
    return stands_at + hill.stands[level - 1];
}
fn bones_at(level: u2) u16 {
    return sinks_at(level) + Fx.ticks(.sink, level, .right);
}
/// the last level's: its skulls go out to every side as it breaks up
pub const skulls_at = stands_at + hill.stands[2] - 18;
pub const skulls_out_at = skulls_at + 18;

pub fn live(self: *const Hill) bool {
    return self.age != gone;
}

/// it is out of the ground: nothing gets through it
pub fn mound(self: *const Hill) ?Mound {
    if (!self.live() or self.age < bursts_at or self.age >= bones_at(self.level)) return null;
    const wide = hill.wide[self.level - 1];
    return .{
        .at = self.middle(),
        .wide = wide,
        .deep = @intFromFloat(@as(f32, @floatFromInt(wide)) * hill.seen_short),
    };
}

pub fn middle(self: *const Hill) @Vector(2, i32) {
    return fixed.from_px(.{ self.at[0], self.at[1] });
}

pub fn step(self: *Hill) void {
    if (!self.live()) return;
    self.age += 1;
    self.shivers -|= 1;
    if (self.age >= healed_at(self.level)) self.age = gone;
}

/// it goes back into the ground now, however long it stood; true: it did not yet
pub fn sinks(self: *Hill) bool {
    if (!self.live() or self.age >= sinks_at(self.level)) return false;
    self.age = sinks_at(self.level);
    return true;
}

/// a picture of it: the strip, and the tick in it
pub const Part = struct {
    move: Fx.Move,
    tick: u16,

    pub fn frame(self: Part, level: u2) *const Tables.Frame {
        const strip = Fx.strip(self.move, level, .right);
        return &Tables.frames[strip.first + Tables.frame_at(strip, self.tick)];
    }
};

/// the hill itself, null: it is not there yet, or no more
pub fn body(self: *const Hill) ?Part {
    if (!self.live()) return null;
    const age = self.age;
    if (age < opens_at) return null;
    if (age < heaves_at) {
        const length = Fx.ticks(.mouth, self.level, .right);
        return .{ .move = .mouth, .tick = (age - opens_at) * length / fills };
    }
    if (age < bursts_at) return .{ .move = .heave, .tick = age - heaves_at };
    if (age < stands_at) return .{ .move = .burst, .tick = age - bursts_at };
    if (age < sinks_at(self.level)) return self.stands();
    if (age < bones_at(self.level)) return .{ .move = .sink, .tick = age - sinks_at(self.level) };
    const lain = age - bones_at(self.level);
    if (lain < Fx.ticks(.bones, self.level, .right)) return .{ .move = .bones, .tick = lain };
    return null;
}

fn stands(self: *const Hill) Part {
    return switch (self.level) {
        2 => {
            if (self.age < settles_at) return .{ .move = .stand, .tick = 0 };
            const since = self.age - settles_at;
            const settling = since < Fx.ticks(.settle, 2, .right);
            return if (settling)
                .{ .move = .settle, .tick = since }
            else
                .{ .move = .settled, .tick = 0 };
        },
        3 => .{ .move = if (self.age < skulls_out_at) .stand else .bare, .tick = 0 },
        else => .{ .move = .stand, .tick = 0 },
    };
}

/// the boards about the second level's
pub fn boards(self: *const Hill) ?Part {
    if (self.level != 2 or !self.live() or self.age < boards_at) return null;
    const since = self.age - boards_at;
    if (since >= Fx.ticks(.planks, 2, .right)) return null;
    return .{ .move = .planks, .tick = since };
}

/// the bare ground under it: from the burst on, after it is gone it heals
pub fn torn(self: *const Hill) ?Part {
    if (!self.live() or self.age < bursts_at) return null;
    return .{ .move = .torn, .tick = self.age -| bones_at(self.level) };
}

fn healed_at(level: u2) u16 {
    return bones_at(level) + Fx.ticks(.torn, level, .right);
}

/// the cracks that run off from the blow
pub fn rifts(self: *const Hill) ?Part {
    if (!self.live()) return null;
    const since = self.age -| opens_at;
    if (self.age < opens_at or since >= Fx.ticks(.rifts, self.level, .right)) return null;
    return .{ .move = .rifts, .tick = since };
}

test "it is in the way from the burst till it is back in the ground, then only its bones lie" {
    const t = std.testing;
    for (1..4) |level| {
        var one: Hill = .{ .level = @intCast(level), .age = 0 };
        var blocked: usize = 0;
        for (0..2000) |_| {
            if (!one.live()) break;
            if (one.mound() != null) blocked += 1;
            if (one.age >= bursts_at and one.mound() == null) {
                if (one.body()) |part| try t.expectEqual(.bones, part.move);
            }
            one.step();
        }
        try t.expect(!one.live());
        const least = hill.stands[level - 1];
        try t.expect(blocked > least and blocked < least + 90);
    }
}
