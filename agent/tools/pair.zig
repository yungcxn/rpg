// px pair and px diff: the judge's pictures and the change guard (playbooks/art.txt).
// pair: strips (frames of cw x ch left to right, rows wrap) of one or two sides become one
// png the critic reads: per tab the key frames (a frame where any side changes) at game size
// (2x), at zoom, and with a base a diff row (unchanged pixels dimmed, changed ones in full
// color). A gold bar marks the approved base, a blue one the candidate. Sized for the
// critic's eyes: at most 1560 px wide and ~1.15 mpx, the zoom picked as large as fits, key
// frames dropped before the zoom goes under 2.
// diff: which pixels a candidate changed against its base, per frame, inside and outside
// the rectangles the brief named.
const std = @import("std");
const png = @import("png");

pub const Strip = struct {
    img: png.Rgba,
    cw: u32,
    ch: u32,

    pub fn frames(s: Strip) u32 {
        return (s.img.w / s.cw) * (s.img.h / s.ch);
    }

    pub fn px(s: Strip, k: u32, x: u32, y: u32) [4]u8 {
        const per_row = s.img.w / s.cw;
        return s.img.at((k % per_row) * s.cw + x, (k / per_row) * s.ch + y).*;
    }

    fn same(a: Strip, ka: u32, b: Strip, kb: u32) bool {
        for (0..a.ch) |y| for (0..a.cw) |x| {
            const xx: u32 = @intCast(x);
            const yy: u32 = @intCast(y);
            if (!std.mem.eql(u8, &a.px(ka, xx, yy), &b.px(kb, xx, yy))) return false;
        };
        return true;
    }
};

/// One tab: one strip per side (1 or 2), the same cell on both.
pub const Tab = []const Strip;
pub const Base = enum { none, left, right };

const max_w = 1560;
const max_px = 1_150_000;
const max_keys = 8;
// below this zoom key frames drop (to 2) first: particles and 1 px parts vanish at 1x
const min_zoom = 2;
const gap = 12;
const bar = 6;
const game_scale = 2;
const bg = [4]u8{ 40, 40, 46, 255 };
const gold = [4]u8{ 232, 184, 40, 255 };
const blue = [4]u8{ 60, 140, 230, 255 };
const gray = [4]u8{ 150, 150, 150, 255 };

/// The frames worth showing: the first and every one where a side changes, at most max_keys
/// (evenly sampled when more).
pub fn keys(gpa: std.mem.Allocator, tab: Tab) ![]u32 {
    return sample(gpa, try changed(gpa, tab), max_keys);
}

fn sample(gpa: std.mem.Allocator, list: []u32, cap: u32) ![]u32 {
    if (list.len <= cap) return list;
    const out = try gpa.alloc(u32, cap);
    for (out, 0..) |*o, i| o.* = list[i * (list.len - 1) / (cap - 1)];
    return out;
}

fn changed(gpa: std.mem.Allocator, tab: Tab) ![]u32 {
    var n: u32 = std.math.maxInt(u32);
    for (tab) |s| n = @min(n, s.frames());
    var list: std.ArrayList(u32) = .empty;
    for (0..n) |i| {
        const k: u32 = @intCast(i);
        var moved = k == 0;
        for (tab) |s| moved = moved or !s.same(k, s, k - 1);
        if (moved) try list.append(gpa, k);
    }
    return list.items;
}

const Block = struct { cols: u32, rows: u32, w: u32, h: u32 };

fn block(n: u32, cw: u32, ch: u32, scale: u32, sides: u32) Block {
    const avail = (max_w - (sides - 1) * gap) / sides;
    const cols = std.math.clamp(avail / (cw * scale), 1, n);
    const rows = (n + cols - 1) / cols;
    return .{ .cols = cols, .rows = rows, .w = cols * cw * scale, .h = rows * ch * scale };
}

// a tab: the bar, then each row (game size from zoom 4 up, zoom, diff) followed by a gap
const Rows = struct {
    zoom: Block,
    game: ?Block,
    diff: bool,

    fn of(t: Tab, n: u32, zoom: u32, diff: bool) Rows {
        const sides: u32 = @intCast(t.len);
        return .{
            .zoom = block(n, t[0].cw, t[0].ch, zoom, sides),
            .game = if (zoom >= 4) block(n, t[0].cw, t[0].ch, game_scale, sides) else null,
            .diff = diff,
        };
    }

    fn height(r: Rows) u32 {
        const game = if (r.game) |g| g.h + gap else 0;
        return bar + gap + game + (r.zoom.h + gap) * @as(u32, if (r.diff) 2 else 1);
    }

    fn pane(r: Rows) u32 {
        return @max(r.zoom.w, if (r.game) |g| g.w else 0);
    }
};

const Plan = struct { zoom: u32, cap: u32, w: u32, h: u32 };

// the largest zoom that fits with the most key frames per tab, at least min_zoom unless
// even two keys a tab do not fit
fn plan(tabs: []const Tab, key_counts: []const u32, diff: bool) Plan {
    const sides: u32 = @intCast(tabs[0].len);
    var cap: u32 = max_keys;
    while (true) : (cap -= 1) {
        const floor: u32 = if (cap == 2) 1 else min_zoom;
        var zoom: u32 = 8;
        while (zoom >= floor) : (zoom -= 1) {
            var w: u32 = 0;
            var h: u32 = 0;
            for (tabs, key_counts) |t, n| {
                const r: Rows = .of(t, @min(n, cap), zoom, diff);
                h += r.height();
                w = @max(w, r.pane() * sides + (sides - 1) * gap);
            }
            const fits = w <= max_w and w * h <= max_px;
            if (zoom == 1 or fits) return .{ .zoom = zoom, .cap = cap, .w = w, .h = h };
        }
    }
}

const Canvas = struct {
    img: png.Rgba,

    fn fill(c: Canvas, x0: u32, y0: u32, w: u32, h: u32, v: [4]u8) void {
        for (y0..@min(y0 + h, c.img.h)) |y| for (x0..@min(x0 + w, c.img.w)) |x| {
            c.img.at(x, y).* = v;
        };
    }

    // the key frames of one side in a block's layout; other: the side a diff compares with
    fn frames(c: Canvas, s: Strip, ks: []const u32, b: Block, at: [2]u32, other: ?Strip) void {
        const scale = b.w / (b.cols * s.cw);
        for (ks, 0..) |k, i| {
            const fx = at[0] + @as(u32, @intCast(i)) % b.cols * s.cw * scale;
            const fy = at[1] + @as(u32, @intCast(i)) / b.cols * s.ch * scale;
            for (0..s.ch) |y| for (0..s.cw) |x| {
                const xx: u32 = @intCast(x);
                const yy: u32 = @intCast(y);
                var v = s.px(k, xx, yy);
                if (other) |o| if (std.mem.eql(u8, &v, &o.px(k, xx, yy))) {
                    v = dim(v);
                };
                c.fill(fx + xx * scale, fy + yy * scale, scale, scale, v);
            };
        }
    }
};

fn dim(v: [4]u8) [4]u8 {
    var o = v;
    for (o[0..3]) |*ch| ch.* = @intCast(@as(u16, ch.*) / 3 + 40);
    return o;
}

/// One picture of all tabs: per tab a bar (gold over the base, blue over a candidate, gray
/// with no base), the game size row, the zoom row, the diff row when a base is named.
pub fn pair(gpa: std.mem.Allocator, tabs: []const Tab, base: Base) !png.Rgba {
    const counts = try gpa.alloc(u32, tabs.len);
    const key_lists = try gpa.alloc([]u32, tabs.len);
    for (tabs, counts, key_lists) |t, *n, *k| {
        if (t.len == 0 or t.len > 2) return error.Sides;
        if (t.len != tabs[0].len) return error.Sides;
        for (t) |s| if (s.cw != t[0].cw or s.ch != t[0].ch or s.frames() == 0)
            return error.Cell;
        k.* = try keys(gpa, t);
        n.* = @intCast(k.len);
    }
    const diff = base != .none and tabs[0].len == 2;
    const p = plan(tabs, counts, diff);
    for (key_lists, counts) |*k, *n| {
        k.* = try sample(gpa, k.*, p.cap);
        n.* = @intCast(k.len);
    }
    const img: png.Rgba = .{ .w = p.w, .h = p.h, .px = try gpa.alloc(u8, p.w * p.h * 4) };
    const c: Canvas = .{ .img = img };
    c.fill(0, 0, img.w, img.h, bg);
    var y: u32 = 0;
    for (tabs, key_lists, counts) |t, ks, n| {
        const r: Rows = .of(t, n, p.zoom, diff);
        for (t, 0..) |s, i| {
            const x = @as(u32, @intCast(i)) * (r.pane() + gap);
            const is_base = (base == .left and i == 0) or (base == .right and i == 1);
            const mark = if (base == .none) gray else if (is_base) gold else blue;
            c.fill(x, y, r.pane(), bar, mark);
            var yy = y + bar + gap;
            if (r.game) |g| {
                c.frames(s, ks, g, .{ x, yy }, null);
                yy += g.h + gap;
            }
            c.frames(s, ks, r.zoom, .{ x, yy }, null);
            yy += r.zoom.h + gap;
            if (diff) c.frames(s, ks, r.zoom, .{ x, yy }, t[1 - i]);
        }
        y += r.height();
    }
    return img;
}

pub const Rect = struct { x: u32, y: u32, w: u32, h: u32 };

pub const Change = struct { changed: u32 = 0, outside: u32 = 0, box: ?Rect = null };

/// Per frame: the pixels that differ from the base, those outside every allowed rect, and
/// the box around all changes.
pub fn changes(gpa: std.mem.Allocator, base: Strip, cand: Strip, allow: []const Rect) ![]Change {
    if (base.cw != cand.cw or base.ch != cand.ch) return error.Cell;
    const out = try gpa.alloc(Change, @min(base.frames(), cand.frames()));
    for (out, 0..) |*c, i| {
        c.* = .{};
        var x0: u32 = base.cw;
        var y0: u32 = base.ch;
        var x1: u32 = 0;
        var y1: u32 = 0;
        const k: u32 = @intCast(i);
        for (0..base.ch) |yi| for (0..base.cw) |xi| {
            const x: u32 = @intCast(xi);
            const y: u32 = @intCast(yi);
            if (std.mem.eql(u8, &base.px(k, x, y), &cand.px(k, x, y))) continue;
            c.changed += 1;
            var inside = false;
            for (allow) |r| inside = inside or
                (x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h);
            if (!inside) c.outside += 1;
            x0 = @min(x0, x);
            y0 = @min(y0, y);
            x1 = @max(x1, x);
            y1 = @max(y1, y);
        };
        if (c.changed > 0) c.box = .{ .x = x0, .y = y0, .w = x1 - x0 + 1, .h = y1 - y0 + 1 };
    }
    return out;
}

fn load(io: std.Io, gpa: std.mem.Allocator, path: []const u8, cell: []const u8) !Strip {
    const x = std.mem.indexOfScalar(u8, cell, 'x') orelse return error.Cell;
    const bytes = try std.Io.Dir.cwd().readFileAlloc(io, path, gpa, .unlimited);
    const img = png.decode(gpa, bytes) catch |e| {
        std.log.err("{s}: {s}", .{ path, @errorName(e) });
        return e;
    };
    const cw = try std.fmt.parseInt(u32, cell[0..x], 10);
    const ch = try std.fmt.parseInt(u32, cell[x + 1 ..], 10);
    if (cw == 0 or ch == 0 or img.w < cw or img.h < ch) return error.Cell;
    return .{ .img = img, .cw = cw, .ch = ch };
}

/// px pair <list>: one picture per line `<out.png> <left|right|none> <tab>...`, a tab
/// `<cw>x<ch>:<left.png>[+<right.png>]` (the base side named second).
pub fn runPair(io: std.Io, gpa: std.mem.Allocator, out: *std.Io.Writer, list: []const u8) !void {
    const text = try std.Io.Dir.cwd().readFileAlloc(io, list, gpa, .unlimited);
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var it = std.mem.tokenizeScalar(u8, line, ' ');
        const path = it.next() orelse continue;
        const base = std.meta.stringToEnum(Base, it.next() orelse return error.Line) orelse
            return error.Line;
        var tabs: std.ArrayList(Tab) = .empty;
        while (it.next()) |t| {
            const colon = std.mem.indexOfScalar(u8, t, ':') orelse return error.Line;
            var sides: std.ArrayList(Strip) = .empty;
            var files = std.mem.tokenizeScalar(u8, t[colon + 1 ..], '+');
            while (files.next()) |f| try sides.append(gpa, try load(io, gpa, f, t[0..colon]));
            try tabs.append(gpa, sides.items);
        }
        if (tabs.items.len == 0) return error.Line;
        const img = try pair(gpa, tabs.items, base);
        try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = path, .data = try png.encode(gpa, img) });
        try out.print("wrote {s} {d}x{d}\n", .{ path, img.w, img.h });
    }
}

/// px diff <base.png> <cand.png> <cw>x<ch> [x,y,w,h ...]: per frame the changed pixels and
/// those outside the allowed rects; false when any change lies outside.
pub fn runDiff(
    io: std.Io,
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    a: []const []const u8,
) !bool {
    if (a.len < 3) return error.Usage;
    const base = try load(io, gpa, a[0], a[2]);
    const cand = try load(io, gpa, a[1], a[2]);
    var allow: std.ArrayList(Rect) = .empty;
    for (a[3..]) |r| {
        var it = std.mem.tokenizeScalar(u8, r, ',');
        var v: [4]u32 = undefined;
        for (&v) |*n| n.* = try std.fmt.parseInt(u32, it.next() orelse return error.Usage, 10);
        try allow.append(gpa, .{ .x = v[0], .y = v[1], .w = v[2], .h = v[3] });
    }
    const cs = try changes(gpa, base, cand, allow.items);
    var total: u32 = 0;
    var outside: u32 = 0;
    for (cs, 0..) |c, k| {
        total += c.changed;
        outside += c.outside;
        if (c.box) |b| try out.print(
            "frame {d}: {d} px changed, {d} outside, box {d},{d} {d}x{d}\n",
            .{ k, c.changed, c.outside, b.x, b.y, b.w, b.h },
        ) else try out.print("frame {d}: same\n", .{k});
    }
    const area = base.cw * base.ch * @as(u32, @intCast(cs.len));
    try out.print("changed {d} px ({d}% of the cells), outside the named parts {d}\n", .{
        total, total * 100 / @max(area, 1), outside,
    });
    return outside == 0;
}

fn testStrip(gpa: std.mem.Allocator, frames: []const []const u8, cw: u32, ch: u32) !Strip {
    const w: u32 = cw * @as(u32, @intCast(frames.len));
    const img: png.Rgba = .{ .w = w, .h = ch, .px = try gpa.alloc(u8, w * ch * 4) };
    for (frames, 0..) |f, k| for (0..ch) |y| for (0..cw) |x| {
        const v = f[y * cw + x];
        img.at(k * cw + x, y).* = .{ v, v, v, 255 };
    };
    return .{ .img = img, .cw = cw, .ch = ch };
}

test "keys: held frames drop, a change on either side keeps the frame" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const a = try testStrip(gpa, &.{ &.{ 1, 1 }, &.{ 1, 1 }, &.{ 2, 1 }, &.{ 2, 1 } }, 2, 1);
    const b = try testStrip(gpa, &.{ &.{ 1, 1 }, &.{ 1, 3 }, &.{ 1, 3 }, &.{ 1, 3 } }, 2, 1);
    try std.testing.expectEqualSlices(u32, &.{ 0, 2 }, try keys(gpa, &.{a}));
    try std.testing.expectEqualSlices(u32, &.{ 0, 1, 2 }, try keys(gpa, &.{ a, b }));
}

test "pair: base bar gold, diff row dims what stayed, fits the critic's size" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const a = try testStrip(gpa, &.{&.{ 10, 10, 10, 10 }}, 2, 2);
    const b = try testStrip(gpa, &.{&.{ 10, 200, 10, 10 }}, 2, 2);
    const img = try pair(gpa, &.{&.{ a, b }}, .right);
    try std.testing.expect(img.w <= max_w and img.w * img.h <= max_px);
    // a wide cell (a ui window) drops its zoom until both sides fit the width
    const wide_px: [300]u8 = @splat(0);
    const wide = try testStrip(gpa, &.{&wide_px}, 300, 1);
    try std.testing.expect((try pair(gpa, &.{&.{ wide, wide }}, .none)).w <= max_w);
    // a big cell with many frames keeps zoom 2 and drops key frames
    const big_px: [96 * 96]u8 = @splat(0);
    var big_frames: [8][]const u8 = undefined;
    for (&big_frames, 0..) |*f, i| {
        const px = try gpa.dupe(u8, &big_px);
        px[i] = 9;
        f.* = px;
    }
    const big = try testStrip(gpa, &big_frames, 96, 96);
    const p = plan(&.{&.{ big, big }}, &.{8}, true);
    try std.testing.expectEqual(@as(u32, min_zoom), p.zoom);
    try std.testing.expect(p.cap < 8 and p.w * p.h <= max_px);
    // zoom 8 for a 2x2 cell: each side's pane 16 px wide, the right one the base
    const right_x = 16 + gap;
    try std.testing.expectEqualSlices(u8, &blue, img.at(0, 0));
    try std.testing.expectEqualSlices(u8, &gold, img.at(right_x, 0));
    const diff_y = bar + gap + 4 + gap + 16 + gap;
    try std.testing.expectEqualSlices(u8, &dim(.{ 10, 10, 10, 255 }), img.at(right_x, diff_y));
    try std.testing.expectEqualSlices(u8, &.{ 200, 200, 200, 255 }, img.at(right_x + 8, diff_y));
    try std.testing.expectEqualSlices(u8, &.{ 10, 10, 10, 255 }, img.at(8, diff_y));
    try std.testing.expectError(error.Cell, pair(gpa, &.{&.{ a, try testStrip(
        gpa,
        &.{&.{ 1, 1, 1 }},
        3,
        1,
    ) }}, .left));
}

test "changes: counted per frame, outside the allowed rects flagged, box around them" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const base = try testStrip(gpa, &.{ &.{ 0, 0, 0, 0 }, &.{ 0, 0, 0, 0 } }, 2, 2);
    const cand = try testStrip(gpa, &.{ &.{ 0, 5, 0, 0 }, &.{ 5, 0, 0, 5 } }, 2, 2);
    const c = try changes(gpa, base, cand, &.{.{ .x = 1, .y = 0, .w = 1, .h = 2 }});
    try std.testing.expectEqual(@as(u32, 1), c[0].changed);
    try std.testing.expectEqual(@as(u32, 0), c[0].outside);
    try std.testing.expectEqual(@as(u32, 2), c[1].changed);
    try std.testing.expectEqual(@as(u32, 1), c[1].outside);
    try std.testing.expectEqual(Rect{ .x = 0, .y = 0, .w = 2, .h = 2 }, c[1].box.?);
}
