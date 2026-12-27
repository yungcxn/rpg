//! where the anchor is each tick, whatever it is about: swung, dragged, on its way home

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const ease = @import("engine:ease.zig");
const fight_form_pirate_anchor = @import("../../../fight/form/pirate/anchor.zig");
const player_form_pirate = @import("../../../player/form/pirate.zig");
const Player = @import("../../../Player.zig");
const Context = @import("../Context.zig");
const Scene = @import("../../Scene.zig");
const Anchor = @import("../Anchor.zig");
const Frame = @import("Frame.zig");
const swim = @import("swim.zig");

const Swing = fight_form_pirate_anchor.Swing;
const Haul = fight_form_pirate_anchor.Haul;
const Over = fight_form_pirate_anchor.Over;
const End = fight_form_pirate_anchor.End;
const Home = fight_form_pirate_anchor.Home;
const Sink = fight_form_pirate_anchor.Sink;
const Spring = fight_form_pirate_anchor.Spring;
const Drive = fight_form_pirate_anchor.Drive;
const Whirl = fight_form_pirate_anchor.Whirl;
const Held = fight_form_pirate_anchor.Held;
const done = fight_form_pirate_anchor.done;

/// px of chain a fist holds before the first link
pub const ring_px = 3;
// out of any place into his swing, on to his shoulder
const comes_ticks = 14;
const slung_ticks = 16;
const slung: Held = .{ .yaw = 0, .pitch = -216, .chain = -2 };
const drags_ease = 0.163;
const settles_ease = 0.194;
const lies_pitch = -9;
// px its shank is over the ground there
const on_back_px = 4;

/// where a yaw and a pitch point, `one` long: ahead, to the side, up
pub fn along(yaw: f32, pitch: f32) [3]f32 {
    const turned = std.math.degreesToRadians(@as(f64, yaw));
    const tipped = std.math.degreesToRadians(@as(f64, pitch));
    const lies = trig.cos(tipped);
    return .{
        @floatCast(trig.cos(turned) * lies),
        @floatCast(trig.sin(turned) * lies),
        @floatCast(trig.sin(tipped)),
    };
}

/// the field under its shank, `share` of the way from its ring to its crown
pub fn on_shank(anchor: *const Anchor, gain: usize, share: f32) [2]f32 {
    const way = along(anchor.yaw, anchor.pitch);
    const px = fight_form_pirate_anchor.long[gain] * share;
    return .{ anchor.ground[0] + way[0] * px, anchor.ground[1] + way[1] * px * Frame.flat };
}

/// as it stands or lies now, for a swing to go on from
pub fn hangs(anchor: *const Anchor, frame: Frame) Held {
    var yaw = round(frame.own_yaw(anchor.yaw));
    const stood = anchor.pitch < -80 and anchor.pitch > -100 - 2 * fight_form_pirate_anchor.lean[0];
    // round by the side to the view, as his body turns
    if (!stood and yaw < -10) yaw += 360;
    return .{ .yaw = yaw, .pitch = anchor.pitch, .chain = 3 };
}

/// -180 to 180
pub fn round(degrees: f32) f32 {
    return degrees - 360 * @floor((degrees + 180) * (1.0 / 360.0));
}

pub fn stands_back(anchor: *Anchor, scene: Scene, frame: Frame) void {
    const at = back(frame, scene.player.gain);
    anchor.ground = open(scene, frame, at.ground);
    anchor.high = at.high;
    anchor.yaw = at.yaw;
    anchor.pitch = at.pitch;
    anchor.turns_to(.back);
}

fn back(frame: Frame, gain: usize) Anchor.Lies {
    const leans = std.math.degreesToRadians(fight_form_pirate_anchor.lean[gain]);
    const behind = frame.field(-fight_form_pirate_anchor.rest_px[gain], 0);
    const long = fight_form_pirate_anchor.long[gain];
    return .{
        .ground = .{ behind[0], behind[1] - 1 },
        .high = 1 + long * @as(f32, @floatCast(trig.cos(leans))),
        .yaw = frame.world_yaw(fight_form_pirate_anchor.rest_yaw[gain]),
        .pitch = -90 - fight_form_pirate_anchor.lean[gain],
    };
}

pub fn goes(anchor: *Anchor, context: Context, frame: Frame) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    const lies = anchor.phase == .lies or anchor.phase == .falls;
    anchor.rest = if (lies) anchor.rest +| 1 else 0;
    switch (anchor.phase) {
        .back => eased(anchor, scene, frame, back(frame, gain), 1),
        .swings => swings(anchor, scene, frame),
        .hauled => hauls(anchor, scene, frame),
        .flung => flies_out(anchor, scene, frame),
        .falls => {
            settles_down(anchor, gain);
            pulled_after(anchor, scene, frame);
        },
        .lies => pulled_after(anchor, scene, frame),
        .home => comes_home(anchor, scene, frame),
        .stands => eased(anchor, scene, frame, back(frame, gain), Home.stands),
        .towed => drags(anchor, scene, frame),
        .slung => {
            const place = hung_at(player, slung, player.gain);
            eased(anchor, scene, frame, laid(frame, place, slung), slung_ticks);
        },
        .sinks => sinks(anchor, scene, frame),
        .under => {
            const deed = fight_form_pirate_anchor.deeds.get(player.move);
            swim.step(anchor, context, frame, player.mode == .attack and deed == .drive);
        },
        .spring => if (anchor.age < Spring.at) swim.gathers(anchor, scene, frame),
        .risen => rises(anchor, scene, frame),
        .flat => {},
    }
}

// from where its phase began to `to`, over `ticks`
fn eased(anchor: *Anchor, scene: Scene, frame: Frame, to: Anchor.Lies, ticks: u32) void {
    const share = ease.smoothstep(done(anchor.age, 0, ticks));
    const from = &anchor.from;
    anchor.ground = open(scene, frame, mixed(from.ground, to.ground, share));
    anchor.high = ease.lerp(from.high, to.high, share);
    anchor.yaw = from.yaw + round(to.yaw - from.yaw) * share;
    anchor.pitch = from.pitch + round(to.pitch - from.pitch) * share;
}

pub fn mixed(a: [2]f32, b: [2]f32, share: f32) [2]f32 {
    return .{ ease.lerp(a[0], b[0], share), ease.lerp(a[1], b[1], share) };
}

// as near to `at` as walls let it come from his feet
fn open(scene: Scene, frame: Frame, at: [2]f32) [2]f32 {
    return swim.slides(scene, frame.feet, .{ at[0] - frame.feet[0], at[1] - frame.feet[1] }).at;
}

/// px ahead of him, to his side, up
const Place = struct { ahead: f32, side: f32, up: f32 };

/// his sword hand as he looks to the right, whatever way he looks
pub fn hand(player: *const Player) Place {
    const now = hand_of(player, player_form_pirate.shown(player));
    if (player.mode != .attack or player.mode_ticks == 0) return now;
    // half way there on the first of a body's two ticks
    const was = hand_of(player, player_form_pirate.fighting(player, player.mode_ticks - 1));
    return .{
        .ahead = (now.ahead + was.ahead) / 2,
        .side = 0,
        .up = (now.up + was.up) / 2,
    };
}

fn hand_of(player: *const Player, one: player_form_pirate.Shown) Place {
    const about = one.dir != player.dir;
    const side = player_form_pirate.posed_to(
        player,
        one.move,
        one.tick,
        if (about) .left else .right,
    );
    const fist = player_form_pirate.fist(side);
    return .{ .ahead = fist[0], .side = 0, .up = -fist[1] };
}

// its ring on the end of the chain, its crown never in the ground
fn hung_at(player: *const Player, held: Held, gain: usize) Place {
    const fist = hand(player);
    const way = along(held.yaw, held.pitch);
    const far = held.chain + ring_px;
    const lowest = if (held.pitch > -8) 1 else 1 - way[2] * fight_form_pirate_anchor.long[gain];
    return .{
        .ahead = fist.ahead + way[0] * far,
        .side = way[1] * far + 1,
        .up = @max(lowest, fist.up + way[2] * far),
    };
}

fn laid(frame: Frame, place: Place, held: Held) Anchor.Lies {
    return .{
        .ground = frame.field(place.ahead, place.side),
        .high = place.up,
        .yaw = frame.world_yaw(held.yaw),
        .pitch = held.pitch,
    };
}

/// how a swing holds it on this tick
pub fn holds(anchor: *const Anchor, player: *const Player) Held {
    const ticks = player.mode_ticks;
    return switch (fight_form_pirate_anchor.deeds.get(player.move)) {
        .over => fight_form_pirate_anchor.over(anchor.hung, ticks),
        .whirl => Whirl.held(player.gain, ticks),
        .none, .swing, .haul, .end, .drive, .spring, .torn => fight_form_pirate_anchor.swung(
            anchor.hung,
            ticks,
        ),
    };
}

fn swings(anchor: *Anchor, scene: Scene, frame: Frame) void {
    const player = scene.player;
    const held = holds(anchor, player);
    const to = laid(frame, hung_at(player, held, player.gain), held);
    // the whirl goes on out of the swing it was held in
    const whirls = player.move == fight_form_pirate_anchor.whirls;
    const share = if (whirls) 1 else ease.smoothstep(done(anchor.age, 0, comes_ticks));
    anchor.ground = open(scene, frame, mixed(anchor.from.ground, to.ground, share));
    anchor.high = ease.lerp(anchor.from.high, to.high, share);
    anchor.yaw = to.yaw;
    anchor.pitch = to.pitch;
    const ticks = player.mode_ticks;
    const lies = switch (fight_form_pirate_anchor.deeds.get(player.move)) {
        .swing => ticks + 1 >= Swing.ticks,
        .over => ticks >= Over.lands,
        .none, .haul, .whirl, .end, .drive, .spring, .torn => false,
    };
    if (lies) rests(anchor);
}

fn rests(anchor: *Anchor) void {
    anchor.pitch = round(anchor.pitch);
    anchor.yaw = round(anchor.yaw);
    anchor.turns_to(.lies);
}

fn hauls(anchor: *Anchor, scene: Scene, frame: Frame) void {
    const ticks = scene.player.mode_ticks;
    if (ticks < Haul.from) return;
    if (ticks >= Haul.ticks) return rests(anchor);
    const share = done(ticks, Haul.from, Haul.ticks);
    const pulls = 0.25 * share + 0.75 * share * share * share;
    const to = frame.field(Haul.to_px, 0);
    anchor.ground = open(scene, frame, mixed(anchor.from.ground, to, pulls));
    if (ticks == Haul.from) anchor.hums(3);
}

fn flies_out(anchor: *Anchor, scene: Scene, frame: Frame) void {
    const gain = scene.player.gain;
    const whole = End.ticks(gain);
    const ticks = scene.player.mode_ticks;
    if (ticks >= whole) return rests(anchor);
    const out = ease.out(.cubic, done(ticks, 0, whole));
    const px: f32 = if (gain == 0) End.digs_px else End.flies_px;
    anchor.ground = swim.slides(scene, anchor.from.ground, frame.way(px * out, 0)).at;
    anchor.high += (5 - anchor.high) * settles_ease;
    anchor.yaw = anchor.from.yaw + round(frame.world_yaw(0) - anchor.from.yaw) * done(ticks, 0, 4);
    if (gain == 0) return;
    anchor.pitch += (lies_pitch - anchor.pitch) * settles_ease;
    // it takes him along, never back
    takes_along(scene, @max(0, frame.own(anchor.ground)[0] - End.drags_px));
}

/// so many px of his own ground along his look
pub fn takes_along(scene: Scene, px: f32) void {
    const player = scene.player;
    if (px == 0) return;
    const off = Frame.of(player).way(px, 0);
    player.move_by(fixed.from_floats(off), scene.solid);
}

fn settles_down(anchor: *Anchor, gain: usize) void {
    const to = 5 + @as(f32, @floatFromInt(gain + 1));
    anchor.high += (to - anchor.high) * settles_ease;
    const now = round(anchor.pitch);
    const flat: f32 = if (@abs(now) <= 90) lies_pitch else -180 - lies_pitch;
    anchor.pitch = now + round(flat - now) * settles_ease;
}

// thrown away from it he takes it along by its chain
fn pulled_after(anchor: *Anchor, scene: Scene, frame: Frame) void {
    const reach = Drive.reach[scene.player.gain];
    const off = Frame.plane(frame.feet, anchor.ground);
    const far = Frame.long(off);
    if (far <= reach) return;
    const share = reach / far;
    anchor.ground = open(scene, frame, .{
        frame.feet[0] + off[0] * share,
        frame.feet[1] + off[1] * share * Frame.flat,
    });
}

const arc = arc: {
    @setEvalBranchQuota(20_000);
    var out: [Home.lands]f32 = undefined;
    for (&out, 1..) |*up, tick| {
        const share = @as(f64, tick) / Home.lands;
        up.* = @floatCast(@max(0, @sin(std.math.pi * std.math.pow(f64, share, 1.15))));
    }
    break :arc out;
};

// over his hat and down behind him, wherever he has gone by then
fn comes_home(anchor: *Anchor, scene: Scene, frame: Frame) void {
    const gain = scene.player.gain;
    const to = back(frame, gain);
    if (anchor.age >= Home.lands) {
        anchor.ground = open(scene, frame, to.ground);
        anchor.high = to.high + 3 * (1 - done(anchor.age, Home.lands, Home.ticks));
        anchor.yaw = to.yaw;
        anchor.pitch = to.pitch;
        return;
    }
    const share = done(anchor.age, 0, Home.lands);
    const smooth = ease.smoothstep(share);
    const quick = if (share < 0.6) smooth else ease.lerp(smooth, share, 0.3);
    anchor.ground = open(scene, frame, mixed(anchor.from.ground, to.ground, quick));
    const over = 21 + 0.2 * fight_form_pirate_anchor.long[gain];
    anchor.high = ease.lerp(anchor.from.high, to.high + 3, share) + over * arc[anchor.age];
    anchor.yaw = anchor.from.yaw + round(to.yaw - anchor.from.yaw) * smooth;
    // by way of hanging down, never crown up
    const from = round(anchor.from.pitch);
    anchor.pitch = ease.lerp(if (from > 90) from - 360 else from, to.pitch, smooth);
}

// it lies behind him and comes as the chain is out
fn drags(anchor: *Anchor, scene: Scene, frame: Frame) void {
    const gain = scene.player.gain;
    const at = [2]f32{ anchor.fist_at[0], anchor.fist_at[1] - 1 };
    var off = [2]f32{ at[0] - anchor.ground[0], at[1] - anchor.ground[1] };
    var far = Frame.long(off);
    const tow = fight_form_pirate_anchor.tow_px[gain] - 2;
    // the chain that was out comes in hand over hand
    if (anchor.age == 0) anchor.chain = @max(tow, far);
    anchor.chain += (tow - anchor.chain) * drags_ease;
    if (far > anchor.chain) {
        const share = 1 - anchor.chain / far;
        anchor.ground = swim.slides(scene, anchor.ground, .{ off[0] * share, off[1] * share }).at;
        off = .{ at[0] - anchor.ground[0], at[1] - anchor.ground[1] };
        far = Frame.long(off);
        // caught behind a corner it comes round it on his way
        if (far > 2 * tow + 8) anchor.ground = open(scene, frame, .{
            at[0] - off[0] * tow / far,
            at[1] - off[1] * tow / far,
        });
        const back_from = trig.atan2(-off[1] * Frame.deep, -off[0]);
        const behind: f32 = @floatCast(std.math.radiansToDegrees(back_from));
        anchor.yaw += round(behind - anchor.yaw) * drags_ease;
    }
    pulled_after(anchor, scene, frame);
    comes_ring_first(anchor);
    settles_down(anchor, gain);
    // flat on its back no arm holds its shank up
    const low = ease.lerp(anchor.high, @min(anchor.high, on_back_px), on_its_back(anchor));
    anchor.high += (low - anchor.high) * settles_ease;
}

/// the more it is pulled up or down the field the more it lies on its back, both arms to be seen
pub fn on_its_back(anchor: *const Anchor) f32 {
    return ease.smoothstep(@abs(along(anchor.yaw, anchor.pitch)[1]));
}

// at his back its crown leans past upright, towards him: told from the other side it lies the same,
// and is laid down with its arms last
fn comes_ring_first(anchor: *Anchor) void {
    if (@abs(round(anchor.pitch)) <= 90) return;
    anchor.pitch = -180 - anchor.pitch;
    anchor.yaw += 180;
}

/// where it goes into the grass: ahead of him, or where it lies
pub fn sinks_to(anchor: *const Anchor, scene: Scene, frame: Frame, lies: bool) [2]f32 {
    var ahead: [2]f32 = .{ Sink.ahead_px, 0 };
    if (lies) {
        ahead = frame.own(on_shank(anchor, scene.player.gain, 0.3));
        const far = @max(1, Frame.long(ahead));
        const reach = Drive.reach[scene.player.gain];
        const share = std.math.clamp(far, Drive.nearest, reach) / far;
        ahead = .{ ahead[0] * share, ahead[1] * share };
    }
    const off = frame.way(ahead[0], ahead[1]);
    return swim.digs(scene, frame.feet, off).at;
}

fn sinks(anchor: *Anchor, scene: Scene, frame: Frame) void {
    const gain = scene.player.gain;
    const ticks = scene.player.mode_ticks;
    const long = fight_form_pirate_anchor.long[gain];
    const lifted = long + Sink.over_px;
    // lying out there it began in the midst of the move
    const share = ease.out(.cubic, done(ticks, ticks -| anchor.age, Sink.lifted));
    const to: Anchor.Lies = .{
        .ground = anchor.sinks_to,
        .high = lifted,
        .yaw = frame.world_yaw(0),
        .pitch = -90,
    };
    anchor.ground = open(scene, frame, mixed(anchor.from.ground, to.ground, share));
    anchor.high = ease.lerp(anchor.from.high, lifted, share);
    anchor.yaw = anchor.from.yaw + round(to.yaw - anchor.from.yaw) * share;
    anchor.pitch = anchor.from.pitch + round(to.pitch - anchor.from.pitch) * share;
    if (ticks < Sink.lifted) return;
    const fallen = done(ticks, Sink.lifted, Sink.ticks);
    anchor.high = ease.lerp(lifted, -2, fallen * fallen);
    if (ticks + 1 < Sink.ticks) return;
    anchor.ground = anchor.sinks_to;
    anchor.high = 0;
    anchor.turns_to(.under);
    swim.begins(anchor, scene, frame);
    anchor.hums(3);
    anchor.lit = 1;
    anchor.lit_at = scene.tick;
}

fn rises(anchor: *Anchor, scene: Scene, frame: Frame) void {
    const gain = scene.player.gain;
    const top = fight_form_pirate_anchor.long[gain] + 10 +
        5 * @as(f32, @floatFromInt(anchor.charged));
    const share = ease.out(.cubic, done(anchor.age, Spring.at, Spring.ticks));
    anchor.high = ease.lerp(6, top, share);
    const comes = 0.12 * share;
    anchor.ground = swim.slides(scene, anchor.from.ground, .{
        (frame.feet[0] - anchor.from.ground[0]) * comes,
        (frame.feet[1] - anchor.from.ground[1]) * comes,
    }).at;
    pulled_after(anchor, scene, frame);
    anchor.pitch = -90;
    anchor.yaw = frame.world_yaw(0);
}
