//! the first gallows' dead one: a shirt torn open below, trousers, bare feet that point down

const palette = @import("palette");
const number = @import("../../../base/number.zig");
const ZombieShape = @import("../Shape.zig");
const pen = @import("pen.zig");
const HangedSeen = @import("Seen.zig");

const Color = palette.Color;

pub const heads = [2]pen.Head{
    pen.head(&.{
        "..wwwww..", ".wwuwwww.", "wwuwwwWW.", "wwwwWWWWW", "wwwWkkWkk",
        "wwyWWWWWy", ".wwwyWyw.", ".wwwwkkw.", "..wwwww..", "...www...",
    }),
    pen.head(&.{
        "..wwwww..", ".wwuwwww.", "wwuwwWWW.", "wwwWWWWWW", "wwwkkWkkW",
        "wwyWWWWWy", ".wwwkkkw.", ".wwwkkkw.", "..wwkkw..", "...www...",
    }),
};

pub fn draw(out: *ZombieShape, seen: *const HangedSeen) void {
    const trunk = seen.trunk();
    leg(out, seen, trunk, seen.far(), &pen.colors("nn"), 1.7);
    leg(out, seen, trunk, seen.near(), &pen.colors("wn"), -1.7);
    arm(out, seen, trunk, .{
        .side = seen.far(),
        .wide = 2.4,
        .sleeve = pen.colors("wn"),
        .hand = pen.colors("yy"),
        .off = 2.2,
    });
    shirt(out, seen, trunk);
    arm(out, seen, trunk, .{
        .side = seen.near(),
        .wide = 2.6,
        .sleeve = pen.colors("uw"),
        .hand = pen.colors("Wy"),
        .off = -1.8,
    });
}

fn leg(
    out: *ZombieShape,
    seen: *const HangedSeen,
    trunk: HangedSeen.Trunk,
    side: HangedSeen.Side,
    tones: []const Color,
    off: f64,
) void {
    var part: ZombieShape = undefined;
    part.clear();
    const hip = HangedSeen.aside(seen.of(.hip), trunk, off * seen.faces);
    const knee = HangedSeen.aside(seen.of(side.knee), trunk, off * seen.faces);
    const foot = HangedSeen.aside(seen.of(side.foot), trunk, off * seen.faces);
    pen.line(&part, hip, knee, 2.8, tones);
    pen.line(&part, knee, foot, 2.8, tones);
    const gap = pen.far_of(knee, foot);
    const long = if (gap == 0) 1 else gap;
    for (0..3) |i| {
        const down = @as(f64, @floatFromInt(i)) / long;
        part.put_at(
            foot[0] + (foot[0] - knee[0]) * down,
            foot[1] + (foot[1] - knee[1]) * down,
            if (i > 1) .sky else .snow,
        );
    }
    pen.lay(out, &part);
}

const Arm = struct {
    side: HangedSeen.Side,
    wide: f64,
    sleeve: [2]Color,
    hand: [2]Color,
    /// px across the trunk toward where it does not look
    off: f64,
};

/// a sleeve and a hand of three px
pub fn arm(out: *ZombieShape, seen: *const HangedSeen, trunk: HangedSeen.Trunk, own: Arm) void {
    var part: ZombieShape = undefined;
    part.clear();
    const off = own.off * seen.faces;
    const elbow = HangedSeen.aside(seen.of(own.side.elbow), trunk, off);
    pen.line(&part, HangedSeen.aside(seen.neck(), trunk, off), elbow, own.wide, &own.sleeve);
    const wrist = HangedSeen.aside(seen.of(own.side.hand), trunk, off);
    pen.line(&part, elbow, wrist, own.wide, &own.sleeve);
    const at = seen.of(own.side.hand);
    const x = number.half_even(at[0]);
    const y = number.half_even(at[1]);
    part.put_at(x, y, own.hand[0]);
    part.put_at(x + 1, y, own.hand[1]);
    part.put_at(x, y + 1, own.hand[1]);
    pen.lay(out, &part);
}

fn shirt(out: *ZombieShape, seen: *const HangedSeen, trunk: HangedSeen.Trunk) void {
    var part: ZombieShape = undefined;
    part.clear();
    const neck = seen.neck();
    const rows: i32 = @intFromFloat(number.half_even(trunk.long));
    var i: i32 = -1;
    while (i < rows * 2 + 7) : (i += 1) {
        const down = @as(f64, @floatFromInt(i)) / 2;
        const under: f64 = if (down > trunk.long) 0.5 else 0;
        const wide = 2.7 + @min(1, down / 3) - under;
        var j: i32 = -7;
        while (j < 8) : (j += 1) {
            const across = @as(f64, @floatFromInt(j)) / 2;
            const torn = 2 * number.noise(@divFloor(j, 2), 4, 0);
            if (@abs(across) > wide or down > trunk.long + 1 + torn) continue;
            const folds = number.soft_noise_at(down * 1.2 + 9, across * 1.5, 3);
            const ahead = across * seen.faces;
            const color = linen(ahead, down, trunk.long, folds);
            part.put_at(
                neck[0] + trunk.down[0] * down + trunk.across[0] * across,
                neck[1] + trunk.down[1] * down + trunk.across[1] * across,
                color,
            );
        }
    }
    pen.lay(out, &part);
}

// `ahead` px toward where he looks, `down` px of his `long` trunk
fn linen(ahead: f64, down: f64, long: f64, folds: f64) Color {
    const bare = @abs(ahead - 0.8) < 0.6 and down < long * 0.5;
    if (bare) return .sky;
    if (ahead < -1.3 or folds < 0.25) return .wine;
    return if (ahead > 1.2 and down < 3) .orange else .rust;
}
