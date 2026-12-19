//! px churn: changed px per frame step of a closed cycle against the references' median

// the command reads strips, frames, sheet rects or --refs and prints pass or over;
// a px counts when its colour or its cover differs (the motion rule in playbooks/art.txt)
const std = @import("std");
const png = @import("png");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const PxStrip = @import("Strip.zig");
const px_args = @import("args.zig");
const shell = @import("../shell.zig");
const image = @import("image");
const art = @import("art");

pub const manifest_path = "agent/tool/px/churn-refs.txt";
pub const reference_dir = "agent/reference/";
pub const ref_shift = 2;
const min_blob = 30;

// a frame's rgba packed into one u32 a px (0 clear): any png, compared px by px
pub const Frame = struct {
    w: u32,
    h: u32,
    px: []u32,

    fn at(frame: Frame, x: i64, y: i64) u32 {
        if (x < 0 or y < 0 or x >= frame.w or y >= frame.h) return 0;
        return frame.px[@as(usize, @intCast(y)) * frame.w + @as(usize, @intCast(x))];
    }
};

pub const Stats = struct { min: u32, median: u32, max: u32, mean: u32 };

pub const Ref = struct {
    name: []const u8,
    sheet: []const u8,
    rect: art.Rect,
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

pub fn crop(gpa: std.mem.Allocator, img: png.Rgba, rect: art.Rect) !png.Rgba {
    if (rect.x + rect.w > img.w or rect.y + rect.h > img.h) return error.OutsideSheet;
    const out: png.Rgba = .{
        .w = @intCast(rect.w),
        .h = @intCast(rect.h),
        .px = try gpa.alloc(u8, rect.w * rect.h * 4),
    };
    for (0..rect.h) |y| for (0..rect.w) |x| {
        out.at(x, y).* = img.at(rect.x + x, rect.y + y).*;
    };
    return out;
}

pub fn strip_frames(gpa: std.mem.Allocator, strip: PxStrip) ![]Frame {
    const out = try gpa.alloc(Frame, strip.frames());
    for (out, 0..) |*frame, k| {
        frame.* = .{ .w = strip.cw, .h = strip.ch, .px = try gpa.alloc(u32, strip.cw * strip.ch) };
        for (0..strip.ch) |y| for (0..strip.cw) |x| {
            const px = strip.px(@intCast(k), @intCast(x), @intCast(y));
            frame.px[y * strip.cw + x] = pack(&px);
        };
    }
    return out;
}

pub const Blob = struct { box: art.Rect, px: usize };

// the sheet's background is the corner px (a gif without a transparent index) or alpha 0
pub fn blobs(gpa: std.mem.Allocator, img: png.Rgba, rect: art.Rect) ![]Blob {
    if (rect.x + rect.w > img.w or rect.y + rect.h > img.h) return error.OutsideSheet;
    const drawn: Drawn = .{
        .img = img,
        .rect = rect,
        .bg = pack(img.at(0, 0)),
        .seen = try gpa.alloc(bool, rect.w * rect.h),
    };
    @memset(drawn.seen, false);
    var queue: std.ArrayList(usize) = .empty;
    var out: std.ArrayList(Blob) = .empty;
    for (0..rect.w * rect.h) |start| {
        if (!drawn.joins(start)) continue;
        queue.clearRetainingCapacity();
        try queue.append(gpa, start);
        const box = try art.flood.spread(gpa, &queue, rect.w, rect.h, .eight, drawn);
        if (queue.items.len > min_blob) try out.append(gpa, .{ .box = .{
            .x = rect.x + @as(u32, @intCast(box[0])),
            .y = rect.y + @as(u32, @intCast(box[1])),
            .w = @intCast(box[2] - box[0] + 1),
            .h = @intCast(box[3] - box[1] + 1),
        }, .px = queue.items.len });
    }
    std.mem.sort(Blob, out.items, {}, blob_before);
    return out.items;
}

// a px of the rect off the background colour not yet in a blob
const Drawn = struct {
    img: png.Rgba,
    rect: art.Rect,
    bg: u32,
    seen: []bool,

    pub fn joins(self: Drawn, at: usize) bool {
        if (self.seen[at]) return false;
        const x: u32 = @intCast(at % self.rect.w);
        const y: u32 = @intCast(at / self.rect.w);
        if (pack(self.img.at(self.rect.x + x, self.rect.y + y)) == self.bg) return false;
        self.seen[at] = true;
        return true;
    }
};

fn blob_before(_: void, a: Blob, b: Blob) bool {
    const ra = (a.box.y + a.box.h) / 8;
    const rb = (b.box.y + b.box.h) / 8;
    if (ra != rb) return ra < rb;
    return a.box.x < b.box.x;
}

// the first n blobs of the rect as frames, each pasted bottom centre into one common cell
pub fn blob_frames(gpa: std.mem.Allocator, img: png.Rgba, rect: art.Rect, count: u32) ![]Frame {
    const found = try blobs(gpa, img, rect);
    if (found.len < count or count == 0) return error.Frames;
    var cw: u32 = 0;
    var ch: u32 = 0;
    for (found[0..count]) |b| {
        cw = @max(cw, @as(u32, @intCast(b.box.w)));
        ch = @max(ch, @as(u32, @intCast(b.box.h)));
    }
    cw += 2 * ref_shift;
    ch += 2 * ref_shift;
    const background = pack(img.at(0, 0));
    const out = try gpa.alloc(Frame, count);
    for (out, found[0..count]) |*f, b| {
        f.* = .{ .w = cw, .h = ch, .px = try gpa.alloc(u32, cw * ch) };
        @memset(f.px, 0);
        const ox = (cw - b.box.w) / 2;
        const oy = ch - ref_shift - b.box.h;
        for (0..b.box.h) |y| for (0..b.box.w) |x| {
            const v = pack(img.at(b.box.x + x, b.box.y + y));
            if (v != background) f.px[(oy + y) * cw + ox + x] = v;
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

fn moved(gpa: std.mem.Allocator, frame: Frame, dx: i64, dy: i64) !Frame {
    const out: Frame = .{ .w = frame.w, .h = frame.h, .px = try gpa.alloc(u32, frame.px.len) };
    for (0..frame.h) |y| for (0..frame.w) |x| {
        const xi: i64 = @intCast(x);
        const yi: i64 = @intCast(y);
        out.px[y * frame.w + x] = frame.at(xi - dx, yi - dy);
    };
    return out;
}

// each frame moves by the shift within +-shift that changes the fewest px against the one
// before it (blobs cut from a sheet sit a px or two apart; our grid strips use 0)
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

// a frame held for more slots is one pose: drop a frame equal to the one before it, and a last
// one equal to the first (the cycle closes on it)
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
    const shifted = try aligned(gpa, frames, shift);
    const out = try gpa.alloc(u32, shifted.len);
    for (out, 0..) |*cost, i| cost.* = differs(shifted[i], shifted[(i + 1) % shifted.len], 0, 0);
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
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const name = words.next() orelse return error.Line;
        const sheet = words.next() orelse return error.Line;
        var v: [6]u32 = undefined;
        for (&v) |*n| n.* = std.fmt.parseInt(u32, words.next() orelse return error.Line, 10) catch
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

pub fn measure_ref(io: std.Io, gpa: std.mem.Allocator, ref: Ref) !Stats {
    const path = try std.mem.concat(gpa, u8, &.{ reference_dir, ref.sheet });
    const img = try image.file.read(io, gpa, path);
    const frames = try blob_frames(gpa, img, ref.rect, ref.frames);
    return stats(gpa, try steps(gpa, frames, ref_shift));
}

pub fn print_steps(
    out: *std.Io.Writer,
    name: []const u8,
    costs: []const u32,
    summary: Stats,
) !void {
    try out.print("{s}: steps", .{name});
    for (costs) |v| try out.print(" {d}", .{v});
    try out.print(" | min {d} median {d} max {d} mean {d}\n", .{
        summary.min, summary.median, summary.max, summary.mean,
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
    const pasted = try blob_frames(gpa, img, .{ .x = 0, .y = 0, .w = 20, .h = 8 }, 2);
    try std.testing.expectEqual(pasted[0].w, pasted[1].w);
    try std.testing.expectEqual(pasted[0].h, pasted[1].h);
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

fn rect_of(text: []const u8) !art.Rect {
    const v = try px_args.comma_rect(u32, text);
    return .{ .x = v[0], .y = v[1], .w = v[2], .h = v[3] };
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    var files: std.ArrayList([]const u8) = .empty;
    var cell: ?[]const u8 = null;
    var rect: ?art.Rect = null;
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
                count = try art.cli.number(u32, words[i]);
            } else if (std.mem.eql(u8, w, "--shift")) {
                shift = try art.cli.number(u32, words[i]);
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
        const img = try image.file.read(ctx.io, ctx.arena, files.items[0]);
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
        var img = try image.file.read(ctx.io, ctx.arena, files.items[0]);
        if (rect) |r| img = try crop(ctx.arena, img, r);
        if (cw == 0 or ch == 0 or img.w < cw or img.h < ch) return error.Cell;
        frames = try strip_frames(ctx.arena, .{ .img = img, .cw = cw, .ch = ch });
    } else {
        const list = try ctx.arena.alloc(Frame, files.items.len);
        for (list, files.items) |*f, p| f.* = try whole_frame(
            ctx.arena,
            try image.file.read(ctx.io, ctx.arena, p),
        );
        frames = list;
    }
    const costs = try steps(ctx.arena, try distinct(ctx.arena, frames), shift);
    const summary = try stats(ctx.arena, costs);
    try print_steps(out, files.items[0], costs, summary);
    if (refs.len == 0) return;
    const over = summary.median > bar;
    try out.print("bar {d} (median of {d} reference cycles): {s}\n", .{
        bar, refs.len, if (over) "over" else "pass",
    });
    if (over) {
        return error.Failed;
    }
}

fn print_refs(ctx: *Ctx, out: *std.Io.Writer, refs: []const Ref, bar: u32) !void {
    var stale = false;
    for (refs) |ref| {
        const summary = measure_ref(ctx.io, ctx.arena, ref) catch |err| {
            try out.print("{s}: {s}\n", .{ ref.name, @errorName(err) });
            stale = true;
            continue;
        };
        const note = if (summary.median == ref.median) "" else " STALE";
        stale = stale or summary.median != ref.median;
        try out.print("{s}: median {d} (manifest {d}) min {d} max {d} mean {d}{s}\n", .{
            ref.name, summary.median, ref.median, summary.min, summary.max, summary.mean, note,
        });
    }
    try out.print("bar {d}\n", .{bar});
    if (stale) {
        return error.Failed;
    }
}

pub const commands = [_]PxCommand{
    .{
        .name = "churn",
        .args = "<strip --cell WxH | frame.png... | sheet --rect x,y,w,h --frames N | --refs>",
        .help =
        \\changed px per frame step of a cycle (closed; colour or cover differs), min, median, max;
        \\pass or over (exit 1) against the median of the reference cycles in
        \\agent/tool/px/churn-refs.txt; --rect cuts the first N blobs of a sheet region (png or
        \\gif) as aligned frames, --blobs lists them, --refs re-measures the manifest
        ,
        .run = command,
    },
};
