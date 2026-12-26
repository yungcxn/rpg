//! what a shot, a cut or the coin has left in the world lately, for the drawing: what, where, when

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const entity_mob = @import("../../../entity/mob.zig");
const pistol_fire = @import("../../../art/form/pirate/pistol/pistol_fire.zig");
const mark = @import("../../../art/form/pirate/pistol/mark.zig");
const bullet_bite = @import("../../../art/form/pirate/pistol/bullet_bite.zig");
const scar = @import("../../../art/form/pirate/pistol/scar.zig");
const cut_spray = @import("../../../art/form/pirate/pistol/cut_spray.zig");
const split = @import("../../../art/form/pirate/pistol/split.zig");
const coin = @import("../../../art/form/pirate/pistol/coin.zig");
const flip = @import("../../../art/form/pirate/pistol/flip.zig");
const grave = @import("../../../art/form/pirate/pistol/grave.zig");
const plates = @import("../../../art/form/pirate/pistol/plates.zig");
const quarters = @import("../../../art/form/pirate/pistol/quarters.zig");
const cloak = @import("../../../art/form/pirate/pistol/cloak.zig");
const gust = @import("../../../art/form/pirate/pistol/gust.zig");
const Stuck = @import("../../../art/form/pirate/pistol/Stuck.zig");

const Litter = @This();

const most = 128;
const frame_ticks = 2;
// bones off his palm, a coin struck at its top: whichever takes longer
const dropped_life = 64;

/// what it is, with what only this kind has
pub const What = union(enum) {
    /// fire, smoke, embers and light out of a barrel; `at` and `up` are its mouth
    bark: struct {
        /// the barrel's on the screen, 0 right, 90 down
        degrees: f32,
        /// a light 1, the third 1.15, under the skull up to 1.35
        size: f32 = 1,
        left: bool = false,
    },
    /// the ball's flash, from the mouth to `to` over the ground there
    bolt: struct {
        to: [2]f32,
        to_up: f32,
        /// strip frames to the foe: a light 3, a heavy 2
        takes: u8 = 3,
        size: f32 = 1,
        /// px to each side out of the coat: 2, under the skull 2.4; null: his own pistol's
        half: ?f32 = null,
    },
    /// a ball of the heavy goes in; `marked`: he wore the whole x
    bite: struct { marked: bool },
    /// where a ball ended in the turf, or the lead beside a foe under the skull
    scar: scar.Torn,
    /// sparks as part 1 or 2 of an x goes in, `mark.bites_after` strip frames after its blow
    part: u2,
    /// what a cut throws off a foe
    spray,
    /// the x tears open
    split: struct { big: bool },
    /// coins out of an open x, so many
    pay: u8,
    /// the ground gives in along the x: all of it, its loot too
    grave,
    /// a small foe its ball killed: dark for a moment, then apart along the x or into the grave
    broken: struct { mob: entity_mob.Kind, dir: SheetStrip.Dir, sinks: bool = false },
    /// off the banger, so many; `look` the way of the shot
    plates: u2,
    /// an empty pistol thrown away; `at` his feet, `look` the way of that arm
    thrown: struct { hand: u1, beat: u16 },
    /// the coin leaves without deciding: bones, or struck; `look` his, or that of the blow
    dropped: flip.Drop,
    gold: flip.Gold,
    /// the wind before the coin; `at` his feet
    gust,
    /// clods off the foot of his blade
    earth: Stuck.Moment,

    // strip frames until the last px of its drawing is gone
    fn lasts(what: What) u32 {
        return switch (what) {
            .bark => @max(pistol_fire.flame_life, pistol_fire.smoke_life, pistol_fire.embers_life),
            .bolt => |bolt| bolt.takes + 3,
            .bite => @max(bullet_bite.flash_life, bullet_bite.sparks_life),
            .scar => scar.earth_life,
            .part => mark.sparks_life,
            .spray => cut_spray.life,
            .split => split.life,
            .pay => coin.pay_life,
            .grave => grave.throws_after + @max(grave.loot_life, grave.earth_life),
            .broken => |foe| if (foe.sinks)
                quarters.sinks_after + quarters.sink_life
            else
                quarters.whole_for + quarters.life,
            .plates => plates.life,
            .thrown => cloak.thrown_life,
            .dropped => dropped_life,
            .gold => flip.gold_life,
            .gust => gust.life,
            .earth => Stuck.earth_life,
        };
    }
};

pub const Mark = struct {
    what: What,
    /// the ground under it, field px as `feet_middle` is, and px over that
    at: [2]f32,
    up: f32 = 0,
    /// the way of the shot or the cut
    look: SheetStrip.Dir = .right,
    level: u2 = 1,
    /// `leave` sets it: no two look alike
    seed: u32 = 0,
};

// the ticks each begins and is over: a walk over the list reads these alone
begins: [most]u32 = @splat(0),
ends: [most]u32 = @splat(0),
list: [most]Mark = @splat(.{ .what = .gust, .at = .{ 0, 0 } }),
count: u32 = 0,

/// `what` begins `wait` ticks from `now`; full: the one over next goes, never a grave nor a mark of
/// this very tick
pub fn leave(marks: *Litter, now: u32, wait: u32, left: Mark) void {
    var slot: usize = 0;
    var least: u32 = std.math.maxInt(u32);
    for (&marks.ends, 0..) |*at, i| {
        const ends = at.*;
        if (ends <= now) {
            slot = i;
            break;
        }
        if (ends < least and marks.begins[i] < now and marks.list[i].what != .grave) {
            least = ends;
            slot = i;
        }
    }
    marks.list[slot] = left;
    marks.list[slot].seed = marks.count;
    marks.begins[slot] = now + wait;
    marks.ends[slot] = now + wait + left.what.lasts() * frame_ticks;
    marks.count +%= 1;
}

/// strip frames mark i is old, null: not yet or no more
pub fn age(marks: *const Litter, i: usize, tick: u32) ?u32 {
    if (tick < marks.begins[i] or tick >= marks.ends[i]) return null;
    return (tick - marks.begins[i]) / frame_ticks;
}

/// all of them are over now
pub fn end(marks: *Litter, now: u32) void {
    for (&marks.ends) |*ends| ends.* = @min(ends.*, now);
}

pub fn any(marks: *const Litter, tick: u32) bool {
    for (&marks.ends) |*ends| if (tick < ends.*) return true;
    return false;
}

test "marks: each waits, lives its time, and a full list gives up the one over next" {
    const t = std.testing;
    var marks: Litter = .{};
    try t.expect(!marks.any(0));
    marks.leave(100, 6, .{ .what = .grave, .at = .{ 0, 0 } });
    try t.expectEqual(null, marks.age(0, 105));
    try t.expectEqual(0, marks.age(0, 106));
    const over = 106 + marks.list[0].what.lasts() * frame_ticks;
    try t.expect(marks.any(over - 1) and !marks.any(over));
    for (1..most) |_| marks.leave(100, 0, .{ .what = .{ .pay = 4 }, .at = .{ 0, 0 } });
    marks.ends[0] = 102;
    marks.leave(101, 0, .{ .what = .spray, .at = .{ 0, 0 } });
    try t.expect(marks.list[0].what == .grave and marks.list[1].what == .spray);
    // over sooner than all others, but it has only just begun
    marks.leave(101, 0, .{ .what = .gust, .at = .{ 0, 0 } });
    try t.expect(marks.list[1].what == .spray and marks.list[2].what == .gust);
}

test "marks: a coin that falls from its top is gone before its mark is" {
    const t = std.testing;
    const Counted = struct {
        px: *u32,
        pub fn put(self: @This(), _: f64, _: f64, _: @import("palette").Color) void {
            self.px.* += 1;
        }
        pub fn in_light(self: @This(), _: []const @import("palette").Color) @This() {
            return self;
        }
    };
    for ([2]flip.Drop{ .bones, .struck }, [2]f64{ 24, 54 }) |how, up| {
        const toss = flip.dropped(.{ .at = .{ 0, 0 }, .up = up }, how, .{ 1, 0 }, 0);
        var early: u32 = 0;
        coin.toss(Counted{ .px = &early }, &toss, .flying, 0);
        try t.expect(early > 0);
        var late: u32 = 0;
        for (dropped_life..dropped_life + 60) |old| {
            coin.toss(Counted{ .px = &late }, &toss, .flying, @intCast(old));
            coin.toss(Counted{ .px = &late }, &toss, .lying, @intCast(old));
        }
        try t.expectEqual(0, late);
    }
}
