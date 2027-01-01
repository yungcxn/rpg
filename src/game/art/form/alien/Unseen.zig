//! Mantis unseen: his figure out of its pictures, of it only a line of light and ink and his eyes

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const Rng = @import("engine:Rng.zig");
const stored = @import("../../base/stored.zig");
const form_pack = @import("form_pack");
const Mask = @import("Mask.zig");

const Color = palette.Color;
const Unseen = @This();

const columns = Mask.columns;
const rows = Mask.rows;
const feet = Mask.feet;
const margin = Mask.margin;
const beside = [4][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };

/// what of the picture lies in each px `drawn` has
own: [rows][columns]Color,
/// where one lies, and he: the same with the small gaps in him filled
drawn: [rows]u256,
his: [rows]u256,
/// px of `own` whose plate has not turned yet
kept: [rows]u256,
// px left, top, right, bottom of him, the last two past it
box: [4]i32,
// the rows of the three above that are this picture's, the last one past it
clean: [2]i32,

const bit = Mask.bit;

/// how he stands
pub const Now = struct {
    /// frames of two ticks
    clock: u32,
    /// frames he has stood
    still: u32,
    /// off the ground, he shivers not
    lifted: bool = false,
    /// the middle of his eyes, null: he turns his back
    eye: ?[2]i32,
    /// 0 all of him is seen, 1 nothing but the line
    veil: f32 = 1,
    level: u2 = 1,
    /// where his blades begin and end
    blades: [2][2][2]f32 = @splat(@splat(.{ 0, 0 })),
};

/// clean, in place: a value of it is 40 KB to copy
pub fn begin(self: *Unseen) void {
    self.box = .{ columns, rows, 0, 0 };
    self.clean = .{ rows, 0 };
}

// rows looked at above and below one of his
const beside_rows = 3;

// row `y` and those beside it, and all between it and the clean ones
fn clears(self: *Unseen, y: i32) void {
    if (self.clean[1] == 0) self.clean = .{ y, y };
    while (self.clean[0] > y - beside_rows) {
        self.clean[0] -= 1;
        self.wipe(@intCast(self.clean[0]));
    }
    while (self.clean[1] <= y + beside_rows) : (self.clean[1] += 1) {
        self.wipe(@intCast(self.clean[1]));
    }
}

fn wipe(self: *Unseen, y: usize) void {
    self.drawn[y] = 0;
    self.his[y] = 0;
    self.kept[y] = 0;
}

/// a picture of him more
pub fn take(self: *Unseen, piece: form_pack.Piece) void {
    var px: stored.Px = undefined;
    px.read(@intCast(piece.body), piece.foot);
    px.draw(Taker{ .unseen = self }, &Mask.as_is, -feet[1], rows - feet[1]);
}
const Taker = struct {
    unseen: *Unseen,

    pub fn put(self: Taker, x: f64, y: f64, color: Color) void {
        self.unseen.put(@intFromFloat(x), @intFromFloat(y), color);
    }
};

/// px round his feet: ahead, down
pub fn put(self: *Unseen, x: i32, y: i32, color: Color) void {
    const at = [2]i32{ x + feet[0], y + feet[1] };
    // a plate's width stays free at every edge: the line is looked for beside him
    if (at[0] < margin or at[0] >= columns - margin) return;
    if (at[1] < margin or at[1] >= rows - margin) return;
    const known = at[1] - beside_rows >= self.clean[0] and at[1] + beside_rows < self.clean[1];
    if (!known) self.clears(at[1]);
    self.own[@intCast(at[1])][@intCast(at[0])] = color;
    self.drawn[@intCast(at[1])] |= bit(at[0]);
    self.his[@intCast(at[1])] |= bit(at[0]);
    self.box = .{
        @min(self.box[0], at[0]),     @min(self.box[1], at[1]),
        @max(self.box[2], at[0] + 1), @max(self.box[3], at[1] + 1),
    };
}

fn is_his(self: *const Unseen, x: i32, y: i32) bool {
    return self.his[@intCast(y)] & bit(x) != 0;
}

// a gap in him smaller than this counts as him
const small_gap = 22;

/// the small gaps between his plates and blades belong to him
pub fn fill(self: *Unseen) void {
    if (self.box[2] == 0) return;
    var seen: [rows]u256 = undefined;
    self.opens(&seen);
    var y = self.box[1];
    while (y < self.box[3]) : (y += 1) {
        const row = &seen[@intCast(y)];
        const inside = self.box_row();
        while (inside & ~row.* != 0) {
            const small = self.close(&seen, .{ @ctz(inside & ~row.*), y });
            if (!small) self.floods(&seen);
        }
    }
}

fn box_row(self: *const Unseen) u256 {
    return bit(self.box[2]) - bit(self.box[0]);
}

// he and all of the box that is open to its rim: what stays unseen is shut in by him
fn opens(self: *const Unseen, seen: *[rows]u256) void {
    const from: usize = @intCast(self.box[1]);
    const until: usize = @intCast(self.box[3]);
    const inside = self.box_row();
    const rims = bit(self.box[0]) | bit(self.box[2] - 1);
    for (seen[from..until], self.his[from..until], from..) |*to, his, y| {
        to.* = his | if (y == from or y + 1 == until) inside else rims;
    }
    self.floods(seen);
}

// what is seen runs on into all that hangs together with it
fn floods(self: *const Unseen, seen: *[rows]u256) void {
    const from: usize = @intCast(self.box[1]);
    const until: usize = @intCast(self.box[3]);
    const inside = self.box_row();
    // from here on a run is seen whole or not at all
    for (seen[from..until], self.his[from..until]) |*row, his| {
        const some = row.* & ~his;
        if (some != 0) row.* |= spread(some, inside & ~his);
    }
    var grows = true;
    while (grows) {
        grows = false;
        for (from + 1..until) |y| grows = self.runs_on(seen, y, y - 1, inside) or grows;
        var y = until - 1;
        while (y > from) : (y -= 1) grows = self.runs_on(seen, y - 1, y, inside) or grows;
    }
}

fn runs_on(self: *const Unseen, seen: *[rows]u256, to: usize, from: usize, inside: u256) bool {
    const free = inside & ~self.his[to];
    const open = seen[from] & ~self.his[from] & free & ~seen[to];
    if (open == 0) return false;
    seen[to] |= spread(open, free);
    return true;
}

// the runs of `free` that hold a px of `seeds`: added to its run a seed carries to the run's end
fn spread(seeds: u256, free: u256) u256 {
    const ahead = seeds | (free & ~(free +% seeds));
    const back = @bitReverse(free);
    return ahead | (free & ~@bitReverse(back +% @bitReverse(seeds)));
}

// the gap round `from`: filled if it is small; none of it was seen before, a wide one is marked
// as far as it was walked
fn close(self: *Unseen, seen: *[rows]u256, from: [2]i32) bool {
    var gap: [small_gap - 1][2]i32 = undefined;
    var n: usize = 1;
    gap[0] = from;
    seen[@intCast(from[1])] |= bit(from[0]);
    var at: usize = 0;
    while (at < n) : (at += 1) for (beside) |step| {
        const next = [2]i32{ gap[at][0] + step[0], gap[at][1] + step[1] };
        const row = &seen[@intCast(next[1])];
        if (row.* & bit(next[0]) != 0) continue;
        if (n == gap.len) return false;
        row.* |= bit(next[0]);
        gap[n] = next;
        n += 1;
    };
    for (gap[0..n]) |px| self.his[@intCast(px[1])] |= bit(px[0]);
    return true;
}

// light falls on him from above and behind: what a px round one adds that is not his, by the
// row it lies in and which of the row's five are his; over 0 the edge lies away from the light
const shades: [5][32]i16 = blk: {
    @setEvalBranchQuota(2000);
    var out: [5][32]i16 = @splat(@splat(0));
    for (&out, 0..) |*row, down| for (row, 0..) |*sum, his| for (0..5) |across| {
        if (his >> across & 1 != 0) continue;
        sum.* += 6 * (@as(i16, across) - 2) + 10 * (@as(i16, down) - 2);
    };
    break :blk out;
};

fn is_dark(self: *const Unseen, x: i32, y: i32) bool {
    var sum: i16 = 0;
    for (&shades, self.his[@intCast(y - 2)..][0..5]) |*row, his| {
        sum += row[@as(u5, @truncate(his >> @intCast(x - 2)))];
    }
    return sum > 0;
}

// frames he has to stand till his line is thin
const thin_from = 11;
const shivers_under = 3;

// a row of him stands a px aside now and then as he goes
fn aside(now: *const Now, y: i32) i32 {
    if (now.still >= shivers_under or now.lifted) return 0;
    const row: f64 = @floatFromInt(y);
    const clock: f64 = @floatFromInt(now.clock);
    return @intFromBool(trig.sin(row * 0.5 - clock * 0.9) > 0.9);
}

/// the line round what is no longer seen of him, and his eyes, through `pen`; after `veils`
pub fn line(self: *const Unseen, now: *const Now, pen: anytype) void {
    if (self.box[2] == 0) return;
    const from: usize = @intCast(self.box[1]);
    const until: usize = @intCast(self.box[3]);
    const wide = now.still < thin_from;
    var lines: [rows]struct { light: u256, ink: u256, aside: i32 } = undefined;
    for (from..until + 1) |y| {
        var left = Mask.edge(&self.his, y);
        const own = &lines[y];
        own.* = .{ .light = left, .ink = 0, .aside = aside(now, across_of(y)) };
        while (left != 0) : (left &= left - 1) {
            const x: i32 = @ctz(left);
            if (self.is_dark(x, @intCast(y))) own.ink |= bit(x);
        }
        own.light &= ~own.ink;
    }
    // three layers: the soft px inside, over it the light, over that the ink
    const run = @as(f64, @floatFromInt(now.clock *% 13 % 900)) / 10 - 20;
    for (from..until) |y| {
        var left = lines[y].light;
        while (left != 0) : (left &= left - 1) {
            const x: i32 = @ctz(left);
            const at = [2]f64{ @floatFromInt(x - feet[0]), @floatFromInt(across_of(y)) };
            const glints = @abs(at[0] * 0.5 + at[1] + 34 - run) < 3;
            if (!wide and !glints) continue;
            const inner = [2]i32{
                x + @intFromBool(!self.is_his(x - 1, @intCast(y))),
                @as(i32, @intCast(y)) + @intFromBool(!self.is_his(x, @intCast(y - 1))),
            };
            const row: usize = @intCast(inner[1]);
            if (self.kept[row] & bit(inner[0]) != 0) continue;
            lay(pen, inner[0] + lines[row].aside, row, if (glints) .snow else .sky);
        }
    }
    for ([_]Color{ .snow, .ink }) |color| for (from..until) |y| {
        const own = &lines[y];
        const thick = if (wide) own.ink >> 1 & self.his[y] else 0;
        const set = if (color == .ink) own.ink | thick else own.light;
        var left = set & ~self.kept[y];
        while (left != 0) : (left &= left - 1) lay(pen, @ctz(left) + own.aside, y, color);
    };
    self.eyes(now, pen);
}

fn across_of(row: usize) i32 {
    return @as(i32, @intCast(row)) - feet[1];
}

fn lay(pen: anytype, x: i32, y: usize, color: Color) void {
    pen.put(@floatFromInt(x - feet[0]), @floatFromInt(across_of(y)), color);
}

// his eyes: the warm px of his face, edged in ink, whatever the rest does
fn eyes(self: *const Unseen, now: *const Now, pen: anytype) void {
    const middle = now.eye orelse return;
    if (now.veil <= 0.5) return;
    for ([_]bool{ false, true }) |whites| {
        var y = middle[1] - 4;
        while (y <= middle[1] + 4) : (y += 1) {
            var x = middle[0] - 5;
            while (x <= middle[0] + 5) : (x += 1) {
                if (!self.is_eye(middle, x, y)) continue;
                if (!whites) {
                    for (beside) |step| {
                        const at = [2]i32{ x + step[0], y + step[1] };
                        pen.put(@floatFromInt(at[0]), @floatFromInt(at[1]), .ink);
                    }
                    continue;
                }
                pen.put(@floatFromInt(x), @floatFromInt(y), self.eye_tone(middle, x, y));
            }
        }
    }
}

// a glint along the top, warm within
fn eye_tone(self: *const Unseen, middle: [2]i32, x: i32, y: i32) Color {
    const above = self.is_eye(middle, x, y - 1);
    if (!above) return if (self.is_eye(middle, x + 1, y)) .snow else .orange;
    return if (self.is_eye(middle, x, y + 1)) .sand else .orange;
}

fn is_eye(self: *const Unseen, middle: [2]i32, x: i32, y: i32) bool {
    if (@abs(x - middle[0]) > 5 or @abs(y - middle[1]) > 4) return false;
    const at = [2]i32{ x + feet[0], y + feet[1] };
    if (at[0] < 0 or at[0] >= columns) return false;
    if (at[1] < self.box[1] or at[1] >= self.box[3]) return false;
    if (self.drawn[@intCast(at[1])] & bit(at[0]) == 0) return false;
    return self.own[@intCast(at[1])][@intCast(at[0])] == .orange;
}

/// what is still seen of him as he fades or comes back: plate by plate, from his feet up, the
/// blades last; after `veils`
pub fn body(self: *const Unseen, now: *const Now, pen: anytype) void {
    if (now.veil >= 1 or self.box[2] == 0) return;
    const rim: Color = ([_]Color{ .sand, .snow, .peach })[now.level - 1];
    for (@intCast(self.box[1])..@intCast(self.box[3])) |y| {
        // a plate that turns shines at its rim
        const gone = [3]u256{ self.turned(y - 1), self.turned(y), self.turned(y + 1) };
        const turns = gone[0] | gone[2] | gone[1] << 1 | gone[1] >> 1;
        var left = self.kept[y];
        while (left != 0) : (left &= left - 1) {
            const x: usize = @ctz(left);
            const shines = turns & bit(@intCast(x)) != 0;
            lay(pen, @intCast(x), y, if (shines) rim else self.own[y][x]);
        }
    }
}

fn turned(self: *const Unseen, y: usize) u256 {
    return self.drawn[y] & ~self.kept[y];
}

const plate_size = [2]i32{ 5, 4 };

/// finds the plates that have not turned yet, for `line` and `body`; once a picture
pub fn veils(self: *Unseen, now: *const Now) void {
    if (now.veil >= 1 or self.box[2] == 0) return;
    var row = @divFloor(self.box[1] - feet[1], plate_size[1]);
    while (row * plate_size[1] + feet[1] < self.box[3]) : (row += 1) {
        const shift = 2 * @mod(row, 2);
        var plate = @divFloor(self.box[0] - feet[0] + shift, plate_size[0]);
        while (plate * plate_size[0] - shift + feet[0] < self.box[2]) : (plate += 1) {
            self.keep(now, plate, row, shift);
        }
    }
}

fn keep(self: *Unseen, now: *const Now, plate: i32, row: i32, shift: i32) void {
    const left = plate * plate_size[0] - shift + feet[0];
    const top = row * plate_size[1] + feet[1];
    const own = @as(u256, (1 << plate_size[0]) - 1) << @intCast(left);
    const ranks = ranks_of(now, plate, row);
    const stays = [2]bool{ ranks[0] > now.veil, ranks[1] > now.veil };
    if (!stays[0] and !stays[1]) return;
    for (@intCast(top)..@intCast(top + plate_size[1])) |y| {
        const drawn = self.drawn[y] & own;
        if (stays[0] and stays[1]) {
            self.kept[y] |= drawn;
            continue;
        }
        // one goes before the other: which px are a blade's
        var px = drawn;
        while (px != 0) : (px &= px - 1) {
            const x: i32 = @ctz(px);
            const blade = on_blade(now, .{ x - feet[0], across_of(y) });
            if (stays[@intFromBool(blade)]) self.kept[y] |= bit(x);
        }
    }
}

// how late a plate turns, 0 to 1: on his body, on a blade
fn ranks_of(now: *const Now, plate: i32, row: i32) [2]f32 {
    const middle = [2]f32{
        float(plate * plate_size[0] + 2),
        float(row * plate_size[1] + 2),
    };
    const salt: u32 = @bitCast(row);
    const roll = Rng.hash(@as(u32, @bitCast(plate)), salt);
    const uneven = (@as(f32, @floatFromInt(roll >> 16)) / 65536 - 0.5) * 0.16;
    var near: f32 = std.math.floatMax(f32);
    for (now.blades) |own| near = @min(near, far(middle, own[1]));
    const long = ([_]f32{ 23, 34, 52 })[now.level - 1];
    return .{
        0.05 + 0.56 * std.math.clamp(-middle[1] / 26, 0, 1) + uneven,
        0.62 + 0.34 * (1 - @min(1, near / long)) + uneven,
    };
}

// px beside the middle of a blade that still belong to it
const blade_wide = 7;

fn on_blade(now: *const Now, at: [2]i32) bool {
    const point = [2]f32{ float(at[0]), float(at[1]) };
    for (now.blades) |own| {
        const way = [2]f32{ own[1][0] - own[0][0], own[1][1] - own[0][1] };
        const long = @max(1, way[0] * way[0] + way[1] * way[1]);
        const along = (point[0] - own[0][0]) * way[0] + (point[1] - own[0][1]) * way[1];
        const share = std.math.clamp(along / long, 0, 1);
        const nearest = [2]f32{ own[0][0] + way[0] * share, own[0][1] + way[1] * share };
        if (far(point, nearest) <= blade_wide) return true;
    }
    return false;
}

fn far(a: [2]f32, b: [2]f32) f32 {
    return @sqrt((a[0] - b[0]) * (a[0] - b[0]) + (a[1] - b[1]) * (a[1] - b[1]));
}

fn float(value: i32) f32 {
    return @floatFromInt(value);
}

test {
    _ = @import("test_unseen.zig");
}
