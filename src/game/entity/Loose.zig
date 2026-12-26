//! the mobs' loose things: what they throw, what runs on along the ground and what lies there

// a thing moves by its step and is gone after its kind's life; what it does to whom it meets is
// its mob's (system/fight/mob/), how it looks too (view/mob/)
const std = @import("std");
const fixed = @import("engine:fixed.zig");
const entity_mob = @import("mob.zig");

const Loose = @This();

/// past it nothing more is thrown until a thing is gone
pub const max = 64;

pub const Kind = enum(u8) {
    // the ogre's: the stump he throws and its four splits, the tear that runs on from his club
    // and what it leaves, the hole that holds him
    stump,
    chip,
    tear,
    rift,
    hole,
    // the cobra's: the glob she spits and the pool it is once down, the skin and the bones that
    // come off her, the grass she pressed
    glob,
    pool,
    rag,
    bone,
    trail,
    // the suit's: the cloud out of his case
    cloud,
    // the demon's: the fire he throws, the turf it burns, what stays of it
    fire,
    blaze,
    scorch,
    // the berserker's: an arm he hacked off himself
    arm,
    // the sack man's: turf his cleaver laid open, a part of him, one of those he was sewn from
    furrow,
    limb,
    soul,
    // the headless man's: his head thrown, lying where it bit, hopping home, cut back at him, rid
    // of him; the ring a noise makes in the turf he hears it through
    head,
    head_lies,
    head_hops,
    head_sent,
    head_rid,
    noise,
    // the imps': their fire on its way to a mate, to the player, cut back at who threw it, a coal
    // that hops home; a tongue of their end
    passed,
    hurled,
    sent,
    coal,
    tongue,
    // the hellhound's: a head he shot off himself, in the air, hopping after you, about to snap, at
    // it, getting its breath, dead; the clock of a neck that lost one
    snout_flies,
    snout_hops,
    snout_squats,
    snout_snaps,
    snout_rests,
    snout_dead,
    neck,
    // the gunslinger's: a shot, one sent back at him; his hat, his eye and a gun at his end
    slug,
    slug_sent,
    hat,
    eye,
    iron,
    // the beekeeper's: his swarm after somebody, lost over the ground, on its way home, off for
    // good at his end; comb that broke off him, a piece of the hive as it bursts
    swarm,
    swarm_lost,
    swarm_home,
    swarm_gone,
    comb,
    wax,
    // the skeleton's: a part of him flung, on its way home over the ground, on its last leap, dust;
    // a lump of him at his end
    bone_flies,
    bone_creeps,
    bone_leaps,
    bone_dust,
    bone_bit,
    // the hag's: a piece she broke into, her veil, the candle out of her hand
    shard,
    veil,
    stub,
    // the cursed swordsman's: a cut in the turf, the black under his knees, what he leaves
    gash,
    gore,
    relic,
    // the mecha's: a cut in the turf, a piece of him, a blade of his come down again
    gouge,
    lump,
    fallen,
    // the cowboy's: his bike without him, on its way back, waiting, sent home, on its side for
    // good; a loop of rope on the turf, a tyre's mark, a part of him, his skull under his hat
    bike_runs,
    bike_comes,
    bike_waits,
    bike_sent,
    bike_lies,
    lasso,
    rut,
    ride_bit,
    skull_rolls,
    // the gargoyle's: a piece of an empty statue
    husk_bit,
};

/// each mob's own of them, so that its switch names no other's
pub const Ogre = enum { stump, chip, tear, rift, hole };
pub const Cobra = enum { glob, pool, rag, bone, trail };
pub const Suit = enum { cloud };
pub const Demon = enum { fire, blaze, scorch };
pub const Berserker = enum { arm };
pub const Sackman = enum { furrow, limb, soul };
pub const Headless = enum { head, head_lies, head_hops, head_sent, head_rid, noise };
pub const Imp = enum { passed, hurled, sent, coal, tongue };
pub const Hellhound = enum {
    snout_flies,
    snout_hops,
    snout_squats,
    snout_snaps,
    snout_rests,
    snout_dead,
    neck,
};

pub const Gunslinger = enum { slug, slug_sent, hat, eye, iron };
pub const Beekeeper = enum { swarm, swarm_lost, swarm_home, swarm_gone, comb, wax };
pub const Skeleton = enum { bone_flies, bone_creeps, bone_leaps, bone_dust, bone_bit };
pub const Hag = enum { shard, veil, stub };
pub const Cursed = enum { gash, gore, relic };
pub const Mecha = enum { gouge, lump, fallen };
pub const Cowboy = enum {
    bike_runs,
    bike_comes,
    bike_waits,
    bike_sent,
    bike_lies,
    lasso,
    rut,
    ride_bit,
    skull_rolls,
};

pub const Gargoyle = enum { husk_bit };

/// the thing as one of its mob's own
pub fn part(comptime kind: Kind) PartOf(kind) {
    return @field(PartOf(kind), @tagName(kind));
}

fn PartOf(comptime kind: Kind) type {
    const owners = .{
        Ogre,       Cobra,     Suit,     Demon, Berserker, Sackman, Headless, Imp,      Hellhound,
        Gunslinger, Beekeeper, Skeleton, Hag,   Cursed,    Mecha,   Cowboy,   Gargoyle,
    };
    for (owners) |Own| {
        if (@hasField(Own, @tagName(kind))) return Own;
    }
    @compileError("a loose thing of no mob: " ++ @tagName(kind));
}

/// ticks each is there
pub const life = std.EnumArray(Kind, u16).init(.{
    .stump = 17,
    .chip = 74,
    .tear = 15,
    .rift = 61,
    .hole = 300,
    .glob = 28,
    .pool = 1200,
    .rag = 124,
    .bone = 58,
    .trail = 64,
    .cloud = 600,
    .fire = 24,
    .blaze = 68,
    .scorch = 240,
    .arm = 800,
    .furrow = 420,
    .limb = 600,
    .soul = 150,
    .head = 40,
    .head_lies = 26,
    .head_hops = 26,
    .head_sent = 40,
    .head_rid = 800,
    .noise = 15,
    .passed = 26,
    .hurled = 26,
    .sent = 22,
    .coal = 44,
    .tongue = 26,
    .snout_flies = 20,
    .snout_hops = 8,
    .snout_squats = 18,
    .snout_snaps = 8,
    .snout_rests = 40,
    .snout_dead = 58,
    .neck = 144,
    .slug = 70,
    .slug_sent = 60,
    .hat = 800,
    .eye = 90,
    .iron = 800,
    .swarm = 260,
    .swarm_lost = 60,
    .swarm_home = 200,
    .swarm_gone = 110,
    .comb = 600,
    .wax = 800,
    .bone_flies = 16,
    .bone_creeps = 300,
    .bone_leaps = 12,
    .bone_dust = 400,
    .bone_bit = 240,
    .shard = 800,
    .veil = 500,
    .stub = 180,
    .gash = 420,
    .gore = 420,
    .relic = 800,
    .gouge = 420,
    .lump = 800,
    .fallen = 800,
    .bike_runs = 600,
    .bike_comes = 300,
    .bike_waits = 600,
    .bike_sent = 200,
    .bike_lies = 800,
    .lasso = 70,
    .rut = 72,
    .ride_bit = 800,
    .skull_rolls = 800,
    .husk_bit = 420,
});

/// whom a thing struck, once each: the mobs, then the player
pub const Struck = std.StaticBitSet(entity_mob.max + 1);
pub const player_bit = entity_mob.max;

n: u8 = 0,
kind: [max]Kind = @splat(.stump),
// the spot of ground it is over in subpixels, its step a tick
at: [max]@Vector(2, i32) = @splat(.{ 0, 0 }),
step: [max]@Vector(2, i32) = @splat(.{ 0, 0 }),
age: [max]u16 = @splat(0),
// the mob it is from: it never strikes that one
by: [max]u8 = @splat(0),
// which of its kind's looks
look: [max]u8 = @splat(0),
struck: [max]Struck = @splat(.empty),

/// what is thrown: all but its age
pub const Thrown = struct {
    kind: Kind,
    at: @Vector(2, i32),
    step: @Vector(2, i32) = .{ 0, 0 },
    by: usize,
    look: u8 = 0,
};

pub fn add(self: *Loose, thing: Thrown) void {
    if (self.n == max) return;
    const k = self.n;
    self.kind[k] = thing.kind;
    self.at[k] = thing.at;
    self.step[k] = thing.step;
    self.age[k] = 0;
    self.by[k] = @intCast(thing.by);
    self.look[k] = thing.look;
    self.struck[k] = .empty;
    self.n += 1;
}

/// thing `k` goes on as another kind, from where it is
pub fn become(self: *Loose, k: usize, kind: Kind) void {
    self.kind[k] = kind;
    self.step[k] = .{ 0, 0 };
    self.age[k] = 0;
    self.struck[k] = .empty;
}

/// thing `k` is gone, the last one takes its row
pub fn drop(self: *Loose, k: usize) void {
    self.n -= 1;
    const last = self.n;
    inline for (@typeInfo(Loose).@"struct".field_names) |field| {
        if (comptime std.mem.eql(u8, field, "n")) continue;
        @field(self, field)[k] = @field(self, field)[last];
    }
}

/// a tick of thing `k`: a step further, false once its life is over
pub fn fly(self: *Loose, k: usize) bool {
    self.at[k] += self.step[k];
    self.age[k] += 1;
    return self.age[k] < life.get(self.kind[k]);
}

/// the step that carries a thing of `kind` from `from` to `to` in its life
pub fn step_to(comptime kind: Kind, from: @Vector(2, i32), to: @Vector(2, i32)) @Vector(2, i32) {
    return @divTrunc(to - from, @as(@Vector(2, i32), @splat(comptime life.get(kind))));
}

/// the step a tick that is `way` in `ticks` of them
pub fn step_over(way: @Vector(2, i32), ticks: u16) @Vector(2, i32) {
    const wide: @Vector(2, i64) = way;
    const share: @Vector(2, i64) = @splat(shares[@min(ticks, most_shared)]);
    return @intCast((wide * share) >> @splat(share_bits));
}

const most_shared = 63;
const share_bits = 16;
// one over so many ticks, in 1 << share_bits
const shares = blk: {
    var out: [most_shared + 1]i64 = undefined;
    for (&out, 0..) |*share, ticks| share.* = (1 << share_bits) / @as(i64, @max(1, ticks));
    break :blk out;
};

test "a thing lives its kind's ticks and ends within a px of where it was thrown" {
    const t = std.testing;
    var loose: Loose = .{};
    const to = fixed.from_px(.{ 300, -170 });
    const step = step_to(.stump, .{ 0, 0 }, to);
    loose.add(.{ .kind = .stump, .at = .{ 0, 0 }, .step = step, .by = 0 });
    var ticks: u32 = 1;
    while (loose.fly(0)) ticks += 1;
    try t.expectEqual(life.get(.stump), ticks);
    try t.expect(fixed.within(loose.at[0], to, fixed.one));
}

test "a dropped thing's row goes to the last one whole, a full pool takes nothing more" {
    const t = std.testing;
    var loose: Loose = .{};
    for (0..max + 3) |k| loose.add(.{
        .kind = .rift,
        .at = @splat(@intCast(k)),
        .by = 1,
        .look = @intCast(k),
    });
    try t.expectEqual(max, loose.n);
    loose.struck[max - 1].set(player_bit);
    loose.drop(2);
    try t.expectEqual(max - 1, loose.n);
    try t.expectEqual(max - 1, loose.look[2]);
    try t.expect(loose.struck[2].isSet(player_bit));
}
