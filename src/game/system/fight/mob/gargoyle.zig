//! the gargoyle in play: into his statues and out of them, his rake, his end

const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_gargoyle = @import("../../../entity/mob/gargoyle.zig");
const Scene = @import("../../Scene.zig");
const Tiles = @import("../../../world/grid.zig").Tiles;
const statue = @import("../statue.zig");
const mob_voice = @import("voice.zig");

const step_ticks = 14;
const foot_px = 8;
// so near somebody stands before him as he sits there
const near = fixed.sub(76);
const chest = 14;
// what he did not spit runs back down him so long after a rake
const sinks_at = entity_mob_gargoyle.row.attacks[0].recover - 7;
const level_of = entity_mob_gargoyle.level_of;

const raising = [entity_mob_gargoyle.levels][2]recipe.Id{
    .{ .gargoyle_raises_1, .gargoyle_raises_1_b },
    .{ .gargoyle_raises_2, .gargoyle_raises_2_b },
    .{ .gargoyle_raises_3, .gargoyle_raises_3_b },
};

/// after his turn: into a statue, out of it, and what he does between two
pub fn turned(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    if (mobs.own.of(i).level == 0) return comes(scene, i);
    if (!mobs.alive(i)) return ends(scene, i);
    const feet = mobs.feet(i);
    if (event == .windup) mob_voice.say_one(scene, i, &raising[level_of(mobs, i) - 1]);
    if (event == .lunge) rakes(scene, i);
    if (event == .fetch) {
        scene.parts.burst(.chalk, feet, chest, 16, 2, 1.2);
        scene.parts.burst(.dust, feet, 1, 8, 1.2, 0.2);
        scene.juice.shake = @max(scene.juice.shake, 3);
        mob_voice.say_one(scene, i, &[_]recipe.Id{ .gargoyle_bursts, .gargoyle_bursts_b });
    }
    if (event == .slam) {
        scene.parts.burst(.dust, feet, 1, 8, 1.1, 0.2);
        scene.parts.burst(.stone, feet, chest, 5, 1, 1);
        scene.juice.shake = @max(scene.juice.shake, 2);
        mob_voice.say_one(scene, i, &[_]recipe.Id{ .gargoyle_sets, .gargoyle_sets_b });
    }
    if (mobs.state[i] == .own) moves(scene, i) else wants(scene, i);
    if (mobs.state[i] == .recover and mobs.timer[i] == sinks_at)
        mob_voice.say_one(scene, i, &[_]recipe.Id{ .gargoyle_sinks, .gargoyle_sinks_b });
    if (mobs.walked[i] and scene.tick % step_ticks == 0) {
        const left = scene.tick / step_ticks % 2 == 0;
        const side: i32 = if (left) -foot_px else foot_px;
        mob_voice.say(scene, i, if (left) .gargoyle_step_1 else .gargoyle_step_2);
        scene.parts.burst(.dust, feet + fixed.from_px(.{ side, 0 }), 1, 4, 0.7, 0.15);
    }
}

// the first tick of him: one of the three, in any of his statues
fn comes(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const place: @Vector(2, u32) = @bitCast(mobs.home[i]);
    const roll = Rng.hash(scene.tick, place[0] ^ place[1]);
    entity_mob_gargoyle.comes_as(mobs, i, roll);
    // where none is about he is flesh from the start
    const k = statue.next(scene, i, roll) orelse return;
    entity_mob_gargoyle.sits(mobs, i, k, statue.feet_of(k), statue.look_of(k).out());
}

// a drop falls in him each time his eyes open: that is the one he is in
fn drips(scene: Scene, i: usize) void {
    const since = statue.looks_out(scene.tick, entity_mob_gargoyle.statue_of(scene.mobs, i));
    if (since != 0) return;
    mob_voice.say_one(scene, i, &[_]recipe.Id{ .gargoyle_drips, .gargoyle_drips_b });
}

/// his claw is in the player, and what he spat with it
pub fn hits(scene: Scene, i: usize) void {
    mob_voice.say(scene, i, .gargoyle_drenches);
}

fn moves(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    switch (entity_mob_gargoyle.phase_of(mobs, i)) {
        .stone => {
            // nothing holds him in there any more
            if (mobs.shield[i].hot()) return bursts(scene, i);
            drips(scene, i);
            const seen = scene.player.feet_middle() - feet;
            if (!fixed.within(seen, .{ 0, 0 }, near)) return;
            entity_mob_gargoyle.bides(mobs, i, Rng.hash(scene.tick, @intCast(i)));
        },
        .wakes => {
            if (mobs.timer[i] == entity_mob_gargoyle.wakes_ticks - 1)
                mob_voice.say_one(scene, i, &[_]recipe.Id{ .gargoyle_wakes, .gargoyle_wakes_b });
            if (scene.tick % 4 == 0) scene.parts.burst(.chalk, feet, chest, 2, 0.9, 0.7);
        },
        .homes, .enters => if (mobs.shield[i].hot() or !statue.stands(scene, i))
            entity_mob_gargoyle.turns_back(mobs, i),
        .fails => falls_off(scene, i),
        .stalks, .slips => {},
    }
}

// chalk climbs him and drops, as often as he tries
pub const try_ticks = entity_mob_gargoyle.fails_ticks / 3;

const tries = [_]recipe.Id{ .gargoyle_tries_1, .gargoyle_tries_2, .gargoyle_tries_3 };

fn falls_off(scene: Scene, i: usize) void {
    const left = scene.mobs.timer[i];
    // the ticks run from the last but one down
    const nth = tries.len - 1 - @min(left / try_ticks, tries.len - 1);
    if (left % try_ticks == try_ticks - 1) mob_voice.say(scene, i, tries[nth]);
    if (left % try_ticks != 1) return;
    scene.parts.burst(.chalk, scene.mobs.feet(i), 6, 9, 1.3, 0.8);
}

fn wants(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.state[i] == .chase and in_solid(scene, i)) return steps_out(scene, i);
    if (!entity_mob_gargoyle.wants_home(mobs, i)) return;
    if (mobs.shield[i].hot()) {
        if (mobs.state[i] == .chase) entity_mob_gargoyle.fails(mobs, i);
        return;
    }
    // the last to break has heated him: one who never had any fights on
    const k = statue.next(scene, i, null) orelse return;
    entity_mob_gargoyle.homes(mobs, i, k, statue.feet_of(k), statue.look_of(k).out());
}

// torn out of a statue sideways (a chain, a gale) he stands before it
fn in_solid(scene: Scene, i: usize) bool {
    return Tiles.first_solid_in(scene.solid, scene.mobs.base_of(i)) != null;
}

fn steps_out(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const k = entity_mob_gargoyle.statue_of(mobs, i);
    const at = entity_mob_gargoyle.front_of(statue.feet_of(k), statue.look_of(k).out());
    mobs.pos[i] += at - mobs.feet(i);
}

fn rakes(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const reach = fixed.scale(mobs.aim[i], fixed.sub(26));
    const at = mobs.feet(i) + reach;
    scene.parts.burst(.clod, at, 1, 7, 1.3, 1.2);
    scene.parts.burst(.spark, at, 2, 5, 1.8, 0.9);
    mob_voice.say_one(scene, i, &[_]recipe.Id{ .gargoyle_rakes, .gargoyle_rakes_b });
}

// three are broken and he sits in the last: it bursts off him
fn bursts(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    statue.breaks(scene, entity_mob_gargoyle.statue_of(mobs, i), mobs.shield[i].cracks);
    entity_mob_gargoyle.turns_back(mobs, i);
}

/// ticks of his end: chalk at last, his claw still up, and the wind takes it from there down
pub const End = struct {
    pub const set = 26;
    pub const dust_ticks = 9;
    pub const dusts = 5;
    const last = set + dusts * dust_ticks;

    pub fn gone(left: u16) u16 {
        return entity_mob_gargoyle.row.death - left;
    }
};

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] == 0) return;
    const gone = End.gone(mobs.timer[i]);
    const feet = mobs.feet(i);
    if (gone == 1) {
        // his end is drawn from the side alone
        mobs.face[i] = .{ if (mobs.face[i][0] < 0) -fixed.one else fixed.one, 0 };
        scene.parts.burst(.blood, feet, chest, 14, 2, 1.4);
        mob_voice.say(scene, i, .gargoyle_death);
    }
    if (gone < End.set or gone >= End.last) return;
    if (gone == End.set) mob_voice.say(scene, i, .gargoyle_goes);
    const down = @as(f32, @floatFromInt(gone - End.set)) / (End.last - End.set);
    const off: i32 = @as(i32, @intCast(Rng.hash(scene.tick, end_salt) % 25)) - 12;
    const at = feet + fixed.from_px(.{ off, 0 });
    for (0..2) |_| scene.parts.emit(.chalk, at, 38 * (1 - down) + 2, .{ 1.6, -0.1, 0.5 });
}

const end_salt = 0x2e0;
