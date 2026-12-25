//! the foe he swings: his arm to it, the air behind it, its glow as he drags it, his heels' round

const std = @import("std");
const trig = @import("engine:trig.zig");
const combat = @import("../../../../fight/combat.zig");
const fight_form_cyborg_thrower = @import("../../../../fight/form/cyborg/thrower.zig");
const Thrower = @import("../../../../system/weapon/Thrower.zig");
const club = @import("../../../../system/weapon/Thrower/club.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const jointed = @import("../../../../art/form/cyborg/thrower/jointed.zig");
const shattered = @import("../../../../art/form/cyborg/thrower/shattered.zig");
const swept = @import("../../../../art/form/cyborg/thrower/swept.zig");
const hand_grip = @import("../hand_grip.zig");
const Grasp = @import("Grasp.zig");
const float = cyborg_ink.float;

// px the empty hand is off his shoulder, and the fist this side of the held one's middle
const empty_px = 13;
const grip_px = 7;
const over = Grasp.over;

pub fn add(grasp: Grasp, move: combat.Move) void {
    if (move == fight_form_cyborg_thrower.heels and heels(grasp)) return;
    const how = club.swung(move, grasp.ticks, grasp.thrower.caught);
    arm(grasp, move, how);
    air(grasp, move, how);
    glows(grasp);
}

fn arm(grasp: Grasp, move: combat.Move, how: club.Swung) void {
    const root = grasp.hand(.shoulder);
    var behind = grasp.dir == .up;
    var key: f64 = grasp.feet_key - over;
    const grip, const rows = pick: {
        if (grasp.thrower.weapon) |mob| {
            const foe = grasp.foe(mob);
            behind = foe.at[1] < grasp.feet[1];
            // beside him it lies over the fist, away from the viewer the fist is on its back
            if (behind and !grasp.upright()) key = foe.at[1] - over;
            break :pick .{ towards(foe.middle(), root, grip_px), jointed.fist };
        }
        if (grasp.thrower.falling) |mob| {
            const foe = grasp.foe(mob).middle();
            break :pick .{ towards(root, foe, empty_px + 2), jointed.palm };
        }
        if (move == .light1) break :pick .{ grasp.hand(.fist), jointed.palm };
        const ahead, const down = grasp.axes(how.flat);
        // nothing came into it: low before him, as he gets up
        const low = move == fight_form_cyborg_thrower.heels or move == .light3;
        if (low and grasp.thrower.weapon == null) break :pick .{
            .{ root[0] + 9 * ahead[0], root[1] + 9 * ahead[1] + 5 },
            jointed.palm,
        };
        const cos = trig.cos(how.turn) * empty_px;
        const sin = trig.sin(how.turn) * empty_px;
        const at: [2]f64 = .{
            root[0] + cos * ahead[0] + sin * down[0],
            root[1] + cos * ahead[1] + sin * down[1],
        };
        break :pick .{ at, jointed.palm };
    };
    jointed.arm(grasp.pen().in_light(&.{}), root, grip, rows);
    grasp.pay(if (behind) key else grasp.feet_key + over, Grasp.arm_most);
}

// `px` from `from` on the way to `to`
fn towards(from: [2]f64, to: [2]f64, px: f64) [2]f64 {
    const off = [2]f64{ to[0] - from[0], to[1] - from[1] };
    const long = @max(1, trig.hypot(off[0], off[1]));
    return cyborg_ink.mix(from, to, @min(1, px / long));
}

const Ends = struct { from: f64, to: f64, r: f64 };
/// the four blows, as their foe goes
const ends = [4]Ends{
    .{ .from = -2.9, .to = 0.2, .r = 21 },
    .{ .from = 3.2, .to = -0.3, .r = 23 },
    .{ .from = 0.5, .to = -1.6, .r = 21 },
    .{ .from = -2.9, .to = 0.2, .r = 21 },
};
// ticks before its blow each one's air begins
const early = [4]u32{ 4, 4, 2, 4 };
const leaf = 0.7;

fn air(grasp: Grasp, move: combat.Move, how: club.Swung) void {
    const which = Thrower.blow_of(move) orelse return;
    const flat = how.flat;
    const axes = grasp.axes(flat);
    // facing down or up the tall round is on the side of his arm
    const beside: f64 = if (flat) 0 else 1.5 * club.arm_side;
    const aside: f64 = switch (grasp.dir) {
        .right, .left => 0,
        .down => -beside,
        .up => beside,
    };
    const about: [2]f64 = .{
        grasp.feet[0] + club.shoulder_ahead * axes[0][0] + aside,
        grasp.feet[1] + club.shoulder_ahead * axes[0][1] - 10,
    };
    var one: swept.Arc = .{
        .r = .{ 21, 21 },
        .from = club.grip_turn + 0.4,
        .to = how.turn,
        .wide = 13,
        .ramp = swept.accents[0],
        .axes = axes,
        .leaf = if (grasp.upright() and !flat) leaf else 0,
    };
    // the next one is in his hand, he takes it over his head
    if (grasp.thrower.caught) {
        const late = grasp.ticks -| (fight_form_cyborg_thrower.taken_tick + 8);
        swept.swing(grasp.pen(), about, one, late / Grasp.frame_ticks, .all);
        return grasp.pay(before(grasp), Grasp.air_most);
    }
    const starts = fight_form_cyborg_thrower.blows[which] - early[which];
    if (grasp.ticks < starts) return;
    const age = (grasp.ticks - starts) / Grasp.frame_ticks;
    const longer: f64 = if (grasp.thrower.long) club.second_px else 0;
    const own = ends[which];
    const wide = if (grasp.upright()) club.round_wide else club.round[1];
    const high: f64 = if (flat) wide else own.r;
    one.r = .{ own.r + longer / 2, high * (1 + longer / 2 / own.r) };
    one.from = own.from;
    one.to = own.from + (own.to - own.from) * @min(1, float(age + 1) / 3);
    one.wide = if (flat) 10 + longer / 3 else 15 + longer / 2;
    one.ramp = swept.accents[grasp.level - 1];
    one.seed = which + 1;
    if (!flat) {
        swept.swing(grasp.pen(), about, one, age -| 2, .all);
        return grasp.pay(before(grasp), Grasp.air_most);
    }
    swept.swing(grasp.pen(), about, one, age -| 2, .back);
    grasp.pay(grasp.feet_key - 2 * over, Grasp.air_most);
    swept.swing(grasp.pen(), about, one, age -| 2, .front);
    grasp.pay(grasp.feet_key + over / 2.0, Grasp.air_most);
}

// the tall round goes down before him, away from the viewer that is behind him
fn before(grasp: Grasp) f64 {
    return if (grasp.dir == .up) grasp.feet_key - 2 * over else grasp.feet_key + over / 2.0;
}

const glow_most = 120;

fn glows(grasp: Grasp) void {
    const thrower = grasp.thrower;
    const heat = thrower.heat * float(grasp.level) / 3;
    if (heat == 0) return;
    const t = grasp.game.tick / Grasp.frame_ticks;
    for ([2]?u8{ thrower.hooked, thrower.weapon }, [2]usize{ 5, 0 }) |held, late| {
        const foe = grasp.foe(held orelse continue);
        shattered.hot(grasp.pen(), .{ foe.at[0], foe.at[1] - foe.up }, heat, t + late);
        grasp.pay(grasp.key_of(held.?) + over, glow_most);
    }
    const player = &grasp.game.player;
    const drags = player.move == fight_form_cyborg_thrower.drags;
    if (!drags or @reduce(.And, player.pos == player.prev_pos)) return;
    const foe = grasp.foe(thrower.weapon orelse return);
    for (0..2) |k| cyborg_ink.sparks(
        grasp.pen(),
        .{ foe.at[0] + 4, foe.at[1] },
        (t + k * 4) % 8,
        t / 8 + k,
        .{
            .ground = foe.at[1],
            .n = 1 + grasp.level,
            .aim = if (grasp.upright()) -90 else -155,
            .fan = 24,
            .speed = 3 + float(grasp.level),
        },
    );
    grasp.pay(grasp.key_of(thrower.weapon.?) + 2 * over, glow_most);
}

// ticks his hand stays in the grass as his knees come in under him
const rising = 4;

// nobody was near: his hand holds the grass, he is the club; false: he stands again
fn heels(grasp: Grasp) bool {
    const over_at = fight_form_cyborg_thrower.heels_from + fight_form_cyborg_thrower.heels_ticks;
    if (grasp.ticks >= over_at + rising) return false;
    const post = grasp.own(.{ grasp.thrower.post[0], grasp.thrower.post[1] });
    const stands = hand_grip.feet_of(grasp.body);
    const his = grasp.own(.{ stands[0], stands[1] });
    const pen = grasp.pen();
    var near = true;
    if (club.heeled(grasp.dir, grasp.ticks)) |round| {
        const about: [2]f64 = .{ post[0], post[1] - 9 };
        const start = club.heeled(grasp.dir, fight_form_cyborg_thrower.heels_from).?.turn;
        near = trig.sin(round.turn) >= 0;
        const hip: [2]f64 = .{ his[0] + trig.cos(round.turn) * 3, his[1] - 5 };
        swept.swing(pen, about, .{
            .r = jointed.heel_round,
            .from = @max(start, round.turn - 1.9),
            .to = round.turn,
            .wide = 6,
            .ramp = swept.accents[0],
        }, 0, .all);
        jointed.legs(pen.in_light(&.{}), hip, about, jointed.heel_round, round.turn);
    } else if (grasp.ticks >= over_at and grasp.ticks < over_at + 2 and !grasp.upright()) {
        const hip: [2]f64 = .{ his[0] - 3, his[1] - 7 };
        const about: [2]f64 = .{ post[0], post[1] - 5 };
        jointed.legs(pen.in_light(&.{}), hip, about, .{ 20, 0 }, std.math.pi);
    }
    grasp.pay(if (near) grasp.feet_key + over / 2.0 else grasp.feet_key - over, Grasp.air_most);
    const root = grasp.hand(.shoulder);
    jointed.arm(pen.in_light(&.{}), root, .{ post[0], post[1] - 1 }, jointed.fist);
    grasp.pay(grasp.feet_key + over, Grasp.arm_most);
    return true;
}
