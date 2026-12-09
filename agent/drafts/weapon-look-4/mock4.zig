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

// ================================================================ weapon-look-4
// u along the weapon from the hand, v across, +v the edge side

const Ctx = struct { lit: bool, tick: u32 };
const WeaponFn = *const fn (u: f32, v: f32, c: Ctx) u8;
const Pose = struct { hx: f32, hy: f32, ang: f32, edge: f32 = 1 };

fn fl(x: f32) i32 {
    return @intFromFloat(@floor(x));
}

fn sq(x: f32) f32 {
    return x * x;
}

// paint a weapon function at a pose into a temp layer, outline it, lay it on the layer
fn drawWeapon(layer: *Layer, f: WeaponFn, pose: Pose, tick: u32, ol: u8) void {
    var tmp: Layer = .{};
    paintFn(&tmp, f, pose.hx + OX, pose.hy + OY, pose.ang, pose.edge, tick);
    tmp.despeck();
    undark(&tmp);
    tmp.outline(ol);
    layer.over(&tmp);
}

fn paintFn(tmp: *Layer, f: WeaponFn, ox: f32, oy: f32, ang: f32, edge: f32, tick: u32) void {
    const a = rad(ang);
    const dir = [2]f32{ @cos(a), @sin(a) };
    const side = [2]f32{ -dir[1] * edge, dir[0] * edge };
    const lit = side[0] + side[1] < 0; // the edge faces the upper left light
    for (0..CH) |yy| for (0..CW) |x| {
        const dx = @as(f32, @floatFromInt(x)) - ox;
        const dy = @as(f32, @floatFromInt(yy)) - oy;
        const uu = dx * dir[0] + dy * dir[1];
        const vv = dx * side[0] + dy * side[1];
        const c = f(uu, vv, .{ .lit = lit, .tick = tick });
        if (c != 0) tmp.px[yy][x] = c;
    };
}

// a 2 px wooden haft, its lit row light
fn haft(uu: f32, v: f32, c: Ctx, from: f32, to: f32) u8 {
    if (uu < from or uu > to or v < -1 or v >= 1) return 0;
    const top = (v < 0) == c.lit;
    return if (top) o else u_;
}

// ---------------------------------------------------------------- today (Hedgecutter's blade)
fn todayRusty(uu: f32, v: f32, c: Ctx) u8 {
    _ = c;
    if (uu < 0 or uu > 14.5) return 0;
    if (uu < 2) return if (@abs(v) < 0.5) w else 0;
    if (uu < 3) return if (@abs(v) < 0.5) u_ else if (@abs(v) < 1.6) o else 0;
    if (@abs(v) < 0.5) return W;
    if (v >= 0.5 and v < 1.5) return if (fl(uu) == 4) u_ else y;
    return 0;
}

// ---------------------------------------------------------------- Shepherd's Reach
// the crook's hook: a ring past the haft's end, open back toward the hand on the spine side
fn crook(uu: f32, v: f32, cu: f32, rr: f32, sharp: bool) u8 {
    const cv: f32 = -rr + 0.3;
    const d = @sqrt(sq(uu - cu) + sq(v - cv));
    if (d < rr - 1.15 or d > rr) return 0;
    if (uu < cu - 0.6 and v < cv) return 0; // the open mouth
    if (uu < cu and v < cv - rr + 1.6 and uu < cu - 1.2) return 0;
    if (sharp and d > rr - 0.6 and uu > cu - 0.5) return W;
    return if (v < cv) b else n;
}

// a: the herder's crook as it was, its iron hook's outer curve ground to an edge and a short
// spike forged on: a staff with a hook
fn spearA(uu: f32, v: f32, c: Ctx) u8 {
    if (uu > 17 and uu < 23.5) {
        const t = (uu - 17) / 6.5;
        const hw = 1.1 * (1 - t) + 0.2;
        if (v > -hw and v < hw) return if (v > 0.2 and c.lit) W else if (v > -0.2) y else b;
    }
    const k = crook(uu, v, 17.6, 4.0, true);
    if (k != 0) return k;
    if (uu > 15 and uu < 16 and @abs(v) < 1.3) return n; // the iron collar
    return haft(uu, v, c, -7, 15);
}

// b: the crook's bell: a herd bell hung from the hook's tip, a leaf blade on the crook, the
// haft bound with sand cord where the hands go
fn spearB(uu: f32, v: f32, c: Ctx) u8 {
    if (uu > 17 and uu < 26) {
        const t = (uu - 17) / 9;
        const hw = 1.9 * @sin(std.math.pi * @min(1, t * 1.25)) * (1 - 0.6 * t) + 0.15;
        if (v > -hw and v < hw) {
            if (v > hw - 0.9) return if (c.lit) W else y;
            if (v < -hw + 0.8) return n;
            return b;
        }
    }
    // the bell under the hook's tip: brass, its mouth dark
    const bu = uu - 13.8;
    const bv = v + 6.6;
    if (bu > -1.6 and bu < 1.6 and bv > -1.5 and bv < 1.6) {
        if (bv > 0.8) return if (@abs(bu) < 0.7) w else o;
        return if (bu < 0) s else o;
    }
    if (@abs(uu - 14.2) < 0.5 and v < -4.4 and v > -5.4) return s; // its cord
    const k = crook(uu, v, 16.6, 4.6, true);
    if (k != 0) return k;
    if (uu > 14 and uu < 15.2 and @abs(v) < 1.3) return n;
    if ((uu > 1 and uu < 4) and fl(uu * 2) != 3 and v >= -1 and v < 1) return s; // cord wrap
    return haft(uu, v, c, -7, 14.2);
}

// c: Shepherd's Reach whole: a long bright leaf blade forged into the crook, the hook now a
// barbed guard behind it, the herd's red marking ribbon tied at the collar and streaming back
fn spearC(uu: f32, v: f32, c: Ctx) u8 {
    if (uu > 15.5 and uu < 30) {
        const t = (uu - 15.5) / 14.5;
        const hw = 2.6 * @sin(std.math.pi * @min(1, 0.18 + t * 0.9)) * (1 - 0.45 * t) + 0.2;
        if (v > -hw and v < hw) {
            if (v > hw - 1.0) return if (c.lit) W else y;
            if (@abs(v) < 0.45 and t < 0.8) return n; // the fuller
            if (v < -hw + 0.9) return b;
            return y;
        }
    }
    const k = crook(uu, v, 14.6, 4.0, true);
    if (k != 0) return k;
    if (uu > 13 and uu < 15.5 and @abs(v) < 1.4) return if (fl(uu) == 14) s else n;
    // the ribbon: tied at the collar, waving back over the spine side
    if (uu > 3 and uu < 13) {
        const wave = -2.6 - 1.4 * (13 - uu) / 10 + 0.9 * @sin(uu * 0.9 + @as(f32, @floatFromInt(c.tick)) * 1.3);
        if (@abs(v - wave) < 0.75) return if (v - wave < 0) r else w;
    }
    if (@abs(uu) < 0.6 and @abs(v) < 1.3) return s;
    return haft(uu, v, c, -7, 13);
}

// ---------------------------------------------------------------- Shears
// half of a sheep shear: the spring bow's half curls back behind the hand
fn bow(uu: f32, v: f32, rr: f32, sharp: bool) u8 {
    const cu: f32 = -2.0;
    const cv: f32 = -rr + 0.6;
    const d = @sqrt(sq(uu - cu) + sq(v - cv));
    if (d < rr - 1.1 or d > rr) return 0;
    if (uu > cu + 0.4 and v < cv) return 0; // open toward the blade on the spine side
    if (sharp and d > rr - 0.55 and uu < cu) return W;
    return if (uu < cu) b else n;
}

// a: one shear half as it came off the split: a flat triangle blade with a square heel, the
// bow's half its guard
fn shearsA(uu: f32, v: f32, c: Ctx) u8 {
    if (uu > 1 and uu < 11) {
        const t = (uu - 1) / 10;
        const edge = -0.9 + 2.9 * (1 - t);
        if (v > -1.0 and v < edge) {
            if (v > edge - 0.9) return W;
            if (v < -0.2) return b;
            return y;
        }
    }
    const k = bow(uu, v, 2.4, false);
    if (k != 0) return k;
    if (uu > -2 and uu <= 1 and v >= -1 and v < 0.6) return if (fl(uu) == -1) s else u_;
    _ = c;
    return 0;
}

// b: ground to a needle, red thread binding the grip, a tuft of fleece caught in the bow
fn shearsB(uu: f32, v: f32, c: Ctx) u8 {
    if (uu > 1 and uu < 13.5) {
        const t = (uu - 1) / 12.5;
        const edge = -0.8 + 2.2 * (1 - t * t);
        if (v > -0.9 and v < edge) {
            if (v > edge - 0.9) return if (c.lit) W else y;
            return if (v < -0.1) b else y;
        }
    }
    // the fleece tuft in the bow
    const fu = uu + 3.6;
    const fv = v + 2.4;
    if (sq(fu) + sq(fv) * 1.4 < 3.2) return if (fv < 0) W else s;
    const k = bow(uu, v, 2.6, false);
    if (k != 0) return k;
    if (uu > -2 and uu <= 1 and v >= -1 and v < 0.6) return if (@mod(fl(uu), 2) == 0) r else w;
    return 0;
}

// c: the needle shear grown: a longer broad needle with both edges live, the bow's spring
// curve ground into a second hooked edge, the red thread and a bigger fleece, a gleam running
fn shearsC(uu: f32, v: f32, c: Ctx) u8 {
    if (uu > 1 and uu < 15) {
        const t = (uu - 1) / 14;
        const edge = -1.3 + 3.4 * (1 - t * t);
        if (v > -1.3 and v < edge) {
            const gl = @as(f32, @floatFromInt(c.tick % 14)) + 1;
            if (@abs(uu - gl) < 0.6) return W;
            if (v > edge - 0.9 or v < -0.7) return W;
            return y;
        }
    }
    const fu = uu + 4.2;
    const fv = v + 2.8;
    if (sq(fu) + sq(fv) * 1.3 < 5) return if (fv < -0.3) W else s;
    const k = bow(uu, v, 3.3, true);
    if (k != 0) return k;
    if (uu > -2 and uu <= 1 and v >= -1 and v < 0.6) return if (@mod(fl(uu), 2) == 0) r else w;
    return 0;
}

// ---------------------------------------------------------------- Boulderhead
fn stoneShade(du: f32, v: f32, c: Ctx, rr: f32) u8 {
    const lv = if (c.lit) v else -v;
    const q = (lv - du * 0.5) / rr;
    if (q > 0.45) return y;
    if (q > -0.35) return b;
    return n;
}

// a: a field stone, strapped to the mast's top with two ropes
fn maulA(uu: f32, v: f32, c: Ctx) u8 {
    const cu: f32 = 18.5;
    const du = uu - cu;
    const ang = std.math.atan2(v, du);
    const rr = 5.2 + 0.6 * @sin(3 * ang + 0.7) + 0.35 * @cos(5 * ang);
    const d = @sqrt(du * du + v * v);
    if (d < rr) {
        if (@abs(@abs(v) - 1.8) < 0.55 and du < rr * 0.55) return if (d < rr - 1) s else o; // two rope straps from the mast
        if (fl(du) == -2 and fl(v) == (if (c.lit) @as(i32, 2) else -3)) return W;
        return stoneShade(du, v, c, rr);
    }
    if (uu > 12 and uu < 14.2 and @abs(v) < 1.5) return s; // the lashing round the mast
    return haft(uu, v, c, -6, 14);
}

// b: the stone squared off and bound in two iron mast hoops, rivets bright
fn maulB(uu: f32, v: f32, c: Ctx) u8 {
    const cu: f32 = 19.5;
    const du = uu - cu;
    const q = std.math.pow(f32, @abs(du) / 6.0, 6) + std.math.pow(f32, @abs(v) / 5.4, 6);
    if (q <= 1) {
        if (@abs(@abs(du) - 3.2) < 1.0) return if (@abs(v) < 0.6 or @abs(@abs(v) - 3.4) < 0.5) W else n;
        const lv = if (c.lit) v else -v;
        const sh = (lv - du * 0.5) / 5;
        return if (sh > 0.3) y else if (sh > -0.5) b else n;
    }
    if (uu > 12 and uu < 14.2 and @abs(v) < 1.5) return n; // the mast's iron cap
    return haft(uu, v, c, -6, 14.2);
}

// c: a millstone: a round field stone ground flat with its furrows, the mast through its eye,
// an iron rim with rivets
fn maulC(uu: f32, v: f32, c: Ctx) u8 {
    const cu: f32 = 20.5;
    const du = uu - cu;
    const d = @sqrt(du * du + v * v);
    const rr: f32 = 7.4;
    if (d < rr) {
        const ang = std.math.atan2(v, du);
        if (d > rr - 1) {
            const k = @mod(ang * 8 / std.math.pi, 2);
            return if (k < 0.35) W else n;
        }
        if (d < 1.4) return K; // the eye
        if (d < 2.2) return u_; // the mast's wedge in the eye
        const f = @mod(ang * 6 / (2 * std.math.pi) + d * 0.09, 1);
        if (f < 0.22 and d > 2.4) return b; // the furrows
        const lv = if (c.lit) v else -v;
        return if ((lv - du * 0.5) / rr < -0.4) b else y;
    }
    return haft(uu, v, c, -6, 13.2);
}

// ---------------------------------------------------------------- Well Chain
// a chain look: its links and the head at its end (u from the end along the last link)
const Chain = struct { len: f32, light: u8, dark: u8, ghost: u8 };

// a: the well's bucket hook, a plain iron J
fn hookA(uu: f32, v: f32, c: Ctx) u8 {
    _ = c;
    if (uu >= -0.5 and uu < 3 and @abs(v) < 0.6) return b;
    const d = @sqrt(sq(uu - 4) + sq(v - 1.6));
    if (d > 0.9 and d < 2.2 and (uu > 4 or v > 1.6)) {
        if (uu < 3.4 and v > 2.4) return W; // the point
        return if (v < 1.6) y else b;
    }
    return 0;
}

// b: the bucket's iron hoop hammered into a three pronged grapnel, rust bright at the points
fn hookB(uu: f32, v: f32, c: Ctx) u8 {
    _ = c;
    if (uu >= -0.5 and uu < 7.5 and @abs(v) < 0.6) return if (uu > 6.5) W else if (fl(uu) == 1) o else u_;
    // the arms: a crescent bent back from the crown like an anchor's, barbs bright
    const d = @sqrt(sq(uu - 3.2) + sq(v));
    if (d > 2.8 and d < 4.0 and uu > 3.2 - 0.3) {
        if (uu < 4.2 and @abs(v) > 2.6) return W;
        return if (uu > 6) o else u_;
    }
    return 0;
}

// c: an old world lifting magnet from a crane, its face lit sky where it pulls
fn hookC(uu: f32, v: f32, c: Ctx) u8 {
    // a red painted horseshoe of iron opening forward, its two poles bright and humming
    if (uu >= -0.5 and uu < 1.2 and @abs(v) < 0.7) return n;
    const cu: f32 = 4.2;
    const du = uu - cu;
    const lit_side = (v < 0) == c.lit;
    if (du < 0) {
        const d = @sqrt(du * du + v * v);
        if (d > 1.6 and d < 4.2) return if (lit_side) r else w;
        return 0;
    }
    const av = @abs(v);
    if (du < 4.5 and av > 1.6 and av < 4.2) {
        if (du > 2.6) return if (c.tick % 4 < 2) W else y; // the poles
        return if (lit_side) r else w;
    }
    return 0;
}

const chain_a: Chain = .{ .len = 21, .light = y, .dark = b, .ghost = b };
const chain_b: Chain = .{ .len = 21, .light = o, .dark = u_, .ghost = u_ };
const chain_c: Chain = .{ .len = 22, .light = W, .dark = b, .ghost = y };
const chain_today: Chain = .{ .len = 0, .light = 0, .dark = 0, .ghost = 0 };

// links from the hand along a curve: the far end lags behind the swing by lag degrees and
// the chain runs out to ext of its length; returns the end and its direction
fn chainPath(cn: Chain, pose: Pose, lag: f32, ext: f32, pts: *[128][2]f32) struct { n: usize, end: [2]f32, ang: f32 } {
    const total = cn.len * ext;
    var x = pose.hx + OX;
    var yy = pose.hy + OY;
    var k: usize = 0;
    var sx: f32 = 0;
    var ang = pose.ang;
    while (sx < total and k < 128) : (sx += 0.5) {
        const f = sx / @max(1, cn.len);
        ang = pose.ang - lag * f * f;
        x += @cos(rad(ang)) * 0.5;
        yy += @sin(rad(ang)) * 0.5;
        pts[k] = .{ x, yy };
        k += 1;
    }
    return .{ .n = k, .end = .{ x, yy }, .ang = ang };
}

fn paintLinks(tmp: *Layer, cn: Chain, pts: []const [2]f32, ghost: bool) void {
    // a link every 2.5 px, alternating a ring seen flat (2 px) and one seen edge on (1 px)
    var k: usize = 2;
    var link: u32 = 0;
    while (k < pts.len) : (k += 5) {
        const p0 = pts[k];
        const xi: i32 = @intFromFloat(@round(p0[0]));
        const yi: i32 = @intFromFloat(@round(p0[1]));
        if (ghost) {
            if (link % 2 == 0) tmp.set(xi, yi, cn.ghost);
        } else if (link % 2 == 0) {
            tmp.set(xi, yi, cn.light);
            const q = pts[@min(pts.len - 1, k + 2)];
            tmp.set(@intFromFloat(@round(q[0])), @intFromFloat(@round(q[1])), cn.dark);
        } else {
            tmp.set(xi, yi, cn.dark);
        }
        link += 1;
    }
}

fn drawChain(layer: *Layer, cn: Chain, head: WeaponFn, pose: Pose, lag: f32, ext: f32, tick: u32) [2]f32 {
    var pts: [128][2]f32 = undefined;
    const path = chainPath(cn, pose, lag, ext, &pts);
    var tmp: Layer = .{};
    paintLinks(&tmp, cn, pts[0..path.n], false);
    paintFn(&tmp, head, path.end[0], path.end[1], path.ang, pose.edge, tick);
    tmp.outline(K);
    layer.over(&tmp);
    return path.end;
}

fn drawChainGhost(layer: *Layer, cn: Chain, pose: Pose, lag: f32, ext: f32) void {
    var pts: [128][2]f32 = undefined;
    const path = chainPath(cn, pose, lag, ext, &pts);
    var tmp: Layer = .{};
    paintLinks(&tmp, cn, pts[0..path.n], true);
    layer.over(&tmp);
}

// ---------------------------------------------------------------- smears
// Reach a: a thin pale wool-white line, curling at its head like the crook
fn smearCrookA(t: f32, d: f32, len: f32, x: i32, yy: i32, er: f32) u8 {
    _ = er;
    var thick = 0.6 + 1.3 * std.math.pow(f32, t, 0.8);
    if (len < 3) thick += 1.4 * (1 - len / 3);
    if (d < -0.4 or d > thick) return 0;
    if (t < 0.3) return if (hash(x, yy) % 3 == 0) s else 0;
    return if (d < 0.7) W else s;
}

// Reach b: the same line ringing: the bell's peals as brass ripples along it
fn smearBell(t: f32, d: f32, len: f32, x: i32, yy: i32, er: f32) u8 {
    _ = x;
    _ = yy;
    _ = er;
    const thick = 0.7 + 1.6 * t;
    const ph = @mod(len, 6.5);
    if (ph < 1.1 and t > 0.25 and d > -2.2 and d < thick + 1.6) return if (ph < 0.55) s else o;
    if (d < -0.4 or d > thick) return 0;
    if (t < 0.25) return 0;
    return if (d < 0.7) W else s;
}

// Reach c: a broad steel band and the red ribbon whipping along its rim
fn smearRibbon(t: f32, d: f32, len: f32, x: i32, yy: i32, er: f32) u8 {
    _ = x;
    _ = yy;
    _ = er;
    const thick = 0.8 + 3.6 * std.math.pow(f32, t, 1.2);
    const wave = -1.8 + 1.3 * @sin(len * 0.55);
    if (t > 0.15 and @abs(d - wave) < 0.7) return if (d < wave) r else w;
    if (d < -0.4 or d > thick) return 0;
    if (d < 0.7) return W;
    if (d < 2.2) return y;
    return b;
}

// Shears a: one short steel sliver a blade
fn smearSnip(t: f32, d: f32, len: f32, x: i32, yy: i32, er: f32) u8 {
    _ = len;
    _ = x;
    _ = yy;
    _ = er;
    const thick = 0.8 + 2.6 * t;
    if (d < -0.3 or d > thick or t < 0.2) return 0;
    return if (d < 0.8) W else if (d < 2) y else b;
}

// Shears b: the sliver and fleece shed off its tail
fn smearFleece(t: f32, d: f32, len: f32, x: i32, yy: i32, er: f32) u8 {
    _ = len;
    _ = er;
    const thick = 0.6 + 2.0 * t;
    if (t < 0.55 and d > -3.5 and d < 1) {
        const hs = hash(@divFloor(x, 2), @divFloor(yy, 2));
        if (hs % 5 == 0) return if (hs % 2 == 0) W else s;
    }
    if (d < -0.3 or d > thick or t < 0.3) return 0;
    return if (d < 0.8) W else y;
}

// Shears c: a jaw: a bright crescent closing to a snap star at its head
fn smearJaw(t: f32, d: f32, len: f32, x: i32, yy: i32, er: f32) u8 {
    _ = er;
    if (t < 0.6 and d > -4 and d < 0.5) { // fleece shed off the tail, more than the needle's
        const hs = hash(@divFloor(x, 2), @divFloor(yy, 2));
        if (hs % 4 == 0) return if (hs % 2 == 0) W else s;
    }
    var thick = 0.7 + 2.8 * std.math.pow(f32, t, 1.4);
    if (len < 2.5) thick += 2.0;
    if (d < -0.5 or d > thick or t < 0.2) return 0;
    if (d < 0.9) return W;
    if (d < 2.0) return y;
    return b;
}

// Boulderhead a: a heavy short band shedding clods of earth
fn smearClod(t: f32, d: f32, len: f32, x: i32, yy: i32, er: f32) u8 {
    _ = len;
    _ = er;
    const thick = 2 + 6.5 * std.math.pow(f32, t, 1.1);
    if (d < -0.4 or d > thick) return 0;
    const hs = hash(@divFloor(x, 2), @divFloor(yy, 2));
    if (t < 0.45) return if (hs % 3 == 0) (if (hs % 2 == 0) u_ else w) else 0;
    if (d < 0.8) return s;
    if (d < 3.0) return if (hs % 5 == 0) w else o;
    if (d < 5.5) return if (hs % 4 == 0) w else u_;
    return w;
}

// Boulderhead b: the field stone's earth band made iron: a dark slab of weight, its rim
// struck bright with sparks where the hoops grind, rust lines where the hoops ran, its square
// tail run out into speed lines and still shedding the earth's clods
fn smearSlab(t: f32, d: f32, len: f32, x: i32, yy: i32, er: f32) u8 {
    _ = er;
    const thick: f32 = 9;
    if (d < -0.4 or d > thick) return 0;
    const hs = hash(@divFloor(x, 2), @divFloor(yy, 2));
    if (t < 0.5) {
        // the lines past the slab's square tail, the longest at the rim, clods between
        const row = @mod(d, 2.5);
        if (row > 1.0) return if (t < 0.35 and hs % 5 == 0) (if (hs % 2 == 0) u_ else w) else 0;
        if (t < 0.5 - 0.35 * (1 - d / thick)) return 0;
        return if (d < 1) W else if (d < 4) b else n;
    }
    if (d < 0.8) return if (@mod(len, 5) < 1.2) s else W; // sparks along the rim
    if (@abs(d - 2.8) < 0.6 or @abs(d - 6.4) < 0.6) return u_; // the hoops' rust lines
    if (d < 2.2) return y;
    if (d < 4.6) return b;
    return n;
}

// Boulderhead c: the millstone's turning: furrows streaking through a wide band, flour
// blowing out of its tail
fn smearMill(t: f32, d: f32, len: f32, x: i32, yy: i32, er: f32) u8 {
    _ = er;
    const thick = 2 + 9 * std.math.pow(f32, t, 0.9);
    if (t < 0.4 and d > -2.5 and d < thick + 1) {
        const hs = hash(@divFloor(x, 2), @divFloor(yy, 2));
        if (hs % 3 == 0) return if (hs % 2 == 0) W else s;
        return 0;
    }
    if (d < -0.4 or d > thick) return 0;
    if (d < 1) return n; // the iron rim
    if (@mod(len + d * 1.6, 4.5) < 1.1) return b; // the furrows streaking
    if (d < 4) return W;
    return s;
}

// Chain a: no band: the wet chain flings well water off its arc
fn smearDrops(t: f32, d: f32, len: f32, x: i32, yy: i32, er: f32) u8 {
    _ = len;
    _ = er;
    const thick = 0.6 + 2.6 * std.math.pow(f32, t, 1.2);
    // drops flung outward off the rim, and the tail breaking into drops
    if ((d > -4 and d < -0.5 and t > 0.3) or (t < 0.5 and d > -0.5 and d < thick)) {
        const hs = hash(x, @divFloor(yy, 2));
        if (hs % 7 == 0) return if (@mod(yy, 2) == 0) W else y;
        return 0;
    }
    if (d < -0.5 or d > thick) return 0;
    if (d < 0.8) return W;
    if (d < 2) return y;
    return b;
}

// Chain b: the grapnel cuts a rust crescent at full reach
fn smearRust(t: f32, d: f32, len: f32, x: i32, yy: i32, er: f32) u8 {
    _ = len;
    _ = er;
    const thick = 0.8 + 4.2 * std.math.pow(f32, t, 1.2);
    if (d < -0.4 or d > thick) return 0;
    if (t < 0.4) return if (hash(@divFloor(x, 2), @divFloor(yy, 2)) % 3 == 0) u_ else 0;
    if (d < 0.8) return W;
    if (d < 2.2) return o;
    if (d < 3.6) return u_;
    return w;
}

// Chain c: the magnet drags iron filings along its arc: a lit rim, then a thick band of
// filings in 2 px clumps (dark iron, steel, sky glints) that thins out to loose clumps at
// the tail, one dashed field line outside the rim
fn smearCrackle(t: f32, d: f32, len: f32, x: i32, yy: i32, er: f32) u8 {
    _ = er;
    if (t < 0.15) return 0;
    if (@abs(d + 2) < 0.55 and t > 0.4 and @mod(len, 6) < 3.5) return y; // the field line
    const thick = 1.5 + 4.5 * std.math.pow(f32, t, 1.1);
    if (d < -0.4 or d > thick) return 0;
    if (d < 1 and t > 0.35) return W;
    const hs = hash(@divFloor(x, 2), @divFloor(yy, 2));
    if (t < 0.45 and hs % 3 != 0) return 0; // loose clumps at the tail
    return switch (hs % 4) {
        0 => n,
        1, 2 => b,
        else => y,
    };
}

// ---------------------------------------------------------------- hits (particles at contact)
const Hit = enum { today, part, bell, horns, snip, cross, deep, clods, shock, flour, clank, rake, pull };

fn spiral(lay: *Layer, cx: i32, cy: i32, r0: f32, r1: f32, from: f32, sweep_: f32, c: u8) void {
    var a: f32 = 0;
    while (a <= @abs(sweep_)) : (a += 4) {
        const rr = r0 + (r1 - r0) * a / @abs(sweep_);
        const q = polar(cx, cy, rr, from + std.math.sign(sweep_) * a);
        lay.set(q[0], q[1], c);
    }
}

fn puff(lay: *Layer, x: i32, yy: i32, c0: u8, c1: u8) void {
    box(lay, x, yy, 2, 1, c0);
    box(lay, x, yy + 1, 2, 1, c1);
}

fn drawHit(lay: *Layer, h: Hit, k: u8, cx: i32, cy: i32) void {
    switch (h) {
        .today => if (k == 1) {
            seg(lay, cx - 1, cy, cx + 1, cy, W);
            seg(lay, cx, cy - 1, cx, cy + 1, W);
        },
        // the herd parted: two brackets thrown apart, dust kicked up
        .part => switch (k) {
            1 => {
                seg(lay, cx - 1, cy, cx + 1, cy, W);
                ring(lay, cx - 2, cy, 4, 120, 240, W);
                ring(lay, cx + 2, cy, 4, -60, 60, W);
            },
            2 => {
                ring(lay, cx - 5, cy, 4, 125, 235, s);
                ring(lay, cx + 5, cy, 4, -55, 55, s);
                puff(lay, cx - 2, cy + 4, s, u_);
                puff(lay, cx + 1, cy + 5, s, u_);
            },
            else => {
                ring(lay, cx - 8, cy, 4, 135, 225, s);
                ring(lay, cx + 8, cy, 4, -45, 45, s);
                box(lay, cx - 3, cy + 7, 2, 1, s);
            },
        },
        // the bell's ring rolling out from the contact
        .bell => switch (k) {
            1 => {
                ring(lay, cx, cy, 3, 0, 360, W);
                ring(lay, cx - 2, cy, 5, 120, 240, s);
                ring(lay, cx + 2, cy, 5, -60, 60, s);
            },
            2 => {
                ring(lay, cx, cy, 6, 0, 360, s);
                ring(lay, cx, cy, 3, 0, 360, y);
                ring(lay, cx - 6, cy, 4, 130, 230, W);
                ring(lay, cx + 6, cy, 4, -50, 50, W);
            },
            else => {
                ring(lay, cx, cy, 9, 0, 360, s);
                ring(lay, cx - 10, cy, 4, 140, 220, s);
                ring(lay, cx + 10, cy, 4, -40, 40, s);
            },
        },
        // a long white flash and two ram's horn curls thrown apart, red ribbon flecks
        .horns => switch (k) {
            1 => {
                ray(lay, cx, cy, 0, 8, 0, W);
                ray(lay, cx, cy, 0, 8, 180, W);
                ray(lay, cx, cy - 1, 0, 5, 0, y);
                spiral(lay, cx, cy - 3, 1, 4, 90, 300, W);
                spiral(lay, cx, cy + 3, 1, 4, -90, -300, W);
            },
            2 => {
                ray(lay, cx, cy, 3, 10, 0, y);
                ray(lay, cx, cy, 3, 10, 180, y);
                spiral(lay, cx, cy - 5, 1, 5, 90, 320, W);
                spiral(lay, cx, cy + 5, 1, 5, -90, -320, W);
                box(lay, cx + 6, cy - 6, 2, 1, r);
                box(lay, cx - 7, cy + 6, 2, 1, r);
            },
            else => {
                spiral(lay, cx, cy - 7, 2, 5, 90, 300, s);
                spiral(lay, cx, cy + 7, 2, 5, -90, -300, s);
                box(lay, cx + 9, cy - 8, 2, 1, r);
                box(lay, cx - 9, cy + 9, 2, 1, w);
            },
        },
        // a snip: two edges closing on the contact
        .snip => switch (k) {
            1 => {
                seg(lay, cx - 5, cy - 4, cx, cy, W);
                seg(lay, cx - 5, cy + 4, cx, cy, W);
            },
            2 => {
                seg(lay, cx - 6, cy - 1, cx + 2, cy, W);
                seg(lay, cx - 6, cy + 1, cx + 2, cy, y);
                box(lay, cx + 4, cy - 3, 1, 2, y);
            },
            else => {
                box(lay, cx + 6, cy - 4, 1, 2, b);
                box(lay, cx + 3, cy + 3, 1, 2, b);
            },
        },
        // an x cut, fleece tufts flying
        .cross => switch (k) {
            1 => {
                seg(lay, cx - 4, cy - 4, cx + 4, cy + 4, W);
                seg(lay, cx - 4, cy + 4, cx + 4, cy - 4, W);
                seg(lay, cx - 3, cy - 4, cx + 4, cy + 3, y);
            },
            2 => {
                seg(lay, cx - 5, cy - 5, cx + 5, cy + 5, y);
                seg(lay, cx - 5, cy + 5, cx + 5, cy - 5, y);
                puff(lay, cx + 5, cy - 7, W, s);
                puff(lay, cx - 7, cy - 4, W, s);
                puff(lay, cx + 6, cy + 4, W, s);
            },
            else => {
                puff(lay, cx + 7, cy - 6, W, s);
                puff(lay, cx - 9, cy - 1, W, s);
                puff(lay, cx + 8, cy + 7, s, s);
            },
        },
        // cut twice: one deep slash, then a second beside it, sparks between
        .deep => switch (k) {
            1 => {
                seg(lay, cx - 5, cy - 5, cx + 4, cy + 4, W);
                seg(lay, cx - 4, cy - 5, cx + 5, cy + 4, W);
                ray(lay, cx, cy, 6, 9, -45, y);
            },
            2 => {
                seg(lay, cx - 5, cy - 5, cx + 4, cy + 4, y);
                seg(lay, cx - 2, cy - 7, cx + 7, cy + 2, W);
                seg(lay, cx - 1, cy - 7, cx + 8, cy + 2, W);
                ray(lay, cx + 2, cy - 2, 7, 10, 45, W);
                ray(lay, cx + 2, cy - 2, 7, 10, -100, y);
                puff(lay, cx + 8, cy - 8, W, s);
                puff(lay, cx - 8, cy - 3, W, s);
            },
            else => {
                seg(lay, cx - 5, cy - 5, cx + 4, cy + 4, b);
                seg(lay, cx - 2, cy - 7, cx + 7, cy + 2, y);
                puff(lay, cx + 10, cy - 7, W, s);
                puff(lay, cx - 10, cy - 1, W, s);
                puff(lay, cx + 9, cy + 6, s, s);
            },
        },
        // earth: a crack in the ground and clods thrown up
        .clods => switch (k) {
            1 => {
                ring(lay, cx, cy, 3, 180, 360, W);
                seg(lay, cx - 5, cy + 3, cx + 5, cy + 3, n);
                puff(lay, cx - 3, cy - 4, u_, w);
                puff(lay, cx + 3, cy - 5, u_, w);
            },
            2 => {
                seg(lay, cx - 6, cy + 3, cx + 6, cy + 3, n);
                seg(lay, cx - 6, cy + 3, cx - 8, cy + 5, n);
                puff(lay, cx - 5, cy - 7, u_, w);
                puff(lay, cx + 5, cy - 8, u_, w);
                puff(lay, cx - 8, cy, s, o);
                puff(lay, cx + 7, cy, s, o);
            },
            else => {
                seg(lay, cx - 6, cy + 3, cx + 6, cy + 3, n);
                puff(lay, cx - 7, cy - 4, u_, w);
                puff(lay, cx + 7, cy - 4, u_, w);
                puff(lay, cx - 10, cy + 1, s, s);
                puff(lay, cx + 10, cy + 1, s, s);
            },
        },
        // a flattened shock ring on the ground, stone chips flying
        .shock => switch (k) {
            1 => {
                ellipse(lay, cx, cy + 2, 6, 3, W);
                for ([4]f32{ -150, -110, -70, -30 }) |a| ray(lay, cx, cy, 3, 7, a, W);
            },
            2 => {
                ellipse(lay, cx, cy + 2, 10, 4, y);
                ellipse(lay, cx, cy + 2, 6, 2, W);
                puff(lay, cx - 7, cy - 6, y, b);
                puff(lay, cx + 6, cy - 7, y, b);
                puff(lay, cx + 2, cy - 9, W, b);
            },
            else => {
                ellipse(lay, cx, cy + 2, 13, 5, b);
                puff(lay, cx - 10, cy - 7, y, b);
                puff(lay, cx + 9, cy - 9, y, b);
            },
        },
        // a millstone's blow: a white burst, the ground cracked in rays, flour blowing out
        .flour => switch (k) {
            1 => {
                box(lay, cx - 1, cy - 2, 3, 5, W); // a solid round white burst, no hole
                box(lay, cx - 2, cy - 1, 5, 3, W);
                ring(lay, cx, cy, 3, 0, 360, W);
                for ([6]f32{ 10, 60, 120, 170, 220, 320 }) |a| ray(lay, cx, cy, 5, 10, a, n);
            },
            2 => {
                for ([6]f32{ 10, 60, 120, 170, 220, 320 }) |a| ray(lay, cx, cy, 5, 11, a, n);
                for ([6]f32{ 35, 90, 145, 195, 270, 345 }) |a| {
                    const q = polar(cx, cy, 7, a);
                    puff(lay, q[0], q[1], W, s);
                    lay.set(q[0] + 2, q[1], W);
                }
            },
            else => {
                for ([6]f32{ 10, 60, 120, 170, 220, 320 }) |a| ray(lay, cx, cy, 7, 11, a, n);
                for ([6]f32{ 40, 95, 150, 200, 265, 340 }) |a| {
                    const q = polar(cx, cy, 10, a);
                    puff(lay, q[0], q[1], s, s);
                }
            },
        },
        // a clank of iron and a splash of well water
        .clank => switch (k) {
            1 => {
                for ([4]f32{ -45, 45, 135, 225 }) |a| ray(lay, cx, cy, 1, 4, a, W);
                box(lay, cx - 4, cy - 4, 1, 2, y);
                box(lay, cx + 4, cy - 5, 1, 2, y);
            },
            2 => {
                for ([4]f32{ -45, 45, 135, 225 }) |a| ray(lay, cx, cy, 4, 6, a, s);
                box(lay, cx - 6, cy - 7, 1, 2, y);
                box(lay, cx + 6, cy - 8, 1, 2, W);
                box(lay, cx + 1, cy - 9, 1, 2, y);
                box(lay, cx - 2, cy - 7, 1, 2, W);
            },
            else => {
                box(lay, cx - 8, cy - 5, 1, 2, y);
                box(lay, cx + 8, cy - 4, 1, 2, y);
                box(lay, cx + 1, cy - 6, 1, 2, b);
            },
        },
        // three claw rakes and rust flakes
        .rake => switch (k) {
            1 => for (0..3) |j| {
                const dj: i32 = @as(i32, @intCast(j)) * 3 - 3;
                seg(lay, cx - 4, cy - 3 + dj, cx + 4, cy + 2 + dj, W);
            },
            2 => {
                for (0..3) |j| {
                    const dj: i32 = @as(i32, @intCast(j)) * 3 - 3;
                    seg(lay, cx - 4, cy - 3 + dj, cx + 4, cy + 2 + dj, o);
                }
                puff(lay, cx + 7, cy - 4, o, u_);
                puff(lay, cx - 6, cy + 6, o, u_);
            },
            else => {
                for (0..3) |j| {
                    const dj: i32 = @as(i32, @intCast(j)) * 3 - 3;
                    seg(lay, cx - 3, cy - 2 + dj, cx + 3, cy + 1 + dj, u_);
                }
                puff(lay, cx + 9, cy - 2, u_, w);
            },
        },
        // the pull: field lines bending in to the magnet, loose bolts dragged toward the player
        .pull => switch (k) {
            1 => {
                for ([8]f32{ 0, 45, 90, 135, 180, 225, 270, 315 }) |a| ray(lay, cx, cy, 1, if (@mod(a, 90) == 0) 5 else 3, a, W);
                ring(lay, cx + 7, cy, 7, 135, 225, W);
                ring(lay, cx + 11, cy, 11, 145, 215, y);
                ring(lay, cx + 15, cy, 15, 152, 208, b);
                puff(lay, cx + 12, cy - 6, n, n);
                puff(lay, cx + 14, cy + 4, n, n);
                puff(lay, cx + 9, cy + 8, n, n);
            },
            2 => {
                ring(lay, cx + 5, cy, 5, 130, 230, W);
                ring(lay, cx + 8, cy, 8, 140, 220, W);
                ring(lay, cx + 12, cy, 12, 148, 212, y);
                puff(lay, cx + 7, cy - 4, b, n);
                puff(lay, cx + 9, cy + 3, b, n);
                puff(lay, cx + 6, cy + 6, b, n);
                zig(lay, cx + 3, cy - 8, 5, 1, W);
            },
            else => {
                ring(lay, cx + 3, cy, 4, 125, 235, W);
                ring(lay, cx + 6, cy, 7, 140, 220, y);
                puff(lay, cx + 2, cy - 2, y, b);
                puff(lay, cx + 3, cy + 2, y, b);
                puff(lay, cx + 2, cy + 4, y, b);
                lay.set(cx, cy, W);
            },
        },
    }
}

fn ellipse(lay: *Layer, cx: i32, cy: i32, rx: f32, ry: f32, c: u8) void {
    var a: f32 = 0;
    while (a < 360) : (a += 3) {
        const x = cx + @as(i32, @intFromFloat(@round(@cos(rad(a)) * rx)));
        const yy = cy + @as(i32, @intFromFloat(@round(@sin(rad(a)) * ry)));
        lay.set(x, yy, c);
    }
}

// ---------------------------------------------------------------- looks
const Class = enum { spear, shears, maul, chain };

const Look = struct {
    name: []const u8,
    class: Class,
    weapon: WeaponFn,
    chain: Chain = chain_today,
    smear: SmearFn,
    hit: Hit,
    today: bool = false,
    lead: f32 = 1, // how far the thrust band runs past the point
    band: f32 = 5, // the thrust band's height
    twin: bool = false, // a second blade in the off hand
};

const looks = [_]Look{
    .{ .name = "spear_today", .class = .spear, .weapon = todayRusty, .smear = smearToday, .hit = .today, .today = true },
    .{ .name = "spear_a", .class = .spear, .weapon = spearA, .smear = smearCrookA, .hit = .part, .band = 3, .lead = 4 },
    .{ .name = "spear_b", .class = .spear, .weapon = spearB, .smear = smearBell, .hit = .bell, .band = 4, .lead = 4 },
    .{ .name = "spear_c", .class = .spear, .weapon = spearC, .smear = smearRibbon, .hit = .horns, .band = 6, .lead = 6 },
    .{ .name = "shears_today", .class = .shears, .weapon = todayRusty, .smear = smearToday, .hit = .today, .today = true },
    .{ .name = "shears_a", .class = .shears, .weapon = shearsA, .smear = smearSnip, .hit = .snip, .band = 3, .twin = true },
    .{ .name = "shears_b", .class = .shears, .weapon = shearsB, .smear = smearFleece, .hit = .cross, .band = 3, .lead = 2, .twin = true },
    .{ .name = "shears_c", .class = .shears, .weapon = shearsC, .smear = smearJaw, .hit = .deep, .band = 4, .lead = 3, .twin = true },
    .{ .name = "maul_today", .class = .maul, .weapon = todayRusty, .smear = smearToday, .hit = .today, .today = true },
    .{ .name = "maul_a", .class = .maul, .weapon = maulA, .smear = smearClod, .hit = .clods, .band = 7 },
    .{ .name = "maul_b", .class = .maul, .weapon = maulB, .smear = smearSlab, .hit = .shock, .band = 8 },
    .{ .name = "maul_c", .class = .maul, .weapon = maulC, .smear = smearMill, .hit = .flour, .band = 9 },
    .{ .name = "chain_today", .class = .chain, .weapon = todayRusty, .smear = smearToday, .hit = .today, .today = true },
    .{ .name = "chain_a", .class = .chain, .weapon = hookA, .chain = chain_a, .smear = smearDrops, .hit = .clank, .band = 3 },
    .{ .name = "chain_b", .class = .chain, .weapon = hookB, .chain = chain_b, .smear = smearRust, .hit = .rake, .band = 3 },
    .{ .name = "chain_c", .class = .chain, .weapon = hookC, .chain = chain_c, .smear = smearCrackle, .hit = .pull, .band = 4 },
};

// ---------------------------------------------------------------- moves on the player's bodies
const Body = enum { chop, thrust, sweep, swing, stab, back };
const body_files = [_][]const u8{ "in/chop.txt", "in/thrust.txt", "in/sweep.txt", "in/swing.txt", "in/stab.txt", "in/back.txt" };
const Phase = struct { hx: f32, hy: f32, ang: f32, body: u8 };
const Kind = enum { arc, line };
const Move = struct {
    name: []const u8,
    body: Body,
    phases: [5]Phase,
    edge: f32,
    kind: Kind,
    cx: f32 = 0, // the arc smear's centre and tail angle
    cy: f32 = 0,
    tail: f32 = 0,
};

const chop: Move = .{ .name = "chop", .body = .chop, .edge = 1, .kind = .arc, .cx = 29, .cy = 33, .tail = -120, .phases = .{
    .{ .hx = 21, .hy = 27, .ang = -120, .body = 0 },
    .{ .hx = 29, .hy = 33, .ang = 12, .body = 1 },
    .{ .hx = 29, .hy = 33, .ang = 44, .body = 1 },
    .{ .hx = 27, .hy = 36, .ang = 76, .body = 2 },
    .{ .hx = 27, .hy = 33, .ang = -51, .body = 3 },
} };
const thrust: Move = .{ .name = "thrust", .body = .thrust, .edge = 1, .kind = .line, .phases = .{
    .{ .hx = 23, .hy = 33, .ang = 1, .body = 0 },
    .{ .hx = 30, .hy = 32, .ang = -1, .body = 1 },
    .{ .hx = 30, .hy = 32, .ang = -1, .body = 1 },
    .{ .hx = 27, .hy = 33, .ang = -1, .body = 2 },
    .{ .hx = 27, .hy = 33, .ang = -56, .body = 3 },
} };
const sweep: Move = .{ .name = "sweep", .body = .sweep, .edge = -1, .kind = .arc, .cx = 30, .cy = 0, .tail = 128, .phases = .{
    .{ .hx = 18, .hy = 33, .ang = 165, .body = 0 },
    .{ .hx = 31, .hy = 32, .ang = 8, .body = 1 },
    .{ .hx = 31, .hy = 32, .ang = 0, .body = 1 },
    .{ .hx = 31, .hy = 32, .ang = -30, .body = 2 },
    .{ .hx = 28, .hy = 33, .ang = 55, .body = 3 },
} };
const swing: Move = .{ .name = "swing", .body = .swing, .edge = 1, .kind = .arc, .cx = 29, .cy = 31, .tail = -140, .phases = .{
    .{ .hx = 24, .hy = 29, .ang = -140, .body = 0 },
    .{ .hx = 29, .hy = 31, .ang = -10, .body = 1 },
    .{ .hx = 29, .hy = 31, .ang = 30, .body = 1 },
    .{ .hx = 28, .hy = 33, .ang = 70, .body = 2 },
    .{ .hx = 27, .hy = 33, .ang = -40, .body = 3 },
} };
const backhand: Move = .{ .name = "back", .body = .back, .edge = -1, .kind = .arc, .cx = 27, .cy = 29, .tail = 132, .phases = .{
    .{ .hx = 29, .hy = 31, .ang = 132, .body = 0 },
    .{ .hx = 27, .hy = 29, .ang = -42, .body = 1 },
    .{ .hx = 27, .hy = 29, .ang = -69, .body = 1 },
    .{ .hx = 24, .hy = 28, .ang = -97, .body = 2 },
    .{ .hx = 27, .hy = 32, .ang = -68, .body = 3 },
} };
const stab: Move = .{ .name = "stab", .body = .stab, .edge = 1, .kind = .line, .phases = .{
    .{ .hx = 25, .hy = 32, .ang = -3, .body = 0 },
    .{ .hx = 34, .hy = 32, .ang = 0, .body = 1 },
    .{ .hx = 34, .hy = 32, .ang = 0, .body = 1 },
    .{ .hx = 31, .hy = 30, .ang = 0, .body = 2 },
    .{ .hx = 28, .hy = 32, .ang = 6, .body = 3 },
} };

// per class: the three tabs (a slash, a thrust, a heavy) named for the class's moves; the
// first is the phases tab's, the target one goes on the robot and into the world
const Tab = struct { tag: []const u8, move: Move };
const class_tabs = [4][3]Tab{
    .{ .{ .tag = "sweep", .move = sweep }, .{ .tag = "jab", .move = thrust }, .{ .tag = "thrust", .move = stab } },
    .{ .{ .tag = "cross", .move = swing }, .{ .tag = "stab", .move = stab }, .{ .tag = "flurry", .move = sweep } },
    .{ .{ .tag = "swing", .move = swing }, .{ .tag = "slam", .move = chop }, .{ .tag = "spin", .move = sweep } },
    .{ .{ .tag = "lash", .move = swing }, .{ .tag = "cast", .move = thrust }, .{ .tag = "whirl", .move = sweep } },
};
const class_target = [4]usize{ 2, 0, 1, 0 };

// a strip frame: phase, how much of the smear has eroded (1 none), hit frame (0 none)
const Step = struct { ph: u8, smear: f32 = 1, hit: u8 = 0 };
const timeline = [_]Step{
    .{ .ph = 0 },                          .{ .ph = 0 },
    .{ .ph = 0 },                          .{ .ph = 1, .smear = 0 },
    .{ .ph = 2, .smear = 0.45, .hit = 1 }, .{ .ph = 2, .smear = 0.8, .hit = 2 },
    .{ .ph = 3, .hit = 3 },                .{ .ph = 3 },
    .{ .ph = 4 },                          .{ .ph = 4 },
    .{ .ph = 4 },
};
const phase_steps = [_]Step{ .{ .ph = 0 }, .{ .ph = 1, .smear = 0 }, .{ .ph = 2, .smear = 0.45, .hit = 1 }, .{ .ph = 3, .hit = 3 }, .{ .ph = 4 } };

fn reachOf(look: Look) f32 {
    if (look.chain.len > 0) return look.chain.len + 6;
    var uu: f32 = 34;
    while (uu > 0) : (uu -= 0.25) {
        var v: f32 = -7;
        while (v < 7) : (v += 0.25) if (look.weapon(uu, v, .{ .lit = true, .tick = 0 }) != 0) return uu;
    }
    return 10;
}

// the chain's lag and run out per phase
const chain_lag = [5]f32{ 70, 55, 12, -30, 0 };
const chain_ext_arc = [5]f32{ 0.7, 1, 1, 1, 0.55 };
const chain_ext_line = [5]f32{ 0.35, 0.75, 1, 0.9, 0.5 };

fn frame(look: Look, mv: Move, bodies: []const Grid, st: Step, tick: u32, ground: u8, robot: ?Grid) Layer {
    var out: Layer = .{};
    for (0..CH) |yy| for (0..CW) |x| {
        out.px[yy][x] = ground;
    };
    const body = bodies[@backingInt(mv.body)];
    const fw: usize = if (mv.body == .back) 16 else 48;
    const ph = mv.phases[st.ph];
    const pose: Pose = .{ .hx = ph.hx, .hy = ph.hy, .ang = ph.ang, .edge = mv.edge };
    const len = reachOf(look);
    const sgn: f32 = if (mv.kind == .arc) std.math.sign(ph.ang - mv.tail) * (if (mv.tail > 100 and ph.ang < mv.tail) @as(f32, 1) else 1) else 0;
    var weapon: Layer = .{};
    var behind_l: Layer = .{};
    var tail: Layer = .{};
    var tip = [2]f32{ ph.hx + @cos(rad(ph.ang)) * len, ph.hy + @sin(rad(ph.ang)) * len };
    const is_chain = look.chain.len > 0;
    if (is_chain) {
        const motion: f32 = switch (mv.kind) {
            .arc => if (mv.edge > 0) 1 else -1,
            .line => 0.3,
        };
        var p2 = pose;
        if (st.ph == 4) p2.ang = ph.ang * 0.4 + 90 * 0.6; // it hangs
        const ext = if (mv.kind == .arc) chain_ext_arc[st.ph] else chain_ext_line[st.ph];
        const lag = chain_lag[st.ph] * motion;
        if (st.ph >= 1 and st.ph <= 2 and st.smear < 0.9) {
            // the chain where it was a moment ago: link ghosts showing the reach swept
            for ([2]f32{ 1, 2 }) |kk| {
                var gp = pose;
                if (mv.kind == .arc) {
                    gp.ang -= motion * 22 * kk;
                    drawChainGhost(&tail, look.chain, gp, lag + 15 * kk * motion, 1);
                } else {
                    drawChainGhost(&tail, look.chain, gp, lag, ext - 0.25 * kk);
                }
            }
        }
        const end = drawChain(&weapon, look.chain, look.weapon, p2, lag, ext, tick);
        tip = .{ end[0] - OX, end[1] - OY };
    } else {
        drawWeapon(&weapon, look.weapon, pose, tick, K);
        if (look.twin) {
            // the off hand's blade: behind the body, a beat behind the lead blade
            var p2 = pose;
            p2.hx -= 3;
            p2.hy -= 2;
            p2.ang += if (mv.kind == .arc) -mv.edge * 55 else -16;
            drawWeapon(&behind_l, look.weapon, p2, tick + 3, K);
        }
    }
    _ = sgn;
    if (st.smear < 1) {
        switch (mv.kind) {
            .arc => {
                const dx = tip[0] - mv.cx;
                const dy = tip[1] - mv.cy;
                const rr = @sqrt(dx * dx + dy * dy);
                const head = std.math.atan2(dy, dx) * 180 / std.math.pi;
                var hd = head;
                // keep the head on the far side of the tail the move travels
                if (mv.edge > 0 and hd < mv.tail) hd += 360;
                if (mv.edge < 0 and hd > mv.tail) hd -= 360;
                drawSmear(&tail, .{ .cx = mv.cx, .cy = mv.cy, .tail = mv.tail, .head = hd, .rr = if (look.twin) rr + 3 else rr }, look.smear, st.smear);
                if (look.twin) drawSmear(&tail, .{ .cx = mv.cx - 5, .cy = mv.cy + 1, .tail = mv.tail, .head = hd - mv.edge * 40, .rr = rr - 1 }, look.smear, @min(1, st.smear + 0.15));
            },
            .line => if (look.today) {
                const tipx = ph.hx + len;
                const from = tipx - (if (st.smear == 0) @as(f32, 14) else 7);
                var x = from;
                while (x < tipx - 3) : (x += 1) {
                    const xi: i32 = @intFromFloat(x + OX);
                    const yi: i32 = @intFromFloat(ph.hy + OY);
                    const t = (x - from) / (tipx - 3 - from);
                    tail.set(xi, yi - 3, if (t > 0.3) y else 0);
                    tail.set(xi, yi + 3, if (t > 0.5) b else 0);
                }
            } else {
                const lanes: []const f32 = if (look.twin) &.{ 0, 3 } else &.{0};
                for (lanes) |off| {
                    const from = @max(ph.hx + 3, tip[0] - 13) - off * 2; // the head and past the point, never along the haft
                    const to = tip[0] + look.lead - off * 2;
                    const half = look.band / 2;
                    var tmp: Layer = .{};
                    for (0..CH) |yy| for (0..CW) |x| {
                        const ax = @as(f32, @floatFromInt(x)) - OX;
                        const cy = @as(f32, @floatFromInt(yy)) - OY - (tip[1] + off);
                        if (ax < from or ax > to) continue;
                        var t = (ax - from) / (to - from);
                        t = @min(1, t * 1.15);
                        if (t < st.smear) continue;
                        const c = look.smear(t, cy + half, to - ax, @intCast(x), @intCast(yy), st.smear);
                        if (c != 0) tmp.px[yy][x] = c;
                    };
                    tmp.despeck();
                    undark(&tmp);
                    tail.over(&tmp);
                }
            },
        }
    }
    const behind = st.ph == 0;
    // the off hand's blade crosses in front only while it strikes (its own frames come later)
    const off_front = st.ph == 1;
    if (robot) |rb| {
        const hp = hitPoint(mv, tip, len);
        out.stamp(rb, 0, rb.w, @as(i32, @intFromFloat(hp[0])) + OX - 4, OY + 6);
    }
    if (behind) out.over(&weapon);
    if (!off_front) out.over(&behind_l);
    out.stamp(body, @as(usize, ph.body) * fw, fw, OX + @as(i32, @intCast((48 - fw) / 2)), OY + 8);
    if (off_front) out.over(&behind_l);
    out.over(&tail);
    if (!behind) out.over(&weapon);
    // a weapon's outline px boxed in by the smear or body is a speck: it takes a neighbour
    for (1..CH - 1) |yy| for (1..CW - 1) |x| {
        if (out.px[yy][x] != K or (weapon.px[yy][x] != K and behind_l.px[yy][x] != K)) continue;
        const nb = [4]u8{ out.px[yy - 1][x], out.px[yy + 1][x], out.px[yy][x - 1], out.px[yy][x + 1] };
        var inks: u8 = 0;
        var grounds: u8 = 0;
        var keep: u8 = 0;
        for (nb) |c| {
            if (c == K) inks += 1 else if (c == ground) grounds += 1 else keep = c;
        }
        if (inks == 0 and grounds <= 1) out.px[yy][x] = keep;
    };
    if (st.hit > 0) {
        const hp = hitPoint(mv, contactTip(look, mv, len), len);
        var fx: Layer = .{};
        drawHit(&fx, look.hit, st.hit, @intFromFloat(hp[0] + OX), @intFromFloat(hp[1] + OY));
        if (look.twin and st.hit < 3) drawHit(&fx, look.hit, st.hit + 1, @intFromFloat(hp[0] + OX - 3), @intFromFloat(hp[1] + OY + 4));
        out.over(&fx);
    }
    // a lone dark px (px kinks counts ink, wine, navy, red as ink) with no ground and no other
    // dark px around it reads as a speck: it takes its right neighbour's colour
    const dark = struct {
        fn is(c: u8) bool {
            return c == K or c == w or c == n or c == r;
        }
    };
    var fixed = out;
    for (1..CH - 1) |yy| for (1..CW - 1) |x| {
        if (!dark.is(out.px[yy][x])) continue;
        var alone = true;
        for ([3]usize{ yy - 1, yy, yy + 1 }) |ny| for ([3]usize{ x - 1, x, x + 1 }) |nx| {
            if (nx == x and ny == yy) continue;
            const c = out.px[ny][nx];
            if (c == ground or dark.is(c)) alone = false;
        };
        if (alone) fixed.px[yy][x] = out.px[yy][x + 1];
    };
    return fixed;
}

// the tip at the contact phase (the hit stays where it landed)
fn contactTip(look: Look, mv: Move, len: f32) [2]f32 {
    const ph = mv.phases[2];
    if (look.chain.len > 0) {
        var pts: [128][2]f32 = undefined;
        const motion: f32 = switch (mv.kind) {
            .arc => if (mv.edge > 0) 1 else -1,
            .line => 0.3,
        };
        const path = chainPath(look.chain, .{ .hx = ph.hx, .hy = ph.hy, .ang = ph.ang, .edge = mv.edge }, chain_lag[2] * motion, 1, &pts);
        return .{ path.end[0] - OX + @cos(rad(path.ang)) * 5, path.end[1] - OY + @sin(rad(path.ang)) * 5 };
    }
    return .{ ph.hx + @cos(rad(ph.ang)) * len, ph.hy + @sin(rad(ph.ang)) * len };
}

fn hitPoint(mv: Move, tip: [2]f32, len: f32) [2]f32 {
    _ = len;
    const a = rad(mv.phases[2].ang);
    return .{ tip[0] + @cos(a) * 3, tip[1] + @sin(a) * 3 };
}

fn writeGrid(gpa: std.mem.Allocator, io: std.Io, path: []const u8, frames: []const Layer, x0: usize, y0: usize, ww: usize, hh: usize) !void {
    var buf: std.ArrayList(u8) = .empty;
    for (y0..y0 + hh) |yy| {
        for (frames) |*f| for (x0..x0 + ww) |x| try buf.append(gpa, glyphs[f.px[yy][x]]);
        try buf.append(gpa, '\n');
    }
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = path, .data = buf.items });
}

// the page crop (frame px): set from the measured extents of every look
const KX = 20;
const KY = 27;
const KW = 92;
const KH = 68;

// a patch of the game: a tree, flowers, a robot further back, the player striking a near one
const SW = 208;
const SH = 120;
const World = struct { tree: Grid, flowers: Grid, robot: Grid };
fn writeWorld(gpa: std.mem.Allocator, io: std.Io, path: []const u8, frames: []const Layer, wd: World) !void {
    const nf = frames.len;
    const px = try gpa.alloc(u8, SW * SH * nf);
    for (frames, 0..) |*f, k| {
        const at = struct {
            fn put(buf: []u8, kk: usize, nff: usize, x: i32, yy: i32, c: u8) void {
                if (x < 0 or yy < 0 or x >= SW or yy >= SH or c == 0) return;
                buf[@as(usize, @intCast(yy)) * SW * nff + kk * SW + @as(usize, @intCast(x))] = c;
            }
        };
        for (0..SH) |yy| for (0..SW) |x| {
            px[yy * SW * nf + k * SW + x] = l;
        };
        for (0..wd.tree.h) |yy| for (0..32) |x| at.put(px, k, nf, @as(i32, @intCast(x)) + 2, @as(i32, @intCast(yy)) - 4, wd.tree.at(x + 32, yy));
        for (0..wd.flowers.h) |yy| for (0..wd.flowers.w) |x| {
            at.put(px, k, nf, @as(i32, @intCast(x)) + 4, @as(i32, @intCast(yy)) + 102, wd.flowers.at(x, yy));
            at.put(px, k, nf, @as(i32, @intCast(x)) + 120, @as(i32, @intCast(yy)) + 104, wd.flowers.at(x, yy));
        };
        for (0..wd.robot.h) |yy| for (0..wd.robot.w) |x| at.put(px, k, nf, @as(i32, @intCast(x)) + 172, @as(i32, @intCast(yy)) + 4, wd.robot.at(x, yy));
        for (0..CH) |yy| for (0..CW) |x| {
            const c = f.px[yy][x];
            if (c == l) continue;
            at.put(px, k, nf, @as(i32, @intCast(x)) + 34, @as(i32, @intCast(yy)) + 8, c);
        };
    }
    var buf: std.ArrayList(u8) = .empty;
    for (0..SH) |yy| {
        for (0..SW * nf) |x| try buf.append(gpa, glyphs[px[yy * SW * nf + x]]);
        try buf.append(gpa, '\n');
    }
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = path, .data = buf.items });
}

// the px a look paints outside the 48 px cell over its class's moves: left, right, up, down
fn reach(look: Look, bodies: []const Grid, ground: u8, fx: bool, bbox: *[4]i32) [4]i32 {
    var m = [4]i32{ 0, 0, 0, 0 };
    for (class_tabs[@backingInt(look.class)]) |tb| for (timeline, 0..) |st, k| {
        const f = frame(look, tb.move, bodies, if (fx) st else .{ .ph = st.ph, .smear = st.smear }, @intCast(k), ground, null);
        for (0..CH) |yy| for (0..CW) |x| {
            if (f.px[yy][x] == ground) continue;
            const xi: i32 = @as(i32, @intCast(x)) - OX;
            const yi: i32 = @as(i32, @intCast(yy)) - OY;
            m[0] = @max(m[0], -xi);
            m[1] = @max(m[1], xi - 47);
            m[2] = @max(m[2], -yi);
            m[3] = @max(m[3], yi - 47);
            bbox[0] = @min(bbox[0], @as(i32, @intCast(x)));
            bbox[1] = @min(bbox[1], @as(i32, @intCast(yy)));
            bbox[2] = @max(bbox[2], @as(i32, @intCast(x)));
            bbox[3] = @max(bbox[3], @as(i32, @intCast(yy)));
        };
    };
    return m;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();
    const io = init.io;
    const dir = std.Io.Dir.cwd();
    var bodies: [body_files.len]Grid = undefined;
    for (body_files, 0..) |bf, k| bodies[k] = try parse(gpa, try dir.readFileAlloc(io, bf, gpa, .unlimited));
    const robot = try parse(gpa, try dir.readFileAlloc(io, "in/robot.txt", gpa, .unlimited));
    const world: World = .{ .tree = try parse(gpa, try dir.readFileAlloc(io, "in/trees.txt", gpa, .unlimited)), .flowers = try parse(gpa, try dir.readFileAlloc(io, "in/flowers.txt", gpa, .unlimited)), .robot = robot };
    const ground: u8 = l;
    var obuf: [512]u8 = undefined;
    var ow = std.Io.File.stdout().writer(io, &obuf);
    const out = &ow.interface;
    var bbox = [4]i32{ CW, CH, 0, 0 };
    for (looks) |look| {
        const tabs = class_tabs[@backingInt(look.class)];
        var frames: [timeline.len]Layer = undefined;
        for (tabs) |tb| {
            for (timeline, 0..) |st, k| frames[k] = frame(look, tb.move, &bodies, st, @intCast(k), ground, null);
            try writeGrid(gpa, io, try std.fmt.allocPrint(gpa, "c/{s}_{s}.txt", .{ look.name, tb.tag }), &frames, KX, KY, KW, KH);
            // the old three's page window (cell -8..72, -2..64) for the set step
            try writeGrid(gpa, io, try std.fmt.allocPrint(gpa, "c/{s}_{s}_set.txt", .{ look.name, tb.tag }), &frames, OX - 8, OY - 2, 80, 66);
        }
        const t0 = tabs[0];
        var ph: [phase_steps.len]Layer = undefined;
        for (phase_steps, 0..) |st, k| ph[k] = frame(look, t0.move, &bodies, st, @intCast(k), ground, null);
        try writeGrid(gpa, io, try std.fmt.allocPrint(gpa, "c/{s}_phases.txt", .{look.name}), &ph, KX, KY, KW, KH);
        const tt = tabs[class_target[@backingInt(look.class)]];
        for (timeline, 0..) |st, k| frames[k] = frame(look, tt.move, &bodies, st, @intCast(k), ground, robot);
        try writeGrid(gpa, io, try std.fmt.allocPrint(gpa, "c/{s}_target.txt", .{look.name}), &frames, KX, KY, KW, KH);
        try writeWorld(gpa, io, try std.fmt.allocPrint(gpa, "c/{s}_world.txt", .{look.name}), &frames, world);
        const m = reach(look, &bodies, ground, false, &bbox);
        const m2 = reach(look, &bodies, ground, true, &bbox);
        try out.print("{s} weapon+smear past the 48 cell: left {d} right {d} up {d} down {d}; with hit: left {d} right {d} up {d} down {d}\n", .{ look.name, m[0], m[1], m[2], m[3], m2[0], m2[1], m2[2], m2[3] });
    }
    try out.print("bbox frame px x {d}..{d} y {d}..{d}\n", .{ bbox[0], bbox[2], bbox[1], bbox[3] });
    try out.flush();
}
