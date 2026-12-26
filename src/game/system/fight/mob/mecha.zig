//! the mecha in play: a click a blade, what a cut meets or opens, the heat off him, his end

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const recipe = @import("recipe");
const Loose = @import("../../../entity/Loose.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_mecha = @import("../../../entity/mob/mecha.zig");
const Scene = @import("../../Scene.zig");
const system_world_cloud = @import("../../world/cloud.zig");
const particle_kind = @import("../../../fx/particle/kind.zig");
const fight_hit = @import("../hit.zig");
const mob_voice = @import("voice.zig");

const blades = entity_mob_mecha.most_blades;
// by his heat
const lates = [_]recipe.Id{ .mecha_late_1, .mecha_late_2, .mecha_late_3, .mecha_late_3 };
const mets = [_][3]recipe.Id{
    .{ .mecha_met_1, .mecha_met_1_b, .mecha_met_1_c },
    .{ .mecha_met_2, .mecha_met_2_b, .mecha_met_2_c },
    .{ .mecha_met_3, .mecha_met_3_b, .mecha_met_3 },
};
const feet_of = [_]recipe.Id{ .mecha_step_1, .mecha_step_2 };
const swings = [_]recipe.Id{ .mecha_cuts, .mecha_cuts_b };
const turfs = [_]recipe.Id{ .mecha_turf, .mecha_turf_b };
const strikes = [_]recipe.Id{ .mecha_hits, .mecha_hits_b };
const coolings = [_]recipe.Id{ .mecha_cools, .mecha_cools_b };
const stabs = [blades]recipe.Id{ .mecha_stab_1, .mecha_stab_2, .mecha_stab_3, .mecha_stab_4 };

const step_ticks = 14;
const foot_px = 11;
/// a roll is as good as a parry in as many of its first ticks as a parry holds
pub const slip_ticks = 12;

/// px ahead of his feet and over them
pub const Point = struct { x: i32, up: i32 };
/// where the tip of each blade is in the air, by its place in the string; facing right, down, up
const tips_side = [blades]Point{
    .{ .x = 8, .up = 60 },
    .{ .x = -19, .up = 60 },
    .{ .x = 31, .up = 44 },
    .{ .x = -39, .up = 41 },
};
const tips_flat = [blades]Point{
    .{ .x = 18, .up = 59 },
    .{ .x = -18, .up = 59 },
    .{ .x = 38, .up = 40 },
    .{ .x = -38, .up = 40 },
};

/// the tip of blade `blade` (1 the first up), px right of his feet and over them
pub fn tip(mobs: *const Mobs, i: usize, blade: u8) Point {
    const facing = SheetStrip.facing(mobs.face[i]);
    const at = switch (facing) {
        .right, .left => tips_side[blade - 1],
        .down, .up => tips_flat[blade - 1],
    };
    return .{ .x = if (facing == .left) -at.x else at.x, .up = at.up };
}

/// who has no parry answers a cut so: it goes through him at the very start of his roll
pub fn slipped(scene: Scene, i: usize) bool {
    const player = scene.player;
    const answers = (!player.shape().can_parry or player.casts()) and
        player.mode == .roll and player.invulnerable() and player.mode_ticks <= slip_ticks;
    if (!answers or !scene.mobs.strike(i).parry) return false;
    entity_mob_mecha.met_air(scene.mobs, i);
    const feet = scene.mobs.feet(i);
    const at = fixed.scale(scene.mobs.face[i], fixed.sub(24)) + feet;
    scene.parts.burst(.spark, at, 14, 14, 1.9, 1.3);
    scene.parts.burst(.light_star, at, 16, 1, 0, 0);
    scene.juice.hit_stop = slip_stop;
    scene.juice.shake = fight_hit.shake_ticks;
    return true;
}

const slip_stop = 4;

// ticks of the last tick's heat are not kept: a crack's own news says he just grew hotter
fn grew_hotter(mobs: *const Mobs, i: usize) bool {
    return mobs.shield[i].news == .cracked and mobs.shield[i].ago == 1;
}

/// after his turn: what is heard and flies off him
pub fn turned(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    if (!mobs.alive(i)) return ends(scene, i);
    const phase = entity_mob_mecha.phase_of(mobs, i);
    const since = entity_mob_mecha.since(mobs, i);
    if (event == .alert) mob_voice.say(scene, i, .mecha_notice);
    const cools = entity_mob_mecha.just_over(mobs, i);
    if (cools and !grew_hotter(mobs, i)) mob_voice.say_one(scene, i, &coolings);
    if (entity_mob_mecha.just_stood(mobs, i)) mob_voice.say(scene, i, .mecha_stops);
    switch (phase) {
        .raises => if (since == 0) rises(scene, i),
        .falls, .answers => {
            if (event == .lunge) cuts(scene, i);
            if (mobs.state[i] == .own and mobs.timer[i] == glint_ticks) at_tip(scene, i, .spark, 3);
        },
        .crossed => if (since == 0) crosses(scene, i),
        .vents => vents(scene, i, since),
        .dashes => dashes(scene, i, event == .lunge),
        .stalks => {
            const braced = mobs.state[i] == .windup and mobs.pick[i] == entity_mob_mecha.dash_pick;
            if (event == .windup and braced) mob_voice.say(scene, i, .mecha_braces);
            if (braced and mobs.timer[i] % 4 == 0) dust_behind(scene, i, 2);
            if (event == .vent) mob_voice.say(scene, i, .mecha_shuts);
        },
    }
    // the end of a cut's own ticks, met by nobody or not: the turf is open
    const down = mobs.shield[i].news != .cracked or mobs.shield[i].ago > 1;
    const cut_over = mobs.timer[i] == 1 and mobs.state[i] == .lunge and down;
    if (cut_over and phase != .dashes) opens_turf(scene, i);
    if (grew_hotter(mobs, i)) hotter(scene, i);
    glows(scene, i);
    if (mobs.walked[i] and phase == .stalks and scene.tick % step_ticks == 0) steps(scene, i);
}

/// ticks before a cut its blade glints
pub const glint_ticks = 5;

fn steps(scene: Scene, i: usize) void {
    const side: i32 = if (scene.tick / step_ticks % 2 == 0) -foot_px else foot_px;
    const at = scene.mobs.feet(i) + fixed.from_px(.{ side, 0 });
    scene.parts.burst(.dust, at, 1, 4, 0.6, 0.15);
    mob_voice.say_one(scene, i, &feet_of);
}

// particles off the tip of the blade that is highest in the order
fn at_tip(scene: Scene, i: usize, kind: particle_kind.Id, n: usize) void {
    const blade = entity_mob_mecha.up(scene.mobs, i);
    if (blade == 0) return;
    const at = tip(scene.mobs, i, blade);
    const spot = scene.mobs.feet(i) + fixed.from_px(.{ at.x, 1 });
    scene.parts.burst(kind, spot, @floatFromInt(at.up), n, 1.1, 0.5);
}

// a quick one a clap, a tone higher than the one before; a late one the drum
fn rises(scene: Scene, i: usize) void {
    const slow = entity_mob_mecha.is_late(scene.mobs, i);
    const blade: i8 = @intCast(entity_mob_mecha.up(scene.mobs, i));
    if (slow) {
        mob_voice.say(scene, i, lates[entity_mob_mecha.heat(scene.mobs, i)]);
    } else scene.play_from(.mecha_quick, scene.mobs.feet(i), blade_step * (blade - 1));
    if (slow) at_tip(scene, i, .ember, 5) else at_tip(scene, i, .spark, 4);
}

// the mixer's steps of speed, a tone
const blade_step = 31;

fn cuts(scene: Scene, i: usize) void {
    dust_behind(scene, i, 5);
    mob_voice.say_one(scene, i, &swings);
}

/// a blow of his went in
pub fn hits(scene: Scene, i: usize) void {
    mob_voice.say_one(scene, i, &strikes);
}

fn dust_behind(scene: Scene, i: usize, n: usize) void {
    const back = scene.mobs.feet(i) - fixed.scale(scene.mobs.face[i], fixed.sub(13));
    scene.parts.burst(.dust, back, 1, n, 1, 0.25);
}

/// the way a mark in the turf lies
pub const Gouge = enum(u8) { right, left, flat };

// px from his feet to where a blade comes down
const down_side = 34;
const down_low = 17;
const down_high = 24;

fn opens_turf(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const facing = SheetStrip.facing(mobs.face[i]);
    const off: [2]i32, const look: Gouge = switch (facing) {
        .right => .{ .{ down_side, 2 }, .right },
        .left => .{ .{ -down_side, 2 }, .left },
        .down => .{ .{ 0, down_low }, .flat },
        .up => .{ .{ 0, -down_high }, .flat },
    };
    const aside: i32 = @as(i32, @intCast(Rng.hash(scene.tick, gouge_salt) % 9)) - 4;
    const at = mobs.feet(i) + fixed.from_px(.{ off[0] + aside, off[1] + @divTrunc(aside, 2) });
    scene.loose.add(.{ .kind = .gouge, .at = at, .by = i, .look = @backingInt(look) });
    scene.parts.burst(.clod, at, 1, 6, 1.2, 1.4);
    scene.parts.burst(.blade, at, 1, 7, 1.3, 1.3);
    scene.parts.burst(.spark, at, 2, 4, 1.5, 0.9);
    mob_voice.say_one(scene, i, &turfs);
}

const gouge_salt = 0x2e0;

fn crosses(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const at = mobs.feet(i) + fixed.scale(mobs.face[i], fixed.sub(12));
    scene.parts.burst(.spark, at, 32, 10, 1.4, 0.8);
    mob_voice.say(scene, i, .mecha_crosses);
}

const chest = 24;
const embers = [_]usize{ 0, 8, 14, 26 };

fn hotter(scene: Scene, i: usize) void {
    const heat = entity_mob_mecha.heat(scene.mobs, i);
    const feet = scene.mobs.feet(i);
    scene.parts.burst(.ember, feet, chest, embers[heat], 1.7, 1.4);
    scene.parts.burst(.ember_flake, feet, chest, embers[heat] / 2, 1.1, 1.2);
    mob_voice.say_one(scene, i, &mets[entity_mob_mecha.met_heat(scene.mobs, i) - 1]);
}

const glow_every = [_]u32{ 0, 7, 4, 2 };

// the hotter, the more rises off him
fn glows(scene: Scene, i: usize) void {
    const heat = entity_mob_mecha.heat(scene.mobs, i);
    switch (heat) {
        0 => return,
        inline 1, 2, 3 => |of| if (scene.tick % glow_every[of] != 0) return,
    }
    const parts = scene.parts;
    const feet = scene.mobs.feet(i);
    const aside: i32 = @intFromFloat(parts.range(-10, 10));
    const at = feet + fixed.from_px(.{ aside, 1 });
    parts.emit(.ember_flake, at, 26, .{ parts.range(-0.15, 0.15), 0, parts.range(0.4, 0.9) });
    if (heat > 1 and scene.tick % smoke_every == 0)
        parts.emit(.huff, at, 38, .{ 0, 0, parts.range(0.4, 0.7) });
}

const smoke_every = 12;

fn behind(scene: Scene, i: usize) @Vector(2, i32) {
    return scene.mobs.feet(i) - fixed.scale(scene.mobs.face[i], fixed.sub(12));
}

// the plates are open: it pours out of his back until he is cold, less and less
fn vents(scene: Scene, i: usize, since: u16) void {
    const back = behind(scene, i);
    const parts = scene.parts;
    if (since == slack_after) mob_voice.say(scene, i, .mecha_opens);
    if (since == 0) {
        parts.burst(.ember, back, chest, 26, 2.4, 1.8);
        parts.burst(.dust, back, 2, 12, 1.6, 0.4);
        system_world_cloud.puff(scene.clouds, .smoke, fixed.to_float(back), vent_smoke);
        scene.juice.shake = fight_hit.shake_ticks;
        return;
    }
    const cold = since * 3 > entity_mob_mecha.vent_ticks * 2;
    if (scene.tick % 2 != 0 or (cold and scene.tick % 6 != 0)) return;
    const way = fixed.to_float(scene.mobs.face[i]);
    const out = [3]f32{
        -way[0] * 0.7 + parts.range(-0.3, 0.3),
        -way[1] * 0.5,
        parts.range(0.7, 1.5),
    };
    parts.emit(.ember, back, chest - 4, out);
    if (scene.tick % 8 == 0) parts.emit(.huff, back, chest, .{ out[0] / 2, 0, 0.6 });
}

const vent_smoke = 2;
// ticks the last blow rings before the cords go
const slack_after = 8;

fn dashes(scene: Scene, i: usize, begins: bool) void {
    if (begins) {
        dust_behind(scene, i, 14);
        scene.juice.shake = fight_hit.shake_ticks;
        mob_voice.say(scene, i, .mecha_dashes);
    }
    if (!scene.mobs.lunging(i)) return;
    dust_behind(scene, i, 2);
    scene.parts.burst(.blade, scene.mobs.feet(i), 1, 2, 1.2, 1);
}

/// ticks of his end: he shakes, bursts, his four blades come down round him one by one
pub const End = struct {
    pub const bursts = 16;
    pub const falls = 9;
    pub const lands = [blades]u16{ 22, 30, 36, 46 };
    pub const spots = [blades][2]i32{ .{ -15, 1 }, .{ 13, -2 }, .{ -25, 4 }, .{ 24, 4 } };

    pub fn gone(left: u16) u16 {
        return entity_mob_mecha.row.death - left;
    }
};

/// so many pieces fly off him, each its own way
pub const lumps = 6;
const lump_ways = [lumps]@Vector(2, i32){
    .{ fixed.sub(-1.1), fixed.sub(-0.35) },
    .{ fixed.sub(1.2), fixed.sub(0.1) },
    .{ fixed.sub(0.5), fixed.sub(0.5) },
    .{ fixed.sub(-0.7), fixed.sub(0.35) },
    .{ fixed.sub(1.6), fixed.sub(-0.4) },
    .{ fixed.sub(-1.7), fixed.sub(0.15) },
};
/// ticks a piece is in the air
pub const lump_flight = 28;

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] == 0) return;
    const gone = End.gone(mobs.timer[i]);
    const feet = mobs.feet(i);
    const parts = scene.parts;
    if (gone == 1) {
        parts.burst(.spark, feet, chest, 30, 3.2, 1.2);
        parts.burst(.oil, feet, chest, 14, 1.8, 1.4);
        scene.juice.impact = fight_hit.impact_ticks;
    }
    if (gone < End.bursts and gone % 3 == 0) parts.burst(.ember, feet, chest, 5, 2, 1.6);
    if (gone == End.bursts) bursts(scene, i);
    for (End.lands, 0..) |ticks, which| if (gone == End.bursts + ticks) {
        const at = feet + fixed.from_px(End.spots[which]);
        parts.burst(.spark, at, 2, 8, 1.7, 1.5);
        parts.burst(.clod, at, 1, 5, 1, 1.2);
        parts.burst(.dust, at, 1, 5, 0.9, 0.2);
        scene.juice.shake = fight_hit.shake_ticks;
        mob_voice.say(scene, i, stabs[which]);
    };
    if (gone <= End.bursts or gone % 4 != 0) return;
    const at = feet + fixed.from_floats(.{ parts.range(-14, 14), 1 });
    parts.emit(.ember_flake, at, 8, .{ 0, 0, parts.range(0.4, 0.8) });
    if (gone % 12 == 0) parts.emit(.huff, at, 9, .{ 0, 0, 0.5 });
}

fn bursts(scene: Scene, i: usize) void {
    const feet = scene.mobs.feet(i);
    const parts = scene.parts;
    for (lump_ways, 0..) |way, which| scene.loose.add(.{
        .kind = .lump,
        .at = feet,
        .step = way,
        .by = i,
        .look = @intCast(which),
    });
    for (End.spots, 0..) |spot, which| scene.loose.add(.{
        .kind = .fallen,
        .at = feet + fixed.from_px(spot),
        .by = i,
        .look = @intCast(which),
    });
    parts.burst(.ember, feet, chest, 40, 2.8, 2.2);
    parts.burst(.spark, feet, chest, 24, 3.6, 1.6);
    parts.burst(.scrap, feet, chest, 14, 2, 1.8);
    parts.burst(.dust, feet, 1, 20, 2, 0.4);
    const smoke = system_world_cloud.arc_smoke;
    system_world_cloud.puff(scene.clouds, .smoke, fixed.to_float(feet), smoke);
    scene.juice.shake = 2 * fight_hit.shake_ticks;
    scene.juice.impact = fight_hit.impact_ticks;
    mob_voice.say(scene, i, .mecha_bursts);
}

/// a tick of one of his things; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Mecha, lives: bool) bool {
    const things = scene.loose;
    switch (kind) {
        .gouge, .fallen => {},
        .lump => if (things.age[k] == lump_flight) {
            things.step[k] = .{ 0, 0 };
            scene.parts.burst(.dust, things.at[k], 1, 3, 0.7, 0.2);
            scene.parts.burst(.spark, things.at[k], 1, 2, 1, 0.8);
            scene.play_from(.mecha_lump, things.at[k], scene.wander(20));
        },
    }
    return lives;
}

test "every blade has a tip of its own, mirrored to the left" {
    var mobs = Mobs.init(&.{.{ 640, 480 }}, &.{.mecha});
    for (1..blades + 1) |blade| {
        mobs.face[0] = .{ fixed.one, 0 };
        const right = tip(&mobs, 0, @intCast(blade));
        mobs.face[0] = .{ -fixed.one, 0 };
        try std.testing.expectEqual(-right.x, tip(&mobs, 0, @intCast(blade)).x);
        for (1..blade) |other|
            try std.testing.expect(tip(&mobs, 0, @intCast(other)).x != -right.x);
    }
}
