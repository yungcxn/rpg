//! px pair: critic pictures from png strips, both sides, key frames, a diff row

const std = @import("std");
const png = @import("png");
const palette = @import("palette");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const PxStrip = @import("Strip.zig");
const px_args = @import("args.zig");
const shell = @import("../shell.zig");
const image = @import("image");

pub const Tab = []const PxStrip;
pub const Base = enum { none, left, right };

const max_w = 1560;
const max_px = 1_150_000;
const max_keys = 8;
const min_zoom = 2;
pub const gap = 12;
const bar = 6;
const game_scale = 2;
// the picture's own colors are palette colors like every px a tool writes
pub const bg = image.palette.rgba_of(@backingInt(palette.Color.ink));
const base_bar = image.palette.rgba_of(@backingInt(palette.Color.sand));
const other_bar = image.palette.rgba_of(@backingInt(palette.Color.blue));
const plain_bar = image.palette.rgba_of(@backingInt(palette.Color.sky));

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

    fn frames(c: Canvas, s: PxStrip, ks: []const u32, b: Block, at: [2]u32, other: ?PxStrip) void {
        const scale = b.w / (b.cols * s.cw);
        for (ks, 0..) |k, i| {
            const fx = at[0] + @as(u32, @intCast(i)) % b.cols * s.cw * scale;
            const fy = at[1] + @as(u32, @intCast(i)) / b.cols * s.ch * scale;
            for (0..s.ch) |y| for (0..s.cw) |x| {
                const xx: u32 = @intCast(x);
                const yy: u32 = @intCast(y);
                var v = s.px(k, xx, yy);
                if (other) |o| if (std.mem.eql(u8, &v, &o.px(k, xx, yy)) and (xx + yy) % 2 == 1) {
                    v = bg;
                };
                c.fill(fx + xx * scale, fy + yy * scale, scale, scale, v);
            };
        }
    }
};

pub fn picture(gpa: std.mem.Allocator, tabs: []const Tab, base: Base) !png.Rgba {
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
            const mark = mark: {
                if (base == .none) break :mark plain_bar;
                if (is_base) break :mark base_bar;
                break :mark other_bar;
            };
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

pub fn run_pair(io: std.Io, gpa: std.mem.Allocator, out: *std.Io.Writer, list: []const u8) !void {
    const text = try std.Io.Dir.cwd().readFileAlloc(io, list, gpa, .unlimited);
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const path = words.next() orelse continue;
        const base = std.meta.stringToEnum(Base, words.next() orelse return error.Line) orelse
            return error.Line;
        var tabs: std.ArrayList(Tab) = .empty;
        while (words.next()) |t| {
            const colon = std.mem.indexOfScalar(u8, t, ':') orelse return error.Line;
            var sides: std.ArrayList(PxStrip) = .empty;
            var files = std.mem.tokenizeScalar(u8, t[colon + 1 ..], '+');
            while (files.next()) |f| try sides.append(
                gpa,
                try PxStrip.load(io, gpa, f, t[0..colon]),
            );
            try tabs.append(gpa, sides.items);
        }
        if (tabs.items.len == 0) return error.Line;
        const img = try picture(gpa, tabs.items, base);
        try image.file.write_png(io, gpa, path, img);
        try out.print("wrote {s} {d}x{d}\n", .{ path, img.w, img.h });
    }
}

test "keys: held frames drop, a change on either side keeps the frame" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const a = try PxStrip.gray(gpa, &.{ &.{ 1, 1 }, &.{ 1, 1 }, &.{ 2, 1 }, &.{ 2, 1 } }, 2, 1);
    const b = try PxStrip.gray(gpa, &.{ &.{ 1, 1 }, &.{ 1, 3 }, &.{ 1, 3 }, &.{ 1, 3 } }, 2, 1);
    try std.testing.expectEqualSlices(u32, &.{ 0, 2 }, try keys(gpa, &.{a}));
    try std.testing.expectEqualSlices(u32, &.{ 0, 1, 2 }, try keys(gpa, &.{ a, b }));
}

test "pair: base bar sand, diff row checkers what stayed, fits the critic's size" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const a = try PxStrip.gray(gpa, &.{&.{ 10, 10, 10, 10 }}, 2, 2);
    const b = try PxStrip.gray(gpa, &.{&.{ 10, 200, 10, 10 }}, 2, 2);
    const img = try picture(gpa, &.{&.{ a, b }}, .right);
    try std.testing.expect(img.w <= max_w and img.w * img.h <= max_px);
    const wide_px: [300]u8 = @splat(0);
    const wide = try PxStrip.gray(gpa, &.{&wide_px}, 300, 1);
    try std.testing.expect((try picture(gpa, &.{&.{ wide, wide }}, .none)).w <= max_w);
    const big_px: [96 * 96]u8 = @splat(0);
    var big_frames: [8][]const u8 = undefined;
    for (&big_frames, 0..) |*f, i| {
        const px = try gpa.dupe(u8, &big_px);
        px[i] = 9;
        f.* = px;
    }
    const big = try PxStrip.gray(gpa, &big_frames, 96, 96);
    const p = plan(&.{&.{ big, big }}, &.{8}, true);
    try std.testing.expectEqual(@as(u32, min_zoom), p.zoom);
    try std.testing.expect(p.cap < 8 and p.w * p.h <= max_px);
    const right_x = 16 + gap;
    try std.testing.expectEqualSlices(u8, &other_bar, img.at(0, 0));
    try std.testing.expectEqualSlices(u8, &base_bar, img.at(right_x, 0));
    const diff_y = bar + gap + 4 + gap + 16 + gap;
    try std.testing.expectEqualSlices(u8, &.{ 10, 10, 10, 255 }, img.at(right_x, diff_y));
    try std.testing.expectEqualSlices(u8, &bg, img.at(right_x, diff_y + 8));
    try std.testing.expectEqualSlices(u8, &.{ 200, 200, 200, 255 }, img.at(right_x + 8, diff_y));
    try std.testing.expectEqualSlices(u8, &.{ 10, 10, 10, 255 }, img.at(8, diff_y));
    try std.testing.expectError(error.Cell, picture(gpa, &.{&.{ a, try PxStrip.gray(
        gpa,
        &.{&.{ 1, 1, 1 }},
        3,
        1,
    ) }}, .left));
}

pub fn pair_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len != 1) return error.Usage;
    try run_pair(ctx.io, ctx.arena, out, words[0]);
}

pub const commands = [_]PxCommand{
    .{
        .name = "pair",
        .args = "<list>",
        .help =
        \\critic pictures from png strips (any png): per line `<out.png> <left|right|none>
        \\<cw>x<ch>:<l.png>[+<r.png>] ...`: one picture of every tab, both sides, key frames at
        \\2x or more, the base bar sand, a diff row (agent/tool/px/pair.zig)
        ,
        .run = pair_command,
    },
};
