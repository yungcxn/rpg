//! the sack man in play: his blade goes round and leaves poison, a mob stops it, he comes apart

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Loose = @import("../../../entity/Loose.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Status = @import("../../../entity/Status.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_sackman = @import("../../../entity/mob/sackman.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const hurt = @import("../hurt.zig");
const mob_voice = @import("voice.zig");
const recipe = @import("recipe");

const spin = entity_mob_sackman.spin;
const poison = Status.rules.get(.poison);

const step_ticks = 16;
const foot_px = 8;
/// ticks between two bits of the furrow, a sprint's way in them is one long
const furrow_every = 6;
// px behind him the iron is in the turf, across and down
const drags = [2]i32{ 30, 11 };
const chest = 24;
const seam = 18;
const blow_sparks = 6;

// by the wounds he has: with each one voice less is sewn into him
const winds = [_]recipe.Id{
    .sackman_winds_1, .sackman_winds_2, .sackman_winds_3, .sackman_winds_4,
};
const spinning = [_]recipe.Id{ .sackman_spin_1, .sackman_spin_2, .sackman_spin_3, .sackman_spin_4 };
const strides = [_]recipe.Id{
    .sackman_sprint_1, .sackman_sprint_2, .sackman_sprint_3, .sackman_sprint_4,
};
const knocked = [_]recipe.Id{
    .sackman_stuck_1, .sackman_stuck_2, .sackman_stuck_3, .sackman_stuck_4,
};
const loosens = [_]recipe.Id{ .sackman_loosens_1, .sackman_loosens_2, .sackman_loosens_3 };
const gathers = [_]recipe.Id{ .sackman_gathers, .sackman_gathers_b };
const heaves = [_]recipe.Id{ .sackman_heaves, .sackman_heaves_b };
const alone = [_]recipe.Id{ .sackman_alone, .sackman_alone_b };
// with the girl in him, without her; a grown one above each leg
const steps = [_][2]recipe.Id{
    .{ .sackman_step_1, .sackman_step_2 }, .{ .sackman_step_1_loose, .sackman_step_2_loose },
};
const homes = std.EnumArray(Soul, recipe.Id).init(.{
    .big = .sackman_home_man,
    .dog = .sackman_home_dog,
    .braid = .sackman_home_girl,
    .thin = .sackman_home_thin,
});
// who hums no more as that part of him comes off; the girl had both arms
const falls_still = std.EnumArray(Limb, ?recipe.Id).init(.{
    .purple = .sackman_stops_thin,
    .green = .sackman_stops_girl,
    .red = null,
    .head = .sackman_stops_dog,
    .belly = .sackman_stops_man,
    .legs = .sackman_legs,
});
// ticks after they got up each lets go of a breath: alone, while all are still to be seen
const homeward = std.EnumArray(Soul, u32).init(.{ .big = 8, .dog = 34, .braid = 55, .thin = 75 });
// every so many steps one of them is heard, else only his foot
const hums_every = 4;
const stride_ticks = 14;
const alone_every = 96;

/// after his turn: the furrow, the blade's way, what it met, how he comes apart
pub fn turned(
    scene: Scene,
    i: usize,
    event: ?entity_mob.Event,
    at: @Vector(2, i32),
) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    if (mobs.state[i] == .down) return ends(scene, i);
    const wounds = mobs.shield[i].cracks;
    if (event == .alert) mob_voice.say(scene, i, .sackman_notice);
    if (event == .windup) {
        if (mobs.pick[i] == 0) says_winds(scene, i) else mob_voice.say_one(scene, i, &gathers);
    }
    if (event == .lunge) scene.parts.burst(.dust, feet, 1, 6, 1.1, 0.2);
    switch (entity_mob_sackman.phase_of(mobs, i)) {
        .runs => runs(scene, i, at),
        .spins => {
            spins(scene, i);
            // what holds the blade ends the scream
            const still = entity_mob_sackman.phase_of(mobs, i) == .spins;
            if (still) mob_voice.hold(scene, i, spinning[wounds], .once);
        },
        .stuck => hangs(scene, i),
        .reels => {
            if (mobs.timer[i] % 18 == 0) scene.parts.burst(.dust, feet, 1, 3, 0.7, 0.15);
            if (mobs.shield[i].hot() and mobs.timer[i] % alone_every == alone_every - 1)
                mob_voice.say_one(scene, i, &alone);
        },
        .stalks => if (mobs.walked[i] and scene.tick % step_ticks == 0) {
            const step = scene.tick / step_ticks;
            const left = step % 2 == 0;
            const side: i32 = if (left) -foot_px else foot_px;
            scene.parts.burst(.dust, feet + fixed.from_px(.{ side, 0 }), 1, 3, 0.5, 0.15);
            const hums = steps[@intFromBool(wounds > 0)][step / hums_every % 2];
            mob_voice.say(scene, i, if (step % hums_every == 0) hums else .sackman_foot);
        },
    }
    if (mobs.shield[i].hot() and scene.tick % 9 == 0)
        scene.parts.burst(.chaff, feet, seam, 1, 0.5, 0.4);
}

fn says_winds(scene: Scene, i: usize) void {
    mob_voice.say(scene, i, winds[scene.mobs.shield[i].cracks]);
}

/// the furrow's looks, by the way it runs
pub const Furrow = enum(u8) { across, falling, rising, down };

fn furrow_of(way: @Vector(2, i32)) Furrow {
    const wide = @abs(way[0]);
    const tall = @abs(way[1]);
    if (wide > 2 * tall) return .across;
    if (tall > 2 * wide) return .down;
    return if ((way[0] > 0) == (way[1] > 0)) .falling else .rising;
}

fn runs(scene: Scene, i: usize, after: @Vector(2, i32)) void {
    const mobs = scene.mobs;
    const aim = mobs.aim[i];
    const at = mobs.feet(i) - @divTrunc(
        aim * fixed.from_px(drags),
        @as(@Vector(2, i32), @splat(fixed.one)),
    );
    if (mobs.timer[i] % furrow_every == 0) {
        const look = furrow_of(aim);
        scene.loose.add(.{ .kind = .furrow, .at = at, .by = i, .look = @backingInt(look) });
    }
    if (mobs.timer[i] % stride_ticks == 0) mob_voice.say(scene, i, strides[mobs.shield[i].cracks]);
    scene.parts.burst(.clod, at, 1, 1, 1, 1.1);
    if (scene.tick % 2 == 0) scene.parts.burst(.blade, at, 1, 1, 0.9, 1);
    if (scene.tick % 8 == 0) scene.parts.burst(.dust, mobs.feet(i), 1, 4, 0.7, 0.2);
    entity_mob_sackman.runs_after(mobs, i, after);
    // he winds up where he got to, no event says so
    if (mobs.state[i] == .windup) says_winds(scene, i);
}

/// where the blade is on the ground this tick of a spin
fn blade_at(mobs: *const Mobs, i: usize) @Vector(2, i32) {
    const from = entity_mob_sackman.eighth_of(mobs.aim[i]);
    const angle = entity_mob_sackman.turned_by(from, entity_mob_sackman.spun(mobs, i));
    const round = entity_mob_sackman.blade_round;
    const out: @Vector(2, f32) = .{
        @floatCast(trig.cos(angle) * round[0]),
        @floatCast(trig.sin(angle) * round[1]),
    };
    return mobs.feet(i) + fixed.from_floats(out);
}

// the blade has to come up to speed before it cuts
const cuts_from = 5;
const cut_box: @Vector(2, i32) = .{ 30, 24 };
const two: @Vector(2, i32) = @splat(2);

fn spins(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    const blade = blade_at(mobs, i);
    if (scene.tick % 2 == 0) scene.parts.burst(.blade, blade, 2, 1, 1.4, 0.9);
    if (scene.tick % 9 == 0) scene.parts.burst(.dust, feet, 1, 3, 1, 0.2);
    if (entity_mob_sackman.spun(mobs, i) < cuts_from) return;
    // from his arm to the blade's tip, where it is this tick
    const along = @divTrunc((blade - feet) * two, @as(@Vector(2, i32), @splat(3)));
    const box = fixed.box_about(feet + along, cut_box);
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j) or !fixed.overlaps(box, mobs.base_of(j))) continue;
        fight_hit.mob_blow(scene, j, spin.harm, feet, blow_sparks);
        const side = entity_mob_sackman.eighth_of(mobs.feet(j) - feet);
        return holds(scene, i, side);
    }
    if (entity_mob_sackman.bitten(mobs, i, scene.solid)) |bite| {
        mobs.move(i, bite.fit, scene.solid);
        return holds(scene, i, bite.side);
    }
    const meets = fixed.overlaps(box, scene.player.feet());
    if (!meets or entity_mob_sackman.has_struck(mobs, i) or !hurt.allowed(scene)) return;
    entity_mob_sackman.strikes(mobs, i);
    if (!hurt.by_mob(scene, spin.harm, feet, .claw)) return;
    hurt.afflict(scene, .poison, poison.ticks, poison.max);
    scene.parts.burst(.blood, scene.player.feet_middle(), 11, 12, 2, 1.4);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.juice.shake = fight_hit.shake_ticks;
}

// px off his feet the blade is in what stopped it
const blade_in = [2]i32{ 28, 14 };
const bite_high = 16;

fn holds(scene: Scene, i: usize, side: usize) void {
    const mobs = scene.mobs;
    const wounds = mobs.shield[i].cracks;
    entity_mob_sackman.bites(mobs, i, side);
    _ = scene.statuses.stun(.mob(i), Status.max_for(.sackman, .stun), 1);
    const way = mobs.face[i] * fixed.from_px(blade_in);
    const at = mobs.feet(i) + @divTrunc(way, @as(@Vector(2, i32), @splat(fixed.one)));
    scene.parts.burst(.shard, at, bite_high, 10, 2, 1.8);
    scene.parts.burst(.spark, at, bite_high, 14, 2.2, 1.6);
    scene.parts.burst(.dust, at, 2, 8, 1.4, 0.4);
    scene.juice.hit_stop = 2 * fight_hit.hit_stop_ticks;
    scene.juice.impact = fight_hit.impact_ticks;
    scene.juice.shake = 2 * fight_hit.shake_ticks;
    mob_voice.say(scene, i, knocked[wounds]);
    if (wounds < loosens.len) mob_voice.say(scene, i, loosens[wounds]);
}

// each pull costs him a thread
const pull_ticks = 11;

fn hangs(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    const gone = entity_mob_sackman.stuck_ticks - mobs.timer[i];
    if (gone % pull_ticks != 0) return;
    scene.parts.burst(.chaff, feet, chest, 7, 1.3, 1.1);
    scene.parts.burst(.dust, feet, 1, 5, 0.9, 0.2);
    mob_voice.say_one(scene, i, &heaves);
}

/// what he was sewn from; an even look is the part as it flies, the odd one as it lies
pub const Limb = enum(u8) { purple, green, red, head, belly, legs };

/// ticks of his end: which of him is still on his feet
pub const End = struct {
    pub const purple = 14;
    pub const arms = 28;
    pub const head = 42;
    pub const belly = 54;
    pub const falls = entity_mob_sackman.row.death - 1;

    pub fn gone(mobs: *const Mobs, i: usize) u16 {
        return entity_mob_sackman.row.death - mobs.timer[i];
    }
};

// px his legs, which do not know yet, still go
const legs_go = 0.45;

const Off = struct { at: u16, limb: Limb, out: [2]f64, from: i32 };
// when each comes off him, how fast it goes, how far beside him it starts; as he looks right
const offs = [_]Off{
    .{ .at = End.purple, .limb = .purple, .out = .{ 0.45, 0.1 }, .from = 15 },
    .{ .at = End.arms, .limb = .green, .out = .{ -0.5, 0.18 }, .from = -14 },
    .{ .at = End.arms, .limb = .red, .out = .{ -0.8, -0.05 }, .from = -17 },
    .{ .at = End.head, .limb = .head, .out = .{ 0.35, 0.22 }, .from = -2 },
    .{ .at = End.belly, .limb = .belly, .out = .{ 0.08, 0.08 }, .from = 0 },
    .{ .at = End.falls, .limb = .legs, .out = .{ -0.1, 0 }, .from = 0 },
};
/// ticks a part of him is in the air
pub const limb_flight = 26;

pub const Soul = enum(u8) { big, dog, braid, thin };
/// ticks between one of them and the next
pub const soul_after = 12;
const soul_spots = std.EnumArray(Soul, [2]i32).init(.{
    .big = .{ -4, 3 },
    .dog = .{ -48, 0 },
    .braid = .{ 26, 11 },
    .thin = .{ -27, 1 },
});

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] == 0) return;
    const gone = End.gone(mobs, i);
    const side: i32 = if (SheetStrip.facing(mobs.face[i]) == .left) -1 else 1;
    const feet = mobs.feet(i);
    if (gone < End.head and gone % 2 == 0) scene.parts.burst(.chaff, feet, chest, 1, 1, 0.9);
    for (offs) |off| {
        if (off.at != gone) continue;
        const out: @Vector(2, i32) = .{
            fixed.from_float(@floatCast(off.out[0])) * side,
            fixed.from_float(@floatCast(off.out[1])),
        };
        scene.loose.add(.{
            .kind = .limb,
            .at = feet + fixed.from_px(.{ (off.from + legs_gone(gone)) * side, 0 }),
            .step = out,
            .by = i,
            .look = 2 * @backingInt(off.limb) + @intFromBool(side < 0),
        });
        scene.parts.burst(.chaff, feet, chest, 8, 1.6, 1.4);
        scene.juice.shake = @max(scene.juice.shake, 3);
        if (falls_still.get(off.limb)) |sound| mob_voice.say(scene, i, sound);
    }
    if (gone == End.belly) {
        scene.parts.burst(.chaff, feet, seam, 18, 2.1, 1.8);
        scene.parts.burst(.blood, feet, seam, 12, 1.8, 1.4);
        scene.juice.shake = fight_hit.shake_ticks;
    }
    if (gone != End.falls) return;
    scene.parts.burst(.dust, feet, 1, 8, 1.2, 0.2);
    for (std.enums.values(Soul)) |soul| {
        const spot = soul_spots.get(soul);
        const at = feet + fixed.from_px(.{ spot[0] * side, spot[1] });
        scene.loose.add(.{ .kind = .soul, .at = at, .by = i, .look = @backingInt(soul) });
    }
}

/// px aside his legs are by then
pub fn legs_gone(gone: u16) i32 {
    const walked: f32 = @floatFromInt(gone -| End.belly);
    return -@as(i32, @intFromFloat(@round(walked * legs_go)));
}

/// a tick of one of his things; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Sackman, lives: bool) bool {
    const things = scene.loose;
    switch (kind) {
        .furrow => {},
        .soul => {
            const soul: Soul = @fromBackingInt(things.look[k]);
            if (things.age[k] == homeward.get(soul))
                scene.play_from(homes.get(soul), things.at[k], 0);
        },
        .limb => if (things.age[k] == limb_flight) {
            things.step[k] = .{ 0, 0 };
            scene.parts.burst(.dust, things.at[k], 1, 5, 1, 0.2);
            scene.juice.shake = @max(scene.juice.shake, 2);
        },
    }
    return lives;
}
