//! the holes Mantis leaves in the air: each waits, is drawn shut, and strikes who stands in it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const Mobs = @import("../../../entity/Mobs.zig");

const Holes = @This();

pub const Fx = alien_pack.Tables.Of(.mantisfx);
const Frame = alien_pack.Tables.Frame;

/// more than ever stand open: three of a row, their crosswise ones, the great one
pub const most = 12;
/// ticks one stands open before it shuts by itself
pub const waits = 90;
/// ticks from the first of its shutting to the blow, and till nothing of it is seen
pub const slams_at = 4;
const frame_ticks = 2;

all: [most]Hole = @splat(.{}),
/// how many there have been: the older one has the smaller number
count: u32 = 0,

/// by the blow that cut it; slit and rift: the leap's own; x..: torn crosswise out of another
pub const Kind = enum { a, b, c, big, slit, rift, xa, xb, xc, xbig };
const Part = enum { in, round, warn, g1, g2, g3, shut, g1shut, g2shut, g3shut };

pub const Hole = struct {
    live: bool = false,
    kind: Kind = .a,
    level: u2 = 1,
    flip: bool = false,
    /// the ground under it
    at: @Vector(2, i32) = .{ 0, 0 },
    number: u32 = 0,
    age: u16 = 0,
    /// ticks till it shuts, null: it stays open until it is told
    closes: ?u16 = null,
    /// ticks since it began to
    shutting: ?u16 = null,
    /// ticks since it runs into another one, it strikes nobody
    melting: ?u16 = null,
    /// 0 as it was cut, else the stage it has grown to
    swell: u2 = 0,
    /// it draws in who is near
    drags: bool = false,
    /// somebody searched for him in it
    searched: bool = false,
    /// ticks his own shape has stood in it, null: it does not
    shape: ?u16 = null,
    /// the one that takes what it throws, by its number
    next: ?u32 = null,
    /// a second one tears out of its seam
    crosswise: bool = false,
    harm: u16 = 0,
    great: bool = false,
    held: Mobs.Set = .empty,

    pub fn open(self: *const Hole) bool {
        return self.live and self.shutting == null and self.melting == null;
    }

    /// one a blow of his cut, not his leap and not another one's seam
    pub fn own(self: *const Hole) bool {
        return switch (self.kind) {
            .a, .b, .c, .big => true,
            .slit, .rift, .xa, .xb, .xc, .xbig => false,
        };
    }

    /// a tick older; true: it slams now
    pub fn step(self: *Hole) bool {
        self.age +|= 1;
        if (self.shape) |*ticks| ticks.* += 1;
        if (self.melting) |*ticks| {
            ticks.* += 1;
            if (ticks.* >= melts_for) self.live = false;
            return false;
        }
        if (self.shutting) |*ticks| {
            ticks.* += 1;
            if (self.frame() == null) self.live = false;
            return ticks.* == slams_at;
        }
        const left = &(self.closes orelse return false);
        left.* -|= 1;
        self.closes = left.*;
        if (left.* == 0) self.shutting = 0;
        return false;
    }

    /// px half of it is along the ground
    pub fn half(self: *const Hole) i32 {
        const long = ([_]f32{ 10, 12, 16 })[self.level - 1];
        const share: f32 = switch (self.kind) {
            .a, .b => 0.62,
            .c => 0.4,
            .big, .rift => 0.9,
            .slit => 0.4,
            .xa, .xb, .xc => 0.85,
            .xbig => 1.7,
        };
        const searched: f32 = if (self.shape != null) 9 else 0;
        return @intFromFloat(@round(long * share + searched));
    }

    /// what of it is seen now, null: nothing any more
    pub fn frame(self: *const Hole) ?*const Frame {
        if (self.melting) |ticks| return self.at_frame(.in, (melts_for -| ticks) / 4);
        if (self.shutting) |ticks| {
            const at = ticks / frame_ticks;
            const swollen: Part = switch (self.swell) {
                0 => .shut,
                1 => .g1shut,
                2 => .g2shut,
                3 => .g3shut,
            };
            return self.at_frame(if (at < 2) swollen else .shut, at);
        }
        const at = self.age / frame_ticks;
        const opening = self.strip(.in).count;
        if (at < opening) return self.at_frame(.in, at);
        const round: Part = switch (self.swell) {
            0 => {
                const left = self.closes orelse return self.at_frame(.round, at % rounds);
                const last = left / frame_ticks;
                if (last < warns and self.strip(.warn).count > 0) {
                    return self.at_frame(.warn, warns - 1 - last);
                }
                // the crosswise ones only open and shut
                if (self.strip(.round).count == 0) return self.at_frame(.in, opening - 1);
                return self.at_frame(.round, at % rounds);
            },
            1 => .g1,
            2 => .g2,
            3 => .g3,
        };
        return self.at_frame(round, at % warns);
    }

    fn strip(self: *const Hole, part: Part) @import("form_pack").Strip {
        const move = strips.get(self.kind).get(part) orelse return .{ .first = 0, .count = 0 };
        return Fx.strip(move, self.level, .right);
    }

    fn at_frame(self: *const Hole, part: Part, at: usize) ?*const Frame {
        const own_strip = self.strip(part);
        if (at >= own_strip.count) return null;
        return &alien_pack.Tables.frames[own_strip.first + at];
    }
};
const melts_for = 8;
// frames of its round as it waits, and of the white rim before it shuts
const rounds = 16;
const warns = 8;

const strips = blk: {
    @setEvalBranchQuota(200_000);
    var out: std.EnumArray(Kind, std.EnumArray(Part, ?Fx.Move)) = .initFill(.initFill(null));
    for (std.enums.values(Kind)) |kind| for (std.enums.values(Part)) |part| {
        const end = if (part == .round) "" else "_" ++ @tagName(part);
        const name = @tagName(kind) ++ end;
        if (std.meta.stringToEnum(Fx.Move, name)) |move| out.getPtr(kind).set(part, move);
    };
    break :blk out;
};

/// a new one takes a free place, else the oldest one's
pub fn cut(self: *Holes, hole: Hole) *Hole {
    var place = &self.all[0];
    for (&self.all) |*one| {
        if (!one.live) {
            place = one;
            break;
        }
        if (one.number < place.number) place = one;
    }
    self.count += 1;
    place.* = hole;
    place.live = true;
    place.number = self.count;
    return place;
}

/// the open ones of his blows, the last laid first
pub fn row(self: *Holes, out: *[most]*Hole) []*Hole {
    var n: usize = 0;
    for (&self.all) |*one| {
        if (!one.open() or !one.own()) continue;
        out[n] = one;
        n += 1;
    }
    std.mem.sort(*Hole, out[0..n], {}, struct {
        fn younger(_: void, a: *Hole, b: *Hole) bool {
            return a.number > b.number;
        }
    }.younger);
    return out[0..n];
}

pub fn numbered(self: *Holes, number: u32) ?*Hole {
    for (&self.all) |*one| if (one.live and one.number == number) return one;
    return null;
}

/// who stands in it, or `more` px beside it
pub fn stands_in(hole: *const Hole, mobs: *const Mobs, i: usize, more: i32) bool {
    if (!mobs.alive(i)) return false;
    return spans(hole, mobs.feet(i), @divTrunc(mobs.body_of(i)[2], 2) + more);
}

/// a thing a tile wide on `ground`, px, stands in it as it shuts
pub fn reaches(hole: *const Hole, ground: [2]f32) bool {
    return spans(hole, fixed.from_floats(ground), 8 + 5);
}

fn spans(hole: *const Hole, feet: @Vector(2, i32), more: i32) bool {
    const off = fixed.px(feet - hole.at);
    return @abs(off[0]) <= hole.half() + more and @abs(off[1]) <= deep;
}
/// px up and down the ground
const deep = 9;

test "a hole waits, warns, slams once and is gone; every tick of it has a picture" {
    const t = std.testing;
    for (std.enums.values(Kind)) |kind| for (1..alien_pack.levels + 1) |worn| {
        const level: u2 = @intCast(worn);
        var hole: Hole = .{ .live = true, .kind = kind, .level = level, .closes = 40 };
        if (hole.strip(.shut).count == 0) continue;
        var slams: usize = 0;
        for (0..80) |_| {
            if (!hole.live) break;
            try t.expect(hole.frame() != null);
            slams += @intFromBool(hole.step());
        }
        try t.expectEqual(1, slams);
        try t.expect(!hole.live);
    };
}

test "a hole grown by a stage has its pictures, up to the stage of its level" {
    const t = std.testing;
    for ([_]Kind{ .a, .b, .c }) |kind| for (1..alien_pack.levels + 1) |worn| {
        const level: u2 = @intCast(worn);
        if (kind == .c and level == 1) continue;
        for (1..worn + 1) |stage| {
            var hole: Hole = .{
                .live = true,
                .kind = kind,
                .level = level,
                .swell = @intCast(stage),
            };
            for (0..60) |_| {
                try t.expect(hole.frame() != null);
                _ = hole.step();
            }
            hole.closes = 1;
            while (hole.live) _ = hole.step();
        }
    };
}

test "the last laid is the first of the row; a full list drops its oldest" {
    const t = std.testing;
    var holes: Holes = .{};
    for (0..most + 2) |_| _ = holes.cut(.{});
    var room: [most]*Hole = undefined;
    const laid = holes.row(&room);
    try t.expectEqual(most, laid.len);
    try t.expectEqual(most + 2, laid[0].number);
    try t.expectEqual(3, laid[laid.len - 1].number);
}
