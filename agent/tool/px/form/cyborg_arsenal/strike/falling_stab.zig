//! the falling stab: he hangs upright over the foe, both fists on the hilt, and drops with it

const std = @import("std");
const kit = @import("../kit.zig");
const Canvas = @import("../../Canvas.zig");
const great_blade = @import("great_blade.zig");
const turned_head = @import("../fangs/turned_head.zig");

const float = great_blade.float;
const ground = great_blade.ground;
const since = great_blade.since;

/// frames after the turn began: three in betweens, three still at the top, three to fall
const falls = 6;
pub const lands = 8;
/// his feet on the foe's belly
const perch = 14.0;
/// from his feet up to his fists
const fists = 6.0;
pub const blade_long = 19.0;

/// the blade is turned over from before him to straight down
pub fn aim(age: usize) f64 {
    return ([4]f64{ -14, 21, 56, 90 })[@min(3, age)];
}

/// off the foe he pushes himself up, hangs, then falls 4, 7 and 10
pub fn lift(age: usize, from: f64, top: f64) f64 {
    if (age < falls) return from + (top - from) * ([falls]f64{ 0.45, 0.75, 0.9, 1, 1, 1 })[age];
    return ([4]f64{ top - 4, top - 11, perch, perch - 1 })[@min(3, age - falls)];
}

pub fn fist(x: f64, up: f64) [2]f64 {
    return .{ x, ground - up - fists };
}

/// him, drawn by hand: knees on both sides of the blade
pub fn him(c: Canvas, x: f64, up: f64, age: usize, t: usize) void {
    const planted = age >= lands;
    const body = if (planted) squat else tucked;
    const left = @round(x) - 10;
    const top = @round(ground - up) - float(body.len);
    if (planted and age > lands + 2) {
        c.sprite(cape_low, left - 2, top - 2, 1, null);
    } else {
        const cape = capes[t / 2 % 2];
        const short: usize = if (age < falls) 4 - @min(4, age) / 2 else 0;
        c.sprite(cape[short..], left - 1, top - 15 + float(short), 1, null);
    }
    turned_head.put(c, 0, .{ left + 10, top + 1 }, null, 1);
    if (!planted) c.sprite(tufts, left + 2, top - 12, 1, null);
    c.sprite(body, left, top, 1, null);
}

/// half as wide as the blade he cuts with, under a steel guard, drawn out to a needle point
pub fn blade(
    c: Canvas,
    layer: Canvas,
    look: great_blade.Look,
    from: [2]f64,
    deg: f64,
    long: f64,
    floor: f64,
) void {
    const neck = kit.polar(from, deg, long - 11);
    kit.bar(layer, from, neck, 3, 3, &.{ look.ramp[2], look.ramp[0], look.ramp[2] });
    kit.bar(layer, neck, kit.polar(from, deg, long + 2), 3, 0.5, &.{ look.ramp[2], look.ramp[0] });
    kit.lay(c, layer, look.edge, floor);
    const guard = kit.polar(from, deg, 2);
    const near = kit.polar(guard, deg - 90, 5);
    const far = kit.polar(guard, deg + 90, 5);
    kit.bar(c, near, far, 3, 3, &.{.ink});
    kit.bar(c, near, far, 1, 1, &.{.sky});
}

/// the air he fell through: hard lines straight up from both sides of him
pub fn wake(c: Canvas, look: great_blade.Look, x: f64, up: f64, age: usize) void {
    const now = since(age, falls) orelse return;
    if (now > 4) return;
    const long = ([5]f64{ 6, 13, 22, 13, 5 })[now];
    const loose = float(now -| 2) * 7;
    for ([_]f64{ -11, -14, 10, 13 }, 0..) |aside, k| {
        const high = ground - up - 8 - float(k % 2) * 6 - loose;
        const far = long * (if (k % 2 == 0) @as(f64, 0.7) else 1);
        const tone = look.ramp[if (k % 3 == 0) 1 else 0];
        kit.bar(c, .{ x + aside, high }, .{ x + aside, high - far }, 1, 1, &.{tone});
    }
}

const tucked = Canvas.rows(&.{
    "...kkkukiikrrkppkk..",
    "..kuuuukkiiskpppipk.",
    "..kkuuooukskbppiikk.",
    ".kwwkkkooopppkkkwwk.",
    "kwwuwwkkoopbkkwuwwwk",
    "kwuwwwwk....kwwwwuwk",
    ".kkwwwwk....kwwwwkk.",
    "...kwwk......kwwk...",
    "..kuuk........kuuk..",
    ".kuuuk........kuuuk.",
    ".kkkkk........kkkkk.",
});

const squat = Canvas.rows(&.{
    "..kkkukiikrrkppkkk..",
    ".kuukuukiisskpppipk.",
    "kwwkkuuooukbppiikwwk",
    "wuwwwkkooopppkkwwuww",
    "wwwwwwkkoopbkkwwwwww",
    "kkwwwwk......kwwwwkk",
    "..kuuk........kuuk..",
    ".kuuuk........kuuuk.",
    ".kkkkk........kkkkk.",
});

const tufts = Canvas.rows(&.{
    "...k...k........",
    "...kk.kuk.kk.k..",
    "....kukwukukuk..",
});

const cape_left = Canvas.rows(&.{
    "..k....kk......",
    ".krk..krrk.k...",
    ".krrk.krwrkrk..",
    ".krrwkrrwrrrk..",
    "..krrwrrwrrk...",
    ".krrrwrrrwrrk..",
    ".krwrrrwrrwrrk.",
    "..krwrrwrrwrrk.",
    "..krrwrrrwrrk..",
    "..krrwrrrwrrrk.",
    "..krrwrrrwrrrk.",
    "...krrwrrwrrk..",
    "...kwrrwrrwrk..",
    "....kwrrwrwk...",
});

const cape_right = Canvas.rows(&.{
    ".....kk....k...",
    "..kkkrrk..krk..",
    ".krrkrwk.krrk..",
    ".krwrrwrkrrwk..",
    ".krrwrrwrrwrk..",
    "..krrwrrwrrrk..",
    "..krrwrrrwrrk..",
    ".krrwrrrwrrrk..",
    ".krrwrrrwrrwrk.",
    ".krrrwrrrwrrrk.",
    "..krrwrrrwrrk..",
    "..krrrwrrwrrk..",
    "...kwrrwrrwrk..",
    "....kwrrwrwk...",
});

const capes = [2][]const []const u8{ cape_left, cape_right };

const cape_low = Canvas.rows(&.{
    "..krrk",
    ".krrwk",
    ".krwrk",
    "krrwrk",
    "krwrrk",
    "krrwk.",
    ".krrk.",
    "..kk..",
});
