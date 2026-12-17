//! Dreck in play (kb/design/weapons.txt Dreck): gunk, the stuck twist, the slip, clinch, hamstring

const std = @import("std");
const EntityStatus = @import("../../entity/Status.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_hit = @import("../fight/hit.zig");
const fight_weapon_dreck = @import("../../fight/weapon/dreck.zig");
const Scene = @import("../Scene.zig");
const EngineRng = @import("engine:Rng.zig");
const engine_ease = @import("engine:ease.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");
const Lane = @import("Lane.zig");

const Dreck = @This();

// the slip under way: the body it slides past (null: a plain slide), px it steps out across
// the lane (signed), px it may still go
past: ?fight_hit.Target = null,
arc: f32 = 0,
carry_left: f32 = 0,

const gunk_salt = 0x400;

// percent a landed cut gunks the mob, by the move (the user 2026-12-08: low, never so rare it
// bores; untuned): a stab, the backhand rip, each of the smear's two strokes; the rip out of
// the twist and the shank after the slip fill it to the max
const stab_percent = 20;
const rip_back_percent = 35;
const smear_percent = 50;

fn percent_of(move: fight_combat.Move) u32 {
    return switch (move) {
        .light4 => rip_back_percent,
        .heavy2 => smear_percent,
        else => stab_percent,
    };
}

fn fills(move: fight_combat.Move) bool {
    return move == .rip or move == .charged;
}

/// a cut landed on mob i: the clinch holds it, the hamstring leaves its next wind up slow; by
/// chance a gunk stack up to the level (one more on a weak mob, none on an immune one); the
/// smear rolls twice, the rip and the shank fill it
pub fn cut(_: *Dreck, context: Context, blow: Blow) void {
    if (blow.taken == 0) return;
    const scene = context.scene;
    const i = blow.mob;
    if (!scene.mobs.alive(i)) return;
    const move = scene.player.move;
    if (move == .lunge) {
        _ = scene.mobs.stagger(i, blow.from);
        scene.mobs.pin(i, fight_weapon_dreck.clinch_ticks);
    }
    if (move == .back_cut) {
        const limp = EntityStatus.max_for(scene.mobs.kind[i], .hamstrung);
        _ = scene.statuses.inflict(i, .hamstrung, limp, 1);
    }
    const level = 1 + @as(u3, scene.skilltree.blade_gain(.dreck));
    const most = EntityStatus.max_of(scene.mobs.kind[i], .gunk, level);
    if (most == 0) return;
    const smears = move == .heavy2;
    const rolls: u32 = if (fills(move)) most else @as(u32, 1) + @intFromBool(smears);
    var took = false;
    for (0..rolls) |k| {
        const roll = EngineRng.hash(scene.tick, gunk_salt +% @as(u32, @intCast(i * 7 + k)));
        if (!fills(move) and roll % 100 >= percent_of(move)) continue;
        took = scene.statuses.inflict(i, .gunk, most, 1);
    }
    if (took) scene.play_at(.gunk_take, scene.mobs.middle(i)[0]);
}

/// the slip carries the body, its blade held back until it turned behind the mob
pub fn blade(self: *Dreck, context: Context, box: ?[4]f32) ?[4]f32 {
    const player = context.scene.player;
    const slipping = player.fighter() == .dreck and player.mode == .attack and
        player.move == .charged;
    if (!slipping) return box;
    const into = player.mode_ticks -| player.spec().windup;
    if (into >= fight_weapon_dreck.slide_ticks) return box;
    if (player.spec().out(player.mode_ticks)) self.slip(context.scene, into);
    return null;
}

/// tick `into` of the slide: it measures the mob ahead, steps out to its side, slides past it,
/// steps in behind it and turns round to stab its back (with none in reach a plain slide)
fn slip(self: *Dreck, scene: Scene, into: u32) void {
    const player = scene.player;
    if (into == 0) self.* = plan(scene);
    const out_ticks = fight_weapon_dreck.slip_out;
    const in_ticks = fight_weapon_dreck.slip_in;
    const in_from = out_ticks + fight_weapon_dreck.slip_pass;
    const lane: Lane = .of(player);
    var by: [2]f32 = .{ 0, 0 };
    if (into < out_ticks) {
        by[lane.cross()] = self.arc * eased(into, out_ticks);
    } else if (into < in_from) {
        const ticks_left: f32 = @floatFromInt(in_from - into);
        const plain = fight_weapon_dreck.slip_px / @as(f32, fight_weapon_dreck.slip_pass);
        const stride = if (self.past) |target|
            self.to_past(scene, lane, target) / ticks_left
        else
            plain;
        self.carry_left -= stride;
        by[lane.along] = stride * lane.sign;
    } else if (self.past) |target| {
        const stepped = into - in_from;
        const before = engine_ease.out(.cubic, share(stepped, in_ticks));
        const left = middle(Lane.body_of(scene, target), lane.cross()) - lane.middle();
        by[lane.cross()] = left * eased(stepped, in_ticks) / (1 - before);
    }
    Lane.carry(scene, self.past, by);
    if (into + 1 != fight_weapon_dreck.slide_ticks) return;
    const past = self.past orelse return;
    if (Lane.of(player).passed(Lane.body_of(scene, past))) player.dir = player.dir.opposite();
}

fn share(tick: u32, ticks: u32) f32 {
    return @as(f32, @floatFromInt(tick)) / @as(f32, @floatFromInt(ticks));
}

// the share of a step made on its tick `tick` of `ticks`, fast first
fn eased(tick: u32, ticks: u32) f32 {
    const after = engine_ease.out(.cubic, share(tick + 1, ticks));
    return after - engine_ease.out(.cubic, share(tick, ticks));
}

fn middle(box: [4]f32, axis: usize) f32 {
    return box[axis] + box[axis + 2] / 2;
}

// px still to slide to end `slip_past` beyond the far edge of the body it slips past where it
// stands now, never back and never past the slip's most
fn to_past(self: *Dreck, scene: Scene, lane: Lane, past: fight_hit.Target) f32 {
    const far = lane.to_far(Lane.body_of(scene, past));
    return std.math.clamp(far + fight_weapon_dreck.slip_past, 0, self.carry_left);
}

// the nearest body in reach and the side to pass it on: the side the player already leans to
// (centred: down or right on the screen), out far enough that its feet clear the body
fn plan(scene: Scene) Dreck {
    const lane: Lane = .of(scene.player);
    const most = fight_weapon_dreck.slip_most;
    const target = lane.nearest(scene, fight_weapon_dreck.slip_reach) orelse
        return .{ .carry_left = most };
    const body = Lane.body_of(scene, target);
    const side = lane.cross();
    const body_middle = middle(body, side);
    const own_half = (lane.across[1] - lane.across[0]) / 2;
    const lean: f32 = if (lane.middle() < body_middle) -1 else 1;
    const clear = body[side + 2] / 2 + own_half + fight_weapon_dreck.slip_clear;
    return .{
        .past = target,
        .arc = body_middle + lean * clear - lane.middle(),
        .carry_left = most,
    };
}

/// the twist stuck in its mobs: each struck one stands pinned on the blade while it waits
pub fn step(_: *Dreck, context: Context, _: ?[4]f32) void {
    const scene = context.scene;
    const player = scene.player;
    if (player.mode != .attack or !player.stuck_in(player.spec())) return;
    for (0..scene.mobs.n) |i| {
        if (!scene.swing.mobs.isSet(i)) continue;
        scene.mobs.pin(i, 2);
    }
}
