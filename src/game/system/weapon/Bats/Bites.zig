//! Batcall's bites: what a nip deals, its mark, the drops drunk from the wounded flying home

nips: [nip_most]Nip = @splat(.{}),
next_nip: u8 = 0,
drops: [drop_most]Drop = @splat(.{}),
next_drop: u8 = 0,
// drops drunk since the last stack: one every third
drunk: u8 = 0,
fells: [fell_most]Fell = @splat(.{}),
next_fell: u8 = 0,
// the tick each mob was thrown up off its feet, 0: never
tossed: [entity_mob.max]u32 = @splat(0),

const Bites = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const recipe = @import("recipe");
const Scene = @import("../../Scene.zig");
const Bats = @import("../Bats.zig");
const Status = @import("../../../entity/Status.zig");
const Blood = @import("../../../player/Blood.zig");
const health = @import("../../../player/health.zig");
const fight_hit = @import("../../fight/hit.zig");
const entity_mob = @import("../../../entity/mob.zig");
const trig = @import("../../../art/form/vampire/trig.zig");
const particle_kind = @import("../../../fx/particle/kind.zig");

/// a nip on a body (px): two fangs' mark and the drops thrown off it
pub const Nip = struct {
    live: bool = false,
    tick: u32 = 0,
    x: f32 = 0,
    y: f32 = 0,
    ground: f32 = 0,
    seed: u8 = 0,
    bleeds: particle_kind.Bleed = .blood,
};
const nip_most = 32;
const nip_ticks = 24;
// a bat hangs this far over its bite
const nip_down = 5;

/// a drop flying home from a wounded body to his chest, heard and healing as it lands
pub const Drop = struct {
    live: bool = false,
    born: u32 = 0,
    x: f32 = 0,
    y: f32 = 0,
    hp: u8 = 0,
    lift: u8 = 0,
    bleeds: particle_kind.Bleed = .blood,
};
const drop_most = 24;
pub const drop_ticks = 24;
const pop_ticks = 12;
const drop_gap = 4;
const drops_a_stack = 3;

/// a mob his bats felled: its wounds burst where it stood (no balls, kb/design/forms.txt)
pub const Fell = struct {
    live: bool = false,
    tick: u32 = 0,
    x: f32 = 0,
    ground: f32 = 0,
    bleeds: particle_kind.Bleed = .blood,
};
const fell_most = 4;
const fell_ticks = 40;

pub fn wounds(scene: Scene, i: usize) u3 {
    return scene.statuses.stacks(Status.Carrier.mob(i), .wound);
}

pub fn wound(scene: Scene, i: usize) void {
    if (!scene.mobs.alive(i)) return;
    const most = Status.max_for(scene.mobs.kind[i], .wound);
    _ = scene.statuses.inflict(i, .wound, most, 1);
}

pub const Bite = struct {
    damage: u16,
    poise: u8,
    sound: recipe.Id = .vamp_nip,
    seed: usize = 0,
};

/// bats bite mob i at `at`, pushing it away from `from`: the hp taken; its mark, its fall
pub fn land(
    self: *Bites,
    scene: Scene,
    i: usize,
    at: Bats.Point,
    from: @Vector(2, i32),
    bite: Bite,
) u16 {
    const middle = fixed.float_of(scene.mobs.middle(i)[0]);
    const ground = fixed.float_of(scene.mobs.foot_y(i));
    const taken =
        fight_hit.hit_mob(scene, i, .flown, bite.damage, bite.poise, from, bite.sound);
    if (taken == 0) return 0;
    self.mark(scene, i, at, bite.seed);
    if (scene.mobs.alive(i)) return taken;
    self.fells[self.next_fell] = .{
        .live = true,
        .tick = scene.tick,
        .x = middle,
        .ground = ground,
        .bleeds = scene.mobs.row(i).bleeds,
    };
    self.next_fell = (self.next_fell + 1) % fell_most;
    return taken;
}

/// a nip's look on mob i
pub fn mark(self: *Bites, scene: Scene, i: usize, at: Bats.Point, seed: usize) void {
    self.nips[self.next_nip] = .{
        .live = true,
        .tick = scene.tick,
        .x = at.x,
        .y = at.ground - at.up + nip_down,
        .ground = at.ground,
        .seed = @truncate(seed),
        .bleeds = scene.mobs.row(i).bleeds,
    };
    self.next_nip = (self.next_nip + 1) % nip_most;
}

/// mob i thrown off its feet (its flight along the ground is Knocks')
pub fn toss(self: *Bites, scene: Scene, i: usize) void {
    self.tossed[i] = scene.tick;
}
const toss_ticks = 16;
const toss_px = 6;

/// px mob i hangs in the air at `tick`
pub fn toss_lift(self: *const Bites, i: usize, tick: u32) f32 {
    const age = tick -% self.tossed[i];
    if (self.tossed[i] == 0 or age >= toss_ticks) return 0;
    const share = @as(f64, @floatFromInt(age)) / toss_ticks;
    return @floatCast(@round(trig.sin(share * std.math.pi) * toss_px));
}

/// `count` drops leave mob i's wounds for his chest from `after` ticks on, each healing `hp`
pub fn drink(
    self: *Bites,
    scene: Scene,
    i: usize,
    at: Bats.Point,
    count: usize,
    hp: u8,
    after: u32,
) void {
    for (0..count) |k| {
        self.drops[self.next_drop] = .{
            .live = true,
            .born = scene.tick +% after +% @as(u32, @intCast(k)) * drop_gap,
            .x = at.x,
            .y = at.ground - at.up + nip_down + 1,
            .hp = hp,
            .lift = @intCast(12 + k * 4),
            .bleeds = scene.mobs.row(i).bleeds,
        };
        self.next_drop = (self.next_drop + 1) % drop_most;
    }
}

/// ticks since `born`, null before it (a drop still waiting)
pub fn age_of(tick: u32, born: u32) ?u32 {
    const age: i32 = @bitCast(tick -% born);
    return if (age < 0) null else @intCast(age);
}

/// the drops that reach him heal, every third a stack; old marks are let go
pub fn step(self: *Bites, scene: Scene) void {
    for (&self.nips) |*nip| if (nip.live and scene.tick -% nip.tick >= nip_ticks) {
        nip.live = false;
    };
    for (&self.fells) |*fell| if (fell.live and scene.tick -% fell.tick >= fell_ticks) {
        fell.live = false;
    };
    for (&self.drops) |*drop| {
        if (!drop.live) continue;
        const age = age_of(scene.tick, drop.born) orelse continue;
        if (age >= drop_ticks + pop_ticks) drop.live = false;
        if (age == drop_ticks) self.swallow(scene, drop.hp);
    }
}

fn swallow(self: *Bites, scene: Scene, hp: u8) void {
    const full = scene.skilltree.max_health;
    scene.vitals.health = health.heal(scene.vitals.health, hp, full);
    scene.play_at(.vamp_sip, scene.player.feet_middle()[0]);
    self.drunk += 1;
    if (self.drunk < drops_a_stack) return;
    self.drunk = 0;
    _ = scene.player.blood.feed(Blood.max);
}

pub fn clear(self: *Bites) void {
    for (&self.nips) |*nip| nip.live = false;
    for (&self.drops) |*drop| drop.live = false;
    for (&self.fells) |*fell| fell.live = false;
    self.drunk = 0;
}

pub fn live(self: *const Bites) bool {
    for (&self.nips) |*nip| if (nip.live) return true;
    for (&self.drops) |*drop| if (drop.live) return true;
    for (&self.fells) |*fell| if (fell.live) return true;
    return false;
}
