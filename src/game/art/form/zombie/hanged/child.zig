//! the last gallows' dead one, the smallest: wound in its cloth, a doll of rags in its hand

const palette = @import("palette");
const number = @import("../../../base/number.zig");
const ZombieShape = @import("../Shape.zig");
const pen = @import("pen.zig");
const HangedSeen = @import("Seen.zig");

const Color = palette.Color;

pub const heads = [2]pen.Head{
    pen.head(&.{
        "...uee..", "..ueeWe.", ".ueeeeWe", "ueeennee",
        "ueenWWWn", "ueenkWkW", ".ueyWWy.", "..uuye..",
    }),
    pen.head(&.{
        "...uee..", "..ueeWe.", ".ueeeeWe", "ueennnne",
        "ueenWWWW", "ueenkkWk", ".ueyWWWy", "..uuky..",
    }),
};

const cloth_ends = 5;

pub fn draw(out: *ZombieShape, seen: *const HangedSeen) void {
    const trunk = seen.trunk();
    cloth_end(out, seen);
    arm(out, seen, trunk, seen.far(), .blue, 0);
    leg(out, seen, trunk, seen.far(), .sky, 1.3);
    leg(out, seen, trunk, seen.near(), .snow, -1.3);
    wound(out, seen, trunk);
    arm(out, seen, trunk, seen.near(), .snow, -1.4);
    if (!seen.reaches) doll(out, seen.of(seen.near().hand));
}

fn cloth_end(out: *ZombieShape, seen: *const HangedSeen) void {
    var part: ZombieShape = undefined;
    part.clear();
    var points: [1 + cloth_ends][2]f64 = undefined;
    points[0] = seen.of(.hip);
    for (points[1..], 0..) |*own, nth| own.* = seen.past(nth);
    const count: f64 = @floatFromInt(pen.count_on(&points));
    var way: pen.Curve = .{ .points = &points };
    var i: f64 = 0;
    while (way.next()) |at| : (i += 1) {
        const share = i / count;
        const wide = 2.2 * (1 - share * 0.75);
        var j: i32 = -5;
        while (j < 6) : (j += 1) {
            const across = @as(f64, @floatFromInt(j)) / 2;
            if (@abs(across) > wide) continue;
            const frays = number.noise(j, @intFromFloat(@trunc(share * 14)), 6) <= 0.35;
            if (share >= 0.7 and frays) continue;
            const dark = share > 0.8 or (across * seen.faces < -1 and share > 0.3);
            const spots = number.soft_noise_at(at[0] + across, share * 9, 4) + share > 1.05;
            const plain: Color = if (spots) .rust else .peach;
            part.put_at(at[0] + across - seen.faces, at[1], if (dark) .wine else plain);
        }
    }
    pen.lay(out, &part);
}

fn arm(
    out: *ZombieShape,
    seen: *const HangedSeen,
    trunk: HangedSeen.Trunk,
    side: HangedSeen.Side,
    color: Color,
    off: f64,
) void {
    var part: ZombieShape = undefined;
    part.clear();
    const wide: f64 = if (off == 0) 1.3 else 1.5;
    const elbow = HangedSeen.aside(seen.of(side.elbow), trunk, off * seen.faces);
    pen.line(&part, HangedSeen.aside(seen.neck(), trunk, off * seen.faces), elbow, wide, &.{color});
    const wrist = HangedSeen.aside(seen.of(side.hand), trunk, off * seen.faces);
    pen.line(&part, elbow, wrist, wide, &.{color});
    pen.lay(out, &part);
}

fn leg(
    out: *ZombieShape,
    seen: *const HangedSeen,
    trunk: HangedSeen.Trunk,
    side: HangedSeen.Side,
    color: Color,
    off: f64,
) void {
    var part: ZombieShape = undefined;
    part.clear();
    const knee = HangedSeen.aside(seen.of(side.knee), trunk, off * seen.faces);
    pen.line(&part, HangedSeen.aside(seen.of(.hip), trunk, off * seen.faces), knee, 1.6, &.{color});
    const foot = HangedSeen.aside(seen.of(side.foot), trunk, off * seen.faces);
    pen.line(&part, knee, foot, 1.6, &.{color});
    pen.lay(out, &part);
}

// the bands go round it aslant
fn wound(out: *ZombieShape, seen: *const HangedSeen, trunk: HangedSeen.Trunk) void {
    var part: ZombieShape = undefined;
    part.clear();
    const neck = seen.neck();
    const rows: i32 = @intFromFloat(number.half_even(trunk.long));
    var i: i32 = -1;
    while (i < rows * 2 + 3) : (i += 1) {
        const down = @as(f64, @floatFromInt(i)) / 2;
        const wide = 2.6 + 0.5 * @min(1, down / 2);
        var j: i32 = -6;
        while (j < 7) : (j += 1) {
            const across = @as(f64, @floatFromInt(j)) / 2;
            if (@abs(across) > wide) continue;
            const ahead = across * seen.faces;
            const turn: i32 = @intFromFloat(@trunc(down + ahead * 0.8 + 9));
            const between = ahead < -1.2 or @mod(turn, 3) == 0;
            const lit: Color = if (ahead > 0.8) .snow else .peach;
            part.put_at(
                neck[0] + trunk.down[0] * down + trunk.across[0] * across,
                neck[1] + trunk.down[1] * down + trunk.across[1] * across,
                if (between) .rust else lit,
            );
        }
    }
    pen.lay(out, &part);
}

fn doll(out: *ZombieShape, hand: [2]f64) void {
    const Px = struct { f64, f64, Color };
    var part: ZombieShape = undefined;
    part.clear();
    const x = number.half_even(hand[0]);
    const y = number.half_even(hand[1]);
    for ([_]Px{
        .{ 0, 1, .orange }, .{ 0, 2, .rust }, .{ -1, 3, .rust }, .{ 0, 3, .orange },
        .{ 1, 3, .rust },   .{ 0, 4, .rust }, .{ -1, 5, .wine }, .{ 1, 5, .wine },
    }) |px| part.put_at(x + px[0], y + px[1], px[2]);
    pen.lay(out, &part);
}
