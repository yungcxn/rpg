//! the game's big foe cut in parts: feet that stay, a body that leans and sinks, a horn that turns

const std = @import("std");
const art = @import("art");
const kit = @import("../kit.zig");
const FormRig = @import("../../Rig.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");

const float = kit.float;
const ground = kit.ground;

pub const level = 180.0;

pub const Stance = struct {
    /// px its top goes away from him
    lean: f64 = 0,
    /// px its knees give
    sink: f64 = 0,
    /// where the horn points: 180 at him, 270 at the sky
    horn: f64 = level,
    /// the feet, from its middle: the near one, the far one
    near: f64 = -4,
    far: f64 = 4,
    /// the near foot off the ground
    step: f64 = 0,
    /// the frame of its walk
    walks: ?usize = null,
};

const sheet: FormRig.Spec = .{
    .frame_w = 64,
    .center = 32,
    .ground = 30,
    .mark_dx = 0,
    .mark_dy = 0,
};
const ink = @backingInt(kit.Color.ink);

// the drawing's own rows and columns, turned to face him
const neck_col = 31.0;
const neck_row = 7.0;
const mouth_out = 14.0;
const horn_low = 11;
const bell_right = 23;
const mouth_col = 17;
const collar = [2]usize{ 9, 28 };
const hem = 24;
const sole = 29;
const near_leg = [2]usize{ 26, 30 };
const far_leg = [2]usize{ 33, 37 };
// from this many px on it is down on its knees
const kneels = 4.0;

fn neck(x: f64, stance: Stance) [2]f64 {
    return .{
        x + neck_col - sheet.center + @round(stance.lean),
        ground - sheet.ground + neck_row + @round(stance.sink),
    };
}

pub fn mouth(x: f64, stance: Stance) [2]f64 {
    return kit.polar(neck(x, stance), stance.horn, mouth_out);
}

pub fn walk(t: usize) Stance {
    return .{ .walks = t / 6 };
}

fn still(stance: Stance) bool {
    return std.meta.eql(stance, .{ .horn = stance.horn }) and @abs(stance.horn - level) < 3;
}

const Rows = []const []const u8;

fn drawn(rows: Rows, col: f64, row: f64) u8 {
    if (row < 0 or row >= float(rows.len) or col < 0 or col >= sheet.frame_w) return 0;
    // the sheet looks away from him
    const line = rows[@intFromFloat(row)];
    const index = line[sheet.frame_w - 1 - @as(usize, @intFromFloat(col))];
    return if (index == art.Grid.hole) 0 else index;
}

pub fn draw(c: Canvas, cast: kit.Cast, at_x: f64, stance: Stance, solid: ?kit.Color) !void {
    const x = @round(at_x);
    form_fx.shade(c, x + (stance.near + stance.far) / 2, ground + 1, 9);
    const frames = (try cast.env.rig("banger_walk", sheet)).frames;
    const whole = try kit.fresh(cast);
    if (stance.walks != null or still(stance)) {
        const rows = frames[(stance.walks orelse 0) % frames.len];
        for (0..rows.len) |row| for (0..sheet.frame_w) |col| whole.put_raw(
            x - sheet.center + float(col),
            ground - sheet.ground + float(row),
            drawn(rows, float(col), float(row)),
        );
    } else {
        const layer = try kit.fresh(cast);
        // the second frame stands on two feet apart; it is drawn a px higher
        legs(whole, layer, frames[1], x, stance);
        trunk(whole, frames, x, stance);
        if (@round(stance.sink) >= kneels) {
            const knee = @round(x + stance.near - 1);
            const thigh = [2]f64{ knee + 5, ground - 4 };
            kit.bar(layer, thigh, .{ knee, ground - 2.5 }, 3, 4, &.{.navy});
            kit.lay(whole, layer, .ink, ground);
        }
        horn(whole, layer, frames[0], neck(x, stance), stance.horn - level);
    }
    for (whole.px, c.px) |from, *to| if (from != 0) {
        to.* = if (solid != null and from != ink) @backingInt(solid.?) else from;
    };
}

fn legs(whole: Canvas, layer: Canvas, rows: Rows, x: f64, stance: Stance) void {
    const down = @round(stance.sink);
    const floor = ground - 1;
    if (down >= kneels) {
        // the shins lie on the grass behind it, the toes stand up at their end
        const toe = @round(x + stance.far + 1);
        kit.bar(layer, .{ x, floor - 1 }, .{ toe, floor - 1 }, 3, 2, &.{.navy});
        kit.bar(layer, .{ toe, floor - 3 }, .{ toe, floor }, 2, 2, &.{.navy});
        return kit.lay(whole, layer, .ink, ground);
    }
    const all = [_]struct { [2]usize, f64, f64 }{
        .{ far_leg, @round(stance.far - 4), 0 },
        .{ near_leg, @round(stance.near + 4), @round(stance.step) },
    };
    for (all) |leg| {
        const cols, const aside, const up = leg;
        const first = hem + @as(usize, @intFromFloat(@max(0, down - up)));
        for (first..sole + 1) |row| {
            const part = float(row + 1 - first) / float(sole + 1 - first);
            for (cols[0]..cols[1] + 1) |col| {
                const index = drawn(rows, float(col), float(row));
                if (index == 0 or index == ink) continue;
                layer.put_raw(
                    x - sheet.center + float(col) + @round(aside * part),
                    ground - sheet.ground + 1 + float(row) - up,
                    index,
                );
            }
        }
        kit.lay(whole, layer, .ink, 63);
    }
}

fn trunk(whole: Canvas, frames: []const Rows, x: f64, stance: Stance) void {
    const down = @round(stance.sink);
    for (collar[0]..hem + 3) |row| {
        // the body of the first frame on the straight hem of the second
        const high = row < hem - 1;
        const rows = frames[if (high) 0 else 1];
        const from = float(row) - @as(f64, if (high) 0 else 1);
        const y = ground - sheet.ground + float(row) + down;
        if (y > ground) break;
        const bent = @min(1, float(hem -| row) / float(hem - collar[0] - 3));
        const aside = @round(stance.lean * bent);
        for (0..sheet.frame_w) |col| {
            if (row <= horn_low and col <= bell_right) continue;
            // the point of the hem hangs between the legs
            if (row > hem and (col < near_leg[1] or col > far_leg[0])) continue;
            const index = drawn(rows, float(col), from);
            whole.put_raw(x - sheet.center + float(col) + aside, y, index);
        }
    }
}

// the horn, the head it grows out of and the crank behind it turn about the neck
fn horn(whole: Canvas, layer: Canvas, rows: Rows, at: [2]f64, deg: f64) void {
    const cos = @cos(std.math.degreesToRadians(deg));
    const sin = @sin(std.math.degreesToRadians(deg));
    const far = 20;
    var dy: f64 = -far;
    while (dy <= far) : (dy += 1) {
        var dx: f64 = -far;
        while (dx <= far) : (dx += 1) {
            const col = @round(neck_col + dx * cos + dy * sin);
            const row = @round(neck_row - 0.25 - dx * sin + dy * cos);
            if (row > horn_low or (row > collar[0] and col > bell_right)) continue;
            const index = drawn(rows, col, row);
            const opening = col == mouth_col and row > 5 and row < 10;
            if (index == 0 or (index == ink and !opening)) continue;
            layer.put_raw(at[0] + dx, at[1] + dy, index);
        }
    }
    kit.lay(whole, layer, .ink, 63);
}

/// its blow: a hot tongue out of the horn that goes `far`, strikes the grass and falls to smoke
pub fn blast(c: Canvas, cast: kit.Cast, from: [2]f64, deg: f64, far: f64, age: usize) !void {
    if (age > 14) return;
    const layer = try kit.fresh(cast);
    const now = float(age);
    if (age < 5) {
        const head = far * ([5]f64{ 0.45, 0.85, 1, 1, 1 })[age];
        const tail = far * ([5]f64{ 0, 0, 0.25, 0.55, 0.8 })[age];
        const wide = ([5]f64{ 5, 9, 9, 7, 4 })[age];
        const a = kit.polar(from, deg, tail);
        const b = kit.polar(from, deg, head);
        for ([_]f64{ -20, 0, 20 }, 0..) |off, k| {
            const end = kit.polar(from, deg + off * (1 - tail / far * 0.6), head * if (k == 1)
                @as(f64, 1)
            else
                0.72);
            kit.bar(layer, a, end, wide * 0.6, 1, &.{if (age < 3) .sand else .orange});
        }
        kit.bar(layer, a, kit.mix(a, b, 0.8), wide * 0.5, 1, &.{if (age < 2) .snow else .sand});
        kit.lay(c, layer, if (age < 3) .rust else .wine, ground);
    }
    if (age < 2) return;
    const end = kit.polar(from, deg, far);
    if (end[1] > ground - 6) {
        if (age < 8) kit.glow(c, end[0], 14 - now, .sand);
        const torn = kit.Clods{ .n = 6, .up = 3.4, .out = 2, .grass = true };
        kit.clods(c, .{ end[0], ground }, age - 2, 77, torn);
    }
    scorch(c, from[0] - 4, end[0], age);
    for (0..4) |k| {
        const p = kit.polar(from, deg, far * (0.3 + 0.24 * float(k)));
        const aside = (float(k) - 1.5) * now * 0.7;
        kit.puff(c, p[0] + aside, p[1], 1.6 + float(k) * 0.5, age - 2, 8 + float(k), 40 + k * 7);
    }
}

// the burnt line in the grass from under the horn to where the shot fell short
fn scorch(c: Canvas, from: f64, to: f64, age: usize) void {
    const long = from - to;
    var d: f64 = 0;
    while (d <= long * @min(1, float(age - 1) / 3)) : (d += 1) {
        const cell: usize = @intFromFloat(d);
        const hot = age < 5 + cell / 5;
        if (kit.noise(cell / 2, 13) < 0.2) continue;
        c.put(from - d, ground + 1, if (hot) .orange else .rust);
        c.put(from - d, ground + 2, .wine);
        if (hot and cell % 6 == 0) c.put(from - d, ground, .sand);
    }
}
