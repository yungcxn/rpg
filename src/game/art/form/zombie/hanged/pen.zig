//! what the hanged ones are drawn with: ropes, limbs, a part in a line of its own, a turned head

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const ZombieShape = @import("../Shape.zig");

const Color = palette.Color;

/// a letter of the kit's pictures
fn color_of(letter: u8) Color {
    const letters = ".kwnrugolspbiyeW";
    return @fromBackingInt(@intCast(std.mem.findScalar(u8, letters, letter).?));
}

pub fn colors(comptime word: []const u8) [word.len]Color {
    return comptime blk: {
        var out: [word.len]Color = undefined;
        for (&out, word) |*own, letter| own.* = color_of(letter);
        break :blk out;
    };
}

pub fn far_of(a: [2]f64, b: [2]f64) f64 {
    return trig.hypot(b[0] - a[0], b[1] - a[1]);
}

pub fn mixed(a: [2]f64, b: [2]f64, share: f64) [2]f64 {
    return .{ number.mix(a[0], b[0], share), number.mix(a[1], b[1], share) };
}

/// where two bones of `upper` and `lower` px between `a` and `b` meet; `turn`: 1 or -1, the side
pub fn joint(a: [2]f64, b: [2]f64, upper: f64, lower: f64, turn: f64) [2]f64 {
    const dx = b[0] - a[0];
    const dy = b[1] - a[1];
    const gap = trig.hypot(dx, dy);
    const long = if (gap == 0) 0.1 else gap;
    const d = std.math.clamp(long, @abs(upper - lower) + 0.1, upper + lower - 0.1);
    const along = (upper * upper - lower * lower + d * d) / (2 * d);
    const high = @sqrt(@max(0, upper * upper - along * along));
    return .{
        a[0] + dx / long * along - dy / long * high * turn,
        a[1] + dy / long * along + dx / long * high * turn,
    };
}

/// a part laid on the rest in a line of its own: parts stay apart
pub fn lay(out: *ZombieShape, part: *ZombieShape) void {
    part.edge(.ink);
    out.lay(part);
}

/// `wide` px, its tones across it from the lit upper left to the dark side
pub fn line(out: *ZombieShape, a: [2]f64, b: [2]f64, wide: f64, tones: []const Color) void {
    const gap = far_of(a, b);
    const is = if (gap == 0) 1 else gap;
    const steps = @max(1, number.count_of(is * 2));
    var across = [2]f64{ -(b[1] - a[1]) / is, (b[0] - a[0]) / is };
    if (across[1] + across[0] * 0.6 < 0) across = .{ -across[0], -across[1] };
    const count: f64 = @floatFromInt(tones.len);
    for (tones, 0..) |color, nth| {
        const off = (@as(f64, @floatFromInt(nth)) + 0.5) * wide / count - wide / 2;
        for (0..steps + 1) |i| {
            const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
            out.put(
                @intFromFloat(@floor(a[0] + (b[0] - a[0]) * share + across[0] * off + 0.5)),
                @intFromFloat(@floor(a[1] + (b[1] - a[1]) * share + across[1] * off + 0.5)),
                color,
            );
        }
    }
}

/// a smooth way through `points`, a place every half px
pub const Curve = struct {
    points: []const [2]f64,
    /// from one to the next so many instead
    steps: ?usize = null,
    nth: usize = 0,
    step: usize = 0,

    pub fn next(self: *Curve) ?[2]f64 {
        const last = self.points.len - 1;
        if (self.nth > last) return null;
        if (self.nth == last) {
            self.nth += 1;
            return self.points[last];
        }
        const b = self.points[self.nth];
        const c = self.points[self.nth + 1];
        const a = self.points[self.nth -| 1];
        const d = self.points[@min(last, self.nth + 2)];
        const steps = self.steps orelse @max(2, number.count_of(far_of(b, c) * 2));
        const t = @as(f64, @floatFromInt(self.step)) / @as(f64, @floatFromInt(steps));
        self.step += 1;
        if (self.step == steps) {
            self.step = 0;
            self.nth += 1;
        }
        var out: [2]f64 = undefined;
        for (&out, a, b, c, d) |*own, p, q, r, s| {
            own.* = 0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t +
                (3 * q - p - 3 * r + s) * t * t * t);
        }
        return out;
    }
};

/// places a curve through `points` has
pub fn count_on(points: []const [2]f64) usize {
    var out: usize = 1;
    for (points[0 .. points.len - 1], points[1..]) |a, b| {
        out += @max(2, number.count_of(far_of(a, b) * 2));
    }
    return out;
}

/// a twisted rope: two tones in turn
pub fn cord(out: *ZombieShape, points: []const [2]f64, plain: Color, other: Color) void {
    var way: Curve = .{ .points = points };
    var last: ?[2]f64 = null;
    var count: usize = 0;
    while (way.next()) |at| {
        const px = [2]f64{ number.half_even(at[0]), number.half_even(at[1]) };
        if (last) |was| if (was[0] == px[0] and was[1] == px[1]) continue;
        last = px;
        count += 1;
        out.put_at(px[0], px[1], if (count % 3 != 0) plain else other);
    }
}

const head_px = 9;
/// a head as it is drawn upright, looking right; its middle px is where it is turned about
pub const Head = [head_rows][head_px]Color;
const head_rows = 10;
const middle = 4;

pub fn head(comptime rows: []const []const u8) Head {
    comptime {
        @setEvalBranchQuota(10_000);
        var out: Head = @splat(@splat(.clear));
        for (out[0..rows.len], rows) |*own, letters| {
            for (own[0..letters.len], letters) |*px, letter| px.* = color_of(letter);
        }
        return out;
    }
}

/// turned by `degrees`, whole px, the nearest; `faces`: 1 right, -1 left
pub fn put_head(out: *ZombieShape, own: *const Head, at: [2]f64, degrees: f64, faces: f64) void {
    var part: ZombieShape = undefined;
    part.clear();
    const turn = degrees * std.math.pi / 180.0;
    const plain = @abs(degrees) < 1;
    const cosine = if (plain) 1 else trig.cos(turn);
    const sine = if (plain) 0 else trig.sin(turn);
    const corner = [2]i32{
        @intFromFloat(number.half_even(at[0])),
        @intFromFloat(number.half_even(at[1])),
    };
    const reach = 8;
    var y: i32 = -reach;
    while (y <= reach) : (y += 1) {
        var x: i32 = -reach;
        while (x <= reach) : (x += 1) {
            const across: f64 = @floatFromInt(x);
            const down: f64 = @floatFromInt(y);
            const from_x: i32 = @intFromFloat(@floor(across * cosine + down * sine + 0.5));
            const from_y: i32 = @intFromFloat(@floor(-across * sine + down * cosine + 0.5));
            const column = middle + if (faces > 0) from_x else -from_x;
            const row = middle + from_y;
            if (column < 0 or column >= head_px or row < 0 or row >= head_rows) continue;
            const color = own[@intCast(row)][@intCast(column)];
            if (color != .clear) part.put(corner[0] + x, corner[1] + y, color);
        }
    }
    lay(out, &part);
}
