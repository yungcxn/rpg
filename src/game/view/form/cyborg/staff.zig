//! the cyborg's staff as drawn on the world

const std = @import("std");
const trig = @import("engine:trig.zig");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../../fight/combat.zig");
const Staff = @import("../../../system/weapon/Staff.zig");
const fight_form_cyborg_staff = @import("../../../fight/form/cyborg/staff.zig");
const cyborg_ink = @import("../../../art/form/cyborg/ink.zig");
const staff_fire = @import("../../../art/form/cyborg/staff/staff_fire.zig");
const bent = @import("../../../art/form/cyborg/staff/bent.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Scratch = @import("../../../art/form/cyborg/Scratch.zig");
const shaft = @import("../../../art/form/cyborg/staff/shaft.zig");
const blink = @import("../../blink.zig");
const hand_grip = @import("hand_grip.zig");
const shots = @import("staff/shots.zig");
const staff_rim = @import("../../../art/form/cyborg/staff/rim.zig");
const hands_staff = @import("../../../art/form/cyborg/hands/staff.zig");

/// the most sprites a frame: five leaves of light standing at once, a row of one is seven
pub const max_sprites = 1000;

const over_body = 0.02;
const window = 160;
const Beat = fight_form_cyborg_staff.Beat;
const Spring = fight_form_cyborg_staff.Spring;
const float = cyborg_ink.float;

// one frame of his: which way is ahead and how the strips' angles lie
const View = struct {
    layer: *Layer,
    scratch: *Scratch,
    body: layout.Sprite,
    dir: SheetStrip.Dir,
    level: usize,
    tick: u32,

    // a point the strips have `ahead` px before `at` and `up` px over it
    fn spot(view: View, at: [2]f64, ahead: f64, up: f64) [2]f64 {
        const way = view.along();
        return .{ at[0] + way[0] * ahead, at[1] + way[1] * ahead - up };
    }

    fn along(view: View) [2]f64 {
        const way = view.dir.ahead();
        return .{ way[0], way[1] };
    }

    // seen along his way an upright staff stays upright, one lying ahead points at the viewer
    fn turned(view: View, deg: f64) f64 {
        if (view.dir == .right or view.dir == .left) return hand_grip.turned(view.dir, deg);
        const near: f64 = if (view.dir == .down) 0.7 else -0.7;
        const cos = trig.cos(deg * shaft.rad);
        const sin = trig.sin(deg * shaft.rad);
        const lean: f64 = if (view.dir == .down) -0.3 else 0.3;
        return shaft.angle(.{ 0, 0 }, .{ lean * @abs(sin), cos * near + sin });
    }
};

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const player = &game.player;
    const state = &game.runs.staff;
    var scratch: Scratch = undefined;
    var view: View = .{
        .layer = layer,
        .scratch = &scratch,
        .body = body,
        .dir = player.dir,
        .level = player.gain,
        .tick = game.tick,
    };
    const corner = [2]f64{ @round(body.x) + 24 - window / 2, @round(body.y) + 32 - window / 2 };
    scratch.begin(corner, .{ window, window });
    if (state.slam.live) {
        view.dir = state.slam.dir;
        slammed(view, &state.slam);
        view.dir = player.dir;
    }
    if (state.planted) |foot| if (game.tick - foot.tick < Staff.mark_ticks * 2) {
        const age = (game.tick - foot.tick) / 2;
        const at: [2]f64 = .{ foot.x, foot.y };
        const back: f64 = if (player.dir == .left) 1 else -1;
        staff_fire.dust(layer.pen(), at[0] + 4 * back, at[1], age, 2.4, 8 * back, foot.tick % 64);
        cyborg_ink.clods(layer.pen(), at, age, foot.tick % 64, .{
            .ground = at[1],
            .n = 4,
            .up = 2.4,
            .lean = 0.8 * back,
            .grass = true,
        });
        staff_fire.shed(layer.pen(), .{ at[0], at[1] - 2 }, age, .{
            .ground = at[1],
            .n = 2,
            .seed = foot.tick % 64,
            .dir = -90 + 30 * back,
            .far = 14,
            .level = foot.level,
        });
    };
    for (state.marks) |mark| if (mark.live and game.tick - mark.tick < Staff.mark_ticks) {
        staff_fire.blow(layer.pen(), .{ mark.x, mark.y }, (game.tick - mark.tick) / 2, .{
            .ground = mark.y + 8,
            .seed = mark.tick % 64,
            .level = mark.level,
        });
    };
    if (player.in_hand() == .staff and player.mode == .attack and !blink.off(game)) {
        if (hand_grip.at(.staff, &hands_staff.hands, .fist, body, player.dir)) |fist| {
            held(view, state, player.move, player.mode_ticks, fist);
            if (player.dir != .up) hand_grip.close(layer.pen(), player, body, fist);
        }
    }
    shots.loose(layer.pen(), &state.caught, game.tick);
    layer.put(sorted, if (player.dir == .up) feet_key - over_body else feet_key + over_body);
}

fn held(view: View, state: *const Staff, move: combat.Move, ticks: u32, fist: [2]f64) void {
    const pen = view.layer.pen();
    const lift = float(@divTrunc(@as(i32, @intFromFloat(state.now[1] * 16)), 16));
    var feet = hand_grip.feet_of(view.body);
    feet[1] += lift;
    var look: shaft.Look = .{ .level = view.level, .sum = state.sum, .floor = feet[1] + 90 };
    const side = view.dir == .right or view.dir == .left;
    if (side) look.floor = feet[1] + 7;
    if (move == .heavy or move == fight_form_cyborg_staff.springs) {
        const later: u32 = if (move == .heavy) 0 else Beat.strike - Spring.strike;
        const at = ticks + later;
        if (move == .heavy and at >= Beat.plant and at < Beat.flight) {
            const foot = view.spot(feet, state.foot - state.now[0], 0);
            look.stuck = true;
            look.hot = at < Beat.plant + 2;
            look.floor = foot[1] + 1;
            const deg = shaft.angle(foot, fist);
            _ = shaft.locked(pen, view.scratch, foot, deg, -shaft.half, look);
            return;
        }
        var pose = carried(at);
        // the third level turns it once round him in every flight
        const u = std.math.clamp((float(at -| Beat.flight) / 12 - 0.2) / 0.55, 0, 1);
        if (view.level == 2 and move == .heavy and u > 0 and u < 1) {
            pose = .{ -52 - 436 * u, 0 };
            cut(view, fist, hand_grip.turned(view.dir, pose[0]), -1, look.floor);
            const whirled = hand_grip.turned(view.dir, pose[0]);
            _ = shaft.locked(pen, view.scratch, fist, whirled, 0, look);
            return;
        }
        const deg = view.turned(pose[0]);
        const roots = shaft.locked(pen, view.scratch, fist, deg, pose[1], look);
        if (at >= Beat.strike + 4 and state.fire > 0) {
            staff_fire.burning(pen, roots, view.tick / 2, .{ .level = view.level });
        }
    } else if (move == fight_form_cyborg_staff.bends) {
        const u = @min(1, float(ticks) / 24);
        const shakes: f64 = if (ticks > 24 and ticks / 2 % 2 == 0) 3 else 0;
        const lean: f64 = if (view.dir == .left) 86 else -86;
        const turn = lean * (1 - (1 - u) * (1 - u)) * (if (side) @as(f64, 1) else 0.6) + shakes;
        // his hand holds it: the foot lies where the curve ends
        var bow: bent.Bow = .{ .foot = .{ 0, 0 }, .turn = turn };
        const hand = bow.point(bow.grip);
        bow.foot = .{ fist[0] - hand[0], fist[1] - hand[1] };
        look.floor = @min(look.floor, bow.foot[1] + 1);
        bent.draw(pen, view.scratch, bow, look);
    } else if (Staff.stab_of(move)) |which| {
        stabs(view, state, which, ticks, fist, look);
    } else if (move == .light4) wheels(view, state, ticks, fist, look);
}

// the strips' angle and hold at a tick of the heavy
fn carried(at: u32) [2]f64 {
    if (at < 6) return .{ -80, 2 };
    if (at < Beat.plant) return .{ -80 - 8 * float(at - 6), 4 };
    if (at < Beat.rise) {
        const u = std.math.clamp((float(at -| Beat.flight) / 12 - 0.2) / 0.55, 0, 1);
        return .{ -52 - 76 * u, -9.5 };
    }
    if (at < Beat.rise + 2) return .{ -96, -1 };
    if (at < Beat.fall - 4) return .{ -205, -12 };
    if (at < Beat.fall) return .{ -214, -12 };
    if (at < Beat.fall + 2) return .{ -107, -10 };
    if (at < Beat.strike + 14) return .{ 0, -9 };
    return .{ -1.5 * float(at - Beat.strike - 14), -9 };
}

// a comma of light behind each leaf of the turning staff; `sense` 1: as the strips' angles grow
fn cut(view: View, at: [2]f64, deg: f64, sense: f64, floor: f64) void {
    const mirrored = view.dir == .left or view.dir == .down;
    const behind: f64 = if (mirrored) -sense else sense;
    for ([_]f64{ 0, 180 }) |half| staff_fire.sweep(view.layer.pen(), .{
        .at = at,
        .rx = shaft.reach + 1,
        .ry = shaft.reach + 1,
        .a0 = deg + half - 125 * behind,
        .a1 = deg + half,
        .thick = 6,
        .bands = shaft.accents[view.level].bands,
        .strands = true,
        .floor = floor,
    });
}

fn stabs(
    view: View,
    state: *const Staff,
    which: usize,
    ticks: u32,
    fist: [2]f64,
    look: shaft.Look,
) void {
    const pen = view.layer.pen();
    const shoots = which == 2 and view.level > 0;
    const last: u32 = if (view.level == 0) 12 else 14;
    const windup = if (which == 2) last else 10;
    const age = cyborg_ink.since(ticks, windup);
    const along = view.along();
    if (shoots and age != null and age.? < 28) return shot(view, age.? / 2, fist, look, 1);
    // the bat comes half round over the top, the other end first
    const pose: [2]f64 = if (which == 1)
        (if (age == null) .{ -150, 0 } else .{ -180, 9 })
    else
        (if (age == null) .{ -12, 8 } else .{ 0, -9 });
    const lies = hand_grip.turned(view.dir, pose[0]);
    const roots = shaft.locked(pen, view.scratch, fist, lies, pose[1], look);
    if (state.fire > 0) staff_fire.burning(pen, roots, view.tick / 2, .{ .level = view.level });
    const since = age orelse return;
    if (state.flared) |tick| {
        const burnt = (view.tick - tick) / 2;
        if (burnt < 30) flare(view, state, fist, burnt);
    }
    const far = float(Staff.reach[view.level][which]);
    const from: [2]f64 = .{ fist[0] + along[0] * 4, fist[1] + along[1] * 4 };
    shaft.lance(pen, from, along, far - 8, since / 2, 3, view.level);
}

// the fire leaves the leaf: a needle through the foe, a leaf that flies on, a bolt to the next
fn flare(view: View, state: *const Staff, fist: [2]f64, age: usize) void {
    const pen = view.layer.pen();
    const along = view.along();
    const from: [2]f64 = .{ fist[0] + 18 * along[0], fist[1] + 18 * along[1] };
    switch (view.level) {
        0 => shaft.lance(pen, from, along, 40, age, 4, 0),
        1 => staff_fire.flung_leaf(pen, from, along, 54, age, .{
            .ground = hand_grip.feet_of(view.body)[1],
            .level = 1,
        }),
        else => {
            shaft.lance(pen, from, along, 26, age, 3, 2);
            if (age < 2 or age > 7) return;
            if (state.bolt) |ends| {
                const a: [2]f64 = .{ ends[0][0], ends[0][1] };
                const b: [2]f64 = .{ ends[1][0], ends[1][1] };
                return staff_fire.arc(pen, a, b, age / 2, age > 5);
            }
            const near: [2]f64 = .{ from[0] + 24 * along[0], from[1] + 24 * along[1] };
            const to: [2]f64 = .{ from[0] + 70 * along[0], from[1] + 70 * along[1] - 3 };
            staff_fire.arc(pen, near, to, age / 2, age > 5);
        },
    }
}

fn shot(view: View, age: usize, fist: [2]f64, look: shaft.Look, big: f64) void {
    const gaps = [_]f64{ 6, 15, 17, 16, 16, 15, 15, 14, 10, 6, 3, 1, 0, 0 };
    const gap = gaps[@min(age, 13)] * big;
    const pen = view.layer.pen();
    const along = view.along();
    const from: [2]f64 = .{ fist[0] - 6 * along[0], fist[1] - 6 * along[1] };
    const light: [2]f64 = .{ fist[0] + 8 * along[0], fist[1] + 8 * along[1] };
    const long = 3 * shaft.piece + 2 * gap - 1;
    shaft.lance(pen, light, along, long, age, 3 + 2 * big, view.level);
    var lit = look;
    lit.hot = age < 3;
    const path = [_][2]f64{ from, .{ from[0] + 200 * along[0], from[1] + 200 * along[1] } };
    _ = bent.open(pen, view.scratch, &path, .{ .gap = gap }, lit);
}

fn wheels(
    view: View,
    state: *const Staff,
    ticks: u32,
    fist: [2]f64,
    look: shaft.Look,
) void {
    const turns = fight_form_cyborg_staff.wheel_turns[view.level];
    const along = view.along();
    if (ticks < turns) {
        const age = float(ticks / 2);
        const feet = hand_grip.feet_of(view.body);
        // up before him out of the last stab, down again into the next, at his arm's end
        const up = @min(1, (age + 1) / 4) * @min(1, float((turns - ticks) / 2) / 5);
        const at = shaft.round(cyborg_ink.mix(fist, view.spot(feet, 9, 17), up));
        const deg = hand_grip.turned(view.dir, age * 30);
        const shoulder = view.spot(feet, 3, 10);
        cyborg_ink.bar(view.scratch, shoulder, at, 3, 2, &.{ .purple, .navy });
        view.scratch.lay(view.layer.lit_pen(), .ink, look.floor);
        cut(view, at, deg, 1, look.floor);
        _ = shaft.locked(view.layer.pen(), view.scratch, at, deg, 0, look);
        mowed(view, view.spot(feet, 11, 0), ticks / 2);
        staff_rim.sheds(view.layer.pen(), at, ticks / 2, view.level, look.floor);
        shots.turning(view.layer.pen(), &state.caught, at, view.dir);
        return;
    }
    const age = cyborg_ink.since(ticks, turns + fight_form_cyborg_staff.flung);
    shots.turning(view.layer.pen(), &state.caught, fist, view.dir);
    if (view.level == 2 and age != null) return shot(view, age.? / 2, fist, look, 1.5);
    const deg = hand_grip.turned(view.dir, 0);
    const slide: f64 = if (age == null) 9 else -9;
    _ = shaft.locked(view.layer.pen(), view.scratch, fist, deg, slide, look);
    if (age) |since| shaft.lance(view.layer.pen(), fist, along, 40, since / 2, 5, view.level);
}

// each half turn a leaf goes through the grass before his feet
fn mowed(view: View, at: [2]f64, age: usize) void {
    for (0..3) |back| {
        if (back > 0 and age / 6 < back) break;
        const turn = age / 6 - back;
        cyborg_ink.clods(view.layer.pen(), at, age - turn * 6, turn * 5, .{
            .ground = at[1] + 2,
            .n = 3,
            .up = 2,
            .lean = if (view.dir == .left) 0.8 else -0.8,
            .grass = true,
        });
    }
}

/// the slam's cut, its blow, the earth it splits and a leaf of light for every leap
fn slammed(view: View, slam: *const Staff.Slam) void {
    const pen = view.layer.pen();
    const age: usize = (view.tick - slam.tick) / 2;
    const px = fixed.to_float(slam.at);
    const feet: [2]f64 = .{ px[0], px[1] };
    const level: usize = slam.level;
    const count = float(slam.count);
    const mark = view.spot(feet, Staff.mark_ahead, 0);
    const along = view.along();
    const accent = shaft.accents[level];
    const side = along[0] != 0;
    if (slam.pays and age < 35) {
        const far = Staff.leaf_first + Staff.leaf_apart[level] * (count - 1);
        const ways = [_][2]f64{ .{ far, 1 }, .{ far * 0.7, 3 } };
        staff_fire.split(pen, mark, along, age, &ways, level);
    }
    if (age < 5) {
        const wide: f64 = if (side) 30 + count else 13;
        const high: f64 = if (view.dir == .up) 24 else 34 + 2 * count;
        const span: [2]f64 = switch (view.dir) {
            .left => .{ -15, -192 },
            .right => .{ -165, 12 },
            .down, .up => .{ -100, 90 },
        };
        staff_fire.sweep(pen, .{
            .at = if (side)
                .{ mark[0] - along[0] * (wide - 4), mark[1] - 8 }
            else
                .{ mark[0], mark[1] - high },
            .rx = wide,
            .ry = high,
            .a0 = span[0],
            .a1 = span[1],
            .thick = (if (side) 10 + 1.6 * count else 7 + count) - float(age) * 1.4,
            .bands = if (age < 3) accent.bands else accent.dying,
            .blunt = true,
            .eat = ([_]f64{ 0, 0, 0.22, 0.52, 0.78 })[age],
            .strands = true,
            .floor = mark[1] + 1,
        });
    }
    const big = 1 + 0.16 * count;
    staff_fire.earth(pen, mark, if (along[0] < 0) -1 else 1, age, slam.tick % 64, big);
    if (slam.pays) for (0..slam.count) |order| {
        // the nearer to the viewer the later
        const k = if (view.dir == .up) slam.count - 1 - order else order;
        const up = cyborg_ink.since(age, 1 + 2 * k) orelse continue;
        var at = view.spot(mark, Staff.leaf_first + Staff.leaf_apart[level] * float(k), 0);
        if (!side) at[0] += if (k % 2 == 0) -5 else 5;
        staff_fire.stands_up(pen, view.scratch, .{ at[0], at[1] + 1 }, up, .{
            .long = 17 + 5 * float(k),
            .falls = 2 * @as(usize, slam.count) + 6 + k - (1 + 2 * k),
            .level = level,
        });
    };
    staff_fire.blow(pen, .{ mark[0], mark[1] - 5 }, age, .{
        .ground = mark[1],
        .seed = slam.tick % 64,
        .big = big,
        .level = level,
    });
}

test "staff: every tick of every move, facing and level within its sprites" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    const cell = @import("engine:sheet/cell.zig");
    const arm_band = @import("../../../art/form/cyborg/arm_band.zig");
    const fight_form_cyborg = @import("../../../fight/form/cyborg.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(max_sprites * 4, 0) = .{};
    var most: usize = 0;
    for (std.enums.values(SheetStrip.Dir)) |dir| for (0..3) |level| for (0..3) |play| {
        var game: Game = Game.init();
        game.mobs.n = 0;
        game.skilltree.arms_undrawn = true;
        game.skilltree.put_arm_level(.staff, @intCast(level + 1));
        game.player.form = .cyborg;
        game.player.arms.held = .staff;
        game.player.dir = dir;
        for (0..260) |tick| {
            const down = switch (play) {
                0 => tick % 12 < 3 and tick < 80,
                1 => tick < 50,
                else => tick % 6 < 3,
            };
            const key = if (play == 2) test_util.press(.attack) else test_util.press(.heavy);
            game.step(if (down) key else .empty);
            const player = &game.player;
            const shown = fight_form_cyborg.shown(.staff, player.move, player.gain) orelse continue;
            const beats = shown.body.beats;
            const frame = beats[SheetStrip.beat_at(beats, player.mode_ticks)].frame;
            const strip = shown.body.strips.get(dir);
            const tile = cell.at(strip.tx + frame * arm_band.cell, strip.ty);
            const px = fixed.to_float(player.feet_middle());
            const lift = player.hop_lift();
            const at = [2]f32{ px[0] - 24, px[1] - lift - 46 };
            const body = cell.sprite(at[0], at[1], tile, arm_band.cell, arm_band.cell);
            var sorted = buffers.sorted();
            layer.begin(.{ px[0] - 160, px[1] - 90 });
            add(&sorted, &layer, &game, body, 0);
            most = @max(most, sorted.n);
        }
    };
    try t.expect(most <= max_sprites and most * 2 > max_sprites);
}
