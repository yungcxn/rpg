//! the suit in play: the cloud out of his case, who breathes it, his end on the land

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../../world/grid.zig");
const Loose = @import("../../../entity/Loose.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Status = @import("../../../entity/Status.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_suit = @import("../../../entity/mob/suit.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Rng = @import("engine:Rng.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const hurt = @import("../hurt.zig");

const End = entity_mob_suit.End;

/// a cloud's looks: his, or the last wisp out of the case he dropped
pub const Look = enum(u8) { cloud, wisp };

/// ticks a cloud comes out over, and goes over
pub const grow_ticks = 40;
pub const thin_ticks = 40;
pub const wisp_ticks = 150;
const cloud_ticks = Loose.life.get(.cloud);
// px from its middle that are in it
const wide = 32;
const deep = 13;
const thick_from = 8;
/// a stack so often for who stands in it
const beat = 60;
const poison = Status.rules.get(.poison);
// the wind has it, west as the world's
const drift: @Vector(2, i32) = .{ -fixed.sub(0.05), 0 };
const mend_every = 2;
// px from his feet
const mouth_out = 10;
const mouth_high = 33;
const case_out = 22;
const case_high = 8;
/// px the case lies from where he stood, and the ticks it flies there
pub const case_at = 90;
pub const case_from = End.falls_at;
pub const case_ticks = 26;
// px of open ground his end takes
const end_box: @Vector(2, i32) = .{ case_at, 12 };

/// after his turn: his cloud comes out, his breath fills in it, what he lies down to
pub fn turned(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    if (event == .vent) return opened(scene, i);
    if (mobs.state[i] == .down) return if (mobs.timer[i] > 0) ends(scene, i);
    switch (entity_mob_suit.phase_of(mobs, i)) {
        .breathes => breathes(scene, i),
        .chokes => chokes(scene, i),
        .opens => if (scene.tick % 4 == 0) {
            const at = ahead(mobs, i, case_out);
            scene.parts.burst(.poison_fleck, at, case_high, 1, 0.5, 0.8);
        },
        .wants => {},
    }
}

fn opened(scene: Scene, i: usize) void {
    const at = scene.mobs.feet(i);
    thin(scene, i);
    scene.loose.add(.{ .kind = .cloud, .at = at, .step = drift, .by = i });
    scene.parts.burst(.poison_fleck, at, 14, 18, 2, 1.4);
}

// one cloud a suit: what he had goes
fn thin(scene: Scene, i: usize) void {
    const things = scene.loose;
    for (0..things.n) |k| {
        if (!is_cloud_of(things, k, i)) continue;
        things.age[k] = @max(things.age[k], cloud_ticks - thin_ticks);
    }
}

fn is_cloud_of(things: *const Loose, k: usize, i: usize) bool {
    return things.kind[k] == .cloud and things.by[k] == i and
        things.look[k] == @backingInt(Look.cloud);
}

/// `at` is in cloud `k`, and enough of it is there to breathe
fn holds(things: *const Loose, k: usize, at: @Vector(2, i32)) bool {
    const age = things.age[k];
    if (age < thick_from or age >= cloud_ticks - thin_ticks) return false;
    const off = @abs(at - things.at[k]);
    return off[0] < fixed.sub(wide) and off[1] < fixed.sub(deep);
}

fn breathes(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const things = scene.loose;
    const feet = mobs.feet(i);
    const own = mobs.own.at(i);
    const mouth = ahead(mobs, i, mouth_out);
    const in_it = for (0..things.n) |k| {
        if (is_cloud_of(things, k, i) and holds(things, k, feet)) break true;
    } else false;
    if (in_it) {
        own.clock = entity_mob_suit.breath;
        if (scene.tick % mend_every == 0) mobs.hp[i] = @min(mobs.hp[i] + 1, mobs.row(i).hp);
        if (scene.tick % 5 != 0) return;
        // it goes into his mouth from all round
        const way = round[Rng.hash(scene.tick, @intCast(i)) % round.len];
        const from = mouth + fixed.from_floats(.{ way[0] * 18, 0 });
        const in = [3]f32{ -way[0], 0, -way[1] * 0.7 };
        scene.parts.emit(.poison_fleck, from, mouth_high + way[1] * 11, in);
        return;
    }
    // white air goes out of him and none comes back, quicker towards its end
    const ends_soon = own.clock * 2 < entity_mob_suit.breath;
    if (if (ends_soon) scene.tick % 6 == 0 else scene.tick % 14 == 0) gasp(scene, mouth, 1);
}

const round = blk: {
    var out: [16][2]f32 = undefined;
    for (&out, 0..) |*way, k| {
        const angle = @as(f32, @floatFromInt(k)) * std.math.tau / out.len;
        way.* = .{ @cos(angle), @sin(angle) };
    }
    break :blk out;
};

fn gasp(scene: Scene, at: @Vector(2, i32), n: usize) void {
    scene.parts.burst(.huff, at, mouth_high, n, 0.6, 0.5);
}

const gasp_every = 18;

fn chokes(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const gone = entity_mob_suit.choked(mobs, i);
    if (gone == 1) {
        if (entity_mob_suit.shut(mobs, i)) {
            const at = ahead(mobs, i, case_out);
            scene.parts.burst(.spark, at, case_high, 8, 1.6, 1.2);
            scene.parts.burst(.poison_fleck, at, case_high, 12, 1.8, 1);
            scene.juice.shake = fight_hit.shake_ticks;
            scene.play_at(.slam, at[0]);
        }
        scene.parts.burst(.dust, mobs.feet(i), 1, 5, 1, 0.2);
    }
    if (gone % gasp_every == 4) gasp(scene, ahead(mobs, i, mouth_out), 3);
}

// the ground `px` before him
fn ahead(mobs: *const Mobs, i: usize, px: i32) @Vector(2, i32) {
    return mobs.feet(i) + fixed.scale(mobs.face[i], px * fixed.one);
}

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const gone = entity_mob_suit.ended(mobs, i);
    if (gone == 1) {
        thin(scene, i);
        mobs.face[i] = .{ if (falls_left(scene, i)) fixed.one else -fixed.one, 0 };
    }
    const side = back_of(mobs, i);
    const feet = mobs.feet(i);
    if (gone == case_from + case_ticks) {
        const at = feet + fixed.from_px(.{ side * case_at, 0 });
        const look = @backingInt(Look.wisp);
        scene.loose.add(.{ .kind = .cloud, .at = at, .step = drift, .by = i, .look = look });
        scene.parts.burst(.dust, at, 1, 4, 0.8, 0.2);
    }
    const now = End.at(gone);
    if (now.lands == 0) return;
    const at = feet + fixed.from_floats(.{ @as(f32, @floatFromInt(side)) * now.along, 0 });
    scene.parts.burst(.dust, at, 1, 3 + now.lands / 4, 1.2, 0.2);
    scene.parts.burst(.clod, at, 1, now.lands / 3, 1.2, 1.2);
    scene.parts.burst(.huff, at, 14, 3, 0.4, 0.7);
    if (now.lands > 8) scene.juice.shake = fight_hit.shake_ticks;
    const gain: u8 = @intCast(@as(u32, Mixer.full) * now.lands / End.at(End.down_at).lands);
    scene.play_pitched(.slam, at[0], gain, 0);
}

/// the side he throws himself to: 1 right, -1 left
pub fn back_of(mobs: *const Mobs, i: usize) i32 {
    return if (mobs.face[i][0] < 0) 1 else -1;
}

// away from the player, the other way where that is no open ground
fn falls_left(scene: Scene, i: usize) bool {
    const feet = scene.mobs.feet(i);
    const from_right = scene.player.feet_middle()[0] >= feet[0];
    return if (open_to(scene, feet, from_right)) from_right else open_to(scene, feet, true);
}

fn open_to(scene: Scene, feet: @Vector(2, i32), left: bool) bool {
    const half = case_at / 2;
    const middle = feet + fixed.from_px(.{ if (left) -half else half, 0 });
    return world_grid.Tiles.first_solid_in(scene.solid, fixed.box_about(middle, end_box)) == null;
}

/// a tick of one of its things; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Suit, lives: bool) bool {
    const things = scene.loose;
    const mobs = scene.mobs;
    switch (kind) {
        .cloud => {
            if (things.look[k] == @backingInt(Look.wisp)) return things.age[k] < wisp_ticks;
            if (scene.tick % 9 == 0) {
                const at = things.at[k] + fixed.from_floats(.{ scene.parts.range(-26, 26), 0 });
                scene.parts.emit(.poison_fleck, at, 14, .{ 0, 0, 0.7 });
            }
            if (things.age[k] % beat != beat / 2) return lives;
            const player = scene.player;
            if (holds(things, k, player.feet_middle()) and !player.invulnerable())
                hurt.afflict(scene, .poison, poison.ticks, poison.max);
            for (0..mobs.n) |j| {
                if (j == things.by[k] or !mobs.alive(j)) continue;
                if (!holds(things, k, mobs.feet(j))) continue;
                _ = scene.statuses.inflict(j, .poison, Status.max_for(mobs.kind[j], .poison), 1);
            }
        },
    }
    return lives;
}
