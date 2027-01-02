//! the Shard: loose scales that learn a mob's shape and strike with it, more of them held a level

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const alien_shard_numbers = @import("../../../art/form/alien/shard_numbers.zig");
const Facing = @import("form_pack").Facing;
const acts = @import("../wolf/acts.zig");
pub const shapes = @import("shard/shapes.zig");

pub const Shape = shapes.Shape;
pub const sheet: alien_pack.Sheet = .shard;
pub const Strips = alien_pack.Tables.Of(sheet);

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 3,
    .own_chains = true,
    .own_swings = true,
    // his strip says how many px a tick of it he goes
    .roll = .{ .ticks = dash_ticks, .speed = fixed.one, .stamina = 4 },
    .keys = .{
        .light = .{ .tap = .light1, .hold = learns, .hold_least = learn_ticks },
        .heavy = .{ .tap = .heavy, .hold = calls, .hold_least = call_ticks[0], .let_go = all },
    },
};

/// light held on a mob: the scales run over it and come off as its shape
pub const learns: combat.Move = .arm_light1;
/// heavy held: he draws up all he holds; let go, they fall one after another
pub const calls: combat.Move = .arm_heavy1;
pub const all: combat.Move = .arm_heavy2;

pub const Act = enum { first, second, third, learns, heavy, calls, all };
pub const act_of = acts.Of(Act, .init(.{
    .first = .light1,
    .second = .light2,
    .third = .light3,
    .learns = learns,
    .heavy = .heavy,
    .calls = calls,
    .all = all,
})).act;

/// he may act again; the rest of the strip plays out as long as he stands
pub const dash_ticks = 34;
pub const learn_ticks = Strips.ticks(.learn, 1, .right);
/// ticks into learning the metal has reached him, has covered him, its plates lie again and it
/// slips off him, is gone from him, begins to be a shape in the hand, is one
pub const learn = struct {
    pub const runs = 6;
    pub const covered = 24;
    pub const rises = covered;
    pub const slides = 28;
    pub const slid = 52;
    pub const comes = 46;
    pub const held = 56;
};
const call_ticks = blk: {
    var out: [alien_pack.levels]u16 = undefined;
    for (&out, 1..) |*ticks, level| ticks.* = Strips.ticks(.call, level, .right);
    break :blk out;
};
/// the most shapes he holds
pub const most = alien_pack.levels;

/// what he keeps from move to move, through a swap and the change back
pub const Carried = struct {
    /// the newest first, that one is in his hand
    known: [most]Shape = @splat(.crab),
    count: u2 = 0,
    /// ticks, for what swims round him; never begins anew
    free: u16 = 0,
    /// ticks, for his breath and his light; at 0 as each deed begins
    baked: u16 = 0,
    /// what he holds is out of his hand: he has his claws
    out: bool = false,
    /// a small foe stands where a claw of it closes
    small_near: bool = false,
    /// a foe stands before him to learn from
    teacher: bool = false,
    /// subpixels a tick along the way he looks that what he is in carries him
    drives: ?i32 = null,
    /// where a deed of parts is
    part: Part = .{},

    pub fn step(self: *Carried, deeds: bool) void {
        self.free = (self.free + 1) % clock_round;
        self.baked = if (deeds) 0 else (self.baked + 1) % clock_round;
    }

    /// what he strikes with now: null, his own
    pub fn newest(self: *const Carried) ?Shape {
        return if (self.count == 0 or self.out) null else self.known[0];
    }

    /// it is in his hand from now on, a `holds` and first drops the oldest
    pub fn takes(self: *Carried, shape: Shape, holds: u2) void {
        var place: usize = self.count;
        for (self.known[0..self.count], 0..) |own, i| if (own == shape) {
            place = i;
        };
        if (place == self.count) {
            self.count = @min(self.count +| 1, holds);
            place = self.count - 1;
        }
        while (place > 0) : (place -= 1) self.known[place] = self.known[place - 1];
        self.known[0] = shape;
    }
};
/// the strip of a deed of parts that runs, set by its file under system/weapon/Shard/
pub const Part = struct {
    nth: u8 = 0,
    tick: u16 = 0,
    /// heavy pressed again is for it, `pressed` until it has seen that
    asks: bool = false,
    pressed: bool = false,
    /// he may roll out of it
    breaks: bool = false,
};
/// every loop of his sheets divides it
const clock_round = 480;

/// what he plays: a deed, how long it has run, the shape it is done with
pub const Now = struct {
    deed: *const shapes.Deed,
    since: u32,
    shape: ?Shape,
    /// the how manieth of all he holds
    nth: u2 = 0,
    /// the strip that runs, with its blows, and the tick of it
    part: *const shapes.Deed,
    tick: u32,

    /// it is over, he only stands
    pub fn rests(self: *const Now) bool {
        return self.deed.parts.len > 0 and self.since >= self.deed.lasts;
    }
};

fn now_of(own: *const Carried, deed: *const shapes.Deed, since: u32, shape: ?Shape) Now {
    const open = deed.parts.len > 0;
    return .{
        .deed = deed,
        .since = since,
        .shape = shape,
        .part = if (open) &deed.parts[own.part.nth] else deed,
        .tick = if (open) own.part.tick else deed.at(since),
    };
}

/// the deed that runs at tick `ticks`, null: he learns or calls
pub fn now(own: *const Carried, move: combat.Move, ticks: u32, facing: Facing) ?Now {
    const act = act_of(move) orelse return null;
    const shape = own.newest();
    const row = shapes.row(shape);
    switch (act) {
        .first => {
            const grabs = if (own.small_near) row.grabs else null;
            return now_of(own, grabs orelse &row.lights[0], ticks, shape);
        },
        .second => return now_of(own, light(row, 1), ticks, shape),
        .third => return now_of(own, light(row, 2), ticks, shape),
        .heavy => return now_of(own, heavy_of(own), ticks, if (own.out) own.known[0] else shape),
        .all => {
            var left = ticks;
            const last = @max(own.count, 1) - 1;
            for (0..last) |nth| {
                const each = shapes.row(own.known[nth]).heavy;
                const until = ends_at(each, facing);
                if (left < until) {
                    var out = now_of(own, each, left, own.known[nth]);
                    out.nth = @intCast(nth);
                    return out;
                }
                left -= until;
            }
            const held = if (own.count == 0) null else own.known[last];
            var out = now_of(own, shapes.row(held).heavy, left, held);
            out.nth = @intCast(last);
            return out;
        },
        .learns, .calls => return null,
    }
}

// out of his hand it hears him still, or he has his own
fn heavy_of(own: *const Carried) *const shapes.Deed {
    if (!own.out or own.count == 0) return shapes.row(own.newest()).heavy;
    return shapes.row(own.known[0]).again orelse shapes.plain.heavy;
}

fn light(row: *const shapes.Row, nth: usize) *const shapes.Deed {
    return &row.lights[@min(nth, row.lights.len - 1)];
}

// in the row the next one comes before the last has come to rest
fn ends_at(deed: *const shapes.Deed, facing: Facing) u16 {
    if (deed.free_from()) |from| return from;
    const rests = 16;
    return @min(deed.ticks(facing), deed.last_blow(facing) + deed.waits + rests);
}

pub fn goes_into(own: *const Carried, held: combat.Move) bool {
    // with nobody there the press stays the cut it began as
    return held != learns or own.teacher;
}

/// the row of the class as what he holds makes it
pub fn fitted(
    spec: combat.Spec,
    own: *const Carried,
    move: combat.Move,
    gain: usize,
    facing: Facing,
) combat.Spec {
    const act = act_of(move) orelse return spec;
    const first = now(own, move, 0, facing) orelse return spec;
    const deed = first.deed;
    var out = spec;
    var total: u16 = deed.ticks(facing);
    var lands = deed.last_blow(facing);
    if (act == .all) {
        total = 0;
        for (own.known[0..own.count -| 1]) |shape| {
            total += ends_at(shapes.row(shape).heavy, facing);
        }
        const last = shapes.row(if (own.count == 0) null else own.known[own.count - 1]).heavy;
        lands = total + last.last_blow(facing);
        total += last.ticks(facing);
        lands += last.waits;
        if (last.free_from() != null) lands = total - shapes.comes_to_rest - frees_after;
    } else if (deed.free_from()) |from| {
        lands = from - frees_after;
    } else lands += deed.waits;
    out.damage = harm_at(deed, gain);
    out.recover = total - out.windup - out.active;
    out.chain_from = @min(lands + 14, total - 1);
    out.cancel_from = if (own.part.breaks) 0 else lands + frees_after;
    const row = shapes.row(first.shape);
    out.chain = switch (act) {
        .first => if (row.lights.len > 1) .light2 else .light1,
        .second => if (row.lights.len > 2) .light3 else .light1,
        .third, .heavy, .all, .learns, .calls => .light1,
    };
    return out;
}
// ticks after the last blow
const frees_after = 8;
const harm_more = 2;

/// what one blow of it takes
pub fn harm_at(deed: *const shapes.Deed, gain: usize) u16 {
    return deed.harm + harm_more * @as(u16, @intCast(gain));
}

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

// ticks into a press at which the key still held turns it into its held move
const held_at = 12;

const Swing = struct {
    windup: u16 = held_at,
    active: u16 = 1,
    /// `fitted` says how long it is
    recover: u16 = 30,
    motion: combat.Motion = .shoot,
    cast: combat.Cast = .none,
    damage: u16 = 0,
    poise: u8 = 1,
    knock: i32 = 0,
    stamina: u16 = 4,
    step: i32 = 0,
    chain: ?combat.Move = .light1,
    chain_heavy: combat.Move = .heavy,
    chain_from: u16 = held_at + 1,
    cancel_from: u16 = held_at + 1,
    niche: combat.Niche = .{},
};
const Moves = struct {
    light1: Swing,
    light2: Swing,
    light3: Swing,
    roll_attack: Swing,
    sprint_attack: Swing,
    arm_light1: Swing,
    heavy: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
};

fn table(comptime gain: usize) Moves {
    const first: Swing = .{ .damage = harm_at(&shapes.plain.lights[0], gain), .chain = .light2 };
    const hew: Swing = .{
        .damage = harm_at(shapes.plain.heavy, gain),
        .poise = 3,
        .stamina = 8,
        .knock = fixed.sub(1.5),
    };
    return .{
        .light1 = first,
        .roll_attack = first,
        .sprint_attack = first,
        .light2 = .{ .damage = harm_at(&shapes.plain.lights[1], gain), .chain = .light3 },
        .light3 = .{ .damage = harm_at(&shapes.plain.lights[2], gain), .recover = 31, .poise = 2 },
        .arm_light1 = .{
            .windup = 0,
            .recover = learn_ticks - 1,
            .cast = .own,
            .stamina = 0,
            .cancel_from = 1,
        },
        .heavy = hew,
        .arm_heavy1 = .{
            .windup = 0,
            .recover = call_ticks[gain] - 1,
            .cast = .own,
            .stamina = 0,
            .cancel_from = 1,
        },
        .arm_heavy2 = hew,
    };
}

/// the strips he himself has for what is no deed
pub const own_strips = blk: {
    var out: std.EnumArray(Own, alien_shard_numbers.Strip) = .initUndefined();
    for (std.enums.values(Own)) |each| {
        out.set(each, alien_shard_numbers.strip(sheet, @tagName(each)));
    }
    break :blk out;
};
pub const Own = enum { idle, walk, run, dodge, hurt, learn, call };
/// the same without the tail he was born with, for the one that grows him another
pub const tailless = blk: {
    var out: std.EnumArray(Own, ?alien_shard_numbers.Strip) = .initFill(null);
    for (std.enums.values(Own)) |each| {
        const name = @tagName(each) ++ "_imp";
        if (!alien_shard_numbers.has(.shardshape3, name)) continue;
        out.set(each, alien_shard_numbers.strip(.shardshape3, name));
    }
    break :blk out;
};

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// shortcut: stand-ins, until its own are picked (alien-shard-game)
pub const sounds: Sounds = .{ .swing = .swing, .hit = .thud };
pub const hit_sprays = Spray.none;

test {
    _ = shapes;
}

test "shard: a fourth drops the oldest, one he knows comes back into his hand" {
    const t = std.testing;
    var own: Carried = .{};
    for ([_]Shape{ .crab, .grazer, .ogre }) |shape| own.takes(shape, 3);
    try t.expectEqualSlices(Shape, &.{ .ogre, .grazer, .crab }, own.known[0..own.count]);
    own.takes(.crab, 3);
    try t.expectEqualSlices(Shape, &.{ .crab, .ogre, .grazer }, own.known[0..own.count]);
    own.takes(.suit, 3);
    try t.expectEqualSlices(Shape, &.{ .suit, .crab, .ogre }, own.known[0..own.count]);
    var first: Carried = .{};
    for ([_]Shape{ .crab, .grazer }) |shape| first.takes(shape, 1);
    try t.expectEqualSlices(Shape, &.{.grazer}, first.known[0..first.count]);
}

test "shard: heavy let go plays what he holds one after another to its end" {
    const t = std.testing;
    var own: Carried = .{};
    for ([_]Shape{ .crab, .grazer, .ogre }) |shape| own.takes(shape, 3);
    const spec = fitted(.{
        .windup = held_at,
        .active = 1,
        .recover = 0,
        .motion = .shoot,
    }, &own, all, 2, .right);
    var seen: [3]bool = @splat(false);
    for (0..spec.total()) |tick| {
        const played = now(&own, all, @intCast(tick), .right).?;
        try t.expect(played.since < played.deed.ticks(.right));
        try t.expectEqual(own.known[played.nth], played.shape.?);
        seen[played.nth] = true;
    }
    try t.expectEqual([_]bool{ true, true, true }, seen);
}
