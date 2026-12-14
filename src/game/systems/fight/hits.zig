//! what the player's blows, bolts and spells hit: dummy, mobs and objects

const std = @import("std");
const weapons = @import("../weapons.zig");
const perks = @import("../weapons/perks.zig");
const howl = @import("../forms/howl.zig");

/// a thing a blow, a chain or a shot can hit
pub const Target = union(enum) {
    dummy,
    mob: u8,
    object: u16,

    pub fn middle(t: Target, game: *const Game) @Vector(2, f32) {
        return switch (t) {
            .mob => |i| game.mobs.middle(i),
            .dummy => engine.vecmath.middle(Dummy.body(overworld.baked.dummy)),
            .object => |i| engine.vecmath.middle(object_box(overworld.baked.obj_pos[i])),
        };
    }
};

/// what the current swing has already hit, so a blade out for many ticks hits each thing once;
/// second: Shears' off hand cutting again (systems/weapons/shears.zig)
pub const Swing = struct {
    second: bool = false,
    landed: bool = false,
    rang: bool = false,
    kicked: bool = false,
    mobs: Mobs.Set = .empty,
};
const half_tile = engine.layout.tile_px / 2;
const overworld = @import("../../world/overworld.zig");
const sfx = @import("../../audio/sfx.zig");
const recipes = @import("recipes");
const Mobs = @import("../../entities/Mobs.zig");
const Fatigue = @import("../../entities/mobs/Fatigue.zig");
const combat = @import("../../fight/combat.zig");
const tripod = @import("../../entities/mobs/tripod.zig");
const particles = @import("../fx/particles.zig");
const shears = @import("../weapons/shears.zig");
const Reach = @import("../weapons/Reach.zig");
const Knocks = @import("../weapons/Knocks.zig");
const fire = @import("../scrolls/fire.zig");
const Thunder = @import("../scrolls/Thunder.zig");
const carry = @import("carry.zig");
const Game = @import("../../Game.zig");
const Dummy = @import("../../entities/Dummy.zig");
const engine = @import("engine");
const mob_cues = @import("../../entities/mobs/cues.zig");
const clouds = @import("../world/clouds.zig");
const Hedge = @import("../weapons/Hedge.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const game_sound = @import("../audio/sound.zig");
const test_util = @import("../test_util.zig");
const player_health = @import("../../player/health.zig");
const down_stop = 3;
pub const max_stop = 9;
const Feel = struct { stop: u8, shake: u8, flash: bool };
const feels = std.EnumArray(combat.Weight, Feel).init(.{
    .graze = .{ .stop = 0, .shake = 0, .flash = false },
    .light = .{ .stop = hit_stop_ticks, .shake = shake_ticks, .flash = false },
    .heavy = .{ .stop = 5, .shake = 9, .flash = true },
    .big = .{ .stop = 7, .shake = 12, .flash = true },
});
const clink_stop_ticks = 2;
// the nova reaches this far from the caster's feet
const object_inset = 2;
const object_size = 12;
const soda_every_mob = 2;
pub const crack_sparks = 3;
const snap_scrap = 6;

// the sounds of each weapon class (audio/recipes/weapons.zig, a row by the class's name)
const weapon_sounds = blk: {
    var t: std.enums.EnumArray(combat.Weapon, recipes.WeaponSounds) = undefined;
    for (std.enums.values(combat.Weapon)) |w| t.set(w, @field(recipes.weapon_sounds, @tagName(w)));
    break :blk t;
};

pub fn sounds_of(w: combat.Weapon) recipes.WeaponSounds {
    return weapon_sounds.get(w);
}

// the swing a class's move starts with: its motion's own (a row field by the motion's name),
// else the class's plain swing
const Swings = std.enums.EnumArray(combat.Motion, recipes.Id);
const swings = blk: {
    var t: std.enums.EnumArray(combat.Weapon, Swings) = undefined;
    for (std.enums.values(combat.Weapon)) |w| {
        const pick = weapon_sounds.get(w);
        var own: Swings = .initFill(pick.swing);
        for (std.meta.fieldNames(@TypeOf(pick.motions))) |m| {
            if (@field(pick.motions, m)) |s| own.set(@field(combat.Motion, m), s);
        }
        t.set(w, own);
    }
    break :blk t;
};

pub fn swing_of(w: combat.Weapon, m: combat.Motion) recipes.Id {
    return swings.get(w).get(m);
}

pub fn strike(game: *Game, box: [4]f32) void {
    const s = game.player.spec();
    const w = game.player.fighter();
    const had = game.swing.landed or game.swing.mobs.count() != 0;
    const honed = combat.leveled(s.damage, game.blade_gain(w)) + game.edge.bonus(w);
    if (!game.swing.kicked) {
        game.swing.kicked = true;
        particles.graze(game, box);
        clouds.cut(game, box);
    }
    if (!game.swing.landed and engine.vecmath.overlaps(box, Dummy.body(overworld.baked.dummy))) {
        game.swing.landed = true;
        hit_dummy(game, switch (game.player.dir) {
            .left => -1,
            .right => 1,
            else => if (game.dummy.hits % 2 == 0) -1 else 1,
        }, shears.damage(honed, false, game.swing.second), combat.weight(game.player.move));
        const d = overworld.baked.dummy;
        const at = d + Dummy.hit_at;
        particles.blade_hit(game, at, d[1] + Dummy.foot_dy, game.player.feet_middle());
        game.player.landed = true;
    }
    var met = game.mobs.meet(box, .body, &game.swing.mobs);
    while (met.next()) |i| {
        const from = game.player.feet_middle();
        const back = shears.behind(game, i, from);
        const base = honed + combat.classes.get(w).mob_bonus;
        const damage = shears.damage(base, back, game.swing.second);
        const breaks = breaks_guard(w, game.player.move, game.mobs.state[i]);
        const poise = guard_break(game, i, breaks, s.poise);
        const sound = Reach.hit_sound(game) orelse sounds_of(w).hit;
        const blow = Fatigue.blow_of(s.motion, game.player.move);
        const m = game.mobs.middle(i);
        particles.blade_hit(game, m, game.mobs.foot_y(i), from);
        const weight = combat.weight(game.player.move);
        const taken = hit_mob_plain(game, i, blow, weight, damage, poise, from, sound);
        if (taken > 0) if (Reach.bell_under(game)) |bell| game_sound.play_at(game, bell, m[0]);
        if (game.player.move == .riposte) {
            const left: u16 = @intCast(s.total() - game.player.mode_ticks);
            game.mobs.keep_down(i, left + combat.riposte_lead);
        }
        if (breaks and game.mobs.open(i) and perks.long_collapse(game, w)) perks.collapse(game, i);
        game.player.landed = true;
        if (taken > 0) weapons.cut(game, w, i, from, back);
        if (taken > 0) Knocks.struck(game, i, s, from);
    }
    if (!had and (game.swing.landed or game.swing.mobs.count() != 0)) {
        game.edge.landed(w, game.player.move);
        if (game.edge.honed and perks.hedge_wall(game, w)) Hedge.raise(game, box);
    }
    for (overworld.baked.obj_pos, 0..) |p, i| {
        if (game.progress.gone.isSet(i) or !engine.vecmath.overlaps(box, object_box(p))) continue;
        if (overworld.baked.obj_kind[i] == .rock) {
            if (game.swing.rang) continue;
            game.swing.rang = true;
            const foot = p[1] + engine.layout.tile_px - 1;
            const middle = p + @as(@Vector(2, f32), @splat(half_tile));
            particles.blade_hit(game, middle, foot, game.player.feet_middle());
        }
        _ = hit_object(game, i);
    }
}

pub fn hit_dummy(game: *Game, side: i8, damage: u16, weight: combat.Weight) void {
    const d = overworld.baked.dummy;
    game.dummy.hit(side);
    impact_by(game, weight, false);
    const at = d + Dummy.hit_at;
    const foot = d[1] + Dummy.foot_dy;
    const from = @Vector(2, f32){
        at[0] - @as(f32, @floatFromInt(side)) * engine.layout.tile_px,
        at[1],
    };
    const halves = damage / player_health.half_heart;
    particles.spray_off(game, .straw, at, foot, from, 4 + 2 * @as(usize, halves));
    particles.spray_off(game, .chaff, at, foot, from, 3 + @as(usize, halves));
    const pan = sfx.pan_of(at[0] - game.player.feet_middle()[0]);
    game_sound.hit_cue(game, .thwack, game_sound.sound_kit(game).hit.get(.dummy), pan);
}

pub fn hit_mob(
    game: *Game,
    i: usize,
    weight: combat.Weight,
    damage: u16,
    poise: u8,
    from: @Vector(2, f32),
    sound: recipes.Id,
) u16 {
    return hit_mob_plain(game, i, .push, weight, damage, poise, from, sound);
}

pub fn hit_mob_plain(
    game: *Game,
    i: usize,
    blow: Fatigue.Blow,
    weight: combat.Weight,
    damage: u16,
    poise: u8,
    from: @Vector(2, f32),
    sound: recipes.Id,
) u16 {
    const m = game.mobs.middle(i);
    const before = game.mobs.hp[i];
    const hit = game.mobs.hit_by(i, from, damage, poise, blow);
    const taken = before - game.mobs.hp[i];
    const foot = game.mobs.foot_y(i);
    if (hit == .clink) {
        const own = sounds_of(game.player.fighter()).clink;
        const mob_clink: recipes.Id = if (game.mobs.kind[i] == .crab) .crab_clink else .clink;
        const clink = own orelse mob_clink;
        particles.spark_off(game, m, foot, from, 8);
        game_sound.play_at(game, clink, m[0]);
        game.hit_stop = clink_stop_ticks;
        return 0;
    }
    const heard: ?recipes.Id = switch (hit) {
        .rolled => .wheel_roll,
        .turned => .banger_turn,
        .slipped, .toppled => .tripod_slip,
        else => null,
    };
    if (heard) |s| game_sound.play_at(game, s, m[0]);
    if (hit == .rolled) {
        game.parts.burst(.dust, .{ m[0], foot + 1 }, 1, 6, 1.0, 0.2);
        game.hit_stop = clink_stop_ticks;
        return 0;
    }
    const down = hit == .down;
    const plates = game.mobs.fatigue[i];
    if (plates.ago == 0) plate_off(game, plates.news, m, foot, from);
    impact_by(game, weight, down or hit == .broke);
    const halves = taken / player_health.half_heart;
    particles.spark_off(game, m, foot, from, 5 + @as(usize, halves));
    particles.spray_off(game, .oil, m, foot, from, 2 + @as(usize, halves));
    const pan = sfx.pan_of(m[0] - game.player.feet_middle()[0]);
    if (!down) {
        game_sound.hit_cue(game, sound, game_sound.sound_kit(game).hit.get(.mob), pan);
        return taken;
    }
    wreck(game, i);
    return taken;
}

/// mob j struck by another's blow, blast or beam from `from`: a full hit through its poise;
/// felled it falls as a player's blow would fell it
pub fn mob_blow(game: *Game, j: usize, harm: u16, from: @Vector(2, f32), sparks: usize) void {
    const r = &game.mobs;
    if (!r.alive(j)) return;
    const at = r.middle(j);
    particles.spark_off(game, at, r.foot_y(j), from, sparks);
    if (r.hit(j, from, harm, r.row(j).poise) == .down) wreck(game, j);
}

/// mob i falls: the down sound, scrap and oil burst off, its wreck sound, maybe a soda
pub fn wreck(game: *Game, i: usize) void {
    const m = game.mobs.middle(i);
    const foot = game.mobs.foot_y(i);
    const pan = sfx.pan_of(m[0] - game.player.feet_middle()[0]);
    game_sound.put(game, .mob_down, engine.Mixer.full, pan, 0);
    particles.burst_off(game, .scrap, m, foot, 8, 1.4);
    particles.burst_off(game, .oil, m, foot, 4, 1.1);
    game.parts.burst(.spark, .{ m[0], foot + 1 }, foot - m[1], 10, 1.4, 1.6);
    const sound = mob_cues.wreck_sound(game.mobs.kind[i]);
    if (game.mobs.kind[i] == .tripod) {
        const lens = tripod.lens_at(&game.mobs, i);
        const ground = game.mobs.feet(i);
        game.parts.burst(.fleck, ground, ground[1] - lens[1], 9, 1.3, 1.2);
    }
    game_sound.play_at(game, sound, m[0]);
    if (i % soda_every_mob == 0) carry.spawn_drop(game, .{ m[0] - 8, m[1] - 8 }, .soda);
}

// a crack ticks and sheds a few sparks, a snap cracks loud and throws the plate's scrap
fn plate_off(
    game: *Game,
    news: Fatigue.Mark,
    m: @Vector(2, f32),
    foot: f32,
    from: @Vector(2, f32),
) void {
    switch (news) {
        .cracked, .crazed => {
            game_sound.play_at(game, .plate_crack, m[0]);
            particles.spark_off(game, m, foot, from, crack_sparks);
        },
        .snapped => {
            game_sound.play_at(game, .plate_snap, m[0]);
            particles.burst_off(game, .scrap, m, foot, snap_scrap, 1.3);
        },
        else => {},
    }
}

// a guard breaking class's heavy into a tucked or braced mob
fn breaks_guard(w: combat.Weapon, m: combat.Move, state: mob_types.State) bool {
    const guarded = state == .guard or state == .brace;
    return combat.classes.get(w).guard_break and combat.is_heavy(m) and guarded;
}

// a breaking blow takes the mob's whole bar and more than its guard holds
fn guard_break(game: *const Game, i: usize, breaks: bool, poise: u8) u8 {
    if (!breaks) return poise;
    const holds = if (game.mobs.row(i).guard) |g| g.holds else 0;
    return @max(poise, game.mobs.poise[i], holds);
}

// Hedge wall, the Hedgecutter's level 3 perk (kb/design/weapons.txt class perks)
pub const hit_stop_ticks = 3;
pub const impact_ticks = 2;
pub const shake_ticks = 6;

test "exhaustive: guard break: only a class's heavies into a tuck or brace break the bar" {
    try @import("engine").exhaustive.optimized_only();
    var g = Game.init_plain();
    test_util.arena(&g, overworld.baked.mob_homes[0..1], &.{.crab});
    const holds = g.mobs.row(0).guard.?.holds;
    for (std.enums.values(combat.Weapon)) |w| for (std.enums.values(combat.Move)) |m| {
        for (std.enums.values(mob_types.State)) |state| for (0..13) |poise| for (0..13) |bar| {
            const p: u8 = @intCast(poise);
            g.mobs.poise[0] = @intCast(bar);
            const breaks = breaks_guard(w, m, state);
            const out = guard_break(&g, 0, breaks, p);
            const guarded = state == .guard or state == .brace;
            const class_breaks = combat.classes.get(w).guard_break;
            try std.testing.expectEqual(breaks, class_breaks and combat.is_heavy(m) and guarded);
            try std.testing.expect(out >= p);
            if (!breaks) try std.testing.expectEqual(p, out);
            if (breaks) try std.testing.expect(out >= bar and out >= holds);
        };
    };
    try std.testing.expect(combat.classes.get(.bridgebreaker).guard_break);
}

/// every body within `radius` of `at` takes a blast: the dummy, the mobs, the objects; the
/// mobs still standing after it, as bits
pub fn burst_at(game: *Game, at: @Vector(2, f32), radius: f32, damage: u16, poise: u8) Mobs.Set {
    const dummy = Dummy.feet(overworld.baked.dummy);
    if (engine.vecmath.near(dummy, at, radius)) {
        hit_dummy(game, if (dummy[0] > at[0]) 1 else -1, damage, .heavy);
    }
    var standing: Mobs.Set = .empty;
    for (0..game.mobs.n) |i| {
        if (!game.mobs.alive(i) or !engine.vecmath.near(game.mobs.middle(i), at, radius)) continue;
        _ = hit_mob(game, i, .heavy, damage, poise, at, .clank);
        if (game.mobs.alive(i)) standing.set(i);
    }
    for (overworld.baked.obj_pos, 0..) |p, i| {
        const middle = @Vector(2, f32){ p[0] + half_tile, p[1] + 10 };
        if (game.progress.gone.isSet(i) or !engine.vecmath.near(middle, at, radius)) continue;
        _ = hit_object(game, i);
    }
    return standing;
}

pub fn impact_by(game: *Game, weight: combat.Weight, felled: bool) void {
    const feel = feels.get(weight);
    const extra: u8 = if (felled) down_stop else 0;
    game.hit_stop = @max(game.hit_stop, @min(feel.stop + extra, max_stop));
    game.shake = @max(game.shake, feel.shake);
    if (feel.flash) game.impact = impact_ticks;
}

pub fn hit_object(game: *Game, i: usize) bool {
    const p = overworld.baked.obj_pos[i];
    switch (overworld.baked.obj_kind[i]) {
        .bush => carry.cut_bush(game, i),
        .pot => {
            carry.remove_object(game, i);
            const foot = p[1] + engine.layout.tile_px - 1;
            particles.burst_off(game, .shard, .{ p[0] + half_tile, p[1] + 10 }, foot, 6, 1);
            game.parts.burst(
                .dust,
                .{ p[0] + half_tile, p[1] + engine.layout.tile_px },
                1,
                3,
                0.4,
                0.2,
            );
            game.sounds.insert(.shatter);
        },
        .rock => {
            const at = p + @as(@Vector(2, f32), @splat(half_tile));
            particles.spark_off(
                game,
                at,
                p[1] + engine.layout.tile_px - 1,
                game.player.feet_middle(),
                8,
            );
            const pan = sfx.pan_of(p[0] + half_tile - game.player.feet_middle()[0]);
            game_sound.hit_cue(game, .clink, game_sound.sound_kit(game).hit.get(.rock), pan);
            game.hit_stop = clink_stop_ticks;
            return false;
        },
    }
    return true;
}

pub fn cast(game: *Game, c: combat.Cast) void {
    switch (c) {
        // the cannon's shot flies with its art (forms/cyborg.zig drawn); until then no arm casts it
        .none, .shot => {},
        .fork => Thunder.fork(game, 1),
        .fork_big => Thunder.fork(game, 2),
        .strike, .strike_big => Thunder.call(game, c == .strike_big),
        .twin_balls => fire.twin(game),
        .fire_circle => fire.toggle(game),
        .inferno => fire.throw(game),
        .howl => howl.cast(game),
    }
}

pub fn object_box(p: @Vector(2, f32)) [4]f32 {
    return .{ p[0] + object_inset, p[1] + object_inset, object_size, object_size };
}

pub fn riposte_target(game: *const Game) ?usize {
    const box = game.player.reach_box(combat.spec(game.player.fighter(), .riposte));
    for (0..game.mobs.n) |i| {
        if (game.mobs.open(i) and engine.vecmath.overlaps(box, game.mobs.body_of(i))) return i;
    }
    return null;
}
