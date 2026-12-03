// flower patches and tall plants for the sheet, printed as px grids (zig build px -- put;
// recipes in agent/art/flora/recipe.txt):
//   patch <w> <h> <seed> <meadow|poppy|buttercup|lavender>
//       a w x h px patch: flower heads in the user's manner (their 3x3 heads on 1 px green
//       stems, uninked) scattered at least a head apart inside a wobbly blob whose density
//       falls to 0 at its rim, every head whole inside the patch
//   spikes <w> <h> <seed> <foxglove|cattail> <count>
//       spikes on the bottom row, layers over the user's tall grass mark
//   bend <grid> <parted|lean> <px>
//       a standing plant bent apart (someone in it) or aside (someone beside it)
//   front <grid> <rows> <frame>
//       its low band, the leg overlay; frame 1 the rustle of a step
const std = @import("std");

const glyphs = ".kwnrugolspbiyeW";
const clear = '.';

const Head = struct { px: []const []const u8 };

// the user's heads (sheet 2..4,46), then new ones in their manner (poppy, buttercup) and a
// lavender spike
const rose: Head = .{ .px = &.{ ".ii", "iWi", "ii." } };
const daisy: Head = .{ .px = &.{ ".WWW.", "WWiWW", ".WWW." } };
const violet: Head = .{ .px = &.{ ".p.", "psp", ".p." } };
const cornflower: Head = .{ .px = &.{ ".b.", "byb", ".b." } };
const forget: Head = .{ .px = &.{ ".y.", "yby", ".y." } };
const poppy: Head = .{ .px = &.{ ".r.", "rwr", ".r." } };
const buttercup: Head = .{ .px = &.{ ".s.", "sos", ".s." } };
const spike: Head = .{ .px = &.{ "i", "p", "p", "w" } };
// buds: a px of the mix's color, the far flowers between the open ones
const bud_snow: Head = .{ .px = &.{"W"} };
const bud_red: Head = .{ .px = &.{"r"} };
const bud_sand: Head = .{ .px = &.{"s"} };
const bud_purple: Head = .{ .px = &.{"p"} };

const Pick = struct { head: Head, weight: u32 };
const Mix = enum { meadow, poppy, buttercup, lavender };

fn picks(m: Mix) []const Pick {
    return switch (m) {
        .meadow => &.{
            .{ .head = daisy, .weight = 6 },      .{ .head = rose, .weight = 2 },
            .{ .head = cornflower, .weight = 1 }, .{ .head = forget, .weight = 1 },
            .{ .head = bud_snow, .weight = 1 },
        },
        .poppy => &.{
            .{ .head = poppy, .weight = 7 },      .{ .head = daisy, .weight = 2 },
            .{ .head = cornflower, .weight = 1 }, .{ .head = bud_red, .weight = 1 },
        },
        .buttercup => &.{
            .{ .head = buttercup, .weight = 6 }, .{ .head = forget, .weight = 2 },
            .{ .head = violet, .weight = 1 },    .{ .head = bud_sand, .weight = 1 },
        },
        .lavender => &.{
            .{ .head = spike, .weight = 8 },      .{ .head = daisy, .weight = 1 },
            .{ .head = bud_purple, .weight = 1 },
        },
    };
}

const Rng = struct {
    s: u64,
    fn next(r: *Rng) u32 {
        r.s = r.s *% 6364136223846793005 +% 1442695040888963407;
        return @truncate(r.s >> 33);
    }
    fn below(r: *Rng, n: u32) u32 {
        return r.next() % n;
    }
    fn unit(r: *Rng) f32 {
        return @as(f32, @floatFromInt(r.next() & 0xffff)) / 0xffff;
    }
};

const Grid = struct {
    w: usize,
    h: usize,
    px: []u8,

    fn init(gpa: std.mem.Allocator, w: usize, h: usize) !Grid {
        const px = try gpa.alloc(u8, w * h);
        @memset(px, clear);
        return .{ .w = w, .h = h, .px = px };
    }

    fn set(g: Grid, x: i32, y: i32, c: u8) void {
        if (x < 0 or y < 0 or x >= g.w or y >= g.h) return;
        g.px[@as(usize, @intCast(y)) * g.w + @as(usize, @intCast(x))] = c;
    }

    fn at(g: Grid, x: usize, y: usize) u8 {
        return g.px[y * g.w + x];
    }

    fn print(g: Grid, out: *std.Io.Writer) !void {
        for (0..g.h) |y| try out.print("{s}\n", .{g.px[y * g.w ..][0..g.w]});
    }
};

// share of the patch's density at px x, y: 1 inside, falling to 0 at a rim that wobbles
// by up to `wobble` of the radius (four lobes at a seeded phase)
fn density(x: f32, y: f32, w: f32, h: f32, phase: f32) f32 {
    const dx = (x - w / 2) / (w / 2);
    const dy = (y - h / 2) / (h / 2);
    const r = @sqrt(dx * dx + dy * dy);
    const ang = std.math.atan2(dy, dx);
    const rim = 1 - wobble * (0.5 + 0.5 * @sin(lobes * ang + phase));
    const fade_from = rim * (1 - fade);
    if (r <= fade_from) return 1;
    return std.math.clamp((rim - r) / (rim - fade_from), 0, 1);
}
const wobble = 0.22;
const lobes = 3;
const fade = 0.45;
// heads stand this many px apart at least (between their boxes), stems 2..4 px
const gap = 1;
const stem_min = 2;
const stem_max = 4;
const tries_per_px = 4;

const Placed = struct { x: i32, y: i32, head: Head, stem: i32 };

fn head_w(h: Head) i32 {
    return @intCast(h.px[0].len);
}

fn head_h(h: Head) i32 {
    return @intCast(h.px.len);
}

fn pick(r: *Rng, list: []const Pick) Head {
    var total: u32 = 0;
    for (list) |p| total += p.weight;
    var k = r.below(total);
    for (list) |p| {
        if (k < p.weight) return p.head;
        k -= p.weight;
    }
    unreachable;
}

fn overlaps(a: Placed, b: Placed) bool {
    const ax1 = a.x + head_w(a.head) + gap;
    const bx1 = b.x + head_w(b.head) + gap;
    const ay1 = a.y + head_h(a.head) + a.stem;
    const by1 = b.y + head_h(b.head) + b.stem;
    return a.x < bx1 and b.x < ax1 and a.y < by1 and b.y < ay1;
}

fn patch(gpa: std.mem.Allocator, w: usize, h: usize, seed: u64, mix: Mix) !Grid {
    const g = try Grid.init(gpa, w, h);
    var r: Rng = .{ .s = seed *% 0x9E3779B97F4A7C15 +% 1 };
    const phase = r.unit() * 2 * std.math.pi;
    var placed: std.ArrayList(Placed) = .empty;
    defer placed.deinit(gpa);
    const wf: f32 = @floatFromInt(w);
    const hf: f32 = @floatFromInt(h);
    for (0..w * h * tries_per_px / 8) |_| {
        const head = pick(&r, picks(mix));
        const stem: i32 = @intCast(stem_min + r.below(stem_max - stem_min + 1));
        const hw = head_w(head);
        const tall = head_h(head) + stem;
        // a px of margin all around: heads stay whole in the cell
        const room_x = @as(i32, @intCast(w)) - hw - 2;
        const room_y = @as(i32, @intCast(h)) - tall - 2;
        if (room_x < 0 or room_y < 0) continue;
        const p: Placed = .{
            .x = 1 + @as(i32, @intCast(r.below(@intCast(room_x + 1)))),
            .y = 1 + @as(i32, @intCast(r.below(@intCast(room_y + 1)))),
            .head = head,
            .stem = stem,
        };
        const cx: f32 = @floatFromInt(p.x * 2 + hw);
        const cy: f32 = @floatFromInt(p.y * 2 + tall);
        if (r.unit() > density(cx / 2, cy / 2, wf, hf, phase)) continue;
        for (placed.items) |q| {
            if (overlaps(p, q)) break;
        } else try placed.append(gpa, p);
    }
    // lower ones in front
    std.mem.sort(Placed, placed.items, {}, struct {
        fn lt(_: void, a: Placed, b: Placed) bool {
            return a.y + head_h(a.head) + a.stem < b.y + head_h(b.head) + b.stem;
        }
    }.lt);
    for (placed.items) |p| draw_flower(g, p, &r);
    return g;
}

fn draw_flower(g: Grid, p: Placed, r: *Rng) void {
    const hw = head_w(p.head);
    const hh = head_h(p.head);
    const mid = p.x + @divFloor(hw, 2);
    var s: i32 = 0;
    while (s < p.stem) : (s += 1) g.set(mid, p.y + hh + s, 'g');
    // a leaf off the stem on some, as the user's rose has
    if (p.stem >= 3 and r.below(3) == 0) {
        const side: i32 = if (r.below(2) == 0) -1 else 1;
        g.set(mid + side, p.y + hh + 1, 'g');
    }
    for (p.head.px, 0..) |row, j| for (row, 0..) |c, i| {
        if (c == clear) continue;
        g.set(p.x + @as(i32, @intCast(i)), p.y + @as(i32, @intCast(j)), c);
    };
}

const Spike = enum { foxglove, cattail };

// spikes standing on the bottom row, `n` of them spread over the width, as px compose layers
// over the user's tall grass mark: foxgloves (bells hanging off one side every other row up
// the upper half, pink lit and purple under, a green bud on top) or cattails (2 px of rust
// under a green tip on a lime stem)
fn spikes(gpa: std.mem.Allocator, w: usize, h: usize, seed: u64, k: Spike, n: u32) !Grid {
    const g = try Grid.init(gpa, w, h);
    var r: Rng = .{ .s = seed *% 0x9E3779B97F4A7C15 +% 7 };
    const wf: f32 = @floatFromInt(w);
    const hf: f32 = @floatFromInt(h);
    const bottom: i32 = @as(i32, @intCast(h)) - 1;
    for (0..n) |i| {
        const slot = (@as(f32, @floatFromInt(i)) + 0.5) * wf / @as(f32, @floatFromInt(n));
        const x: i32 = @as(i32, @intFromFloat(slot)) + @as(i32, @intCast(r.below(3))) - 1;
        const len: i32 = @intFromFloat(hf * (spike_low + (1 - spike_low) * r.unit()) - 1);
        const side: i32 = if (r.below(2) == 0) -1 else 1;
        var up: i32 = 0;
        while (up < len) : (up += 1) {
            const y = bottom - up;
            const from_top = len - 1 - up;
            const t = @as(f32, @floatFromInt(up)) / @as(f32, @floatFromInt(len));
            switch (k) {
                .foxglove => {
                    g.set(x, y, if (from_top == 0) 'l' else 'g');
                    if (t > 0.42 and from_top > 1 and @mod(from_top, 2) == 0) {
                        const s = if (@mod(from_top, 4) == 0) side else -side;
                        g.set(x + s, y, 'i');
                        g.set(x + s, y + 1, 'p');
                    }
                },
                .cattail => {
                    g.set(x, y, if (from_top == 0) 'l' else if (t < 0.4) 'g' else 'l');
                    if (from_top >= 2 and from_top < 7) {
                        g.set(x, y, if (from_top == 2) 'u' else 'w');
                        g.set(x + 1, y, 'u');
                    }
                },
            }
        }
    }
    return g;
}
const spike_low = 0.6;

const Bend = enum { parted, lean };

// a standing plant bent: each column's upper rows shift up to `most` px aside, most at the
// top; parted: the columns left of the middle go left, the rest right (someone stands in
// it); lean: all go right (the plant beside them; flip for the left)
fn bend(gpa: std.mem.Allocator, src: Grid, how: Bend, most: i32) !Grid {
    const g = try Grid.init(gpa, src.w, src.h);
    const hf: f32 = @floatFromInt(src.h);
    for (0..src.h) |y| for (0..src.w) |x| {
        const c = src.at(x, y);
        if (c == clear) continue;
        const up = 1 - @as(f32, @floatFromInt(y)) / hf;
        const away: i32 = @intFromFloat(@round(@as(f32, @floatFromInt(most)) * up * up));
        const left = how == .parted and x * 2 < src.w;
        const dx: i32 = if (left) -away else away;
        g.set(@as(i32, @intCast(x)) + dx, @intCast(y), c);
    };
    return g;
}

// the leg overlay: the plant's lowest `rows` rows; frame 1 shifts every other column's
// stroke a px up (the rustle of a step)
fn front(gpa: std.mem.Allocator, src: Grid, rows: usize, frame: u32) !Grid {
    const g = try Grid.init(gpa, src.w, src.h);
    for (src.h - rows..src.h) |y| for (0..src.w) |x| {
        const c = src.at(x, y);
        if (c == clear) continue;
        const lift: i32 = @intFromBool(frame % 2 == 1 and x % 2 == 1 and y + 1 < src.h);
        g.set(@intCast(x), @as(i32, @intCast(y)) - lift, c);
    };
    return g;
}

// a grid file as px writes it: glyph rows, `#` lines and spaces skipped
fn read_grid(gpa: std.mem.Allocator, text: []const u8) !Grid {
    var w: usize = 0;
    var h: usize = 0;
    var px: std.ArrayList(u8) = .empty;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |raw| {
        if (raw.len > 0 and raw[0] == '#') continue;
        const before = px.items.len;
        for (raw) |c| {
            if (c == ' ' or c == '\r') continue;
            if (std.mem.indexOfScalar(u8, glyphs, c) == null) return error.BadGlyph;
            try px.append(gpa, c);
        }
        const row = px.items.len - before;
        if (row == 0) continue;
        if (w != 0 and row != w) return error.Ragged;
        w = row;
        h += 1;
    }
    return .{ .w = w, .h = h, .px = try px.toOwnedSlice(gpa) };
}

fn parse(comptime T: type, s: []const u8) !T {
    return std.meta.stringToEnum(T, s) orelse error.Usage;
}

fn int(comptime T: type, s: []const u8) !T {
    return std.fmt.parseInt(T, s, 10);
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(arena);
    var buf: [4096]u8 = undefined;
    var fw = std.Io.File.stdout().writer(io, &buf);
    const out = &fw.interface;
    const a = argv[1..];
    if (a.len < 3) return usage(out);
    const cmd = a[0];
    const g = if (std.mem.eql(u8, cmd, "patch") and a.len == 5) try patch(
        arena,
        try int(usize, a[1]),
        try int(usize, a[2]),
        try int(u64, a[3]),
        try parse(Mix, a[4]),
    ) else if (std.mem.eql(u8, cmd, "spikes") and a.len == 6) try spikes(
        arena,
        try int(usize, a[1]),
        try int(usize, a[2]),
        try int(u64, a[3]),
        try parse(Spike, a[4]),
        try int(u32, a[5]),
    ) else blk: {
        const text = try std.Io.Dir.cwd().readFileAlloc(io, a[1], arena, .limited(1 << 20));
        const src = try read_grid(arena, text);
        if (std.mem.eql(u8, cmd, "bend") and a.len == 4)
            break :blk try bend(arena, src, try parse(Bend, a[2]), try int(i32, a[3]));
        if (std.mem.eql(u8, cmd, "front") and a.len == 4)
            break :blk try front(arena, src, try int(usize, a[2]), try int(u32, a[3]));
        return usage(out);
    };
    try out.writeAll("# flora");
    for (a) |s| try out.print(" {s}", .{s});
    try out.writeAll("\n");
    try g.print(out);
    try out.flush();
}

fn usage(out: *std.Io.Writer) !void {
    try out.writeAll(
        \\usage: flora patch <w> <h> <seed> <meadow|poppy|buttercup|lavender>
        \\       flora spikes <w> <h> <seed> <foxglove|cattail> <count>
        \\       flora bend <grid> <parted|lean> <px>
        \\       flora front <grid> <rows> <frame>
        \\
    );
    try out.flush();
    std.process.exit(2);
}

test "a patch: palette glyphs only, heads whole, the rim emptier than the middle" {
    const gpa = std.testing.allocator;
    for (std.enums.values(Mix)) |m| {
        const g = try patch(gpa, 64, 32, 3, m);
        defer gpa.free(g.px);
        var mid: u32 = 0;
        var rim: u32 = 0;
        for (0..g.h) |y| for (0..g.w) |x| {
            const c = g.at(x, y);
            try std.testing.expect(std.mem.indexOfScalar(u8, glyphs, c) != null);
            if (c == clear) continue;
            // the px margin: nothing on the border
            try std.testing.expect(x > 0 and y > 0 and x + 1 < g.w and y + 1 < g.h);
            // the inner half of the ellipse against the ring past 0.85 of it (similar areas)
            const dx = (@as(f32, @floatFromInt(x)) - 32) / 32;
            const dy = (@as(f32, @floatFromInt(y)) - 16) / 16;
            const r = @sqrt(dx * dx + dy * dy);
            if (r < 0.5) mid += 1 else if (r > 0.85) rim += 1;
        };
        try std.testing.expect(mid > 2 * rim);
    }
}

test "the same seed, the same patch; another seed, another" {
    const gpa = std.testing.allocator;
    const a = try patch(gpa, 48, 32, 9, .meadow);
    defer gpa.free(a.px);
    const b = try patch(gpa, 48, 32, 9, .meadow);
    defer gpa.free(b.px);
    const c = try patch(gpa, 48, 32, 10, .meadow);
    defer gpa.free(c.px);
    try std.testing.expectEqualSlices(u8, a.px, b.px);
    try std.testing.expect(!std.mem.eql(u8, a.px, c.px));
}

test "spikes stand on the bottom row" {
    const gpa = std.testing.allocator;
    for (std.enums.values(Spike)) |k| {
        const g = try spikes(gpa, 16, 32, 1, k, 3);
        defer gpa.free(g.px);
        var on_bottom: u32 = 0;
        for (0..16) |x| on_bottom += @intFromBool(g.at(x, 31) != clear);
        try std.testing.expectEqual(@as(u32, 3), on_bottom);
    }
}

test "bend keeps the bottom row, parts the top; front keeps only the low band" {
    const gpa = std.testing.allocator;
    const src = try read_grid(gpa, "# a\n.g..g.\n.g..g.\n.g..g.\n.g..g.\n");
    defer gpa.free(src.px);
    const p = try bend(gpa, src, .parted, 1);
    defer gpa.free(p.px);
    try std.testing.expectEqualSlices(u8, ".g..g.", p.px[18..24]);
    try std.testing.expectEqualSlices(u8, "g....g", p.px[0..6]);
    const l = try bend(gpa, src, .lean, 1);
    defer gpa.free(l.px);
    try std.testing.expectEqualSlices(u8, "..g..g", l.px[0..6]);
    const f = try front(gpa, src, 2, 0);
    defer gpa.free(f.px);
    try std.testing.expectEqualSlices(u8, "............" ++ ".g..g..g..g.", f.px);
}
