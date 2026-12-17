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

slide: Slide = .{},
// the mob a fill just gunked full, flashing snow while `full_left` runs (hit stop holds it)
full_mob: u8 = 0,
full_left: u8 = 0,

// the slip under way: the body it slides past (null: a plain slide), px it steps out across
// the lane (signed), px it may still go
const Slide = struct {
    past: ?fight_hit.Target = null,
    arc: f32 = 0,
    carry_left: f32 = 0,
};

pub const full_flash_ticks = 4;
// the gunk a fill throws as it lands: clots, their speed and lift
const full_clots = 12;
const full_clot_speed = 1.8;
const full_clot_lift = 1.5;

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
pub fn cut(self: *Dreck, context: Context, blow: Blow) void {
    if (blow.taken == 0) return;
    const scene = context.scene;
    const i = blow.mob;
    if (!scene.mobs.alive(i)) return;
    const move = scene.player.move;
    const at = scene.mobs.middle(i);
    if (move == .lunge) {
        scene.mobs.grab(i, blow.from, fight_weapon_dreck.clinch_ticks);
        scene.play_at(.dreck_grab, at[0]);
    }
    if (move == .back_cut) {
        const limp = EntityStatus.max_for(scene.mobs.kind[i], .hamstrung);
        if (scene.statuses.inflict(i, .hamstrung, limp, 1)) scene.play_at(.dreck_snap, at[0]);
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
    if (!took) return;
    const full = scene.statuses.stacks(EntityStatus.Carrier.mob(i), .gunk) == most;
    if (!fills(move) or !full) return scene.play_at(.gunk_take, at[0]);
    scene.play_at(.gunk_full, at[0]);
    self.full_mob = @intCast(i);
    self.full_left = full_flash_ticks;
    const dy = scene.mobs.row(i).feet_dy;
    const feet = .{ at[0], at[1] + dy };
    scene.parts.burst(.grime, feet, dy, full_clots, full_clot_speed, full_clot_lift);
}

/// mob i flashes snow: a fill just gunked it full
pub fn flashes(self: *const Dreck, i: usize) bool {
    return self.full_left > 0 and self.full_mob == i;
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
    if (into == 0) self.slide = plan(scene);
    const slide = &self.slide;
    const out_ticks = fight_weapon_dreck.slip_out;
    const in_ticks = fight_weapon_dreck.slip_in;
    const in_from = out_ticks + fight_weapon_dreck.slip_pass;
    const lane: Lane = .of(player);
    var by: [2]f32 = .{ 0, 0 };
    if (into < out_ticks) {
        by[lane.cross()] = slide.arc * eased(into, out_ticks);
    } else if (into < in_from) {
        const ticks_left: f32 = @floatFromInt(in_from - into);
        const plain = fight_weapon_dreck.slip_px / @as(f32, fight_weapon_dreck.slip_pass);
        const stride = if (slide.past) |target|
            to_past(slide, scene, lane, target) / ticks_left
        else
            plain;
        slide.carry_left -= stride;
        by[lane.along] = stride * lane.sign;
    } else if (slide.past) |target| {
        const stepped = into - in_from;
        const before = engine_ease.out(.cubic, share(stepped, in_ticks));
        const left = middle(Lane.body_of(scene, target), lane.cross()) - lane.middle();
        by[lane.cross()] = left * eased(stepped, in_ticks) / (1 - before);
    }
    Lane.carry(scene, slide.past, by);
    if (into + 1 != fight_weapon_dreck.slide_ticks) return;
    const feet_x = player.feet_middle()[0];
    scene.play_at(.dreck_shank, feet_x);
    if (fight_hit.layer_of(scene, .dreck).swing) |level_swing| scene.play_at(level_swing, feet_x);
    const past = slide.past orelse return;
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
fn to_past(slide: *const Slide, scene: Scene, lane: Lane, past: fight_hit.Target) f32 {
    const far = lane.to_far(Lane.body_of(scene, past));
    return std.math.clamp(far + fight_weapon_dreck.slip_past, 0, slide.carry_left);
}

// the nearest body in reach and the side to pass it on (fight/weapon/dreck.zig slip_above; an up
// or down slip: the side it leans to, centred right), out far enough that its feet clear the body
fn plan(scene: Scene) Slide {
    const lane: Lane = .of(scene.player);
    const most = fight_weapon_dreck.slip_most;
    const target = lane.nearest(scene, fight_weapon_dreck.slip_reach) orelse
        return .{ .carry_left = most };
    const body = Lane.body_of(scene, target);
    const side = lane.cross();
    const body_middle = middle(body, side);
    const own_half = (lane.across[1] - lane.across[0]) / 2;
    const higher_by = body_middle - lane.middle();
    const sideways = side == 1;
    const over_top = if (sideways) higher_by > fight_weapon_dreck.slip_above else higher_by > 0;
    const lean: f32 = if (over_top) -1 else 1;
    const clear = body[side + 2] / 2 + own_half + fight_weapon_dreck.slip_clear;
    return .{
        .past = target,
        .arc = body_middle + lean * clear - lane.middle(),
        .carry_left = most,
    };
}

/// the full flash runs out; the twist stuck in its mobs: each struck one stands pinned on the
/// blade while it waits
pub fn step(self: *Dreck, context: Context, _: ?[4]f32) void {
    self.full_left -|= 1;
    const scene = context.scene;
    const player = scene.player;
    if (player.mode != .attack or !player.stuck_in(player.spec())) return;
    for (0..scene.mobs.n) |i| {
        if (!scene.swing.mobs.isSet(i)) continue;
        scene.mobs.pin(i, 2);
    }
}
