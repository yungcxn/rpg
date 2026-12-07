//! what the player's blows, bolts and spells hit: dummy, machines and objects

const std = @import("std");
const art = @import("../art/art.zig");
const world_mod = @import("../land/world.zig");
const sfx = @import("../audio/sfx.zig");
const sounds = @import("sounds");
const robots_mod = @import("../machines/robots.zig");
const Fatigue = @import("../fight/Fatigue.zig");
const combat = @import("../fight/combat.zig");
const spells = @import("../fight/spells.zig");
const tripod = @import("../machines/tripod.zig");
const Effects = @import("Effects.zig");
const Carry = @import("Carry.zig");
const Game = @import("../Game.zig");
const Dummy = @import("Dummy.zig");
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
pub const bolt_out = 8.0;
pub const bolt_up = 10.0;
pub const nova_sparks = 10;
pub const howl_cost = 5.0 * 60.0;
pub const object_inset = 2;
pub const object_size = 12;
pub const soda_every_robot = 2;
pub const bolt_glow_z = 20;
pub const crack_sparks = 3;
pub const snap_scrap = 6;

// the sounds of each weapon class (audio/sounds/weapons.zig, a row by the class's name)
const weapon_sounds = blk: {
    var t: std.enums.EnumArray(combat.Weapon, sounds.WeaponSounds) = undefined;
    for (std.enums.values(combat.Weapon)) |w| t.set(w, @field(sounds.weapon_sounds, @tagName(w)));
    break :blk t;
};

pub fn sounds_of(w: combat.Weapon) sounds.WeaponSounds {
    return weapon_sounds.get(w);
}

// the swing a class's move starts with: its motion's own (a row field by the motion's name),
// else the class's plain swing
const Swings = std.enums.EnumArray(combat.Motion, sounds.Sfx);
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

pub fn swing_of(w: combat.Weapon, m: combat.Motion) sounds.Sfx {
    return swings.get(w).get(m);
}

pub fn strike(self: *Game, blade: [4]f32) void {
    const s = self.player.spec();
    const w = self.player.fighter();
    const box = further(blade, self.player.dir, self.edge.reach(w));
    const had = self.swing.landed or self.swing.robots != 0;
    const gain = self.edge.bonus(w) + self.blade_gain(w);
    const honed = s.damage + gain;
    if (!self.swing.kicked) {
        self.swing.kicked = true;
        Effects.graze(self, box);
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
        Effects.blade_hit(self, at, d[1] + Dummy.foot_dy, self.player.feet_middle());
        gain_mana(self, 1);
    }
    for (0..self.robots.n) |i| {
        comptime std.debug.assert(robots_mod.max <= @bitSizeOf(u16));
        const bit = @as(u16, 1) << @intCast(i);
        if (self.swing.robots & bit != 0 or !self.robots.alive(i)) continue;
        if (!overlap(box, self.robots.body_of(i))) continue;
        self.swing.robots |= bit;
        const damage = honed + combat.classes.get(w).robot_bonus;
        const poise = guard_break(self, i, s.poise);
        const from = self.player.feet_middle();
        const sound = sounds_of(w).hit;
        const blow = Fatigue.blow_of(s.motion, self.player.move);
        const m = self.robots.middle(i);
        Effects.blade_hit(self, m, m[1] + Game.feet_dy(self.robots.kind[i]), from);
        const taken = hit_machine(self, i, blow, damage, gain, poise, from, sound);
        gain_mana(self, @floatFromInt(taken));
    }
    if (!had and (self.swing.landed or self.swing.robots != 0))
        self.edge.landed(w, self.player.move);
    for (self.world.obj_pos, 0..) |p, i| {
        if (self.gone.isSet(i) or !overlap(box, object_box(p))) continue;
        if (self.world.obj_kind[i] == .rock) {
            if (self.swing.rang) continue;
            self.swing.rang = true;
            const foot = p[1] + art.tile_px - 1;
            Effects.blade_hit(self, .{ p[0] + 8, p[1] + 8 }, foot, self.player.feet_middle());
        }
        _ = hit_object(self, i);
    }
}

// gain: the damage the hone and the blade level add, taken but never felt (kb/design.txt hit
// feel): stop, shake and flash read the move's own
pub fn hit_dummy(self: *Game, side: i8, damage: u8, gain: u8) void {
    const d = self.world.dummy;
    self.dummy.hit(side);
    impact_by(self, damage -| gain, false);
    const at = [2]f32{ d[0] + Dummy.hit_at[0], d[1] + Dummy.hit_at[1] };
    const foot = d[1] + Dummy.foot_dy;
    const from = [2]f32{ at[0] - @as(f32, @floatFromInt(side)) * art.tile_px, at[1] };
    Effects.spray_off(self, .straw, at, foot, from, 4 + 2 * @as(usize, damage));
    Effects.spray_off(self, .chaff, at, foot, from, 3 + @as(usize, damage));
    const pan = sfx.pan_of(at[0] - self.player.feet_middle()[0]);
    self.hit_cue(.thwack, self.kit().hit.get(.dummy), pan);
}

pub fn hit_robot(self: *Game, i: usize, damage: u8, poise: u8, from: [2]f32, sound: sfx.Sfx) u8 {
    return hit_machine(self, i, .push, damage, 0, poise, from, sound);
}

pub fn hit_machine(
    self: *Game,
    i: usize,
    blow: Fatigue.Blow,
    damage: u8,
    gain: u8,
    poise: u8,
    from: [2]f32,
    sound: sfx.Sfx,
) u8 {
    const m = self.robots.middle(i);
    const before = self.robots.hp[i];
    const hit = self.robots.hit_by(i, from, damage, poise, blow);
    const taken = before - self.robots.hp[i];
    const foot = m[1] + Game.feet_dy(self.robots.kind[i]);
    if (hit == .clink) {
        const own = sounds_of(self.player.fighter()).clink;
        const clink: sfx.Sfx = own orelse if (self.robots.kind[i] == .crab) .crab_clink else .clink;
        Effects.spark_off(self, m, foot, from, 8);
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
    const plates = self.robots.fatigue[i];
    if (plates.ago == 0) plate_off(self, plates.news, m, foot, from);
    impact_by(self, taken -| gain, down or hit == .broke);
    Effects.spark_off(self, m, foot, from, 5 + taken);
    Effects.spray_off(self, .oil, m, foot, from, 2 + @as(usize, taken));
    const pan = sfx.pan_of(m[0] - self.player.feet_middle()[0]);
    if (!down) {
        self.hit_cue(sound, self.kit().hit.get(.robot), pan);
        return taken;
    }
    self.put(.robot_down, sfx.full, pan, 0);
    Effects.burst_off(self, .scrap, m, foot, 8, 1.4);
    Effects.burst_off(self, .oil, m, foot, 4, 1.1);
    self.parts.burst(.spark, .{ m[0], foot + 1 }, foot - m[1], 10, 1.4, 1.6);
    const wreck = wreck_sound(self.robots.kind[i]);
    if (self.robots.kind[i] == .tripod) {
        const lens = tripod.lens_at(&self.robots, i);
        const ground = self.robots.feet(i);
        self.parts.burst(.fleck, ground, ground[1] - lens[1], 9, 1.3, 1.2);
    }
    self.play_at(wreck, m[0]);
    if (i % soda_every_robot == 0) Carry.spawn_drop(self, .{ m[0] - 8, m[1] - 8 }, .soda);
    return taken;
}

// a crack ticks and sheds a few sparks, a snap cracks loud and throws the plate's scrap
fn plate_off(self: *Game, news: Fatigue.Mark, m: [2]f32, foot: f32, from: [2]f32) void {
    switch (news) {
        .cracked, .crazed => {
            self.play_at(.plate_crack, m[0]);
            Effects.spark_off(self, m, foot, from, crack_sparks);
        },
        .snapped => {
            self.play_at(.plate_snap, m[0]);
            Effects.burst_off(self, .scrap, m, foot, snap_scrap, 1.3);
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

fn guard_break(self: *const Game, i: usize, poise: u8) u8 {
    const holds = if (self.robots.row(i).guard) |g| g.holds else 0;
    const w = self.player.fighter();
    return breaking(w, self.player.move, self.robots.state[i], poise, self.robots.poise[i], holds);
}

// a guard breaking class's heavy into a tucked or braced robot takes its whole bar and more
// than its guard holds
fn breaking(
    w: combat.Weapon,
    m: combat.Move,
    state: robots_mod.State,
    poise: u8,
    bar: u8,
    holds: u8,
) u8 {
    if (!combat.classes.get(w).guard_break or !combat.is_heavy(m)) return poise;
    if (state != .guard and state != .brace) return poise;
    return @max(poise, bar, holds);
}

test "exhaustive: guard break: only a class's heavies tuck or brace, then the bar breaks" {
    try @import("../dev/exhaustive.zig").optimized_only();
    for (std.enums.values(combat.Weapon)) |w| for (std.enums.values(combat.Move)) |m| {
        for (std.enums.values(robots_mod.State)) |state| for (0..13) |poise| for (0..13) |bar| {
            for (0..9) |holds| {
                const p: u8 = @intCast(poise);
                const out = breaking(w, m, state, p, @intCast(bar), @intCast(holds));
                const guarded = state == .guard or state == .brace;
                const breaks = combat.classes.get(w).guard_break and combat.is_heavy(m) and guarded;
                try std.testing.expect(out >= p);
                if (!breaks) try std.testing.expectEqual(p, out);
                if (breaks) try std.testing.expect(out >= bar and out >= holds);
            }
        };
    };
    try std.testing.expect(combat.classes.get(.great).guard_break);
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
            Effects.burst_off(self, .shard, .{ p[0] + 8, p[1] + 10 }, p[1] + art.tile_px - 1, 6, 1);
            self.parts.burst(.dust, .{ p[0] + 8, p[1] + art.tile_px }, 1, 3, 0.4, 0.2);
            self.sounds.insert(.shatter);
        },
        .rock => {
            const at = [2]f32{ p[0] + 8, p[1] + 8 };
            Effects.spark_off(self, at, p[1] + art.tile_px - 1, self.player.feet_middle(), 8);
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
        .none => {},
        .bolt => {
            const d = facing_vec(self.player.dir);
            const at = [2]f32{ mid[0] + d[0] * bolt_out, mid[1] - bolt_up + d[1] * bolt_out };
            self.bolts.spawn(at, d, s.damage);
            self.sounds.insert(.bolt);
        },
        .nova => {
            const r = spells.nova_radius;
            const near = struct {
                fn in(a: [2]f32, b: [2]f32) bool {
                    const dx = a[0] - b[0];
                    const dy = a[1] - b[1];
                    return dx * dx + dy * dy < r * r;
                }
            }.in;
            self.ring.start(mid, false);
            self.parts.burst(.spark, mid, 4, nova_sparks, 1.8, 1.2);
            self.sounds.insert(.nova);
            self.shake = shake_ticks;
            const b = Dummy.body(self.world.dummy);
            if (near(.{ b[0] + b[2] / 2, b[1] + b[3] - 4 }, mid)) {
                hit_dummy(self, if (b[0] + b[2] / 2 > mid[0]) 1 else -1, s.damage, 0);
            }
            for (0..self.robots.n) |i| {
                if (self.robots.alive(i) and near(self.robots.middle(i), mid)) {
                    _ = hit_robot(self, i, s.damage, s.poise, mid, .clank);
                }
            }
            for (self.world.obj_pos, 0..) |p, i| {
                if (self.gone.isSet(i) or !near(.{ p[0] + 8, p[1] + 10 }, mid)) continue;
                _ = hit_object(self, i);
            }
        },
        .howl => {
            self.ring.start(mid, true);
            self.sounds.insert(.howl);
            self.hush.start(mid);
            self.shake = shake_ticks;
            self.wolf_time = @max(0, self.wolf_time - howl_cost);
            const r2 = howl_radius * howl_radius;
            for (0..self.robots.n) |i| {
                const m = self.robots.middle(i);
                const dx = m[0] - mid[0];
                const dy = m[1] - mid[1];
                if (!self.robots.alive(i) or dx * dx + dy * dy >= r2) continue;
                _ = self.robots.hit(i, mid, 0, s.poise);
            }
        },
    }
}

pub fn fly_bolts(self: *Game) void {
    self.bolts.fly();
    if (self.tick % 2 == 0) for (self.bolts.pos[0..self.bolts.n]) |b| {
        const p = &self.parts;
        const v = [3]f32{ p.range(-0.2, 0.2), p.range(-0.1, 0.1), p.range(-0.1, 0.1) };
        p.emit(.trail, .{ b[0], b[1] + bolt_up }, bolt_glow_z, v);
    };
    var i: usize = 0;
    while (i < self.bolts.n) {
        const at = self.bolts.pos[i];
        const back = [2]f32{ at[0] - self.bolts.vel[i][0], at[1] - self.bolts.vel[i][1] };
        if (!bolt_target(self, i, self.bolts.box(i), back)) {
            i += 1;
            continue;
        }
        const ground = [2]f32{ at[0], at[1] + bolt_up };
        self.parts.burst(.trail, ground, bolt_glow_z, 8, 1.2, 0);
        self.parts.burst(.spark, ground, bolt_glow_z, 3, 1, 0.8);
        self.play_at(.bolt_hit, at[0]);
        self.bolts.kill(i);
    }
}

pub fn bolt_target(self: *Game, i: usize, box: [4]f32, back: [2]f32) bool {
    if (world_mod.first_solid_in(&self.solid, box) != null) return true;
    if (overlap(box, Dummy.body(self.world.dummy))) {
        hit_dummy(self, if (self.bolts.vel[i][0] < 0) -1 else 1, self.bolts.damage[i], 0);
        return true;
    }
    for (0..self.robots.n) |r| {
        if (!self.robots.alive(r) or !overlap(box, self.robots.body_of(r))) continue;
        _ = hit_robot(self, r, self.bolts.damage[i], combat.bolt_poise, back, .bolt_hit);
        return true;
    }
    for (self.world.obj_pos, 0..) |p, o| {
        if (self.gone.isSet(o) or !overlap(box, object_box(p))) continue;
        _ = hit_object(self, o);
        return true;
    }
    return false;
}

fn object_box(p: [2]f32) [4]f32 {
    return .{ p[0] + object_inset, p[1] + object_inset, object_size, object_size };
}

pub fn overlap(a: [4]f32, b: [4]f32) bool {
    return a[0] < b[0] + b[2] and a[0] + a[2] > b[0] and a[1] < b[1] + b[3] and a[1] + a[3] > b[1];
}

pub fn riposte_target(self: *const Game) ?usize {
    const box = self.player.reach_box(combat.spec(self.player.fighter(), .riposte));
    for (0..self.robots.n) |i| {
        if (self.robots.open(i) and overlap(box, self.robots.body_of(i))) return i;
    }
    return null;
}
