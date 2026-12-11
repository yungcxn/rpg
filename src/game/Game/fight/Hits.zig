//! what the player's blows, bolts and spells hit: dummy, mobs and objects

const std = @import("std");
const art = @import("../../art/art.zig");
const overworld = @import("../../world/overworld.zig");
const sfx = @import("../../audio/sfx.zig");
const recipes = @import("recipes");
const mobs_mod = @import("../../entities/mobs/Mobs.zig");
const Fatigue = @import("../../entities/mobs/Fatigue.zig");
const combat = @import("../../fight/combat.zig");
const Shots = @import("Shots.zig");
const tripod = @import("../../entities/mobs/tripod.zig");
const Particles = @import("../world/Particles.zig");
const Fallow = @import("../weapons/Fallow.zig");
const Dreck = @import("../weapons/Dreck.zig");
const Shears = @import("../weapons/Shears.zig");
const Reach = @import("../weapons/Reach.zig");
const Knocks = @import("../weapons/Knocks.zig");
const Fire = @import("../scrolls/Fire.zig");
const Thunder = @import("../scrolls/Thunder.zig");
const Carry = @import("Carry.zig");
const Game = @import("../../Game.zig");
const Dummy = @import("../../entities/Dummy.zig");
const facing_vec = Game.facing_vec;
const hit_stop_ticks = Game.hit_stop_ticks;
const howl_radius = Game.howl_radius;
const impact_ticks = Game.impact_ticks;
const shake_ticks = Game.shake_ticks;
const wreck_sound = Game.wreck_sound;
pub const stop_per_hp = 1;
pub const shake_per_hp = 2;
pub const down_stop = 3;
pub const impact_damage = 3;
pub const clink_stop_ticks = 2;
// the nova reaches this far from the caster's feet
pub const nova_radius = 34.0;
pub const nova_sparks = 10;
pub const howl_cost = 5.0 * 60.0;
pub const object_inset = 2;
pub const object_size = 12;
pub const soda_every_mob = 2;
pub const crack_sparks = 3;
pub const snap_scrap = 6;
pub const collapse_hold = 2;
pub const collapse_dust = 10;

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
const Swings = std.enums.EnumArray(combat.Motion, recipes.Sfx);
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

pub fn swing_of(w: combat.Weapon, m: combat.Motion) recipes.Sfx {
    return swings.get(w).get(m);
}

pub fn strike(self: *Game, blade: [4]f32) void {
    const s = self.player.spec();
    const w = self.player.fighter();
    const box = further(blade, self.player.dir, self.edge.reach(w));
    const had = self.swing.landed or self.swing.mobs != 0;
    const gain = self.edge.bonus(w) + self.blade_gain(w);
    const honed = s.damage + gain;
    if (!self.swing.kicked) {
        self.swing.kicked = true;
        Particles.graze(self, box);
        Game.Clouds.cut(self, box);
    }
    if (!self.swing.landed and overlap(box, Dummy.body(self.world.dummy))) {
        self.swing.landed = true;
        hit_dummy(self, switch (self.player.dir) {
            .left => -1,
            .right => 1,
            else => if (self.dummy.hits % 2 == 0) -1 else 1,
        }, honed, gain);
        const d = self.world.dummy;
        const at = [2]f32{ d[0] + Dummy.hit_at[0], d[1] + Dummy.hit_at[1] };
        Particles.blade_hit(self, at, d[1] + Dummy.foot_dy, self.player.feet_middle());
        gain_mana(self, 1);
    }
    for (0..self.mobs.n) |i| {
        comptime std.debug.assert(mobs_mod.max <= @bitSizeOf(u16));
        const bit = @as(u16, 1) << @intCast(i);
        if (self.swing.mobs & bit != 0 or !self.mobs.alive(i)) continue;
        if (!overlap(box, self.mobs.body_of(i))) continue;
        self.swing.mobs |= bit;
        const from = self.player.feet_middle();
        const back = Shears.behind(self, i, from);
        const damage = Shears.damage(honed + combat.classes.get(w).mob_bonus, back);
        const breaks = breaks_guard(w, self.player.move, self.mobs.state[i]);
        const poise = guard_break(self, i, breaks, s.poise);
        const sound = Reach.hit_sound(self) orelse sounds_of(w).hit;
        const blow = Fatigue.blow_of(s.motion, self.player.move);
        const m = self.mobs.middle(i);
        Particles.blade_hit(self, m, m[1] + Game.feet_dy(self.mobs.kind[i]), from);
        const taken = hit_mob_plain(self, i, blow, damage, gain, poise, from, sound);
        if (breaks and self.mobs.open(i) and long_collapse(self, w)) collapse(self, i);
        if (taken > 0 and fire_swift(self, w)) Fire.ignite(self, i, fire_swift_stacks);
        gain_mana(self, @floatFromInt(taken));
        // FIXME: the weapons' own on hit hooks as an if chain on w (and Shears.behind, Reach's
        // hit_sound asked for every weapon): each weapon's cut and sound in the weapon table
        // Game.zig's FIXME asks for, one call here
        if (w == .fallow and taken > 0) Fallow.cut(self, i);
        if (w == .dreck and taken > 0) Dreck.cut(self, i);
        if (w == .shears and taken > 0) Shears.cut(self, i, from, back);
        if (w == .reach and taken > 0) Reach.cut(self, i);
        if (taken > 0) Knocks.struck(self, i, s, from);
    }
    if (!had and (self.swing.landed or self.swing.mobs != 0)) {
        self.edge.landed(w, self.player.move);
        if (self.edge.honed and hedge_wall(self, w)) Game.Hedge.raise(self, box);
    }
    for (self.world.obj_pos, 0..) |p, i| {
        if (self.gone.isSet(i) or !overlap(box, object_box(p))) continue;
        if (self.world.obj_kind[i] == .rock) {
            if (self.swing.rang) continue;
            self.swing.rang = true;
            const foot = p[1] + art.tile_px - 1;
            Particles.blade_hit(self, .{ p[0] + 8, p[1] + 8 }, foot, self.player.feet_middle());
        }
        _ = hit_object(self, i);
    }
}

// gain: the damage the hone and the blade level add, taken but never felt (kb/design/combat.txt hit
// feel): stop, shake and flash read the move's own
pub fn hit_dummy(self: *Game, side: i8, damage: u8, gain: u8) void {
    const d = self.world.dummy;
    self.dummy.hit(side);
    impact_by(self, damage -| gain, false);
    const at = [2]f32{ d[0] + Dummy.hit_at[0], d[1] + Dummy.hit_at[1] };
    const foot = d[1] + Dummy.foot_dy;
    const from = [2]f32{ at[0] - @as(f32, @floatFromInt(side)) * art.tile_px, at[1] };
    Particles.spray_off(self, .straw, at, foot, from, 4 + 2 * @as(usize, damage));
    Particles.spray_off(self, .chaff, at, foot, from, 3 + @as(usize, damage));
    const pan = sfx.pan_of(at[0] - self.player.feet_middle()[0]);
    self.hit_cue(.thwack, self.kit().hit.get(.dummy), pan);
}

pub fn hit_mob(self: *Game, i: usize, damage: u8, poise: u8, from: [2]f32, sound: sfx.Sfx) u8 {
    return hit_mob_plain(self, i, .push, damage, 0, poise, from, sound);
}

pub fn hit_mob_plain(
    self: *Game,
    i: usize,
    blow: Fatigue.Blow,
    damage: u8,
    gain: u8,
    poise: u8,
    from: [2]f32,
    sound: sfx.Sfx,
) u8 {
    const m = self.mobs.middle(i);
    const before = self.mobs.hp[i];
    const hit = self.mobs.hit_by(i, from, damage, poise, blow);
    const taken = before - self.mobs.hp[i];
    const foot = m[1] + Game.feet_dy(self.mobs.kind[i]);
    if (hit == .clink) {
        const own = sounds_of(self.player.fighter()).clink;
        const clink: sfx.Sfx = own orelse if (self.mobs.kind[i] == .crab) .crab_clink else .clink;
        Particles.spark_off(self, m, foot, from, 8);
        self.play_at(clink, m[0]);
        self.hit_stop = clink_stop_ticks;
        return 0;
    }
    const heard: ?sfx.Sfx = switch (hit) {
        .rolled => .wheel_roll,
        .turned => .banger_turn,
        .slipped, .toppled => .tripod_slip,
        else => null,
    };
    if (heard) |s| self.play_at(s, m[0]);
    if (hit == .rolled) {
        self.parts.burst(.dust, .{ m[0], foot + 1 }, 1, 6, 1.0, 0.2);
        self.hit_stop = clink_stop_ticks;
        return 0;
    }
    const down = hit == .down;
    const plates = self.mobs.fatigue[i];
    if (plates.ago == 0) plate_off(self, plates.news, m, foot, from);
    impact_by(self, taken -| gain, down or hit == .broke);
    Particles.spark_off(self, m, foot, from, 5 + taken);
    Particles.spray_off(self, .oil, m, foot, from, 2 + @as(usize, taken));
    const pan = sfx.pan_of(m[0] - self.player.feet_middle()[0]);
    if (!down) {
        self.hit_cue(sound, self.kit().hit.get(.mob), pan);
        return taken;
    }
    wreck(self, i);
    return taken;
}

/// mob j struck by another's blow, blast or beam from `from`: a full hit through its poise;
/// felled it falls as a player's blow would fell it
pub fn mob_blow(self: *Game, j: usize, harm: u8, from: [2]f32, sparks: usize) void {
    const r = &self.mobs;
    if (!r.alive(j)) return;
    const at = r.middle(j);
    Particles.spark_off(self, at, at[1] + Game.feet_dy(r.kind[j]), from, sparks);
    if (r.hit(j, from, harm, r.row(j).poise) == .down) wreck(self, j);
}

/// mob i falls: the down sound, scrap and oil burst off, its wreck sound, maybe a soda
pub fn wreck(self: *Game, i: usize) void {
    const m = self.mobs.middle(i);
    const foot = m[1] + Game.feet_dy(self.mobs.kind[i]);
    const pan = sfx.pan_of(m[0] - self.player.feet_middle()[0]);
    self.put(.mob_down, sfx.full, pan, 0);
    Particles.burst_off(self, .scrap, m, foot, 8, 1.4);
    Particles.burst_off(self, .oil, m, foot, 4, 1.1);
    self.parts.burst(.spark, .{ m[0], foot + 1 }, foot - m[1], 10, 1.4, 1.6);
    const sound = wreck_sound(self.mobs.kind[i]);
    if (self.mobs.kind[i] == .tripod) {
        const lens = tripod.lens_at(&self.mobs, i);
        const ground = self.mobs.feet(i);
        self.parts.burst(.fleck, ground, ground[1] - lens[1], 9, 1.3, 1.2);
    }
    self.play_at(sound, m[0]);
    if (i % soda_every_mob == 0) Carry.spawn_drop(self, .{ m[0] - 8, m[1] - 8 }, .soda);
}

// a crack ticks and sheds a few sparks, a snap cracks loud and throws the plate's scrap
fn plate_off(self: *Game, news: Fatigue.Mark, m: [2]f32, foot: f32, from: [2]f32) void {
    switch (news) {
        .cracked, .crazed => {
            self.play_at(.plate_crack, m[0]);
            Particles.spark_off(self, m, foot, from, crack_sparks);
        },
        .snapped => {
            self.play_at(.plate_snap, m[0]);
            Particles.burst_off(self, .scrap, m, foot, snap_scrap, 1.3);
        },
        else => {},
    }
}

// `box` reaching `px` further ahead
fn further(box: [4]f32, dir: art.Dir, px: f32) [4]f32 {
    return switch (dir) {
        .right => .{ box[0], box[1], box[2] + px, box[3] },
        .left => .{ box[0] - px, box[1], box[2] + px, box[3] },
        .down => .{ box[0], box[1], box[2], box[3] + px },
        .up => .{ box[0], box[1] - px, box[2], box[3] + px },
    };
}

// a guard breaking class's heavy into a tucked or braced mob
fn breaks_guard(w: combat.Weapon, m: combat.Move, state: mobs_mod.State) bool {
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
// FIXME: the level 3 class perks are spread: Hedge wall has Hedge.zig, Long collapse and Fire
// swift live here as tests on w plus collapse(), the rest in their weapon files: one place
// per weapon (the weapon table, Game.zig FIXME), and the howl below, the one cast built
// inline in cast(), joins Ring.zig or a file of its own
fn hedge_wall(self: *const Game, w: combat.Weapon) bool {
    return w == .hedgecutter and self.tree.has_class_art(.hedgecutter);
}

// Long collapse, the Bridgebreaker's level 3 perk (kb/design/weapons.txt class perks)
fn long_collapse(self: *const Game, w: combat.Weapon) bool {
    return w == .bridgebreaker and self.tree.has_class_art(.bridgebreaker);
}

// Fire swift, Wren's level 3 perk (kb/design/weapons.txt class perks): the lunge out of a parry
// sets what it hits burning
fn fire_swift(self: *const Game, w: combat.Weapon) bool {
    return w == .wren and self.edge.lunge_far and self.tree.has_class_art(.wren);
}

const fire_swift_stacks = 1;

// the broken guard stays open twice as long; the mob sags in a groan and its dust
fn collapse(self: *Game, i: usize) void {
    self.mobs.timer[i] *|= collapse_hold;
    const m = self.mobs.middle(i);
    const foot = m[1] + Game.feet_dy(self.mobs.kind[i]);
    self.parts.burst(.dust, .{ m[0], foot + 1 }, 1, collapse_dust, 1.2, 0.3);
    self.play_at(.long_collapse, m[0]);
}

test "exhaustive: guard break: only a class's heavies into a tuck or brace break the bar" {
    try @import("engine").exhaustive.optimized_only();
    var g = Game.init_plain(&overworld.baked);
    g.mobs = .init(g.world.mob_homes[0..1], &.{.crab});
    const holds = g.mobs.row(0).guard.?.holds;
    for (std.enums.values(combat.Weapon)) |w| for (std.enums.values(combat.Move)) |m| {
        for (std.enums.values(mobs_mod.State)) |state| for (0..13) |poise| for (0..13) |bar| {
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
pub fn burst_at(self: *Game, at: [2]f32, radius: f32, damage: u8, poise: u8) u16 {
    const near = struct {
        fn in(a: [2]f32, b: [2]f32, r: f32) bool {
            const dx = a[0] - b[0];
            const dy = a[1] - b[1];
            return dx * dx + dy * dy < r * r;
        }
    }.in;
    const b = Dummy.body(self.world.dummy);
    if (near(.{ b[0] + b[2] / 2, b[1] + b[3] - 4 }, at, radius)) {
        hit_dummy(self, if (b[0] + b[2] / 2 > at[0]) 1 else -1, damage, 0);
    }
    var standing: u16 = 0;
    for (0..self.mobs.n) |i| {
        if (!self.mobs.alive(i) or !near(self.mobs.middle(i), at, radius)) continue;
        _ = hit_mob(self, i, damage, poise, at, .clank);
        if (self.mobs.alive(i)) standing |= @as(u16, 1) << @intCast(i);
    }
    for (self.world.obj_pos, 0..) |p, i| {
        if (self.gone.isSet(i) or !near(.{ p[0] + 8, p[1] + 10 }, at, radius)) continue;
        _ = hit_object(self, i);
    }
    return standing;
}

// a landed parry: the class's stamina back, its lunge reaching further for a while
pub fn parried(self: *Game) void {
    const w = self.player.fighter();
    const full: f32 = @floatFromInt(self.tree.stamina_max);
    self.stamina = @min(full, self.stamina + combat.classes.get(w).parry_refund);
    self.edge.parried(w, self.tick);
}

pub fn impact_by(self: *Game, damage: u8, felled: bool) void {
    const more = damage -| 1;
    const extra: u8 = if (felled) down_stop else 0;
    self.hit_stop = hit_stop_ticks + more * stop_per_hp + extra;
    self.shake = shake_ticks + more * shake_per_hp;
    if (felled or damage >= impact_damage) self.impact = impact_ticks;
}

pub fn hit_object(self: *Game, i: usize) bool {
    const p = self.world.obj_pos[i];
    switch (self.world.obj_kind[i]) {
        .bush => Carry.cut_bush(self, i),
        .pot => {
            Carry.remove_object(self, i);
            const foot = p[1] + art.tile_px - 1;
            Particles.burst_off(self, .shard, .{ p[0] + 8, p[1] + 10 }, foot, 6, 1);
            self.parts.burst(.dust, .{ p[0] + 8, p[1] + art.tile_px }, 1, 3, 0.4, 0.2);
            self.sounds.insert(.shatter);
        },
        .rock => {
            const at = [2]f32{ p[0] + 8, p[1] + 8 };
            Particles.spark_off(self, at, p[1] + art.tile_px - 1, self.player.feet_middle(), 8);
            const pan = sfx.pan_of(p[0] + 8 - self.player.feet_middle()[0]);
            self.hit_cue(.clink, self.kit().hit.get(.rock), pan);
            self.hit_stop = clink_stop_ticks;
            return false;
        },
    }
    return true;
}

pub fn gain_mana(self: *Game, damage: f32) void {
    self.player.landed = true;
    self.mana = @min(combat.max_mana, self.mana + damage * combat.mana_per_damage);
}

pub fn cast(self: *Game, c: combat.Cast) void {
    const s = self.player.spec();
    const mid = self.player.feet_middle();
    switch (c) {
        // the cannon's shot flies with its art (forms/Cyborg.zig drawn); until then no arm casts it
        .none, .shot => {},
        .fork => Thunder.fork(self, 1),
        .fork_big => Thunder.fork(self, 2),
        .strike, .strike_big => Thunder.call(self),
        .twin_balls => Fire.twin(self),
        .fire_circle => Fire.toggle(self),
        .inferno => Fire.throw(self),
        .howl => {
            self.ring.start(mid, true);
            self.sounds.insert(.howl);
            self.hush.start(mid);
            self.shake = shake_ticks;
            self.wolf_time = @max(0, self.wolf_time - howl_cost);
            const r2 = howl_radius * howl_radius;
            for (0..self.mobs.n) |i| {
                const m = self.mobs.middle(i);
                const dx = m[0] - mid[0];
                const dy = m[1] - mid[1];
                if (!self.mobs.alive(i) or dx * dx + dy * dy >= r2) continue;
                _ = self.mobs.hit(i, mid, 0, s.poise);
            }
        },
    }
}

pub fn object_box(p: [2]f32) [4]f32 {
    return .{ p[0] + object_inset, p[1] + object_inset, object_size, object_size };
}

// FIXME: mobs/mobs/vec.zig overlaps is the same fn: one, in the shared vector helpers
// (Game/FIXME.txt)
pub fn overlap(a: [4]f32, b: [4]f32) bool {
    return a[0] < b[0] + b[2] and a[0] + a[2] > b[0] and a[1] < b[1] + b[3] and a[1] + a[3] > b[1];
}

pub fn riposte_target(self: *const Game) ?usize {
    const box = self.player.reach_box(combat.spec(self.player.fighter(), .riposte));
    for (0..self.mobs.n) |i| {
        if (self.mobs.open(i) and overlap(box, self.mobs.body_of(i))) return i;
    }
    return null;
}
