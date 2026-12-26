//! the gargoyle's statues in the land: whose each is, what breaks an empty one, what sleep mends

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const layout = @import("engine:shader/layout.zig");
const Loose = @import("../../entity/Loose.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Progress = @import("../../entity/Progress.zig");
const entity_mob = @import("../../entity/mob.zig");
const entity_mob_gargoyle = @import("../../entity/mob/gargoyle.zig");
const entity_object = @import("../../entity/object.zig");
const game_overworld = @import("../../overworld.zig");
const Scene = @import("../Scene.zig");
const Tiles = @import("../../world/grid.zig").Tiles;
const combat = @import("../../fight/combat.zig");
const fight_carry = @import("carry.zig");
const fight_hit = @import("hit.zig");

/// a statue is of the set whose gargoyle's home is so near
const set_reach = fixed.sub(12 * layout.tile_px);
// px over the bottom of its tile a statue's feet are
const feet_up = 2;
const chest = 14;

const built = game_overworld.built;

/// the statues of the land, by their object
pub const statues = blk: {
    @setEvalBranchQuota(100_000);
    var out: []const u8 = &.{};
    for (built.obj_kind, 0..) |kind, k| {
        if (kind == .statue) out = out ++ [_]u8{k};
    }
    break :blk out;
};

/// the spot of ground statue `k` stands on
pub fn feet_of(k: usize) @Vector(2, i32) {
    const corner: @Vector(2, i32) = built.obj_pos[k];
    const half = layout.tile_px / 2;
    return fixed.from_px(corner + @Vector(2, i32){ half, layout.tile_px - feet_up });
}

/// the gargoyle whose set statue `k` is of
pub fn owner_of(mobs: *const Mobs, k: usize) ?usize {
    return for (0..mobs.n) |i| {
        if (mobs.kind[i] == .gargoyle and is_his(mobs, i, k)) break i;
    } else null;
}

fn is_his(mobs: *const Mobs, i: usize, k: usize) bool {
    return fixed.within(feet_of(k), mobs.home_middle(i), set_reach);
}

// a statue of his that stands, the nearest to him but the one he came out of, that one if it is
// the last; by `roll` any of them, for one who is in none yet
pub fn next(scene: Scene, i: usize, roll: ?u32) ?usize {
    const mobs = scene.mobs;
    const from = mobs.feet(i);
    const left = entity_mob_gargoyle.statue_of(mobs, i);
    var best: ?usize = null;
    var least: u64 = std.math.maxInt(u64);
    for (statues) |k| {
        if (scene.progress.gone.isSet(k) or !is_his(mobs, i, k)) continue;
        const last: u64 = if (k == left) std.math.maxInt(u64) / 2 else 0;
        const away = fixed.squared(feet_of(k) - from);
        const far: u64 = if (roll) |any| Rng.hash(any, k) else @intCast(away);
        if (far +| last >= least) continue;
        least = far +| last;
        best = k;
    }
    return best;
}

pub fn stands(scene: Scene, i: usize) bool {
    return !scene.progress.gone.isSet(entity_mob_gargoyle.statue_of(scene.mobs, i));
}

/// a blow meets statue `k`: true once it is broken. with him in it it is stone all through
pub fn struck(scene: Scene, k: usize) bool {
    const mobs = scene.mobs;
    const owner = owner_of(mobs, k);
    if (owner) |i| if (has_him(mobs, i, k)) {
        mobs.shield[i].glint();
        rings(scene, i);
        return false;
    };
    breaks(scene, k, if (owner) |i| mobs.shield[i].cracks else 0);
    const i = owner orelse return true;
    if (!mobs.alive(i) or mobs.asleep(i)) return true;
    mobs.shield[i].crack();
    if (next(scene, i, null) == null) mobs.shield[i].heat();
    entity_mob_gargoyle.wakes(mobs, i);
    return true;
}

// what strikes nothing but the living: at arm's length its blow has a statue all the same
const spares_things = std.EnumSet(combat.Weapon).initMany(&.{
    .kittygun,   .ebur,    .thunder, .glove, .bats,  .shadow,
    .bloodslash, .saber,   .buster,  .punch, .staff, .fangs,
    .umbrella,   .thrower, .pipe,    .drill, .fork,
});
// ticks into it such a blow is there
const arrives = 8;
const arm_px = 16;
const arm_box = [2]i32{ 28, 28 };

/// every tick, the mobs' turns over: what the player does to the statues, what sleep mends
pub fn step(scene: Scene) void {
    restore(scene);
    const player = scene.player;
    if (player.mode != .attack or player.mode_ticks != arrives) return;
    if (!spares_things.contains(player.fighter())) return;
    const ahead = player.dir.way() * @as(@Vector(2, i32), @splat(arm_px));
    const at = player.feet_middle() + fixed.from_px(ahead);
    const box = fixed.box_about(at, arm_box);
    for (statues) |k| {
        if (scene.progress.gone.isSet(k)) continue;
        if (fixed.overlaps(box, fight_hit.object_box(built.obj_pos[k]))) _ = struck(scene, k);
    }
}

// his eyes open now and then, two short looks
const looks_every = 150;
const look_ticks = 9;
const look_gap = 12;

/// ticks since his eyes opened in statue `k`; null: shut
pub fn looks_out(tick: u32, k: usize) ?u32 {
    const at = (tick + 53 * @as(u32, @intCast(k))) % looks_every;
    return if (at < 2 * look_gap and at % look_gap < look_ticks) at % look_gap else null;
}

pub fn has_him(mobs: *const Mobs, i: usize, k: usize) bool {
    return entity_mob_gargoyle.in_stone(mobs, i) and
        entity_mob_gargoyle.statue_of(mobs, i) == k;
}

const ringing = [_]recipe.Id{ .gargoyle_rings, .gargoyle_rings_b };

/// a blow on the stone he is in: it does nothing but call him out
pub fn rings(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (!entity_mob_gargoyle.in_stone(mobs, i)) return;
    if (entity_mob_gargoyle.phase_of(mobs, i) == .stone) {
        scene.parts.burst(.spark, mobs.feet(i), chest, 6, 1.9, 1);
        scene.parts.burst(.chalk, mobs.feet(i), chest, 4, 1.2, 0.8);
        scene.hit_cue(.clink, scene.kit().hit.get(.rock), scene.pan_at(mobs.feet(i)[0]));
        const ring = ringing[scene.tick % ringing.len];
        scene.play_from(ring, mobs.feet(i), scene.wander(5));
    }
    entity_mob_gargoyle.wakes(mobs, i);
}

pub const piece_flight = 22;
const Piece = struct { x: i32, way: @Vector(2, i32) };
const pieces = [_]Piece{
    .{ .x = -7, .way = .{ fixed.sub(-0.8), fixed.sub(0.3) } },
    .{ .x = 7, .way = .{ fixed.sub(0.9), fixed.sub(0.25) } },
    .{ .x = 0, .way = .{ fixed.sub(0.1), fixed.sub(0.6) } },
    .{ .x = 9, .way = .{ fixed.sub(1.4), fixed.sub(-0.1) } },
    .{ .x = -9, .way = .{ fixed.sub(-1.3), fixed.sub(-0.05) } },
    .{ .x = -3, .way = .{ fixed.sub(-0.4), fixed.sub(-0.5) } },
    .{ .x = 4, .way = .{ fixed.sub(0.5), fixed.sub(-0.45) } },
};

const cracking = [_]recipe.Id{ .gargoyle_breaks_1, .gargoyle_breaks_2, .gargoyle_breaks_3 };

/// a shell with nothing in it: it goes at one blow; `before` it so many went
pub fn breaks(scene: Scene, k: usize, before: usize) void {
    fight_carry.remove_object(scene, k);
    const feet = feet_of(k);
    for (pieces, 0..) |piece, which| scene.loose.add(.{
        .kind = .husk_bit,
        .at = feet + fixed.from_px(.{ piece.x, 0 }),
        .step = piece.way,
        .by = entity_mob.max - 1,
        .look = @intCast(which),
    });
    scene.parts.burst(.chalk, feet, chest, 26, 2.2, 1.6);
    scene.parts.burst(.dust, feet, 1, 14, 1.6, 0.25);
    scene.juice.hit_stop = @max(scene.juice.hit_stop, fight_hit.hit_stop_ticks);
    scene.juice.shake = @max(scene.juice.shake, fight_hit.shake_ticks);
    scene.play_from(cracking[@min(before, cracking.len - 1)], feet, 0);
}

// the statues of whoever sleeps stand whole again
fn restore(scene: Scene) void {
    const broken = comptime mask: {
        var out: @FieldType(Progress, "gone") = .empty;
        for (statues) |k| out.set(k);
        break :mask out;
    };
    var gone = scene.progress.gone.intersectWith(broken).iterator(.{});
    while (gone.next()) |k| {
        const i = owner_of(scene.mobs, k) orelse continue;
        if (!scene.mobs.asleep(i)) continue;
        scene.progress.gone.unset(k);
        scene.solid.set(game_overworld.tile_index(built.obj_pos[k]));
    }
}

/// a tick of a statue's piece; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Gargoyle, lives: bool) bool {
    const things = scene.loose;
    switch (kind) {
        .husk_bit => if (things.age[k] == piece_flight) {
            things.step[k] = .{ 0, 0 };
            scene.parts.burst(.dust, things.at[k], 1, 2, 0.7, 0.2);
        },
    }
    return lives;
}

/// which of a statue's frames: how it stands and who it is of
pub fn look_of(k: usize) entity_object.Statue {
    return built.obj_look[k];
}

test "every statue is of one set, a set has two to four, each with room before it" {
    const t = std.testing;
    const mobs = Mobs.init(built.mob_homes, built.mob_kinds);
    var sets: usize = 0;
    for (0..mobs.n) |i| if (mobs.kind[i] == .gargoyle) {
        sets += 1;
        var many: usize = 0;
        for (statues) |k| many += @intFromBool(is_his(&mobs, i, k));
        try t.expect(many >= 2 and many <= 4);
    };
    try t.expect(sets == 4);
    for (statues) |k| {
        var owners: usize = 0;
        for (0..mobs.n) |i|
            owners += @intFromBool(mobs.kind[i] == .gargoyle and is_his(&mobs, i, k));
        try t.expectEqual(1, owners);
        const front = fixed.px(entity_mob_gargoyle.front_of(feet_of(k), look_of(k).out()));
        const base = [4]i32{ front[0] - 10, front[1] - 4, 20, 8 };
        try t.expectEqual(null, Tiles.first_solid_in(&game_overworld.grids.solid, base));
    }
}
