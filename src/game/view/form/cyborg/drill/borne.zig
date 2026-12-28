//! the bit in his hand through his moves, the thread that leaves it, he himself half in the ground

const std = @import("std");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const Player = @import("../../../../Player.zig");
const combat = @import("../../../../fight/combat.zig");
const fight_form_cyborg_drill = @import("../../../../fight/form/cyborg/drill.zig");
const arm_band = @import("../../../../art/form/cyborg/arm_band.zig");
const hands_drill = @import("../../../../art/form/cyborg/hands/drill.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const drill_bit = @import("../../../../art/form/cyborg/drill/bit.zig");
const thread = @import("../../../../art/form/cyborg/drill/thread.zig");
const Burrow = @import("../../../../system/weapon/Drill/Burrow.zig");
const hand_grip = @import("../hand_grip.zig");
const Bore = @import("Bore.zig");
const float = cyborg_ink.float;

// the strips' frames a move begins at (dr_a_light_2, dr_heavy_3)
const strip_from = struct {
    const first = 5;
    const second = 19;
    const bores = 23;
    const last = 53;
};
// frames of the strips the bit comes out ahead in
const outs = struct {
    const first = 13;
    const second = 23;
    const last = 61;
};
// the bit at rest is so much of the one that bores (at_rest.zig)
const rest_out = 0.64;
const fold_ticks = 12;

/// px from his feet to where the light of the bit falls: with him wherever he flies or digs, drawn
/// back it is behind him
pub fn shines_ahead(player: *const Player) f32 {
    if (player.move == .light1 or player.move == .light2)
        return if (player.swing_phase() == 0) -8 else 12;
    return if (player.move == fight_form_cyborg_drill.bores) 12 else 0;
}

const Held = struct {
    aim: f64,
    out: f64 = 1,
    turn: f64,
    heat: f64 = 1,
    // degrees it turned in the last frame
    swung: f64 = 0,
    // his fist stays so far over the grass, the bit clear of it; null: it may go into the ground
    over_grass: ?f64 = 9,
};

fn is_last(move: combat.Move) bool {
    return move == .light3 or move == fight_form_cyborg_drill.lasts;
}

fn is_leap(move: combat.Move) bool {
    return move == fight_form_cyborg_drill.leaps or move == fight_form_cyborg_drill.hops;
}

// null: he is under the ground
fn held_of(bore: Bore) ?Held {
    const player = &bore.game.player;
    const move = player.move;
    const f = bore.ticks / Bore.frame_ticks;
    const shown: layout.Cell = @bitCast(bore.body.cell);
    // the thrusts' poses are the first of the band
    const pose = arm_band.bands.get(.drill).spot_at(shown.tx, shown.ty) orelse return null;
    var held: Held = .{
        .aim = thrust_aims[@min(pose, thrust_aims.len - 1)],
        .turn = 0,
    };
    var strip: usize = 0;
    if (move == .light1) {
        strip = strip_from.first + f;
        held.out = @max(rest_out, drill_bit.grown(f)) * drill_bit.shot(strip, outs.first);
        held.heat = if (strip >= outs.first) 1 else 0;
    } else if (move == .light2) {
        strip = strip_from.second + f;
        held.out = drill_bit.shot(strip, outs.second);
    } else if (move == fight_form_cyborg_drill.bores) {
        strip = strip_from.bores + f;
        held.out = drill_bit.shot(strip, outs.second);
        held.turn = float(strip) * bored_turn;
        return held;
    } else if (is_last(move)) {
        strip = strip_from.last + f;
        held.out = drill_bit.shot(strip, outs.last);
    } else if (move == fight_form_cyborg_drill.dives or is_leap(move)) {
        const fold = folded(player.spec().total(), bore.ticks);
        return if (bore.upright()) up_and_down(move, f, fold) else in_leap(move, f, fold);
    } else return null;
    held.turn = float(strip) * bored_turn;
    held.out *= folded(player.spec().total(), bore.ticks);
    return held;
}

const bored_turn = 0.95;
const leap_turn = 0.9;

// back to what it is in his hand at rest as the move ends
fn folded(total: u32, ticks: u32) f64 {
    const left = float(total -| ticks) / fold_ticks;
    return rest_out + (1 - rest_out) * @min(1, left);
}

fn in_leap(move: combat.Move, f: usize, fold: f64) Held {
    const now = leap_aim(move, f);
    const last = leap_aim(move, f -| 1);
    const aim = (now + last + leap_aim(move, f + 1)) / 3;
    const was = (now + last + leap_aim(move, f -| 2)) / 3;
    var held: Held = .{
        .aim = aim,
        .turn = float(f) * leap_turn,
        .over_grass = if (!is_leap(move) and f < crouches) 3 else null,
        .swung = if (f > 0) aim - was else 0,
    };
    if (is_leap(move)) {
        held.out = fold;
    } else {
        const small: f64 = if (f < crouches) 0.75 else 1;
        held.out = @max(rest_out, drill_bit.grown(f)) * small;
    }
    return held;
}

// seen from the front or from behind a bit that swings over is a disc before his face: he holds it
// straight up, it goes back into the sleeve and out the other way
fn up_and_down(move: combat.Move, f: usize, fold: f64) Held {
    const turns_at = if (is_leap(move)) air_of(move) else bit_down;
    const crouched = !is_leap(move) and f < crouches;
    var held: Held = .{
        .aim = leap_aim(move, f),
        .turn = float(f) * leap_turn,
        .over_grass = null,
    };
    if (f < turns_at and !crouched) held.aim = -90;
    const off = if (f < turns_at) turns_at - f else f - turns_at + 1;
    held.out = fold * @min(1, 0.3 * float(off));
    if (!is_leap(move)) held.out *= if (crouched) 0.75 * @max(rest_out, drill_bit.grown(f)) else 1;
    return held;
}

// frames of the dive: he crouches, then hops, the bit points into the hole as it opens
const crouches = fight_form_cyborg_drill.jumps / Bore.frame_ticks;
const bit_down = Burrow.opens_at / Bore.frame_ticks - 1;

fn air_of(move: combat.Move) u32 {
    const hop = move == fight_form_cyborg_drill.hops;
    const leap: u32 = fight_form_cyborg_drill.leap_air;
    return (if (hop) fight_form_cyborg_drill.hop_air else leap) / Bore.frame_ticks;
}

// where the forearm points in each pose of auger.py
const thrust_aims = [_]f64{ 162, 0, 6, -4, 168, 0, 0, 0, 0 };

fn leap_aim(move: combat.Move, f: usize) f64 {
    if (!is_leap(move)) {
        // crouched, up with the hop, down into the ground
        if (f < crouches) return -168;
        return if (f < bit_down) -75 else 80;
    }
    // straight out of the ground, then it tips forward and his face is free
    if (f >= air_of(move)) return 4;
    return -86 + 40 * ease.out(.cubic, @min(1, float(f -| 1) / 7));
}

/// the bit as he is seen from the front or from behind: its end
const Seen = struct { aim: f64, share: f64, end: ?drill_bit.End };

fn seen(bore: Bore, aim: f64) Seen {
    if (!bore.upright()) return .{ .aim = aim, .share = 1, .end = null };
    const a = std.math.degreesToRadians(aim);
    const forward = cyborg_ink.polar(.{ 0, 0 }, aim, 1)[0];
    const down = trig.sin(a) + ground_share * bore.ahead()[1] * forward;
    const short = std.math.clamp(down, -1, 1);
    const toward = forward * bore.ahead()[1];
    const round = @max(@sqrt(1 - short * short), 0.55 * @abs(toward));
    if (round < 0.3) return .{
        .aim = if (short < 0) -90 else 90,
        .share = @abs(short),
        .end = null,
    };
    return .{
        .aim = if (short < 0) -90 else 90,
        .share = @abs(short),
        .end = .{ .down = short, .round = round, .toward = toward > 0 },
    };
}

// a px ahead of him on the ground is so much of one on the screen
const ground_share = 0.9;
const hand_px = 5;
// so much of the way his fist is to the side of his middle
const beside = 0.25;

/// where the bit is in his hand now, null: he holds none
pub const Grip = struct { hand: [2]f64, bit: drill_bit.Drill, swung: f64, seen: Seen, back: bool };

pub fn grip_of(bore: Bore) ?Grip {
    const player = &bore.game.player;
    if (player.mode != .attack or bore.drill.burrow.since != null) return null;
    const held = held_of(bore) orelse return null;
    var body = bore.body;
    body.y += player.arms.deep;
    const fist = hand_grip.at(.drill, &hands_drill.hands, .fist, body, bore.dir) orelse
        return null;
    var hand = bore.own(fist);
    const ground = bore.feet[1];
    // drawn back at the hip the fist hangs low, the bit is held clear of the grass
    if (held.over_grass) |px| hand[1] = @min(hand[1], ground - px);
    // seen along the bit it is on his middle line as he thrusts: there it strikes
    if (bore.upright() and held.over_grass != null and @abs(held.aim) < 30)
        hand[0] = bore.feet[0] + (hand[0] - bore.feet[0]) * beside;
    const looks = seen(bore, held.aim);
    const at = if (bore.upright())
        [2]f64{ hand[0], hand[1] + hand_px * (if (looks.aim < 0) -looks.share else looks.share) }
    else
        cyborg_ink.polar(hand, held.aim, hand_px);
    // it goes into the hole, or comes out of it: as he kneels it lies whole on the grass
    const dives = player.move == fight_form_cyborg_drill.dives and held.aim > 0;
    const buried = player.arms.deep > 0 or dives;
    const forward = cyborg_ink.polar(.{ 0, 0 }, held.aim, 1)[0];
    return .{
        .hand = at,
        .swung = held.swung,
        .seen = looks,
        .back = if (bore.dir == .up) forward > -0.2 else forward < -0.2,
        .bit = .{
            .level = bore.level,
            .aim = looks.aim,
            .end = looks.end,
            .turn = held.turn,
            .out = held.out * (if (looks.end == null) looks.share else 1),
            .heat = held.heat,
            .floor = if (buried) ground else ground + (if (bore.upright()) @as(f64, 40) else 7),
        },
    };
}

pub fn tip_of(grip: Grip) [2]f64 {
    return drill_bit.tip(grip.hand, grip.bit);
}

pub fn add(bore: Bore) void {
    const player = &bore.game.player;
    const grip = grip_of(bore) orelse return;
    const pen = bore.pen();
    const scratch = bore.apart(bore.feet);
    if (player.arms.deep > 0) {
        half_in(bore, player.arms.deep);
    }
    if (!bore.upright()) drill_bit.sickle(
        pen,
        scratch,
        grip.hand,
        grip.bit,
        grip.swung,
        bore.feet[1],
    );
    drill_bit.draw(pen, scratch, grip.hand, grip.bit);
    if (runs_ahead(bore)) |gone| thread.around(pen, scratch, .{
        .at = grip.hand,
        .tip = drill_bit.tip(grip.hand, grip.bit),
        .aim = grip.seen.aim,
        .turn = float(bore.ticks / Bore.frame_ticks) * 1.2,
        .gone = gone,
        .level = bore.level,
    }, grip.bit.floor);
    bore.pay(bore.feet_key + (if (grip.back) -Bore.over else @as(f64, Bore.over)));
    wake(bore, scratch);
}

// the light runs off the metal: how much of it is gone, null: it does not
fn runs_ahead(bore: Bore) ?f64 {
    const move = bore.game.player.move;
    const f = bore.ticks / Bore.frame_ticks;
    if (move == .light1 or move == .light2) {
        const which: usize = if (move == .light1) 0 else 1;
        const age = cyborg_ink.since(f, fight_form_cyborg_drill.thrust_from[which] / 2);
        return if ((age orelse 5) < 5) float(age.?) / 5 else null;
    }
    if (move == fight_form_cyborg_drill.bores) return if (bore.drill.bored) 0.2 else null;
    if (bore.level > 0 or !is_last(move)) return null;
    const age = cyborg_ink.since(f, fight_form_cyborg_drill.gathers / 2) orelse return null;
    return if (age < 8) float(age) / 9 else null;
}

// one thread wound round the way he flew: he is the drill
fn wake(bore: Bore, scratch: anytype) void {
    if (bore.level == 0 or !is_last(bore.game.player.move) or !bore.drill.flown.live) return;
    const gathers = fight_form_cyborg_drill.gathers;
    if (bore.ticks < gathers) return;
    const age = (bore.ticks - gathers) / Bore.frame_ticks;
    const from = bore.own(.{ bore.drill.flown.from[0], bore.drill.flown.from[1] });
    const way = bore.ahead();
    const how: thread.Wake = .{
        .from = .{ from[0] - 12 * way[0], from[1] - 10 - 6 * way[1] },
        .head = .{ bore.feet[0] - 5 * way[0], bore.feet[1] - 9 - 5 * way[1] },
        .level = bore.level,
        .floor = @max(from[1], bore.feet[1]) + 1,
    };
    for ([_]thread.Side{ .behind, .front }) |side| {
        thread.wake(bore.pen(), scratch, how, age, side);
        const key = bore.feet_key + 2 * (if (side == .front) @as(f64, Bore.over) else -Bore.over);
        bore.pay(key);
    }
}

// he himself as deep in the ground as he is, one sprite: no row under the grass is drawn
fn half_in(bore: Bore, deep: f32) void {
    var shown = bore.body;
    shown.y = @round(shown.y + deep);
    const cell_px = arm_band.cell * layout.tile_px;
    const under = shown.y + cell_px - 1 - @as(f32, @floatCast(@floor(bore.feet[1])));
    // that much of him is gone, only hair is left
    if (under > std.math.maxInt(i6) or bore.purse.left == 0) return;
    const cut = cell.feet_up(shown, @intFromFloat(@max(0, under)));
    bore.purse.sorted.add_keyed(cell.buried(cut), bore.feet_key);
    bore.purse.left -= 1;
}
