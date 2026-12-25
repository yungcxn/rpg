//! the gun's round ends as they are seen up and down the field: its mouth, its butt

const palette = @import("palette");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const number = @import("../../../../base/number.zig");
const Weave = @import("../../flag/Cloth/Weave.zig");
const Px = @import("Px.zig");
const Color = palette.Color;

pub const Shown = enum { none, butt, mouth, eye };

/// `hand` and `mouth` world px, the mouth right under or over his hand
const End = struct {
    level: u2,
    hand: [2]f64,
    mouth: f64,
    long: f64,
    mirror: f64,
    shown: Shown,
};

const half_wide = [3]f64{ 4.3, 5.2, 6.2 };
const rims = [3][3]Color{
    .{ .snow, .sky, .blue }, .{ .snow, .sand, .orange }, .{ .snow, .snow, .sky },
};
const butts = [3][3]Color{
    .{ .sky, .blue, .navy }, .{ .sand, .orange, .rust }, .{ .sky, .blue, .navy },
};
// shares of the way out, squared: the end's rim, the dark in it, level 3's gum, the butt's knob
const rim = 1.02 * 1.02;
const dark = 0.62 * 0.62;
const gum = 0.74 * 0.74;
const knob = 0.4 * 0.4;

pub fn draw(pen: anytype, weave: *Weave, end: End, floor: f64) void {
    const light = cyborg_ink.in_light(pen, &.{});
    const half = half_wide[end.level - 1];
    switch (end.shown) {
        .none => return,
        .butt => round(weave, end, end.hand[1] + 4, half * @min(1, (0.42 - end.long) * 10)),
        .mouth => round(weave, end, end.mouth, half * @min(1, 0.3 + (0.44 - end.long) * 6)),
        .eye => {
            if (end.level > 1) {
                handles(weave, end);
                weave.lay(light, pen, .ink, floor);
            }
            round(weave, end, end.mouth, half);
        },
    }
    weave.lay(light, pen, .ink, floor);
}

// a round end, `high` half as high as it is
fn round(weave: *Weave, end: End, middle: f64, high: f64) void {
    const reach = 7;
    const y = number.half_even(middle);
    weave.begin(.{ end.hand[0] - reach, y - reach }, .{ end.hand[0] + reach, y + reach });
    const across = 1 / half_wide[end.level - 1];
    const down = 1 / high;
    for (0..2 * reach + 1) |row| for (0..2 * reach + 1) |column| {
        const x = @as(i32, @intCast(column)) - reach;
        const j = @as(i32, @intCast(row)) - reach;
        const right = cyborg_ink.float(x) * across;
        const under = cyborg_ink.float(j) * down;
        const out = right * right + under * under;
        if (out >= rim) continue;
        const px = if (end.shown == .butt)
            butt_at(end.level, out, cyborg_ink.float(x + j))
        else
            mouth_at(end.level, out, x, j);
        const at = end.hand[0] + cyborg_ink.float(x) * end.mirror;
        weave.put(at, y + cyborg_ink.float(j), px.color, px.glows);
    };
}

fn mouth_at(level: u2, out: f64, x: i32, y: i32) Px {
    const toothed = level == 3 and @mod(x + 7, 3) == 0;
    if (out < dark) {
        if (toothed) return .lit(.snow);
        return if (level == 3 and y > 0) .hot(.red) else .lit(.ink);
    }
    if (level == 3 and out < gum and !toothed) return .lit(.ink);
    return .lit(rims[level - 1][Px.lane(cyborg_ink.float(x + y), -2, 4)]);
}

// `slant` under 0: towards the light
fn butt_at(level: u2, out: f64, slant: f64) Px {
    const tones = butts[level - 1];
    if (out < knob) return .lit(tones[if (slant < -2) 0 else 1]);
    if (out < dark) return .lit(.ink);
    return .lit(tones[Px.lane(slant, -3, 3)]);
}

// at the eye the dolphins or horns stand upright over the barrel, on neither side
fn handles(weave: *Weave, end: End) void {
    const y = number.half_even(end.mouth);
    const x = end.hand[0];
    weave.begin(.{ x - 9, y - 10 }, .{ x + 9, y - 3 });
    if (end.level == 2) {
        for ([_]u8{ 1, 1, 2, 2, 1 }, 0..) |wide, up| for (0..2 * wide) |column| {
            const off = cyborg_ink.float(column) - cyborg_ink.float(wide);
            const color: Color = if (off < 0) .sky else .blue;
            weave.put(x + off * end.mirror, y - 6 - cyborg_ink.float(up), color, false);
        };
        return;
    }
    for (0..6) |up| {
        const out = cyborg_ink.float(5 + up / 2);
        const top = y - 3 - cyborg_ink.float(up);
        weave.put(x - (out + 1) * end.mirror, top, .snow, false);
        weave.put(x + out * end.mirror, top, .sky, false);
    }
}
