//! what flies off Mantis and out of the ground: husk, teeth, glass, torn grass, and what rises

const std = @import("std");
const trig = @import("engine:trig.zig");
const Holes = @import("Holes.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const game_fx_particle = @import("../../../fx/particle.zig");

const Chips = @This();
const Fx = Holes.Fx;

pub const most = 72;
all: [most]Chip = @splat(.{}),
next: u8 = 0,

pub const Kind = enum { husk, tooth, glass, ripple, mote, blade, clod, bit };

const Chip = struct {
    kind: Kind = .clod,
    /// px on the ground, and off it
    at: [2]f32 = .{ 0, 0 },
    up: f32 = 0,
    way: [2]f32 = .{ 0, 0 },
    climbs: f32 = 0,
    /// px a tick it falls faster by
    weighs: f32 = 0.04,
    age: u16 = 0,
    /// ticks it is there, 0: it is not
    life: u16 = 0,
    lies: bool = false,
    /// no two alike
    seed: u8 = 0,
    level: u2 = 1,

    pub fn live(self: *const Chip) bool {
        return self.age < self.life;
    }

    fn step(self: *Chip) void {
        if (!self.live()) return;
        self.age += 1;
        if (self.lies) return;
        for (&self.at, &self.way) |*px, *way| {
            px.* += way.*;
            way.* *= 0.975;
        }
        self.up += self.climbs;
        self.climbs -= self.weighs;
        if (self.up > 0 or self.weighs <= 0) return;
        self.up = 0;
        self.lies = true;
        self.life = @min(self.life, self.age + lies_for);
    }

    pub fn frame(self: *const Chip) ?*const alien_pack.Tables.Frame {
        if (!self.live()) return null;
        const strip = Fx.strip(strip_of(self.kind), self.level, .right);
        if (strip.count == 0) return null;
        const at = @min(self.picture(), strip.count - 1);
        return &alien_pack.Tables.frames[strip.first + at];
    }

    fn picture(self: *const Chip) usize {
        const frames = self.age / 2;
        const gone = @as(f32, @floatFromInt(self.age)) / @as(f32, @floatFromInt(self.life));
        const turned = @as(f32, @floatFromInt(self.seed)) +
            if (self.lies) 0 else @as(f32, @floatFromInt(frames));
        return switch (self.kind) {
            // eight ways it lies, smaller in its later half
            .husk => way_of(turned * 0.3, 2) + if (gone > 0.5) @as(usize, turns) else 0,
            .glass => way_of(turned * 0.22, 1) + if (gone > 0.5) @as(usize, turns) else 0,
            .tooth => if (gone > 0.8) 4 else (frames / 3 + self.seed) % 4,
            .ripple, .mote => @intFromFloat(gone * 13),
            .blade => way_of(@floatCast(trig.atan2(self.climbs, self.way[0])), 2),
            .bit => (frames / 3) % 2,
            .clod => 0,
        };
    }
};
const lies_for = 28;
const turns = 8;

// the picture of a thing turned by `radians`, `halves` of a half circle drawn
fn way_of(radians: f32, halves: f32) usize {
    const share = radians / (std.math.pi * halves);
    return @intFromFloat(@mod(@round((share - @floor(share)) * turns), turns));
}

fn strip_of(kind: Kind) Fx.Move {
    return switch (kind) {
        inline else => |own| @field(Fx.Move, "c_" ++ @tagName(own)),
    };
}

/// what breaks off his blades at a level
pub fn shed(level: u2) Kind {
    return switch (level) {
        0, 1 => .husk,
        2 => .tooth,
        3 => .glass,
    };
}

pub fn add(self: *Chips, chip: Chip) void {
    self.all[self.next] = chip;
    self.next = (self.next + 1) % most;
}

pub fn step(self: *Chips) void {
    for (&self.all) |*chip| chip.step();
}

/// where and how hard a handful flies
pub const Spray = struct {
    kind: Kind,
    level: u2,
    at: [2]f32,
    up: f32,
    n: usize,
    /// px a tick
    power: f32,
    /// degrees on the picture: 0 to the right, 90 up; how far apart the outer two fly
    way: f32 = 90,
    wide: f32 = 360,
    lifts: f32 = 0.7,
    life: u16 = 52,
};

pub fn spray(self: *Chips, parts: *game_fx_particle.Pool, how: Spray) void {
    for (0..how.n) |nth| {
        const last: f32 = @floatFromInt(@max(1, how.n - 1));
        const share = @as(f32, @floatFromInt(nth)) / last - 0.5;
        const degrees = how.way + share * how.wide + parts.range(-8, 8);
        const angle = degrees * std.math.pi / 180.0;
        const power = how.power * parts.range(0.6, 1.2);
        const across: f32 = @floatCast(trig.cos(angle));
        const rises: f32 = @floatCast(trig.sin(angle));
        self.add(.{
            .kind = how.kind,
            .level = how.level,
            .at = .{ how.at[0] + across * 3, how.at[1] + parts.range(-1, 1) },
            .up = @max(1, how.up + rises * 3),
            .way = .{ across * power, parts.range(-0.15, 0.15) },
            .climbs = how.lifts * parts.range(0.4, 1.2) + rises * power * 0.5,
            .life = @intFromFloat(@as(f32, @floatFromInt(how.life)) * parts.range(0.8, 1.2)),
            .seed = @truncate(parts.rand()),
        });
    }
}

/// turf torn up at `at`
pub fn turf(
    self: *Chips,
    parts: *game_fx_particle.Pool,
    level: u2,
    at: [2]f32,
    n: usize,
    power: f32,
) void {
    for (0..n) |nth| self.spray(parts, .{
        .kind = if (nth % 3 == 0) .clod else .blade,
        .level = level,
        .at = at,
        .up = 1,
        .n = 1,
        .power = power,
        .way = (if (nth % 2 == 0) @as(f32, 0) else 180) + parts.range(-40, 40),
        .wide = 0,
        .lifts = 0.8,
        .life = 60,
    });
}

test "a chip flies, falls, lies a moment and is gone; each has a picture all the while" {
    const t = std.testing;
    for (std.enums.values(Kind)) |kind| {
        const level: u2 = switch (kind) {
            .husk, .blade, .clod, .bit => 1,
            .tooth, .ripple => 2,
            .glass, .mote => 3,
        };
        var chips: Chips = .{};
        chips.add(.{
            .kind = kind,
            .level = level,
            .up = 9,
            .way = .{ -1, 0 },
            .climbs = 0.5,
            .life = 200,
        });
        const own = &chips.all[0];
        for (0..200) |_| {
            if (!own.live()) break;
            try t.expect(own.frame() != null);
            chips.step();
        }
        try t.expect(own.lies and own.age < 100);
    }
}
