//! Shears in play: the second snip, back hits, grip, the run through (kb/design/weapons.txt)

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Scene = @import("../Scene.zig");
const Status = @import("../../entity/Status.zig");
const fight_hit = @import("../fight/hit.zig");
const fight_weapon_shears = @import("../../fight/weapon/shears.zig");
const class = @import("../../fight/class.zig");
const combat = @import("../../fight/combat.zig");
const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");
const WeaponLane = @import("Lane.zig");

const Shears = @This();

comptime {
    const active = class.spec(.shears, .charged).active;
    if (fight_weapon_shears.run_speed * active < fight_weapon_shears.run_most) {
        @compileError("the run through cannot reach its most in its active ticks");
    }
}

// the run through under way: the mob or dummy it runs past (none: a plain dash), the
// subpixels it may still carry the player
past: ?fight_hit.Target = null,
carry_left: i32 = 0,

/// the blade drawn after the off hand and the run through moved the player (lead)
pub fn blade(self: *Shears, context: Context, box: ?[4]i32) ?[4]i32 {
    self.lead(context.scene, context.held);
    const player = context.scene.player;
    return if (context.held == .shears) player.sword_box() else box;
}

/// the off hand's blade on a snip and the run through: a snip's second blade cuts again what the
/// first one cut; the run measures the mob ahead as its blades come out, carries the player
/// past it and turns round behind it (with none in reach a plain dash, no turn)
fn lead(self: *Shears, scene: Scene, held: combat.Weapon) void {
    const player = scene.player;
    if (player.mode != .attack or held != .shears) return;
    const spec = player.spec();
    if (fight_weapon_shears.snips(player.move) and player.mode_ticks == spec.windup +
        fight_weapon_shears.second_cut)
    {
        scene.swing.* = .{ .second = true };
        const strike = scene.kit().strike.getPtrConst(player.move).*;
        scene.cue(.shears_snip_off, strike, 0);
    }
    if (player.move != .charged) return;
    if (player.mode_ticks == spec.windup) self.* = plan(scene);
    if (spec.out(player.mode_ticks)) {
        const stride = if (self.past) |target|
            @min(self.to_past(scene, target), fight_weapon_shears.run_speed)
        else
            fight_weapon_shears.dash_speed;
        self.carry_left -= stride;
        WeaponLane.carry(scene, self.past, player.dir.way() * @as(@Vector(2, i32), @splat(stride)));
    }
    if (player.mode_ticks != spec.windup + spec.active) return;
    const past = self.past orelse return;
    const body = WeaponLane.body_of(scene, past);
    if (WeaponLane.of(player).passed(body)) player.dir = player.dir.opposite();
}

// subpixels still to run to end `run_past` px beyond the far edge of what the run aims past
// where it stands now, never back and never past the run's most
fn to_past(self: *Shears, scene: Scene, past: fight_hit.Target) i32 {
    const far = WeaponLane.of(scene.player).to_far(WeaponLane.body_of(scene, past));
    const beyond = (far + fight_weapon_shears.run_past) * fixed.one;
    return std.math.clamp(beyond, 0, self.carry_left);
}

// the nearest body in the run's reach (the run then aims past it); none, a plain dash
fn plan(scene: Scene) Shears {
    const past = WeaponLane.of(scene.player).nearest(scene, fight_weapon_shears.run_reach);
    return .{ .past = past, .carry_left = fight_weapon_shears.run_most };
}

/// `mob` null: the dummy; a snip's second cut a bit weaker, one in the back (before the blow
/// turns it round) twice as deep
pub fn bite(_: *Shears, context: Context, base: u16, mob: ?usize, from: @Vector(2, i32)) Bite {
    const first = if (context.scene.swing.second) fight_weapon_shears.second(base) else base;
    const i = mob orelse return .{ .damage = first };
    const back = behind(context.scene, i, from);
    return .{ .damage = if (back) first *| 2 else first, .back = back };
}

fn behind(scene: Scene, i: usize, from: @Vector(2, i32)) bool {
    const off = scene.mobs.middle(i) - from;
    const away = fixed.unit_or(off, .{ 0, 0 });
    const face = scene.mobs.face[i];
    const along = fixed.dot(away, face);
    return along > 0 and along >= @abs(fixed.cross(face, away));
}

/// a cut landed on mob i: a back cut bites with its own sound, and with Snap shut (the
/// level 3 node) puts its lamp out, a stun stack; the scissor snap grips what it caught, it
/// stands where it is
pub fn cut(_: *Shears, context: Context, blow: Blow) void {
    if (!blow.went_in) return;
    const scene = context.scene;
    const i = blow.mob;
    const from = blow.from;
    const back = blow.back;
    const at = scene.mobs.middle(i)[0];
    if (back) scene.play_at(.shears_back, at);
    if (back and scene.skilltree.has_class_art(.shears)) {
        const max = Status.max_for(scene.mobs.kind[i], .stun);
        if (scene.statuses.stun(.mob(i), max, 1)) scene.play_at(.shears_stun, at);
    }
    const move = scene.player.move;
    if (move != .heavy and move != .heavy2) return;
    scene.mobs.grab(i, from, fight_weapon_shears.grip_ticks);
    scene.play_at(.shears_grip, at);
}
