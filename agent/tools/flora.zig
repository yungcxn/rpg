//! draws seeded flower and grass patches as glyph grids
// FIXME: a grid tool with its own main and build step (zig build flora) beside px, which holds
// every other grid command in one table: patch, spikes, bend and front become px commands
// FIXME: Grid.px holds glyph indices everywhere else, here glyph letters: read_grid is
// Grid.parse again with letters kept, set() one more canvas, Rng one more hand rolled
// generator (the one hash thread): use Grid.parse, Grid.print and the shared ones

const std = @import("std");

const Grid = @import("art").Grid;
const cli = @import("art").cli;

const glyphs = Grid.glyphs[0 .. Grid.glyphs.len - 1];
const clear = '.';

const Head = struct { px: []const []const u8 };

const rose: Head = .{ .px = &.{ ".ii", "iWi", "ii." } };
const daisy: Head = .{ .px = &.{ ".WWW.", "WWiWW", ".WWW." } };
const violet: Head = .{ .px = &.{ ".p.", "psp", ".p." } };
const cornflower: Head = .{ .px = &.{ ".b.", "byb", ".b." } };
const forget: Head = .{ .px = &.{ ".y.", "yby", ".y." } };
const poppy: Head = .{ .px = &.{ ".r.", "rwr", ".r." } };
const buttercup: Head = .{ .px = &.{ ".s.", "sos", ".s." } };
const spike: Head = .{ .px = &.{ "i", "p", "p", "w" } };
const bud_snow: Head = .{ .px = &.{"W"} };
const bud_red: Head = .{ .px = &.{"r"} };
const bud_sand: Head = .{ .px = &.{"s"} };
const bud_purple: Head = .{ .px = &.{"p"} };

const Pick = struct { head: Head, weight: u32 };
const Mix = enum { meadow, poppy, buttercup, lavender };

fn picks(mix_kind: Mix) []const Pick {
    return switch (mix_kind) {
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
    state: u64,
    fn next(self: *Rng) u32 {
        self.state = self.state *% 6364136223846793005 +% 1442695040888963407;
        return @truncate(self.state >> 33);
    }
    fn below(self: *Rng, limit: u32) u32 {
        return self.next() % limit;
    }
    fn unit(self: *Rng) f32 {
        return @as(f32, @floatFromInt(self.next() & 0xffff)) / 0xffff;
    }
};

fn blank(gpa: std.mem.Allocator, width: usize, height: usize) !Grid {
    const px = try gpa.alloc(u8, width * height);
    @memset(px, clear);
    return .{ .w = width, .h = height, .px = px };
}

fn set(grid: Grid, x: i32, y: i32, glyph: u8) void {
    if (x < 0 or y < 0 or x >= grid.w or y >= grid.h) return;
    grid.px[@as(usize, @intCast(y)) * grid.w + @as(usize, @intCast(x))] = glyph;
}

fn print_rows(grid: Grid, out: *std.Io.Writer) !void {
    for (0..grid.h) |y| try out.print("{s}\n", .{grid.px[y * grid.w ..][0..grid.w]});
}

fn density(x: f32, y: f32, width: f32, height: f32, phase: f32) f32 {
    const dx = (x - width / 2) / (width / 2);
    const dy = (y - height / 2) / (height / 2);
    const dist = @sqrt(dx * dx + dy * dy);
    const angle = std.math.atan2(dy, dx);
    const rim = 1 - wobble * (0.5 + 0.5 * @sin(lobes * angle + phase));
    const fade_from = rim * (1 - fade);
    if (dist <= fade_from) return 1;
    return std.math.clamp((rim - dist) / (rim - fade_from), 0, 1);
}
const wobble = 0.22;
const lobes = 3;
const fade = 0.45;
const gap = 1;
const stem_min = 2;
const stem_max = 4;
const tries_per_px = 4;

const Placed = struct { x: i32, y: i32, head: Head, stem: i32 };

fn head_width(head: Head) i32 {
    return @intCast(head.px[0].len);
}

fn head_height(head: Head) i32 {
    return @intCast(head.px.len);
}

fn pick(rng: *Rng, list: []const Pick) Head {
    var total: u32 = 0;
    for (list) |option| total += option.weight;
    var roll = rng.below(total);
    for (list) |option| {
        if (roll < option.weight) return option.head;
        roll -= option.weight;
    }
    unreachable;
}

fn overlaps(first: Placed, second: Placed) bool {
    const first_right = first.x + head_width(first.head) + gap;
    const second_right = second.x + head_width(second.head) + gap;
    const first_bottom = first.y + head_height(first.head) + first.stem;
    const second_bottom = second.y + head_height(second.head) + second.stem;
    return first.x < second_right and second.x < first_right and
        first.y < second_bottom and second.y < first_bottom;
}

fn patch(gpa: std.mem.Allocator, width: usize, height: usize, seed: u64, mix: Mix) !Grid {
    const grid = try blank(gpa, width, height);
    var rng: Rng = .{ .state = seed *% 0x9E3779B97F4A7C15 +% 1 };
    const phase = rng.unit() * 2 * std.math.pi;
    var placed: std.ArrayList(Placed) = .empty;
    defer placed.deinit(gpa);
    const width_f: f32 = @floatFromInt(width);
    const height_f: f32 = @floatFromInt(height);
    for (0..width * height * tries_per_px / 8) |_| {
        const head = pick(&rng, picks(mix));
        const stem: i32 = @intCast(stem_min + rng.below(stem_max - stem_min + 1));
        const head_w = head_width(head);
        const tall = head_height(head) + stem;
        const room_x = @as(i32, @intCast(width)) - head_w - 2;
        const room_y = @as(i32, @intCast(height)) - tall - 2;
        if (room_x < 0 or room_y < 0) continue;
        const spot: Placed = .{
            .x = 1 + @as(i32, @intCast(rng.below(@intCast(room_x + 1)))),
            .y = 1 + @as(i32, @intCast(rng.below(@intCast(room_y + 1)))),
            .head = head,
            .stem = stem,
        };
        const center_x: f32 = @floatFromInt(spot.x * 2 + head_w);
        const center_y: f32 = @floatFromInt(spot.y * 2 + tall);
        if (rng.unit() > density(center_x / 2, center_y / 2, width_f, height_f, phase)) continue;
        for (placed.items) |other| {
            if (overlaps(spot, other)) break;
        } else try placed.append(gpa, spot);
    }
    std.mem.sort(Placed, placed.items, {}, struct {
        fn lt(_: void, first: Placed, second: Placed) bool {
            const first_bottom = first.y + head_height(first.head) + first.stem;
            const second_bottom = second.y + head_height(second.head) + second.stem;
            return first_bottom < second_bottom;
        }
    }.lt);
    for (placed.items) |spot| draw_flower(grid, spot, &rng);
    return grid;
}

fn draw_flower(grid: Grid, spot: Placed, rng: *Rng) void {
    const head_w = head_width(spot.head);
    const head_h = head_height(spot.head);
    const mid = spot.x + @divFloor(head_w, 2);
    var step: i32 = 0;
    while (step < spot.stem) : (step += 1) set(grid, mid, spot.y + head_h + step, 'g');
    if (spot.stem >= 3 and rng.below(3) == 0) {
        const side: i32 = if (rng.below(2) == 0) -1 else 1;
        set(grid, mid + side, spot.y + head_h + 1, 'g');
    }
    for (spot.head.px, 0..) |row, row_index| for (row, 0..) |glyph, column_index| {
        if (glyph == clear) continue;
        const at_x = spot.x + @as(i32, @intCast(column_index));
        const at_y = spot.y + @as(i32, @intCast(row_index));
        set(grid, at_x, at_y, glyph);
    };
}

const Spike = enum { foxglove, cattail };

fn spikes(
    gpa: std.mem.Allocator,
    width: usize,
    height: usize,
    seed: u64,
    kind: Spike,
    count: u32,
) !Grid {
    const grid = try blank(gpa, width, height);
    var rng: Rng = .{ .state = seed *% 0x9E3779B97F4A7C15 +% 7 };
    const width_f: f32 = @floatFromInt(width);
    const height_f: f32 = @floatFromInt(height);
    const bottom: i32 = @as(i32, @intCast(height)) - 1;
    for (0..count) |index| {
        const index_f: f32 = @floatFromInt(index);
        const slot = (index_f + 0.5) * width_f / @as(f32, @floatFromInt(count));
        const x: i32 = @as(i32, @intFromFloat(slot)) + @as(i32, @intCast(rng.below(3))) - 1;
        const len: i32 = @intFromFloat(height_f * (spike_low + (1 - spike_low) * rng.unit()) - 1);
        const side: i32 = if (rng.below(2) == 0) -1 else 1;
        var up: i32 = 0;
        while (up < len) : (up += 1) {
            const y = bottom - up;
            const from_top = len - 1 - up;
            const fraction = @as(f32, @floatFromInt(up)) / @as(f32, @floatFromInt(len));
            switch (kind) {
                .foxglove => {
                    set(grid, x, y, if (from_top == 0) 'l' else 'g');
                    if (fraction > 0.42 and from_top > 1 and @mod(from_top, 2) == 0) {
                        const offset = if (@mod(from_top, 4) == 0) side else -side;
                        set(grid, x + offset, y, 'i');
                        set(grid, x + offset, y + 1, 'p');
                    }
                },
                .cattail => {
                    set(grid, x, y, if (from_top == 0) 'l' else if (fraction < 0.4) 'g' else 'l');
                    if (from_top >= 2 and from_top < 7) {
                        set(grid, x, y, if (from_top == 2) 'u' else 'w');
                        set(grid, x + 1, y, 'u');
                    }
                },
            }
        }
    }
    return grid;
}
const spike_low = 0.6;

const Bend = enum { parted, lean };

fn bend(gpa: std.mem.Allocator, src: Grid, how: Bend, most: i32) !Grid {
    const grid = try blank(gpa, src.w, src.h);
    const height_f: f32 = @floatFromInt(src.h);
    for (0..src.h) |y| for (0..src.w) |x| {
        const glyph = src.at(x, y);
        if (glyph == clear) continue;
        const up = 1 - @as(f32, @floatFromInt(y)) / height_f;
        const away: i32 = @intFromFloat(@round(@as(f32, @floatFromInt(most)) * up * up));
        const left = how == .parted and x * 2 < src.w;
        const shift: i32 = if (left) -away else away;
        set(grid, @as(i32, @intCast(x)) + shift, @intCast(y), glyph);
    };
    return grid;
}

fn front(gpa: std.mem.Allocator, src: Grid, rows: usize, frame: u32) !Grid {
    const grid = try blank(gpa, src.w, src.h);
    for (src.h - rows..src.h) |y| for (0..src.w) |x| {
        const glyph = src.at(x, y);
        if (glyph == clear) continue;
        const lift: i32 = @intFromBool(frame % 2 == 1 and x % 2 == 1 and y + 1 < src.h);
        set(grid, @intCast(x), @as(i32, @intCast(y)) - lift, glyph);
    };
    return grid;
}

fn read_grid(gpa: std.mem.Allocator, text: []const u8) !Grid {
    var width: usize = 0;
    var height: usize = 0;
    var px: std.ArrayList(u8) = .empty;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |raw| {
        if (raw.len > 0 and raw[0] == '#') continue;
        const before = px.items.len;
        for (raw) |glyph| {
            if (glyph == ' ' or glyph == '\r') continue;
            if (std.mem.indexOfScalar(u8, glyphs, glyph) == null) return error.BadGlyph;
            try px.append(gpa, glyph);
        }
        const row = px.items.len - before;
        if (row == 0) continue;
        if (width != 0 and row != width) return error.Ragged;
        width = row;
        height += 1;
    }
    return .{ .w = width, .h = height, .px = try px.toOwnedSlice(gpa) };
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(arena);
    var write_buf: [4096]u8 = undefined;
    var stdout_writer = std.Io.File.stdout().writer(io, &write_buf);
    const out = &stdout_writer.interface;
    const words = argv[1..];
    if (words.len < 3) return usage(out);
    const command = words[0];
    const grid = if (std.mem.eql(u8, command, "patch") and words.len == 5) try patch(
        arena,
        try cli.number(usize, words[1]),
        try cli.number(usize, words[2]),
        try cli.number(u64, words[3]),
        try cli.choice(Mix, words[4]),
    ) else if (std.mem.eql(u8, command, "spikes") and words.len == 6) try spikes(
        arena,
        try cli.number(usize, words[1]),
        try cli.number(usize, words[2]),
        try cli.number(u64, words[3]),
        try cli.choice(Spike, words[4]),
        try cli.number(u32, words[5]),
    ) else blk: {
        const text = try std.Io.Dir.cwd().readFileAlloc(io, words[1], arena, .limited(1 << 20));
        const src = try read_grid(arena, text);
        if (std.mem.eql(u8, command, "bend") and words.len == 4) {
            const how = try cli.choice(Bend, words[2]);
            break :blk try bend(arena, src, how, try cli.number(i32, words[3]));
        }
        if (std.mem.eql(u8, command, "front") and words.len == 4) {
            const rows = try cli.number(usize, words[2]);
            break :blk try front(arena, src, rows, try cli.number(u32, words[3]));
        }
        return usage(out);
    };
    try out.writeAll("# flora");
    for (words) |word| try out.print(" {s}", .{word});
    try out.writeAll("\n");
    try print_rows(grid, out);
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
            try std.testing.expect(x > 0 and y > 0 and x + 1 < g.w and y + 1 < g.h);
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
