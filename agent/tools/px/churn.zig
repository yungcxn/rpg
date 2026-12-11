//! px churn: changed px per frame step of a closed cycle against the references' median
// the command reads strips, frames, sheet rects or --refs and prints pass or over;
// a px counts when its colour or its cover differs (the motion rule in playbooks/art.txt)
const std = @import("std");
const png = @import("png");
const image_file = @import("image").file;
const cli = @import("art").cli;
const Ctx = @import("Ctx.zig");
const args = @import("args.zig");
const shell = @import("../shell.zig");

pub const manifest_path = "agent/tools/px/churn-refs.txt";
pub const reference_dir = "agent/reference/";
pub const ref_shift = 2;
const min_blob = 30;

pub const Rect = struct { x: u32, y: u32, w: u32, h: u32 };

// FIXME: Frame (rgba packed into u32) is one more image type beside png.Rgba and Grid, crop is a
// copy of the art tools' region cut, median of perf.zig's, and blobs is a flood fill like
// tools/art/grade.zig clusters and raster/structure.zig islands: one of each the tools share
pub const Frame = struct {
    w: u32,
    h: u32,
    px: []u32,

    fn at(f: Frame, x: i64, y: i64) u32 {
        if (x < 0 or y < 0 or x >= f.w or y >= f.h) return 0;
        return f.px[@as(usize, @intCast(y)) * f.w + @as(usize, @intCast(x))];
    }
};

pub const Stats = struct { min: u32, median: u32, max: u32, mean: u32 };

pub const Ref = struct {
    name: []const u8,
    sheet: []const u8,
    rect: Rect,
    frames: u32,
    median: u32,
};

pub fn pack(p: *const [4]u8) u32 {
    if (p[3] == 0) return 0;
    return std.mem.readInt(u32, p, .little);
}

pub fn whole_frame(gpa: std.mem.Allocator, img: png.Rgba) !Frame {
    const px = try gpa.alloc(u32, img.w * img.h);
    for (px, 0..) |*v, i| v.* = pack(img.px[i * 4 ..][0..4]);
    return .{ .w = img.w, .h = img.h, .px = px };
}

pub fn crop(gpa: std.mem.Allocator, img: png.Rgba, r: Rect) !png.Rgba {
    if (r.x + r.w > img.w or r.y + r.h > img.h) return error.OutsideSheet;
    const out: png.Rgba = .{ .w = r.w, .h = r.h, .px = try gpa.alloc(u8, r.w * r.h * 4) };
    for (0..r.h) |y| for (0..r.w) |x| {
        out.at(x, y).* = img.at(r.x + x, r.y + y).*;
    };
    return out;
}

pub fn grid_frames(gpa: std.mem.Allocator, img: png.Rgba, cw: u32, ch: u32) ![]Frame {
    if (cw == 0 or ch == 0 or img.w < cw or img.h < ch) return error.Cell;
    const per_row = img.w / cw;
    const out = try gpa.alloc(Frame, per_row * (img.h / ch));
    for (out, 0..) |*f, k| {
        f.* = .{ .w = cw, .h = ch, .px = try gpa.alloc(u32, cw * ch) };
        const x0 = (k % per_row) * cw;
        const y0 = (k / per_row) * ch;
        for (0..ch) |y| for (0..cw) |x| {
            f.px[y * cw + x] = pack(img.at(x0 + x, y0 + y));
        };
    }
    return out;
}

pub const Blob = struct { box: Rect, px: usize };

// The sheet's background is the corner px (a gif without a transparent index) or alpha 0.
pub fn blobs(gpa: std.mem.Allocator, img: png.Rgba, rect: Rect) ![]Blob {
    if (rect.x + rect.w > img.w or rect.y + rect.h > img.h) return error.OutsideSheet;
    const bg = pack(img.at(0, 0));
    const seen = try gpa.alloc(bool, rect.w * rect.h);
    @memset(seen, false);
    var stack: std.ArrayList([2]u32) = .empty;
    var out: std.ArrayList(Blob) = .empty;
    for (0..rect.h) |ry| for (0..rect.w) |rx| {
        if (seen[ry * rect.w + rx] or pack(img.at(rect.x + rx, rect.y + ry)) == bg) continue;
        seen[ry * rect.w + rx] = true;
        stack.clearRetainingCapacity();
        try stack.append(gpa, .{ @intCast(rx), @intCast(ry) });
        var lo: [2]u32 = .{ @intCast(rx), @intCast(ry) };
        var hi = lo;
        var n: usize = 0;
        while (stack.pop()) |p| {
            n += 1;
            lo = .{ @min(lo[0], p[0]), @min(lo[1], p[1]) };
            hi = .{ @max(hi[0], p[0]), @max(hi[1], p[1]) };
            var dy: i32 = -1;
            while (dy <= 1) : (dy += 1) {
                var dx: i32 = -1;
                while (dx <= 1) : (dx += 1) {
                    const qx = @as(i32, @intCast(p[0])) + dx;
                    const qy = @as(i32, @intCast(p[1])) + dy;
                    if (qx < 0 or qy < 0 or qx >= rect.w or qy >= rect.h) continue;
                    const qi = @as(usize, @intCast(qy)) * rect.w + @as(usize, @intCast(qx));
                    if (seen[qi]) continue;
                    const color = pack(img.at(rect.x + @as(u32, @intCast(qx)), rect.y +
                        @as(u32, @intCast(qy))));
                    if (color == bg) continue;
                    seen[qi] = true;
                    try stack.append(gpa, .{ @intCast(qx), @intCast(qy) });
                }
            }
        }
        if (n > min_blob) try out.append(gpa, .{ .box = .{
            .x = rect.x + lo[0],
            .y = rect.y + lo[1],
            .w = hi[0] - lo[0] + 1,
            .h = hi[1] - lo[1] + 1,
        }, .px = n });
    };
    std.mem.sort(Blob, out.items, {}, blob_before);
    return out.items;
}

fn blob_before(_: void, a: Blob, b: Blob) bool {
    const ra = (a.box.y + a.box.h) / 8;
    const rb = (b.box.y + b.box.h) / 8;
    if (ra != rb) return ra < rb;
    return a.box.x < b.box.x;
}

// The first n blobs of the rect as frames, each pasted bottom centre into one common cell.
pub fn blob_frames(gpa: std.mem.Allocator, img: png.Rgba, rect: Rect, n: u32) ![]Frame {
    const found = try blobs(gpa, img, rect);
    if (found.len < n or n == 0) return error.Frames;
    var cw: u32 = 0;
    var ch: u32 = 0;
    for (found[0..n]) |b| {
        cw = @max(cw, b.box.w);
        ch = @max(ch, b.box.h);
    }
    cw += 2 * ref_shift;
    ch += 2 * ref_shift;
    const bg = pack(img.at(0, 0));
    const out = try gpa.alloc(Frame, n);
    for (out, found[0..n]) |*f, b| {
        f.* = .{ .w = cw, .h = ch, .px = try gpa.alloc(u32, cw * ch) };
        @memset(f.px, 0);
        const ox = (cw - b.box.w) / 2;
        const oy = ch - ref_shift - b.box.h;
        for (0..b.box.h) |y| for (0..b.box.w) |x| {
            const v = pack(img.at(b.box.x + x, b.box.y + y));
            if (v != bg) f.px[(oy + y) * cw + ox + x] = v;
        };
    }
    return out;
}

fn differs(a: Frame, b: Frame, dx: i64, dy: i64) u32 {
    var n: u32 = 0;
    for (0..a.h) |y| for (0..a.w) |x| {
        const xi: i64 = @intCast(x);
        const yi: i64 = @intCast(y);
        if (a.at(xi, yi) != b.at(xi - dx, yi - dy)) n += 1;
    };
    return n;
}

fn moved(gpa: std.mem.Allocator, f: Frame, dx: i64, dy: i64) !Frame {
    const out: Frame = .{ .w = f.w, .h = f.h, .px = try gpa.alloc(u32, f.px.len) };
    for (0..f.h) |y| for (0..f.w) |x| {
        const xi: i64 = @intCast(x);
        const yi: i64 = @intCast(y);
        out.px[y * f.w + x] = f.at(xi - dx, yi - dy);
    };
    return out;
}

// Each frame moves by the shift within +-shift that changes the fewest px against the one
// before it (blobs cut from a sheet sit a px or two apart; our grid strips use 0).
pub fn aligned(gpa: std.mem.Allocator, frames: []const Frame, shift: u32) ![]Frame {
    const out = try gpa.dupe(Frame, frames);
    const s: i64 = shift;
    for (1..out.len) |i| {
        var best: u32 = std.math.maxInt(u32);
        var at: [2]i64 = .{ 0, 0 };
        var dy: i64 = -s;
        while (dy <= s) : (dy += 1) {
            var dx: i64 = -s;
            while (dx <= s) : (dx += 1) {
                const d = differs(out[i - 1], frames[i], dx, dy);
                if (d < best) {
                    best = d;
                    at = .{ dx, dy };
                }
            }
        }
        out[i] = try moved(gpa, frames[i], at[0], at[1]);
    }
    return out;
}

// A frame held for more slots is one pose: drop a frame equal to the one before it, and a last
// one equal to the first (the cycle closes on it).
pub fn distinct(gpa: std.mem.Allocator, frames: []const Frame) ![]Frame {
    var out: std.ArrayList(Frame) = .empty;
    for (frames) |f| {
        if (out.items.len > 0 and std.mem.eql(u32, out.items[out.items.len - 1].px, f.px)) continue;
        try out.append(gpa, f);
    }
    if (out.items.len > 1 and std.mem.eql(u32, out.items[0].px, out.items[out.items.len - 1].px))
        _ = out.pop();
    return out.items;
}

pub fn steps(gpa: std.mem.Allocator, frames: []const Frame, shift: u32) ![]u32 {
    if (frames.len < 2) return error.Frames;
    for (frames) |f| if (f.w != frames[0].w or f.h != frames[0].h) return error.Cell;
    const al = try aligned(gpa, frames, shift);
    const out = try gpa.alloc(u32, al.len);
    for (out, 0..) |*s, i| s.* = differs(al[i], al[(i + 1) % al.len], 0, 0);
    return out;
}

pub fn stats(gpa: std.mem.Allocator, values: []const u32) !Stats {
    var sum: u64 = 0;
    for (values) |v| sum += v;
    return .{
        .min = std.mem.min(u32, values),
        .median = shell.median(u32, try gpa.dupe(u32, values)),
        .max = std.mem.max(u32, values),
        .mean = @intCast((sum + values.len / 2) / values.len),
    };
}

pub fn parse_manifest(gpa: std.mem.Allocator, text: []const u8) ![]Ref {
    var out: std.ArrayList(Ref) = .empty;
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \r");
        if (line.len == 0 or line[0] == ';') continue;
        var it = std.mem.tokenizeScalar(u8, line, ' ');
        const name = it.next() orelse return error.Line;
        const sheet = it.next() orelse return error.Line;
        var v: [6]u32 = undefined;
        for (&v) |*n| n.* = std.fmt.parseInt(u32, it.next() orelse return error.Line, 10) catch
            return error.Line;
        try out.append(gpa, .{
            .name = name,
            .sheet = sheet,
            .rect = .{ .x = v[0], .y = v[1], .w = v[2], .h = v[3] },
            .frames = v[4],
            .median = v[5],
        });
    }
    return out.items;
}

pub fn reference_bar(gpa: std.mem.Allocator, refs: []const Ref) !u32 {
    const all = try gpa.alloc(u32, refs.len);
    if (refs.len == 0) return error.Empty;
    for (all, refs) |*m, r| m.* = r.median;
    return shell.median(u32, all);
}

pub fn measure_ref(io: std.Io, gpa: std.mem.Allocator, r: Ref) !Stats {
    const path = try std.mem.concat(gpa, u8, &.{ reference_dir, r.sheet });
    const img = try image_file.read(io, gpa, path);
    const frames = try blob_frames(gpa, img, r.rect, r.frames);
    return stats(gpa, try steps(gpa, frames, ref_shift));
}

pub fn print_steps(out: *std.Io.Writer, name: []const u8, s: []const u32, st: Stats) !void {
    try out.print("{s}: steps", .{name});
    for (s) |v| try out.print(" {d}", .{v});
    try out.print(" | min {d} median {d} max {d} mean {d}\n", .{
        st.min, st.median, st.max, st.mean,
    });
}

fn test_frame(gpa: std.mem.Allocator, w: u32, h: u32, on: []const [2]u32) !Frame {
    const f: Frame = .{ .w = w, .h = h, .px = try gpa.alloc(u32, w * h) };
    @memset(f.px, 0);
    for (on) |p| f.px[p[1] * w + p[0]] = 7;
    return f;
}

test "steps: closed cycle, a held frame costs 0, a moved px costs 2" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const a = try test_frame(gpa, 4, 1, &.{.{ 0, 0 }});
    const b = try test_frame(gpa, 4, 1, &.{.{ 0, 0 }});
    const c = try test_frame(gpa, 4, 1, &.{.{ 3, 0 }});
    try std.testing.expectEqualSlices(u32, &.{ 0, 2, 2 }, try steps(gpa, &.{ a, b, c }, 0));
}

test "shift alignment: a sprite sliding one px is no churn, a cover change is" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const a = try test_frame(gpa, 6, 2, &.{ .{ 1, 0 }, .{ 1, 1 } });
    const b = try test_frame(gpa, 6, 2, &.{ .{ 2, 0 }, .{ 2, 1 } });
    const c = try test_frame(gpa, 6, 2, &.{.{ 1, 0 }});
    try std.testing.expectEqualSlices(u32, &.{ 4, 4 }, try steps(gpa, &.{ a, b }, 0));
    try std.testing.expectEqualSlices(u32, &.{ 0, 0 }, try steps(gpa, &.{ a, b }, 1));
    try std.testing.expectEqualSlices(u32, &.{ 1, 1 }, try steps(gpa, &.{ a, c }, 1));
}

test "median and stats: even counts round the middle pair up" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const s = try stats(gpa, &.{ 1, 3, 4, 10 });
    try std.testing.expectEqual(Stats{ .min = 1, .median = 4, .max = 10, .mean = 5 }, s);
}

test "blobs: sorted by row then x, specks dropped, frames pasted bottom centre" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const img: png.Rgba = .{ .w = 20, .h = 8, .px = try gpa.alloc(u8, 20 * 8 * 4) };
    for (0..img.w * img.h) |i| img.px[i * 4 ..][0..4].* = .{ 255, 0, 255, 255 };
    for (2..8) |y| for (1..7) |x| {
        img.at(x, y).* = .{ 1, 2, 3, 255 };
    };
    for (3..8) |y| for (10..17) |x| {
        img.at(x, y).* = .{ 4, 5, 6, 255 };
    };
    img.at(19, 0).* = .{ 9, 9, 9, 255 };
    const found = try blobs(gpa, img, .{ .x = 0, .y = 0, .w = 20, .h = 8 });
    try std.testing.expectEqual(@as(usize, 2), found.len);
    try std.testing.expectEqual(@as(u32, 1), found[0].box.x);
    try std.testing.expectEqual(@as(u32, 7), found[1].box.w);
    const fr = try blob_frames(gpa, img, .{ .x = 0, .y = 0, .w = 20, .h = 8 }, 2);
    try std.testing.expectEqual(fr[0].w, fr[1].w);
    try std.testing.expectEqual(fr[0].h, fr[1].h);
}

test "manifest: a line per cycle, comments skipped, the bar is the median of the medians" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const refs = try parse_manifest(gpa,
        \\; name sheet x y w h frames median
        \\a g.gif 0 1 2 3 4 100
        \\b g.gif 0 1 2 3 4 300
        \\c g.gif 0 1 2 3 4 200
        \\
    );
    try std.testing.expectEqual(@as(usize, 3), refs.len);
    try std.testing.expectEqual(@as(u32, 4), refs[1].frames);
    try std.testing.expectEqual(@as(u32, 200), try reference_bar(gpa, refs));
    try std.testing.expectError(error.Line, parse_manifest(gpa, "a g.gif 1 2\n"));
}

test "distinct: held frames and a last frame equal to the first are one pose" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const a = try test_frame(gpa, 4, 1, &.{.{ 0, 0 }});
    const b = try test_frame(gpa, 4, 1, &.{.{ 3, 0 }});
    const held = try distinct(gpa, &.{ a, a, b, b, a });
    try std.testing.expectEqual(@as(usize, 2), held.len);
    try std.testing.expectEqualSlices(u32, &.{ 2, 2 }, try steps(gpa, held, 0));
}

const Mode = enum { strip, region, blobs, refs };

fn rect_of(text: []const u8) !Rect {
    const v = try args.comma_rect(u32, text);
    return .{ .x = v[0], .y = v[1], .w = v[2], .h = v[3] };
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    var files: std.ArrayList([]const u8) = .empty;
    var cell: ?[]const u8 = null;
    var rect: ?Rect = null;
    var count: u32 = 0;
    var shift: u32 = ref_shift;
    var list_blobs = false;
    var all_refs = false;
    var i: usize = 0;
    while (i < words.len) : (i += 1) {
        const w = words[i];
        if (!std.mem.startsWith(u8, w, "--")) {
            try files.append(ctx.arena, w);
            continue;
        }
        if (std.mem.eql(u8, w, "--blobs")) {
            list_blobs = true;
        } else if (std.mem.eql(u8, w, "--refs")) {
            all_refs = true;
        } else {
            i += 1;
            if (i >= words.len) return error.Usage;
            if (std.mem.eql(u8, w, "--cell")) {
                cell = words[i];
            } else if (std.mem.eql(u8, w, "--rect")) {
                rect = try rect_of(words[i]);
            } else if (std.mem.eql(u8, w, "--frames")) {
                count = try cli.number(u32, words[i]);
            } else if (std.mem.eql(u8, w, "--shift")) {
                shift = try cli.number(u32, words[i]);
            } else {
                return error.Usage;
            }
        }
    }
    const manifest_text = try std.Io.Dir.cwd().readFileAlloc(
        ctx.io,
        manifest_path,
        ctx.arena,
        .unlimited,
    );
    const refs = try parse_manifest(ctx.arena, manifest_text);
    const bar = reference_bar(ctx.arena, refs) catch 0;
    if (all_refs) return print_refs(ctx, out, refs, bar);
    if (files.items.len == 0) return error.Usage;
    var frames: []const Frame = undefined;
    if (rect != null and cell == null) {
        const r = rect.?;
        const img = try image_file.read(ctx.io, ctx.arena, files.items[0]);
        if (list_blobs) {
            for (try blobs(ctx.arena, img, r), 0..) |b, k| try out.print(
                "blob {d}: {d},{d} {d}x{d} {d} px\n",
                .{ k, b.box.x, b.box.y, b.box.w, b.box.h, b.px },
            );
            return;
        }
        if (count == 0) return error.Usage;
        frames = try blob_frames(ctx.arena, img, r, count);
        shift = ref_shift;
    } else if (cell) |c| {
        const cw, const ch = try shell.size(u32, c);
        var img = try image_file.read(ctx.io, ctx.arena, files.items[0]);
        if (rect) |r| img = try crop(ctx.arena, img, r);
        frames = try grid_frames(ctx.arena, img, cw, ch);
    } else {
        const list = try ctx.arena.alloc(Frame, files.items.len);
        for (list, files.items) |*f, p| f.* = try whole_frame(
            ctx.arena,
            try image_file.read(ctx.io, ctx.arena, p),
        );
        frames = list;
    }
    const s = try steps(ctx.arena, try distinct(ctx.arena, frames), shift);
    const st = try stats(ctx.arena, s);
    try print_steps(out, files.items[0], s, st);
    if (refs.len == 0) return;
    const over = st.median > bar;
    try out.print("bar {d} (median of {d} reference cycles): {s}\n", .{
        bar, refs.len, if (over) "over" else "pass",
    });
    if (over) {
        out.flush() catch {};
        std.process.exit(1);
    }
}

fn print_refs(ctx: *Ctx, out: *std.Io.Writer, refs: []const Ref, bar: u32) !void {
    var stale = false;
    for (refs) |r| {
        const st = measure_ref(ctx.io, ctx.arena, r) catch |err| {
            try out.print("{s}: {s}\n", .{ r.name, @errorName(err) });
            stale = true;
            continue;
        };
        const note = if (st.median == r.median) "" else " STALE";
        stale = stale or st.median != r.median;
        try out.print("{s}: median {d} (manifest {d}) min {d} max {d} mean {d}{s}\n", .{
            r.name, st.median, r.median, st.min, st.max, st.mean, note,
        });
    }
    try out.print("bar {d}\n", .{bar});
    if (stale) {
        out.flush() catch {};
        std.process.exit(1);
    }
}
