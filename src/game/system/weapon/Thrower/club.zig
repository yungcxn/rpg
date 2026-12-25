//! where the foe in his hand is as he swings it: round his shoulder, flat round him, dragged

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_cyborg_thrower = @import("../../../fight/form/cyborg/thrower.zig");
const Scene = @import("../../Scene.zig");
const foe = @import("../foe.zig");

/// `turn` round his shoulder, 0 ahead, a quarter up is negative; `reach` px ahead and up, or
/// ahead and across when `flat`
pub const Swung = struct { turn: f64, reach: [2]f64, flat: bool = false };

const tall = [2]f64{ 21, 21 };
pub const round = [2]f64{ 23, 7 };
// facing down or up the flat round is as wide as it is far, the tall one on the side of his arm,
// farther out over his head: the foe never hides his face
pub const round_wide = 22;
pub const arm_side = 5;
/// behind him past this cosine of the turn
const behind_cos = -0.2;
/// his shoulder before his feet, a body's middle over its own feet beside it
pub const shoulder_ahead = 3;
const hand_up = 2;
/// the turn his hand catches the next one at, and hands it over to the drag
pub const grip_turn = -0.7;
const over_turn = -2.3;
/// ticks his hand is on the foe before it leaves the grass
pub const grips_for = 4;
/// a body held behind another one, px farther out
pub const second_px = 14;
/// seen from the front and from behind the ground is foreshortened
pub const depth = 0.8;

/// px from his feet on the ground, and up; `nearer`: px its ground is toward the viewer and its
/// height more by as many, so nothing moves and only who is before whom changes
pub const Place = struct {
    ahead: f64,
    across: f64 = 0,
    up: f64,
    nearer: f64 = 0,

    pub fn height(self: Place) f32 {
        return @floatCast(self.up + self.nearer);
    }
};

pub fn swung(move: combat.Move, ticks: u32, caught: bool) Swung {
    if (move == fight_form_cyborg_thrower.brings) {
        const swing_from = fight_form_cyborg_thrower.first_blow - 4;
        if (ticks < swing_from) {
            const lifts = 2.6 * ease.out(.cubic, part(ticks, grips_for, 10));
            const late = 0.2 * part(ticks, grips_for + 8, 10);
            return .{ .turn = -lifts - late, .reach = tall };
        }
        return .{ .turn = -2.75 + 2.95 * part(ticks, swing_from, 6), .reach = tall };
    }
    if (move == .light2) {
        const from = fight_form_cyborg_thrower.round_blow - 4;
        const coiled = 0.2 + 3 * ease.out(.cubic, part(ticks, 0, from));
        const turn = if (ticks < from) coiled else 3.2 - 3.5 * part(ticks, from, 6);
        return .{ .turn = turn, .reach = round, .flat = true };
    }
    if (move == .light3) {
        const from = fight_form_cyborg_thrower.rising_blow - 2;
        if (caught) {
            const taken = fight_form_cyborg_thrower.taken_tick;
            const over = part(ticks, taken, 12);
            return .{ .turn = grip_turn + (over_turn - grip_turn) * over, .reach = tall };
        }
        if (ticks < from) {
            return .{ .turn = -0.3 + 0.6 * ease.out(.cubic, part(ticks, 0, 10)), .reach = tall };
        }
        const tips = part(ticks, from + 6, 18);
        return .{ .turn = 0.3 - 1.9 * part(ticks, from, 6) - 0.7 * tips * tips, .reach = tall };
    }
    if (move == .light4 or move == fight_form_cyborg_thrower.throws) {
        const from = fight_form_cyborg_thrower.last_blow - 4;
        if (ticks < from) return .{ .turn = -3.3 + 0.7 * part(ticks, 0, from), .reach = tall };
        return .{ .turn = -2.6 + 2.8 * part(ticks, from, 6), .reach = tall };
    }
    // dragged: on the grass behind him
    return .{ .turn = -3.3, .reach = .{ 21, 24 } };
}

/// `farther`: the one that hangs on behind the held one
pub fn place(how: Swung, farther: f64, dir: SheetStrip.Dir) Place {
    const cos = trig.cos(how.turn);
    const sin = trig.sin(how.turn);
    const upright = dir == .down or dir == .up;
    const wide = if (how.flat and upright) round_wide else how.reach[1];
    const ahead = shoulder_ahead + cos * (how.reach[0] + farther);
    const other = sin * (wide + farther * wide / how.reach[0]);
    if (how.flat) return .{ .ahead = ahead, .across = other, .up = hand_up };
    const beside: f64 = if (cos > behind_cos) 1 else -1;
    return .{
        .ahead = ahead,
        .across = if (upright) arm_side * (1 + @max(0, -sin)) else 0,
        .up = @max(0, hand_up - other),
        .nearer = if (upright) 0 else beside,
    };
}

/// how it is turned: at him, from the front, away, from behind, a quarter of the round each
pub fn side_of(turn: f64, dir: SheetStrip.Dir) SheetStrip.Dir {
    return turned_to(turn + std.math.pi, dir);
}

/// who faces `dir` turned with the round, by the nearest quarter; to the left it is mirrored
pub fn turned_to(turn: f64, dir: SheetStrip.Dir) SheetStrip.Dir {
    const clockwise = [_]SheetStrip.Dir{ .right, .down, .left, .up };
    const from = std.mem.indexOfScalar(SheetStrip.Dir, &clockwise, dir).?;
    const quarters: i32 = @intFromFloat(@round(turn / (std.math.pi / 2.0)));
    const own = if (dir == .left) -quarters else quarters;
    return clockwise[@intCast(@mod(@as(i32, @intCast(from)) + own, 4))];
}

/// his heels' round about the hand that holds the grass: where on the screen's ellipse he is, as
/// he faces right (left is mirrored), and how far off the ground, 0 to 1
pub const Round = struct { turn: f64, up: f64 };

pub fn heeled(dir: SheetStrip.Dir, ticks: u32) ?Round {
    const from = fight_form_cyborg_thrower.heels_from;
    const long = fight_form_cyborg_thrower.heels_ticks;
    if (ticks < from or ticks >= from + long) return null;
    const heading: f64 = switch (dir) {
        .right, .left => 0,
        .down => std.math.pi / 2.0,
        .up => -std.math.pi / 2.0,
    };
    const u = @as(f64, @floatFromInt(ticks - from)) / @as(f64, @floatFromInt(long));
    return .{
        .turn = std.math.pi + heading + std.math.tau * u,
        .up = part(ticks, from, 4) * (1 - 0.6 * part(ticks, from + long - 6, 6)),
    };
}

/// mob held at `to` of him, `side` it looks to; its height is the caller's to keep; false: it is
/// not in his hand, it does something of its own or `strays`, a wall between them
pub fn holds(
    scene: Scene,
    mob: u8,
    to: Place,
    side: SheetStrip.Dir,
    step: i32,
    strays: *u8,
) bool {
    const player = scene.player;
    const off: [2]f64 = switch (player.dir) {
        .right => .{ to.ahead, to.across + to.nearer },
        .left => .{ -to.ahead, to.across + to.nearer },
        .down => .{ -to.across, to.ahead * depth + to.nearer },
        .up => .{ to.across, -to.ahead * depth + to.nearer },
    };
    const feet = player.feet_middle() + @Vector(2, i32){ subpixels(off[0]), subpixels(off[1]) };
    const middle = scene.mobs.middle(mob) - scene.mobs.feet(mob);
    if (!foe.keeps(scene, mob, feet + middle, step, strays, foe.strays_most)) return false;
    scene.mobs.face[mob] = side.way() * @as(@Vector(2, i32), @splat(fixed.one));
    return true;
}

fn subpixels(px: f64) i32 {
    return @intFromFloat(@round(px * fixed.one));
}

/// how much of `long` ticks from `from` on is over
pub fn part(ticks: u32, from: u32, long: u32) f64 {
    if (ticks < from) return 0;
    const done: f64 = @floatFromInt(ticks - from + 1);
    return @min(1, done / @as(f64, @floatFromInt(long)));
}

test "club: it comes down before him, is dragged behind him on the ground, never under it" {
    const t = std.testing;
    const first = fight_form_cyborg_thrower.first_blow;
    const struck = place(swung(fight_form_cyborg_thrower.brings, first, false), 0, .right);
    try t.expect(struck.ahead > 12);
    const dragged = place(swung(fight_form_cyborg_thrower.drags, 40, false), 0, .right);
    try t.expect(dragged.ahead < -12 and dragged.up == 0);
    for (fight_form_cyborg_thrower.swings) |move| for (0..80) |tick| {
        try t.expect(place(swung(move, @intCast(tick), false), second_px, .right).up >= 0);
    };
    try t.expectEqual(.left, side_of(0, .right));
    try t.expectEqual(.up, side_of(0, .down));
}

test "club: his heels go once round from behind his hand, mirrored turns come at the viewer first" {
    const t = std.testing;
    const from = fight_form_cyborg_thrower.heels_from;
    const blow = heeled(.right, fight_form_cyborg_thrower.heels_blow).?;
    try t.expectApproxEqAbs(@as(f64, 1), trig.cos(blow.turn), 0.01);
    try t.expectApproxEqAbs(@as(f64, -1), trig.cos(heeled(.right, from).?.turn), 0.01);
    try t.expectEqual(null, heeled(.right, from + fight_form_cyborg_thrower.heels_ticks));
    const quarter = std.math.pi / 2.0;
    try t.expectEqual(.down, turned_to(quarter, .right));
    try t.expectEqual(.down, turned_to(quarter, .left));
    try t.expectEqual(.left, turned_to(quarter, .down));
}
