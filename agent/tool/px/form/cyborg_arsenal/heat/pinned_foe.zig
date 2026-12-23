//! what a foe does while the arm is dead: a crab's jab, a big one's hammer, legs caught in a melt

const art = @import("art");
const hot_iron = @import("hot_iron.zig");
const kit = @import("../kit.zig");
const Rig = @import("../../Rig.zig");
const form_fx = @import("../../fx.zig");

const Pen = hot_iron.Pen;
const Color = hot_iron.Color;
const float = hot_iron.float;
const ground = hot_iron.ground;

/// what was drawn on the layer goes down only to the skin of the melt; `line` runs along it
pub fn surface(pen: Pen, line: Color) void {
    const skin: usize = @intFromFloat(ground);
    const w = pen.layer.w;
    for (pen.layer.px[0 .. (skin + 1) * w], pen.c.px[0 .. (skin + 1) * w]) |index, *to| {
        if (index != 0) to.* = index;
    }
    for (1..w - 1) |x| {
        const under = pen.layer.px[skin * w + x] != 0;
        const row = pen.layer.px[skin * w ..][0..w];
        const beside = row[x - 1] != 0 or row[x + 1] != 0;
        if (under or beside) pen.c.set(x, skin + 1, line);
    }
    @memset(pen.layer.px, 0);
}

/// the claw drawn up and back, then down ahead of it; `age` counts from the blow
pub fn jab(pen: Pen, x: f64, age: f64) !void {
    const rig = try pen.cast.env.rig("crab_jab", pen.cast.crab_idle.spec);
    const drawn_up: usize = if (age < -5) 0 else 1;
    const down: usize = if (age < 5) 2 else 3;
    const drawing = if (age < 0) drawn_up else down;
    form_fx.shade(pen.c, x, ground + 1, 7);
    try rig.put(pen.cast.env.arena, pen.c, drawing, x, ground, .{ .flip = true });
    if (age < 0 or age > 9) return;
    const claw = [2]f64{ x - 13, ground };
    kit.clods(pen.c, claw, @intFromFloat(age), 5, .{ .n = 4, .up = 1.8, .grass = true });
}

const spec: Rig.Spec = .{ .frame_w = 64, .center = 32, .ground = 30, .mark_dx = 0, .mark_dy = 0 };
const hammer_rows = 8;

pub const Big = struct {
    flash: bool = false,
    hurt: bool = false,
    // frames since its hammer came down, negative while it is drawn up
    blow: ?f64 = null,
    sunk: f64 = 0,
};

const Swing = struct { deg: f64, lean: f64, tall: f64 };

/// the hammer's angle in a blow (down is more), how far the body bends over it and how tall it is
fn swung(age: f64) Swing {
    if (age < -3) {
        const u = @min(1, (age + 13) / 8);
        const go = u * u * (3 - 2 * u);
        return .{ .deg = -52 * go, .lean = 4 * go, .tall = 1 };
    }
    if (age < 0) {
        const deg = ([3]f64{ -30, 6, 42 })[@intFromFloat(age + 3)];
        return .{ .deg = deg, .lean = -4, .tall = 0.92 };
    }
    if (age < 9) return .{ .deg = if (age < 1) 78 else 74, .lean = -9, .tall = 0.78 };
    const u = @min(1, (age - 8) / 11);
    const back = 1 - u * u * (3 - 2 * u);
    return .{ .deg = 74 * back, .lean = -9 * back, .tall = 1 - 0.22 * back };
}

/// the hammer is turned about his grip, the body leans from its feet
pub fn draw(pen: Pen, x: f64, how: Big) !void {
    const rig = try pen.cast.env.rig(if (how.hurt) "banger_hurt" else "banger_walk", spec);
    const turned = if (how.hurt) null else how.blow;
    const swing: Swing = if (turned) |age| swung(age) else .{ .deg = 0, .lean = 0, .tall = 1 };
    if (how.sunk == 0) form_fx.shade(pen.c, x, ground + 1, 9);
    const rows = rig.frames[0];
    var top: usize = rows.len;
    for (rows, 0..) |row, j| for (row) |index| {
        if (index != 0 and index != art.Grid.hole) top = @min(top, j);
    };
    const floor = ground + how.sunk;
    for (rows, 0..) |row, j| for (row, 0..) |index, i| {
        if (index == 0 or index == art.Grid.hole) continue;
        if (turned != null and j < top + hammer_rows and i > 34) continue;
        const up = @round((spec.ground - float(j)) * swing.tall);
        const tone = if (how.flash) @backingInt(Color.snow) else index;
        pen.layer.put_raw(x - (float(i) - 32) + @round(swing.lean * up / 20), floor - up, tone);
    };
    if (turned != null) {
        const over = @round((spec.ground - float(top) - 4) * swing.tall);
        const grip = [2]f64{ x + 1 + @round(swing.lean * over / 20), floor - over };
        var v: f64 = -26;
        while (v <= 26) : (v += 1) {
            var u: f64 = -26;
            while (u <= 12) : (u += 1) {
                const from = hot_iron.local(.{ 0, 0 }, swing.deg, u, v);
                const i = @round(31 - from[0]);
                const j = @round(from[1]) + 4 + float(top);
                if (i <= 34 or i >= 63 or j < float(top) or j >= float(top + hammer_rows)) continue;
                const index = rows[@intFromFloat(j)][@intFromFloat(i)];
                if (index == 0 or index == art.Grid.hole) continue;
                pen.layer.put_raw(grip[0] + u, @min(ground + 1, grip[1] + v), index);
            }
        }
        if (turned.? >= -3 and turned.? < 4) smear(pen, grip, turned.?);
        if (turned.? >= 0) {
            const at = [2]f64{ grip[0] - 7, ground };
            const age: usize = @intFromFloat(turned.?);
            kit.clods(pen.c, at, age, 11, .{ .n = 6, .up = 2.6, .lean = -0.6, .grass = true });
            hot_iron.roll(pen.c, at, age, 3, .{ .n = 4, .aim = 180, .far = 14, .r = 2.6 });
        }
    }
    if (how.sunk > 0) return surface(pen, .orange);
    for (pen.layer.px, pen.c.px) |index, *to| if (index != 0) {
        to.* = index;
    };
    @memset(pen.layer.px, 0);
}

/// the air the hammer's head cuts, eaten from where it came
fn smear(pen: Pen, grip: [2]f64, age: f64) void {
    const to: f64 = if (age < 0) swung(age).deg else 70;
    const from = -52 + 122 * @max(0, (age + 1) / 6);
    var deg = from;
    while (deg < to) : (deg += 1.5) {
        const u = (deg - from) / @max(1, to - from);
        const wide = 6 * u * (1 - @max(0, age) / 6);
        var in: f64 = 0;
        while (in < wide) : (in += 0.5) {
            const p = kit.polar(grip, 180 - deg, 17 - in);
            pen.c.put(p[0], p[1], if (in < wide * 0.45) .snow else .sand);
        }
    }
}
