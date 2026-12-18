//! Shears in play: the second snip, back hits, grip, the run through (kb/design/weapons.txt)

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const Scene = @import("../Scene.zig");
const EntityMobFatigue = @import("../../entity/mob/Fatigue.zig");
const EntityStatus = @import("../../entity/Status.zig");
const fight_hit = @import("../fight/hit.zig");
const fight_weapon_shears = @import("../../fight/weapon/shears.zig");
const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");
const Lane = @import("Lane.zig");

const Shears = @This();

// the run through under way: a plain dash's px a tick, or the mob or dummy it runs past
dash_px: f32 = 0,
past: ?fight_hit.Target = null,
carry_left: f32 = 0,

/// the blade drawn after the off hand and the run through moved the player (lead)
pub fn blade(self: *Shears, context: Context, box: ?[4]f32) ?[4]f32 {
    self.lead(context.scene);
    const player = context.scene.player;
    return if (context.held == .shears) player.sword_box() else box;
}

/// the off hand's blade on a snip and the run through: a snip's second blade cuts again what the
/// first one cut; the run measures the mob ahead as its blades come out, carries the player
/// past it and turns round behind it (with none in reach a plain dash, no turn)
fn lead(self: *Shears, scene: Scene) void {
    const player = scene.player;
    if (player.fighter() != .shears or player.mode != .attack) return;
    const spec = player.spec();
    if (fight_weapon_shears.snips(player.move) and player.mode_ticks == spec.windup +
        fight_weapon_shears.second_cut)
    {
        scene.swing.* = .{ .second = true };
        const strike = scene.kit().strike.get(player.move);
        scene.cue(.shears_snip_off, strike, 0);
    }
    if (player.move != .charged) return;
    if (player.mode_ticks == spec.windup) self.* = plan(scene, spec.active);
    if (spec.out(player.mode_ticks)) {
        const ticks_left: f32 = @floatFromInt(spec.windup + spec.active - player.mode_ticks);
        const stride = if (self.past) |target|
            self.to_past(scene, target) / ticks_left
        else
            self.dash_px;
        const ahead = player.dir.ahead();
        self.carry_left -= stride;
        Lane.carry(scene, self.past, .{ ahead[0] * stride, ahead[1] * stride });
    }
    if (player.mode_ticks != spec.windup + spec.active) return;
    const past = self.past orelse return;
    if (Lane.of(player).passed(Lane.body_of(scene, past))) player.dir = player.dir.opposite();
}

// px still to run to end `run_past` beyond the far edge of what the run aims past where it
// stands now, never back and never past the run's most
fn to_past(self: *Shears, scene: Scene, past: fight_hit.Target) f32 {
    const far = Lane.of(scene.player).to_far(Lane.body_of(scene, past));
    return std.math.clamp(far + fight_weapon_shears.run_past, 0, self.carry_left);
}

// the nearest body in the run's reach (the run then aims past it); none, a plain dash
fn plan(scene: Scene, ticks: u16) Shears {
    const past = Lane.of(scene.player).nearest(scene, fight_weapon_shears.run_reach);
    const plain = fight_weapon_shears.run_px / @as(f32, @floatFromInt(ticks));
    return .{ .dash_px = plain, .past = past, .carry_left = fight_weapon_shears.run_most };
}

/// `mob` null: the dummy; a snip's second cut a bit weaker, one in the back (before the blow
/// turns it round) twice as deep
pub fn bite(_: *Shears, context: Context, base: u16, mob: ?usize, from: @Vector(2, f32)) Bite {
    const first = if (context.scene.swing.second) fight_weapon_shears.second(base) else base;
    const i = mob orelse return .{ .damage = first };
    const back = behind(context.scene, i, from);
    return .{ .damage = if (back) first *| 2 else first, .back = back };
}

fn behind(scene: Scene, i: usize, from: @Vector(2, f32)) bool {
    const off = scene.mobs.middle(i) - engine_fixed.from_floats(from);
    const away = engine_fixed.unit_or(off, .{ 0, 0 });
    return EntityMobFatigue.face_of(away, scene.mobs.face[i]) == .back;
}

/// a cut landed on mob i: a back cut bites with its own sound, and with Snap shut (the
/// level 3 node) puts its lamp out, a stun stack; the scissor snap grips what it caught, it
/// stands where it is
pub fn cut(_: *Shears, context: Context, blow: Blow) void {
    if (blow.taken == 0) return;
    const scene = context.scene;
    const i = blow.mob;
    const from = blow.from;
    const back = blow.back;
    const at = scene.mobs.middle_px(i)[0];
    if (back) scene.play_at(.shears_back, at);
    if (back and scene.skilltree.has_class_art(.shears)) {
        const max = EntityStatus.max_for(scene.mobs.kind[i], .stun);
        if (scene.statuses.stun(.mob(i), max, 1)) scene.play_at(.shears_stun, at);
    }
    const move = scene.player.move;
    if (move != .heavy and move != .heavy2) return;
    scene.mobs.grab(i, engine_fixed.from_floats(from), fight_weapon_shears.grip_ticks);
    scene.play_at(.shears_grip, at);
}
