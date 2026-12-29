//! the load in the air: clods, bones, a skull, each on its own way, each strikes whom it meets

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const world_grid = @import("../../../world/grid.zig");
const entity_mob = @import("../../../entity/mob.zig");
const Scene = @import("../../Scene.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const fight_form_zombie_shovel = @import("../../../fight/form/zombie/shovel.zig");
const fight_hit = @import("../../fight/hit.zig");

lumps: [most]Lump = @splat(.{}),
next: u8 = 0,
/// how often a foe was struck since the last throw, and how often it may be
struck: [entity_mob.max]u8 = @splat(0),
struck_most: u8 = 1,

const Load = @This();
pub const most = 56;
pub const Fx = zombie_pack.Tables.Of(.spadefx);

/// px in the world, y down the ground, and off it
pub const Lump = struct {
    kind: Fx.Move = .clod0,
    level: u2 = 1,
    /// dug where no grass grows
    bare: bool = false,
    at: [3]f32 = .{ 0, 0, 0 },
    way: [3]f32 = .{ 0, 0, 0 },
    weighs: f32 = 0,
    /// ticks till it leaves the blade
    waits: u8 = 0,
    harm: u8 = 0,
    age: u16 = 0,
    /// ticks it has lain
    lain: u8 = gone,
    /// it goes into the ground where it falls, nothing of it stays
    sinks: bool = false,

    const gone = 255;
    const lies_for = 52;
    const flies = 0;
    const turns_every = 6;

    pub fn live(self: *const Lump) bool {
        return self.lain != gone;
    }

    pub fn shown(self: *const Lump) bool {
        if (!self.live() or self.waits > 0) return false;
        // what lies blinks before it goes
        return self.lain < lies_for / 2 or self.lain % 8 < 4;
    }

    /// quarter turns it has made, the other way round flying to the left
    pub fn quarter(self: *const Lump) u8 {
        const turned: u8 = @intCast(self.age / turns_every % 4);
        return if (self.way[0] < 0) (4 - turned) % 4 else turned;
    }
};

/// the n-th thing of a load `heap` high: earth, then bones in it, one skull on top; the last
/// level gives whole boards as well
pub fn what(heap: u2, level: u2, nth: usize) Fx.Move {
    if (heap >= 3 and nth == 0) return .skull;
    if (heap >= 2 and nth % 3 == 1) return ([_]Fx.Move{ .bone, .rib, .shin })[nth / 3 % 3];
    if (level == 3 and heap >= 2 and nth % 4 == 2) return .board;
    const clods = [_]Fx.Move{ .clod0, .clod1, .clod2, .clod3 };
    return clods[(nth + level) % clods.len];
}

pub fn harm_of(kind: Fx.Move) u8 {
    const harm = fight_form_zombie_shovel.toss_harm;
    return switch (stuff_of(kind)) {
        .skull => harm[2],
        .bone, .wood => harm[1],
        .earth => harm[0],
    };
}

const Stuff = enum { earth, wood, bone, skull };

fn stuff_of(kind: Fx.Move) Stuff {
    if (is_one_of(kind, &.{ .skull, .skulls1, .skulls2, .skulls3 })) return .skull;
    if (is_one_of(kind, &.{ .bone, .rib, .shin })) return .bone;
    return if (kind == .board) .wood else .earth;
}

fn is_one_of(kind: Fx.Move, kinds: []const Fx.Move) bool {
    return std.mem.indexOfScalar(Fx.Move, kinds, kind) != null;
}

/// -1 to 1, by what it is for
pub fn shaken(tick: u32, nth: usize, salt: u32) f32 {
    const roll = Rng.hash(tick +% @as(u32, @intCast(nth)) *% 977, salt);
    return @as(f32, @floatFromInt(roll >> 16)) / 32768 - 1;
}

/// a new throw: each foe may be struck by `struck_most` things of it
pub fn begins(self: *Load, struck_most: u8) void {
    for (&self.struck) |*count| count.* = 0;
    self.struck_most = struck_most;
}

pub fn add(self: *Load, lump: Lump) void {
    self.lumps[self.next] = lump;
    self.lumps[self.next].lain = Lump.flies;
    self.next = (self.next + 1) % most;
}

pub fn step(self: *Load, scene: Scene) void {
    for (&self.lumps) |*lump| {
        if (!lump.live()) continue;
        if (lump.waits > 0) {
            lump.waits -= 1;
            continue;
        }
        if (lump.lain > Lump.flies) {
            lump.lain += 1;
            if (lump.lain > Lump.lies_for) lump.lain = Lump.gone;
            continue;
        }
        self.flies(scene, lump);
    }
}

fn flies(self: *Load, scene: Scene, lump: *Lump) void {
    lump.age += 1;
    for (&lump.at, lump.way) |*axis, way| axis.* += way;
    lump.way[2] -= lump.weighs;
    const spot = fixed.from_floats(.{ lump.at[0], lump.at[1] });
    if (!lump.sinks) {
        const tile = world_grid.Tiles.first_solid_in(scene.solid, fixed.box_about(spot, @splat(2)));
        if (tile != null) return bursts(scene, lump);
        if (lump.harm > 0 and self.meets(scene, lump, spot)) return bursts(scene, lump);
    }
    if (lump.at[2] > 0 or lump.way[2] > 0) return;
    lump.at[2] = 0;
    if (lump.sinks) {
        scene.parts.burst(.clod, spot, 1, 2, 0.8, 0.8);
        lump.lain = Lump.gone;
        return;
    }
    if (lump.harm == fight_form_zombie_shovel.toss_harm[0] or scene.wetness.is_water(
        fixed.px(spot),
    )) {
        return bursts(scene, lump);
    }
    // a bone bounces once, then it lies
    const hard = -0.75;
    if (lump.way[2] < hard) {
        const keeps = 0.35;
        lump.way = .{ lump.way[0] * 0.5, lump.way[1] * 0.5, -lump.way[2] * keeps };
        return;
    }
    lump.lain = 1;
}

fn meets(self: *Load, scene: Scene, lump: *const Lump, spot: @Vector(2, i32)) bool {
    const mobs = scene.mobs;
    const as_high_as_a_pot = 12;
    if (lump.at[2] <= as_high_as_a_pot)
        fight_hit.hit_objects(scene, fixed.box_about(spot, .{ 6, 10 }), .flown);
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or self.struck[i] >= self.struck_most) continue;
        const body = mobs.body_of(i);
        const x: i32 = @intFromFloat(lump.at[0]);
        const off_feet = fixed.px(spot - mobs.feet(i));
        const over: i32 = @intFromFloat(lump.at[2]);
        const deep = 7;
        const past = 2;
        if (x < body[0] - past or x > body[0] + body[2] + past) continue;
        if (@abs(off_feet[1]) > deep or over > body[3] + past) continue;
        self.struck[i] += 1;
        const back: @Vector(2, f32) = .{ lump.way[0], lump.way[1] };
        const from = spot - fixed.from_floats(back * @as(@Vector(2, f32), @splat(8)));
        const poise: u8 = if (lump.harm > fight_form_zombie_shovel.toss_harm[1]) 1 else 0;
        _ = fight_hit.hit_mob(scene, i, .flown, lump.harm, poise, from, .thud);
        return true;
    }
    return false;
}

fn bursts(scene: Scene, lump: *Lump) void {
    const spot = fixed.from_floats(.{ lump.at[0], lump.at[1] + 1 });
    const kind: @TypeOf(scene.parts.kind[0]) = switch (stuff_of(lump.kind)) {
        .bone, .skull => .bone_chip,
        .earth, .wood => .clod,
    };
    scene.parts.burst(kind, spot, @max(1, lump.at[2]), 4, 0.9, 0.8);
    lump.lain = Lump.gone;
}

test "a load is earth, then bones in it, then one skull; boards the last level's alone" {
    const t = std.testing;
    for (0..12) |nth| {
        try t.expectEqual(5, harm_of(what(1, 1, nth)));
        try t.expect(what(3, 2, nth) != .board);
    }
    try t.expectEqual(.bone, what(2, 1, 1));
    try t.expectEqual(.skull, what(3, 1, 0));
    try t.expectEqual(.board, what(2, 3, 2));
}
