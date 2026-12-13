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

/// what the current swing has already hit, so a blade out for many ticks hits each thing once
pub const Swing = struct {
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
const particles = @import("../world/particles.zig");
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
const game_sound = @import("../sound.zig");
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

pub fn strike(self: *Game, blade: [4]f32) void {
    const s = self.player.spec();
    const w = self.player.fighter();
    const box = further(blade, self.player.dir, self.edge.reach(w));
    const had = self.swing.landed or self.swing.mobs.count() != 0;
    const honed = combat.leveled(s.damage, self.blade_gain(w)) + self.edge.bonus(w);
    if (!self.swing.kicked) {
        self.swing.kicked = true;
        particles.graze(self, box);
        clouds.cut(self, box);
    }
    if (!self.swing.landed and engine.vecmath.overlaps(box, Dummy.body(overworld.baked.dummy))) {
        self.swing.landed = true;
        hit_dummy(self, switch (self.player.dir) {
            .left => -1,
            .right => 1,
            else => if (self.dummy.hits % 2 == 0) -1 else 1,
        }, honed, combat.weight(self.player.move));
        const d = overworld.baked.dummy;
        const at = d + Dummy.hit_at;
        particles.blade_hit(self, at, d[1] + Dummy.foot_dy, self.player.feet_middle());
        self.player.landed = true;
    }
    var met = self.mobs.meet(box, .body, &self.swing.mobs);
    while (met.next()) |i| {
        const from = self.player.feet_middle();
        const back = shears.behind(self, i, from);
        const damage = shears.damage(honed + combat.classes.get(w).mob_bonus, back);
        const breaks = breaks_guard(w, self.player.move, self.mobs.state[i]);
        const poise = guard_break(self, i, breaks, s.poise);
        const sound = Reach.hit_sound(self) orelse sounds_of(w).hit;
        const blow = Fatigue.blow_of(s.motion, self.player.move);
        const m = self.mobs.middle(i);
        particles.blade_hit(self, m, self.mobs.foot_y(i), from);
        const weight = combat.weight(self.player.move);
        const taken = hit_mob_plain(self, i, blow, weight, damage, poise, from, sound);
        if (self.player.move == .riposte) {
            const left: u16 = @intCast(s.total() - self.player.mode_ticks);
            self.mobs.keep_down(i, left + combat.riposte_lead);
        }
        if (breaks and self.mobs.open(i) and perks.long_collapse(self, w)) perks.collapse(self, i);
        if (taken > 0 and perks.fire_swift(self, w)) fire.ignite(self, i, perks.fire_swift_stacks);
        self.player.landed = true;
        if (taken > 0) weapons.cut(self, w, i, from, back);
        if (taken > 0) Knocks.struck(self, i, s, from);
    }
    if (!had and (self.swing.landed or self.swing.mobs.count() != 0)) {
        self.edge.landed(w, self.player.move);
        if (self.edge.honed and perks.hedge_wall(self, w)) Hedge.raise(self, box);
    }
    for (overworld.baked.obj_pos, 0..) |p, i| {
        if (self.progress.gone.isSet(i) or !engine.vecmath.overlaps(box, object_box(p))) continue;
        if (overworld.baked.obj_kind[i] == .rock) {
            if (self.swing.rang) continue;
            self.swing.rang = true;
            const foot = p[1] + engine.layout.tile_px - 1;
            const middle = p + @as(@Vector(2, f32), @splat(half_tile));
            particles.blade_hit(self, middle, foot, self.player.feet_middle());
        }
        _ = hit_object(self, i);
    }
}

pub fn hit_dummy(self: *Game, side: i8, damage: u16, weight: combat.Weight) void {
    const d = overworld.baked.dummy;
    self.dummy.hit(side);
    impact_by(self, weight, false);
    const at = d + Dummy.hit_at;
    const foot = d[1] + Dummy.foot_dy;
    const from = @Vector(2, f32){
        at[0] - @as(f32, @floatFromInt(side)) * engine.layout.tile_px,
        at[1],
    };
    const halves = damage / player_health.half_heart;
    particles.spray_off(self, .straw, at, foot, from, 4 + 2 * @as(usize, halves));
    particles.spray_off(self, .chaff, at, foot, from, 3 + @as(usize, halves));
    const pan = sfx.pan_of(at[0] - self.player.feet_middle()[0]);
    game_sound.hit_cue(self, .thwack, game_sound.sound_kit(self).hit.get(.dummy), pan);
}

pub fn hit_mob(
    self: *Game,
    i: usize,
    weight: combat.Weight,
    damage: u16,
    poise: u8,
    from: @Vector(2, f32),
    sound: recipes.Id,
) u16 {
    return hit_mob_plain(self, i, .push, weight, damage, poise, from, sound);
}

pub fn hit_mob_plain(
    self: *Game,
    i: usize,
    blow: Fatigue.Blow,
    weight: combat.Weight,
    damage: u16,
    poise: u8,
    from: @Vector(2, f32),
    sound: recipes.Id,
) u16 {
    const m = self.mobs.middle(i);
    const before = self.mobs.hp[i];
    const hit = self.mobs.hit_by(i, from, damage, poise, blow);
    const taken = before - self.mobs.hp[i];
    const foot = self.mobs.foot_y(i);
    if (hit == .clink) {
        const own = sounds_of(self.player.fighter()).clink;
        const mob_clink: recipes.Id = if (self.mobs.kind[i] == .crab) .crab_clink else .clink;
        const clink = own orelse mob_clink;
        particles.spark_off(self, m, foot, from, 8);
        game_sound.play_at(self, clink, m[0]);
        self.hit_stop = clink_stop_ticks;
        return 0;
    }
    const heard: ?recipes.Id = switch (hit) {
        .rolled => .wheel_roll,
        .turned => .banger_turn,
        .slipped, .toppled => .tripod_slip,
        else => null,
    };
    if (heard) |s| game_sound.play_at(self, s, m[0]);
    if (hit == .rolled) {
        self.parts.burst(.dust, .{ m[0], foot + 1 }, 1, 6, 1.0, 0.2);
        self.hit_stop = clink_stop_ticks;
        return 0;
    }
    const down = hit == .down;
    const plates = self.mobs.fatigue[i];
    if (plates.ago == 0) plate_off(self, plates.news, m, foot, from);
    impact_by(self, weight, down or hit == .broke);
    const halves = taken / player_health.half_heart;
    particles.spark_off(self, m, foot, from, 5 + @as(usize, halves));
    particles.spray_off(self, .oil, m, foot, from, 2 + @as(usize, halves));
    const pan = sfx.pan_of(m[0] - self.player.feet_middle()[0]);
    if (!down) {
        game_sound.hit_cue(self, sound, game_sound.sound_kit(self).hit.get(.mob), pan);
        return taken;
    }
    wreck(self, i);
    return taken;
}

/// mob j struck by another's blow, blast or beam from `from`: a full hit through its poise;
/// felled it falls as a player's blow would fell it
pub fn mob_blow(self: *Game, j: usize, harm: u16, from: @Vector(2, f32), sparks: usize) void {
    const r = &self.mobs;
    if (!r.alive(j)) return;
    const at = r.middle(j);
    particles.spark_off(self, at, r.foot_y(j), from, sparks);
    if (r.hit(j, from, harm, r.row(j).poise) == .down) wreck(self, j);
}

/// mob i falls: the down sound, scrap and oil burst off, its wreck sound, maybe a soda
pub fn wreck(self: *Game, i: usize) void {
    const m = self.mobs.middle(i);
    const foot = self.mobs.foot_y(i);
    const pan = sfx.pan_of(m[0] - self.player.feet_middle()[0]);
    game_sound.put(self, .mob_down, engine.Mixer.full, pan, 0);
    particles.burst_off(self, .scrap, m, foot, 8, 1.4);
    particles.burst_off(self, .oil, m, foot, 4, 1.1);
    self.parts.burst(.spark, .{ m[0], foot + 1 }, foot - m[1], 10, 1.4, 1.6);
    const sound = mob_cues.wreck_sound(self.mobs.kind[i]);
    if (self.mobs.kind[i] == .tripod) {
        const lens = tripod.lens_at(&self.mobs, i);
        const ground = self.mobs.feet(i);
        self.parts.burst(.fleck, ground, ground[1] - lens[1], 9, 1.3, 1.2);
    }
    game_sound.play_at(self, sound, m[0]);
    if (i % soda_every_mob == 0) carry.spawn_drop(self, .{ m[0] - 8, m[1] - 8 }, .soda);
}

// a crack ticks and sheds a few sparks, a snap cracks loud and throws the plate's scrap
fn plate_off(
    self: *Game,
    news: Fatigue.Mark,
    m: @Vector(2, f32),
    foot: f32,
    from: @Vector(2, f32),
) void {
    switch (news) {
        .cracked, .crazed => {
            game_sound.play_at(self, .plate_crack, m[0]);
            particles.spark_off(self, m, foot, from, crack_sparks);
        },
        .snapped => {
            game_sound.play_at(self, .plate_snap, m[0]);
            particles.burst_off(self, .scrap, m, foot, snap_scrap, 1.3);
        },
        else => {},
    }
}

// `box` reaching `px` further ahead
fn further(box: [4]f32, dir: engine.Strip.Dir, px: f32) [4]f32 {
    return switch (dir) {
        .right => .{ box[0], box[1], box[2] + px, box[3] },
        .left => .{ box[0] - px, box[1], box[2] + px, box[3] },
        .down => .{ box[0], box[1], box[2], box[3] + px },
        .up => .{ box[0], box[1] - px, box[2], box[3] + px },
    };
}

// a guard breaking class's heavy into a tucked or braced mob
fn breaks_guard(w: combat.Weapon, m: combat.Move, state: mob_types.State) bool {
    const guarded = state == .guard or state == .brace;
    return combat.classes.get(w).guard_break and combat.is_heavy(m) and guarded;
}

// a breaking blow takes the mob's whole bar and more than its guard holds
fn guard_break(self: *const Game, i: usize, breaks: bool, poise: u8) u8 {
    if (!breaks) return poise;
    const holds = if (self.mobs.row(i).guard) |g| g.holds else 0;
    return @max(poise, self.mobs.poise[i], holds);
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
pub fn burst_at(self: *Game, at: @Vector(2, f32), radius: f32, damage: u16, poise: u8) Mobs.Set {
    const dummy = Dummy.feet(overworld.baked.dummy);
    if (engine.vecmath.near(dummy, at, radius)) {
        hit_dummy(self, if (dummy[0] > at[0]) 1 else -1, damage, .heavy);
    }
    var standing: Mobs.Set = .empty;
    for (0..self.mobs.n) |i| {
        if (!self.mobs.alive(i) or !engine.vecmath.near(self.mobs.middle(i), at, radius)) continue;
        _ = hit_mob(self, i, .heavy, damage, poise, at, .clank);
        if (self.mobs.alive(i)) standing.set(i);
    }
    for (overworld.baked.obj_pos, 0..) |p, i| {
        const middle = @Vector(2, f32){ p[0] + half_tile, p[1] + 10 };
        if (self.progress.gone.isSet(i) or !engine.vecmath.near(middle, at, radius)) continue;
        _ = hit_object(self, i);
    }
    return standing;
}

// a landed parry: the class's stamina back, its lunge reaching further for a while
pub fn parried(self: *Game) void {
    const w = self.player.fighter();
    const full: f32 = @floatFromInt(self.skilltree.stamina_max);
    self.vitals.stamina = @min(full, self.vitals.stamina + combat.classes.get(w).parry_refund);
    self.edge.parried(w, self.tick);
}

pub fn impact_by(self: *Game, weight: combat.Weight, felled: bool) void {
    const feel = feels.get(weight);
    const extra: u8 = if (felled) down_stop else 0;
    self.hit_stop = @max(self.hit_stop, @min(feel.stop + extra, max_stop));
    self.shake = @max(self.shake, feel.shake);
    if (feel.flash) self.impact = impact_ticks;
}

pub fn hit_object(self: *Game, i: usize) bool {
    const p = overworld.baked.obj_pos[i];
    switch (overworld.baked.obj_kind[i]) {
        .bush => carry.cut_bush(self, i),
        .pot => {
            carry.remove_object(self, i);
            const foot = p[1] + engine.layout.tile_px - 1;
            particles.burst_off(self, .shard, .{ p[0] + half_tile, p[1] + 10 }, foot, 6, 1);
            self.parts.burst(
                .dust,
                .{ p[0] + half_tile, p[1] + engine.layout.tile_px },
                1,
                3,
                0.4,
                0.2,
            );
            self.sounds.insert(.shatter);
        },
        .rock => {
            const at = p + @as(@Vector(2, f32), @splat(half_tile));
            particles.spark_off(
                self,
                at,
                p[1] + engine.layout.tile_px - 1,
                self.player.feet_middle(),
                8,
            );
            const pan = sfx.pan_of(p[0] + half_tile - self.player.feet_middle()[0]);
            game_sound.hit_cue(self, .clink, game_sound.sound_kit(self).hit.get(.rock), pan);
            self.hit_stop = clink_stop_ticks;
            return false;
        },
    }
    return true;
}

pub fn cast(self: *Game, c: combat.Cast) void {
    switch (c) {
        // the cannon's shot flies with its art (forms/cyborg.zig drawn); until then no arm casts it
        .none, .shot => {},
        .fork => Thunder.fork(self, 1),
        .fork_big => Thunder.fork(self, 2),
        .strike, .strike_big => Thunder.call(self, c == .strike_big),
        .twin_balls => fire.twin(self),
        .fire_circle => fire.toggle(self),
        .inferno => fire.throw(self),
        .howl => howl.cast(self),
    }
}

pub fn object_box(p: @Vector(2, f32)) [4]f32 {
    return .{ p[0] + object_inset, p[1] + object_inset, object_size, object_size };
}

pub fn riposte_target(self: *const Game) ?usize {
    const box = self.player.reach_box(combat.spec(self.player.fighter(), .riposte));
    for (0..self.mobs.n) |i| {
        if (self.mobs.open(i) and engine.vecmath.overlaps(box, self.mobs.body_of(i))) return i;
    }
    return null;
}
