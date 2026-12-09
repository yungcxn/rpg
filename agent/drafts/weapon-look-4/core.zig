//! weapon-look-4 mockups: three looks for each of the four new classes on the player's real frames (scratch)
const std = @import("std");

const glyphs = ".kwnrugolspbiyeW?";
// palette indices
const K = 1;
const w = 2;
const n = 3;
const r = 4;
const u_ = 5;
const g = 6;
const o = 7;
const l = 8;
const s = 9;
const p = 10;
const b = 11;
const i_ = 12;
const y = 13;
const e = 14;
const W = 15;
const HOLE = 200; // inside a blade, drawn clear, never outlined

const CW = 128;
const CH = 104;
const OX = 32; // the 48 px overlay cell's corner in the frame
const OY = 28;

const Grid = struct {
    w: usize,
    h: usize,
    px: []u8,
    fn at(self: Grid, x: usize, yy: usize) u8 {
        return self.px[yy * self.w + x];
    }
};

fn parse(gpa: std.mem.Allocator, text: []const u8) !Grid {
    var px: std.ArrayList(u8) = .empty;
    var gw: usize = 0;
    var gh: usize = 0;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (line.len > 0 and line[0] == '#') continue;
        var cnt: usize = 0;
        for (line) |c| {
            if (c == ' ' or c == '\r') continue;
            const idx = std.mem.indexOfScalar(u8, glyphs, c) orelse return error.BadGlyph;
            try px.append(gpa, if (idx == 16) 0 else @intCast(idx));
            cnt += 1;
        }
        if (cnt == 0) continue;
        if (gw == 0) gw = cnt;
        if (cnt != gw) return error.Ragged;
        gh += 1;
    }
    return .{ .w = gw, .h = gh, .px = try px.toOwnedSlice(gpa) };
}

const Layer = struct {
    px: [CH][CW]u8 = @splat(@splat(0)),
    fn set(self: *Layer, x: i32, yy: i32, c: u8) void {
        if (x < 0 or yy < 0 or x >= CW or yy >= CH) return;
        self.px[@intCast(yy)][@intCast(x)] = c;
    }
    fn get(self: *const Layer, x: i32, yy: i32) u8 {
        if (x < 0 or yy < 0 or x >= CW or yy >= CH) return 0;
        return self.px[@intCast(yy)][@intCast(x)];
    }
    fn over(self: *Layer, top: *const Layer) void {
        for (0..CH) |yy| for (0..CW) |x| {
            const c = top.px[yy][x];
            if (c != 0 and c != HOLE) self.px[yy][x] = c;
        };
    }
    // grid sub rect [sx, sx+sw) onto the layer at (dx, dy)
    fn stamp(self: *Layer, gr: Grid, sx: usize, sw: usize, dx: i32, dy: i32) void {
        for (0..gr.h) |yy| for (0..sw) |x| {
            const c = gr.at(sx + x, yy);
            if (c != 0) self.set(dx + @as(i32, @intCast(x)), dy + @as(i32, @intCast(yy)), c);
        };
    }
    fn outline(self: *Layer, c: u8) void {
        var out = self.*;
        const sides = [4][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };
        for (0..CH) |yy| for (0..CW) |x| {
            if (self.px[yy][x] != 0) continue;
            for (sides) |d| {
                const v = self.get(@as(i32, @intCast(x)) + d[0], @as(i32, @intCast(yy)) + d[1]);
                if (v != 0 and v != HOLE) {
                    out.px[yy][x] = c;
                    break;
                }
            }
        };
        self.* = out;
    }
    // single px with no 4 neighbour of any colour: specks go
    fn despeck(self: *Layer) void {
        var out = self.*;
        const sides = [4][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };
        for (0..CH) |yy| for (0..CW) |x| {
            if (self.px[yy][x] == 0) continue;
            var any = false;
            for (sides) |d| {
                if (self.get(@as(i32, @intCast(x)) + d[0], @as(i32, @intCast(yy)) + d[1]) != 0) any = true;
            }
            if (!any) out.px[yy][x] = 0;
        };
        self.* = out;
    }
};

fn rad(deg: f32) f32 {
    return deg * std.math.pi / 180;
}

// ---------------------------------------------------------------- smears
// a polar band: t 0 at the tail, 1 at the head (the blade); r the distance to the centre;
// facet > 0 makes the tip path a polygon of that many degrees a side
const Arc = struct { cx: f32, cy: f32, tail: f32, head: f32, rr: f32, facet: f32 = 0 };

fn arcT(a: Arc, x: i32, yy: i32) ?[2]f32 {
    const dx = @as(f32, @floatFromInt(x)) - (a.cx + OX);
    const dy = @as(f32, @floatFromInt(yy)) - (a.cy + OY);
    const dist = @sqrt(dx * dx + dy * dy);
    var ang = std.math.atan2(dy, dx) * 180 / std.math.pi;
    const span_ = a.head - a.tail;
    var t = (ang - a.tail) / span_;
    var k: u8 = 0;
    while (k < 3) : (k += 1) {
        if (t >= 0 and t <= 1) break;
        ang += if ((t < 0) == (span_ > 0)) 360 else -360;
        t = (ang - a.tail) / span_;
    }
    if (t < 0 or t > 1) return null;
    return .{ t, dist };
}

const SmearFn = *const fn (t: f32, d: f32, len: f32, x: i32, yy: i32, erode: f32) u8;

// d: depth inside the tip path (0 at the outer rim, negative outside); len: the arc length
// back from the head
fn drawSmear(layer: *Layer, a: Arc, f: SmearFn, erode: f32) void {
    var tmp: Layer = .{};
    const span_ = @abs(a.head - a.tail);
    for (0..CH) |yy| for (0..CW) |x| {
        const xi: i32 = @intCast(x);
        const yi: i32 = @intCast(yy);
        const tr = arcT(a, xi, yi) orelse continue;
        const t = tr[0];
        if (t < erode) continue;
        var rr = a.rr;
        if (a.facet > 0) {
            // facets counted back from the head, so the head's side meets the blade square
            const back = (1 - t) * span_;
            const off = @mod(back, a.facet) - a.facet / 2;
            rr = a.rr * @cos(rad(a.facet / 2)) / @cos(rad(off));
        }
        const d = rr - tr[1];
        const len = (1 - t) * span_ * std.math.pi / 180 * a.rr;
        const c = f(t, d, len, xi, yi, erode);
        if (c != 0) tmp.px[yy][x] = c;
    };
    tmp.despeck();
    undark(&tmp);
    layer.over(&tmp);
}

fn hash(x: i32, yy: i32) u32 {
    var h: u32 = @bitCast(x *% 73856093 ^ yy *% 19349663);
    h ^= h >> 13;
    h *%= 0x5bd1e995;
    h ^= h >> 15;
    return h;
}

// the game's crescent today
fn smearToday(t: f32, d: f32, len: f32, x: i32, yy: i32, er: f32) u8 {
    _ = len;
    _ = x;
    _ = yy;
    _ = er;
    const thick = 5 * @min(1.0, @sqrt(t / 0.7));
    if (d < 0 or d >= thick) return 0;
    if (d < 1) return W;
    if (d < 2) return y;
    return b;
}

fn seg(lay: *Layer, x0: i32, y0: i32, x1: i32, y1: i32, c: u8) void {
    var x = x0;
    var yy = y0;
    const dx: i32 = @intCast(@abs(x1 - x0));
    const dy: i32 = -@as(i32, @intCast(@abs(y1 - y0)));
    const sx: i32 = if (x0 < x1) 1 else -1;
    const sy: i32 = if (y0 < y1) 1 else -1;
    var err = dx + dy;
    while (true) {
        lay.set(x, yy, c);
        if (x == x1 and yy == y1) break;
        const e2 = 2 * err;
        if (e2 >= dy) {
            err += dy;
            x += sx;
        }
        if (e2 <= dx) {
            err += dx;
            yy += sy;
        }
    }
}

fn polar(cx: i32, cy: i32, rr: f32, deg: f32) [2]i32 {
    return .{ cx + @as(i32, @intFromFloat(@round(@cos(rad(deg)) * rr))), cy + @as(i32, @intFromFloat(@round(@sin(rad(deg)) * rr))) };
}

// a ray from radius r0 to r1 at an angle
fn ray(lay: *Layer, cx: i32, cy: i32, r0: f32, r1: f32, deg: f32, c: u8) void {
    const a = polar(cx, cy, r0, deg);
    const bb = polar(cx, cy, r1, deg);
    seg(lay, a[0], a[1], bb[0], bb[1], c);
}

fn ring(lay: *Layer, cx: i32, cy: i32, rr: f32, from: f32, to: f32, c: u8) void {
    var a = from;
    while (a <= to) : (a += 2) {
        const q = polar(cx, cy, rr, a);
        lay.set(q[0], q[1], c);
    }
}

fn box(lay: *Layer, x: i32, yy: i32, ww: i32, hh: i32, c: u8) void {
    var j: i32 = 0;
    while (j < hh) : (j += 1) {
        var k: i32 = 0;
        while (k < ww) : (k += 1) lay.set(x + k, yy + j, c);
    }
}

fn zig(lay: *Layer, cx: i32, cy: i32, half: i32, amp: i32, c: u8) void {
    var x = -half;
    var prev = [2]i32{ cx - half, cy };
    while (x <= half) : (x += 3) {
        const k = @divFloor(x + half, 3);
        const yy = cy + (if (@mod(k, 2) == 0) -amp else amp);
        seg(lay, prev[0], prev[1], cx + x, yy, c);
        prev = .{ cx + x, yy };
    }
}

// a lone dark px inside a shape (a broken groove or wire) reads as a speck: it takes the fill
fn undark(tmp: *Layer) void {
    for (1..CH - 1) |yy| for (1..CW - 1) |x| {
        const c0 = tmp.px[yy][x];
        if (!(c0 == n or c0 == w or c0 == K)) continue;
        var alone = true;
        for ([3]usize{ yy - 1, yy, yy + 1 }) |ny| for ([3]usize{ x - 1, x, x + 1 }) |nx| {
            if (nx == x and ny == yy) continue;
            const c = tmp.px[ny][nx];
            if (c == 0 or c == HOLE or c == n or c == w or c == K) alone = false;
        };
        if (alone) tmp.px[yy][x] = tmp.px[yy][x + 1];
    };
}

fn writeStrip(gpa: std.mem.Allocator, io: std.Io, path: []const u8, frames: []const Layer) !void {
    var buf: std.ArrayList(u8) = .empty;
    for (0..CH) |yy| {
        for (frames) |*f| for (0..CW) |x| try buf.append(gpa, glyphs[f.px[yy][x]]);
        try buf.append(gpa, '\n');
    }
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = path, .data = buf.items });
}
