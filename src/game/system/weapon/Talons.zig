//! the vampire's talons: the rake's shine, smear and cuts, what bleeds; the bite's leap and cling

// the bitten mob and the tick of the move it was caught on, while the bite clings
bitten: u8 = 0,
clung_at: u32 = 0,

const Talons = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const engine_particle = @import("engine:particle.zig");
const Status = @import("../../entity/Status.zig");
const combat = @import("../../fight/combat.zig");
const Player = @import("../../Player.zig");
const player_look = @import("../../player/look.zig");
const art_form_vampire = @import("../../art/form/vampire.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const game_fx_particle = @import("../../fx/particle.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");
const Bite = @import("Bite.zig");
const fight_form_vampire = @import("../../fight/form/vampire.zig");

// the rake frames a smear runs through: wind, cut, follow
const wind_frame = 0;
const cut_frame = 1;
const follow_frame = 2;
// the talons glint every other tick of the wind up
const glint_every = 2;
// px between the four parallel cuts of a talon hand
const cut_gap = 3.0;
const claws_a_hand = 4;

/// the cuts of each rake across a struck body, as shares of its box from the near side (the
/// side facing the vampire) and its top: rake 1 down and away, rake 2 down and back, rake 3 both
/// hands down
const Cut = struct { from: [2]f32, to: [2]f32 };
const rake_cuts = [3][]const Cut{
    &.{.{ .from = .{ 0.0, 0.1 }, .to = .{ 0.75, 0.95 } }},
    &.{.{ .from = .{ 0.85, 0.1 }, .to = .{ 0.05, 0.95 } }},
    &.{
        .{ .from = .{ 0.0, 0.05 }, .to = .{ 0.35, 1.0 } },
        .{ .from = .{ 0.45, 0.0 }, .to = .{ 0.8, 1.0 } },
    },
};
// jets a cut throws (the two handed rake two cuts), drops a jet, toward the vampire and up (px a
// tick)
const jets = [3]usize{ 2, 2, 1 };
const jet_drops = 3;
const jet_speed = 0.9;
const jet_tail = 0.4;
const jet_up = 1.3;
const jet_fan = 0.5;
// the jets leave from the cut's first part, the side facing the vampire
const jet_along = 0.6;

// the rakes' motions in chain order: rake 1 the right hand, 2 the left, 3 both
const rake_motions = [_]combat.Motion{ .talon_right, .talon_left, .talon_both };

/// the rake of the player's move, null outside a rake
fn rake_of(player: *const Player) ?usize {
    return std.mem.indexOfScalar(combat.Motion, &rake_motions, player.spec().motion);
}

/// a hand of rake `rake` at body frame `frame` in world px, its ground the feet's
const Spot = struct { at: @Vector(2, i32), z: f32 };

fn hand_spot(player: *const Player, rake: usize, frame: usize, hand: usize) Spot {
    const facing: usize = switch (player.dir) {
        .down => 0,
        .up => 1,
        .right, .left => 2,
    };
    const px = art_form_vampire.rake_hands[rake][facing][frame][hand];
    const cell_w = art_form_vampire.cell_px[0];
    const x: f32 = @floatFromInt(if (player.dir == .left) cell_w - 1 - px[0] else px[0]);
    const body = player_look.drawn(player, player_look.sprite(player));
    const feet = player.feet_middle();
    const ground = fixed.float_of(feet[1]);
    const y = body.y + @as(f32, @floatFromInt(px[1]));
    return .{
        .at = .{ fixed.from_float(body.x + x), feet[1] },
        .z = @max(0, ground - y),
    };
}

fn hands_of(rake: usize) []const usize {
    return switch (rake) {
        0 => &.{0},
        1 => &.{1},
        else => &.{ 0, 1 },
    };
}

/// the wind up shines the raking hand's talons; the cut's first tick smears each raking hand's
/// path from the wind through the cut to the follow
pub fn step(self: *Talons, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    if (context.held != .talons or player.mode != .attack) return;
    if (player.spec().motion == .bite) return self.biting(context);
    const rake = rake_of(player) orelse return;
    const move_spec = player.spec();
    const ticks = player.mode_ticks;
    if (ticks < move_spec.windup and ticks % glint_every == 0) {
        for (hands_of(rake)) |hand| {
            const shine = hand_spot(player, rake, wind_frame, hand);
            scene.parts.emit(.talon_glint, shine.at, shine.z + 1, .{ 0, 0, 0 });
        }
    }
    if (ticks != move_spec.windup) return;
    for (hands_of(rake)) |hand| {
        const path = [3]Spot{
            hand_spot(player, rake, wind_frame, hand),
            hand_spot(player, rake, cut_frame, hand),
            hand_spot(player, rake, follow_frame, hand),
        };
        for (path[0..2], path[1..]) |from, to| {
            fly(scene.parts, .talon_smear, from, to);
        }
    }
}

// a line particle drawn from `from` to `to`: it starts at `to` moving the way at the length over
// its kind's trail a tick, so its first frame spans the whole way (the particles step before
// the weapons); its drag then shrinks it toward `to`
fn fly(
    parts: *game_fx_particle.Pool,
    kind: particle_kind.Id,
    from: Spot,
    to: Spot,
) void {
    const trail: f32 = @floatFromInt(particle_kind.specs.get(kind).trail);
    const across = fixed.float_of(to.at[0] - from.at[0]) / trail;
    const along = fixed.float_of(to.at[1] - from.at[1]) / trail;
    parts.emit(kind, to.at, to.z, .{ across, along, (to.z - from.z) / trail });
}

/// a rake landed on mob i: its talons' cuts tear across the body, blood (oil in a machine) jets
/// out of them toward the vampire, and the body takes a wound (kb/design/forms.txt: look only)
pub fn cut(self: *Talons, context: Context, blow: Blow) void {
    if (blow.taken == 0) return;
    const scene = context.scene;
    if (scene.player.spec().motion == .bite) return self.latch(context, blow);
    const rake = rake_of(scene.player) orelse return;
    const i = blow.mob;
    const mobs = scene.mobs;
    const body = fixed.box_to_float(mobs.body_of(i));
    const foot = mobs.foot_y(i);
    const ground = fixed.float_of(foot);
    const near_right = scene.player.dir == .left;
    const toward = unit(fixed.to_float(blow.from - mobs.middle(i)));
    const bled = particle_kind.bled.get(mobs.row(i).bleeds);
    for (rake_cuts[rake]) |line| {
        const from = on_body(body, line.from, near_right);
        const to = on_body(body, line.to, near_right);
        const way = to - from;
        const len = @max(1, @sqrt(way[0] * way[0] + way[1] * way[1]));
        const across = @Vector(2, f32){ -way[1] / len, way[0] / len };
        for (0..claws_a_hand) |k| {
            const off = (@as(f32, @floatFromInt(k)) - @as(f32, claws_a_hand - 1) / 2) * cut_gap;
            const shift = across * @as(@Vector(2, f32), @splat(off));
            const start = spot(from + shift, foot, ground);
            fly(scene.parts, .talon_cut, start, spot(to + shift, foot, ground));
        }
        for (0..jets[rake]) |k| {
            const share = (@as(f32, @floatFromInt(k)) + 0.5) / @as(f32, @floatFromInt(jets[rake]));
            const along: @Vector(2, f32) = @splat(share * jet_along);
            const out = spot(from + way * along, foot, ground);
            jet(scene.parts, bled.drop, out, toward);
        }
    }
    if (!mobs.alive(i)) return;
    _ = scene.statuses.inflict(i, .wound, Status.max_for(mobs.kind[i], .wound), 1);
}

/// the bite crunches in with its own sound
pub fn bite(_: *Talons, context: Context, base: u16, _: ?usize, _: @Vector(2, i32)) Bite {
    const bites = context.held == .talons and context.scene.player.spec().motion == .bite;
    return .{ .damage = base, .sound = if (bites) .vamp_bite_crunch_a else null };
}

// the bite's timing past its catch, in ticks: the crunch, a drop sipped every `sip_every`, a
// drip off the chin every `drip_every`
const crunch_at = 2;
const sip_every = 3;
const drip_every = 8;
const gulp_every = 9;
// every second drop sipped a blood stack, the bite filling no more than three (kb/design/forms.txt)
const sips_a_stack = 2;
const bite_stacks = 3;
const chips = 6;
// the chips' ways round the bite, a sixth of a turn apart (no trig at run time)
const chip_ways = blk: {
    var out: [chips][2]f32 = undefined;
    for (&out, 0..) |*way, k| {
        const turn = @as(f32, @floatFromInt(k)) / chips * std.math.tau + 0.5;
        way.* = .{ @cos(turn), @sin(turn) };
    }
    break :blk out;
};
const chip_speed = 1.6;
// the coil's motes start this far out and fly in over their life
const mote_reach = 16.0;
const mote_life = 6.0;
// the gout out of the bite: up and back off the mob
const gout_drops = 6;
// px a tick the kick off throws the bitten mob, out of the cling
const shove_speed = fixed.sub(3.0);

/// the bite caught mob i on its leap: it clings there (no more leap, the kick off after), the
/// mob held until the kick off throws it; the bite wounds as a rake does
fn latch(self: *Talons, context: Context, blow: Blow) void {
    const scene = context.scene;
    const player = scene.player;
    const i = blow.mob;
    if (player.niche.clings or !scene.mobs.alive(i)) return;
    const move_spec = player.spec();
    const kick_off = move_spec.windup + move_spec.active + combat.hop_wait;
    player.niche.clings = true;
    player.niche.hops_back = true;
    const shell = on_shell(scene.mobs.body_of(i), scene.mobs.foot_y(i), player);
    player.pos += shell - player.feet_middle();
    self.bitten = i;
    self.clung_at = player.mode_ticks;
    scene.mobs.grab(i, blow.from, @intCast(kick_off - player.mode_ticks));
    _ = scene.statuses.inflict(i, .wound, Status.max_for(scene.mobs.kind[i], .wound), 1);
}

/// the bite's look through its move: motes drawn in on the coil, murk behind the leap; once it
/// clings the crunch's chips, a gout, the drops sipped into the mouth and a drip off the chin;
/// the kick off throws the mob back
fn biting(self: *Talons, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const move_spec = player.spec();
    const ticks = player.mode_ticks;
    const feet = player.feet_middle();
    if (ticks < move_spec.windup) {
        for (0..2) |k| {
            const way = chip_ways[(ticks + k * 3) % chips];
            const reach: @Vector(2, f32) = @splat(mote_reach);
            const out = @Vector(2, f32){ way[0], way[1] } * reach;
            const at = feet + fixed.from_floats(.{ out[0], 0 });
            const z = mouth_z(player) * 0.6 - out[1] * 0.6;
            const inward = [3]f32{ -out[0] / mote_life, 0, out[1] * 0.6 / mote_life };
            scene.parts.emit(.bite_mote, at, @max(0, z), inward);
        }
        return;
    }
    if (ticks == move_spec.windup) scene.play_at(.vamp_bite_leap, fixed.px(feet)[0]);
    if (!player.niche.clings) {
        const into = ticks - move_spec.windup;
        if (into < fight_form_vampire.leap_ticks) {
            const behind = fixed.from_floats(.{ -facing_x(player) * 4, 0 });
            scene.parts.emit(.bite_murk, feet + behind, player.hop_lift() + 8, .{ 0, 0, 0 });
        }
        return;
    }
    const i = self.bitten;
    const age = ticks - self.clung_at;
    const mouth = mouth_spot(player);
    const bled = particle_kind.bled.get(scene.mobs.row(i).bleeds);
    const lip = mouth.at + fixed.from_floats(.{ facing_x(player) * 3, 0 });
    if (age == crunch_at) {
        for (chip_ways) |way| {
            const velocity = [3]f32{ way[0] * chip_speed, 0, -way[1] * chip_speed };
            scene.parts.emit(.bite_chip, lip, mouth.z, velocity);
        }
        const up_back = unit(.{ -facing_x(player), -1 });
        const wound: Spot = .{ .at = lip, .z = mouth.z };
        for (0..gout_drops / jet_drops) |_| jet(scene.parts, bled.drop, wound, up_back);
    }
    const kick_off = move_spec.windup + move_spec.active + combat.hop_wait;
    const sips = ticks < kick_off and age > crunch_at;
    if (sips and age % sip_every == 0) {
        const below = @max(0, mouth.z - 4);
        scene.parts.emit(bled.sip, lip, below, .{ -facing_x(player) * 0.4, 0, 1.4 });
        if (age % (sip_every * sips_a_stack) == 0) _ = player.blood.feed(bite_stacks);
    }
    if (sips and age % gulp_every == 0) scene.play_at(.vamp_bite_gulp, fixed.px(feet)[0]);
    if (sips and age % drip_every == 0) {
        scene.parts.emit(bled.drip, mouth.at, mouth.z - 1, .{ 0, 0, 0 });
    }
    if (ticks == kick_off and scene.mobs.alive(i)) {
        context.knocks.hurl(scene, i, facing_way(player), shove_speed, 0);
        scene.play_at(.vamp_bite_shove, fixed.px(feet)[0]);
    }
}

// px the clinging feet stand inside the mob's near edge (beside it, or on its shell's top)
const grip_px = 3;

// where the bite's feet cling on mob `body`: on its near side at its ground facing across, on
// its top facing down (the body lifted over the shell), under it facing up
fn on_shell(body: [4]i32, foot: i32, player: *const Player) @Vector(2, i32) {
    const middle = fixed.middle(body);
    const at: @Vector(2, i32) = switch (player.dir) {
        .right => .{ fixed.from_px(.{ body[0] + grip_px, 0 })[0], foot },
        .left => .{ fixed.from_px(.{ body[0] + body[2] - grip_px, 0 })[0], foot },
        .down => .{ middle[0], fixed.from_px(.{ 0, body[1] + grip_px })[1] },
        .up => .{ middle[0], foot + fixed.from_px(.{ 0, grip_px })[1] },
    };
    return at;
}

// the facing's x: 1 right, -1 left, 0 up and down
fn facing_x(player: *const Player) f32 {
    return switch (player.dir) {
        .right => 1,
        .left => -1,
        .up, .down => 0,
    };
}

fn facing_way(player: *const Player) @Vector(2, i32) {
    return switch (player.dir) {
        .right => .{ fixed.one, 0 },
        .left => .{ -fixed.one, 0 },
        .up => .{ 0, -fixed.one },
        .down => .{ 0, fixed.one },
    };
}

// the mouth of the bite's cling in world px over the feet's ground, the body's lift in it
fn mouth_spot(player: *const Player) Spot {
    const facing: usize = switch (player.dir) {
        .down => 0,
        .up => 1,
        .right, .left => 2,
    };
    const px = art_form_vampire.bite_mouth[facing];
    const cell_w = art_form_vampire.bite_cell_px;
    const x: f32 = @floatFromInt(if (player.dir == .left) cell_w - 1 - px[0] else px[0]);
    const body = player_look.drawn(player, player_look.sprite(player));
    const feet = player.feet_middle();
    const y = body.y + @as(f32, @floatFromInt(px[1])) - player.hop_lift();
    return .{
        .at = .{ fixed.from_float(body.x + x), feet[1] },
        .z = @max(0, fixed.float_of(feet[1]) - y),
    };
}

// the mouth's height over the ground standing, for the coil's motes
fn mouth_z(player: *const Player) f32 {
    return mouth_spot(player).z;
}

// a way's unit vector, the way left without one
fn unit(way: @Vector(2, f32)) @Vector(2, f32) {
    const len = @sqrt(way[0] * way[0] + way[1] * way[1]);
    if (len == 0) return .{ -1, 0 };
    return way / @as(@Vector(2, f32), @splat(len));
}

// a jet of drops along `toward` fanned a little aside, the lead fastest, each next one slower
// down to the tail's share and rising less (as Pool.fling, without its trig: no math call)
fn jet(
    parts: *game_fx_particle.Pool,
    kind: particle_kind.Id,
    out: Spot,
    toward: @Vector(2, f32),
) void {
    const aside = @Vector(2, f32){ -toward[1], toward[0] };
    const fan: @Vector(2, f32) = @splat(parts.range(-jet_fan, jet_fan));
    const way = unit(toward + aside * fan);
    for (0..jet_drops) |k| {
        const late = @as(f32, @floatFromInt(k)) / (jet_drops - 1);
        const share = 1 - (1 - jet_tail) * late;
        const along = jet_speed * share;
        const squash = engine_particle.view_squash;
        const velocity = [3]f32{ way[0] * along, way[1] * along * squash, jet_up * @sqrt(share) };
        parts.emit(kind, out.at, out.z, velocity);
    }
}

// a share of the body box (from its side facing the vampire) as world px
fn on_body(body: [4]f32, share: [2]f32, near_right: bool) @Vector(2, f32) {
    const across = if (near_right) 1 - share[0] else share[0];
    return .{ body[0] + body[2] * across, body[1] + body[3] * share[1] };
}

// a world px over the ground at `foot`
fn spot(at: @Vector(2, f32), foot: i32, ground: f32) Spot {
    return .{ .at = .{ fixed.from_float(at[0]), foot }, .z = @max(0, ground - at[1]) };
}

comptime {
    std.debug.assert(art_form_vampire.rakes.len == rake_cuts.len);
    std.debug.assert(rake_motions.len == rake_cuts.len);
}
