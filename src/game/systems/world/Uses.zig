//! the held consumables put to use: flares burning on the ground, the slow heal, the bait

const std = @import("std");
const catalog = @import("../../items/catalog.zig");
const lighting = @import("../../world/lighting.zig");
const player_health = @import("../../player/health.zig");
const fight_hp = @import("../../fight/hp.zig");
const FightScene = @import("../fight/Scene.zig");
const overworld = @import("../../world/overworld.zig");
const Status = @import("../../entities/Status.zig");
const interact = @import("interact.zig");
const engine = @import("engine");

const Uses = @This();

const max_flares = 4;
// four hours of the clock: most of a night lit, the place marked from afar
pub const flare_ticks = 4 * lighting.ticks_per_hour;
pub const flare_light: catalog.Light = .{ .radius = 80, .color = 0xff3820 };
pub const toss_px = 28;
const toss_step = 4;
pub const flare_height = 5;
// the bait is laid with full annoying stacks, dropping one by one on the status clock
const bait_stack_ticks = Status.rules.get(.annoying).ticks;
pub const bait_ticks = Status.rules.get(.annoying).max * bait_stack_ticks;
// a swat at the bait: how wide it is to a blow, the scent it throws off
const bait_box_px = 6;
const swat_wisps = 4;
const spark_every = 9;
const ember_every = 4;
const scent_every = 6;
const shimmer_every = 3;
// a mob shied off by the light goes for a point this far past its give up range
const shy_past_px = 16;

pub const Spot = struct {
    at: @Vector(2, f32) = .{ 0, 0 },
    left: u16 = 0,

    pub fn live(self: Spot) bool {
        return self.left > 0;
    }
};
// Slowheal's dose: a half heart a stack, one stack ending every mend tick
pub const mend_halves = Status.rules.get(.mend).max;

flares: engine.Pool(Spot, max_flares) = .{},
bait: Spot = .{},

// the hands are free to use a thing: standing, walking or running
fn hands_free(mode: @import("../../Player.zig").Mode) bool {
    return switch (mode) {
        .idle, .walk, .run => true,
        .roll, .attack, .morph => false,
    };
}

// E with nothing else in reach: the held consumable is used, false when none is held; a
// slow heal while one runs or at full health is refused (the tired sound, nothing taken)
pub fn use_held(self: *Uses, scene: FightScene) bool {
    const item = scene.inventory.held() orelse return false;
    const effect = catalog.table.get(item).effect;
    if (effect == .none or !hands_free(scene.player.mode)) return false;
    const needless = effect == .mend and
        (mending(scene) or scene.vitals.health >= scene.skilltree.max_health);
    if (needless) {
        scene.cue(.tired, scene.kit().tired, 0);
        return true;
    }
    if (!scene.inventory.take(item)) return false;
    const ahead = landing(scene);
    switch (effect) {
        .none => unreachable,
        .flare => {
            self.flares.take().* = .{ .at = ahead, .left = flare_ticks };
            scene.parts.burst(.zap, ahead, flare_height, 10, 1.4, 1.2);
            scene.sounds.insert(.flare_strike);
        },
        .mend => {
            const every = Status.rules.get(.mend).ticks;
            for (1..mend_halves + 1) |k| {
                scene.statuses.add(.player, .mend, @intCast(every * k), mend_halves);
            }
            scene.sounds.insert(.slowheal);
            scene.parts.burst(.balm, scene.player.feet_middle(), 8, 8, 0.6, 0.4);
        },
        .bait => {
            self.bait = .{ .at = ahead, .left = bait_ticks };
            scene.parts.burst(.scent, ahead, 2, 6, 0.5, 0.4);
            scene.sounds.insert(.bait_drop);
        },
    }
    return true;
}

// where a flare or the bait lands: a short toss ahead, kept off the hands so the mobs it
// draws are not on you; short of the first wall on the way
fn landing(scene: FightScene) @Vector(2, f32) {
    const from = scene.player.feet_middle();
    const dir = scene.player.dir.ahead();
    var at = interact.feet_and_reach(scene.player)[1];
    var d: f32 = interact.talk_reach_px + toss_step;
    while (d <= toss_px) : (d += toss_step) {
        const next = @Vector(2, f32){ from[0] + dir[0] * d, from[1] + dir[1] * d };
        if (scene.solid[overworld.tile_index(next)]) break;
        at = next;
    }
    return at;
}

// one tick: flares and the bait burn down, the slow heal gives its half hearts
pub fn step(self: *Uses, scene: FightScene) void {
    const parts = scene.parts;
    for (&self.flares.items) |*flare| if (flare.left > 0) {
        flare.left -= 1;
        if (flare.left % ember_every == 0) {
            const velocity = [3]f32{ parts.range(-0.15, 0.15), 0, parts.range(0.3, 0.5) };
            const at = [2]f32{ flare.at[0] + parts.range(-1, 1), flare.at[1] };
            parts.emit(.ember, at, flare_height, velocity);
        }
        if (flare.left % spark_every == 0) {
            const velocity = [3]f32{
                parts.range(-0.6, 0.6),
                parts.range(-0.3, 0.3),
                parts.range(0.6, 1.1),
            };
            parts.emit(.zap, flare.at, flare_height, velocity);
        }
    };
    if (self.bait.left > 0) {
        self.bait.left -= 1;
        if (self.bait.left % scent_every == 0) {
            const velocity = [3]f32{ parts.range(-0.1, 0.1), 0, parts.range(0.15, 0.25) };
            const at = [2]f32{ self.bait.at[0] + parts.range(-2, 2), self.bait.at[1] };
            parts.emit(.scent, at, 2, velocity);
        }
    }
    if (mending(scene) and scene.tick % shimmer_every == 0) {
        const feet = scene.player.feet();
        const at = @Vector(2, f32){ feet[0] + parts.range(0, feet[2]), feet[1] + feet[3] };
        parts.emit(.balm, at, parts.range(2, 14), .{ 0, 0, parts.range(0.1, 0.25) });
    }
}

pub fn mending(scene: FightScene) bool {
    return scene.statuses.stacks(.player, .mend) > 0;
}

// stacks that ran out this tick: each of Slowheal's gives its half heart
pub fn dropped(scene: FightScene, drop: Status.Drop) void {
    if (drop.kind != .mend or drop.carrier != .player) return;
    const hp = @as(u16, drop.n) * fight_hp.half_heart;
    scene.vitals.health = player_health.heal(scene.vitals.health, hp, scene.skilltree.max_health);
    scene.parts.burst(.balm, scene.player.feet_middle(), 10, 4, 0.5, 0.5);
}

/// the bait's annoying stacks: full when laid, one fewer each stack's time, none once gone
pub fn bait_stacks(self: *const Uses) u3 {
    return @intCast((self.bait.left + bait_stack_ticks - 1) / bait_stack_ticks);
}

pub fn bait_box(self: *const Uses) [4]f32 {
    const half = bait_box_px / 2;
    return .{ self.bait.at[0] - half, self.bait.at[1] - half, bait_box_px, bait_box_px };
}

// a mob's blow lands on the bait: it does nothing to it, only shakes the scent loose
pub fn swatted(self: *Uses, scene: FightScene) void {
    scene.parts.burst(.scent, self.bait.at, 2, swat_wisps, 0.6, 0.5);
    scene.play_at(.bait_swat, self.bait.at[0]);
}

// the burning flare lighting mob i or the player, if any
fn lighting_flare(
    self: *const Uses,
    mid: @Vector(2, f32),
    player_at: @Vector(2, f32),
) ?@Vector(2, f32) {
    for (self.flares.items) |flare| if (flare.left > 0) {
        const lit = flare_light.radius;
        const lights = engine.vecmath.near(flare.at, mid, lit) or
            engine.vecmath.near(flare.at, player_at, lit);
        if (lights) return flare.at;
    };
    return null;
}

/// by night a burning flare lighting mob i or the player `me` scares a shy one off: the
/// point it flees to
pub fn shied(
    self: *Uses,
    scene: FightScene,
    i: usize,
    player_at: @Vector(2, f32),
) ?@Vector(2, f32) {
    const mobs = scene.mobs;
    if (!mobs.row(i).shies_light or !lighting.is_night(scene.hour)) return null;
    const mid = mobs.middle(i);
    const flare = lighting_flare(self, mid, player_at) orelse return null;
    return away_from(mobs.row(i).senses.give_up, mid, flare);
}

// past the give up range, straight away from the light: a chase breaks off, nothing is spotted
fn away_from(give_up: f32, mid: @Vector(2, f32), light: @Vector(2, f32)) @Vector(2, f32) {
    const offset = mid - light;
    const len = engine.vecmath.len(offset);
    const dir: @Vector(2, f32) = if (len < 0.001)
        .{ 0, 1 }
    else
        .{ offset[0] / len, offset[1] / len };
    const far = give_up + shy_past_px;
    return .{ mid[0] + dir[0] * far, mid[1] + dir[1] * far };
}

test "away: past the give up range from where the mob stands, away from the light" {
    const t = std.testing;
    const away = away_from(150, .{ 100, 100 }, .{ 90, 100 });
    try t.expect(away[0] - 100 > 150 and away[1] == 100);
    const stays = away_from(150, .{ 5, 5 }, .{ 5, 5 });
    try t.expect(
        engine.vecmath.near(stays, .{ 5, 5 }, 170) and !engine.vecmath.near(stays, .{ 5, 5 }, 150),
    );
}
