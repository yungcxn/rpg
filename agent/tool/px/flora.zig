//! px flora: seeded flower and grass patches, tall plant cells, bent and front grids
const std = @import("std");

const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const art = @import("art");
const palette = @import("palette");

const clear = @backingInt(palette.Color.clear);

// a flower head as grid letters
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

// not EngineRng: another generator would reroll every patch the sheet holds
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

// rows of letters with no tile gaps (the flora grids' file form)
fn print_rows(grid: art.Grid, out: *std.Io.Writer) !void {
    for (0..grid.h) |y| {
        for (grid.px[y * grid.w ..][0..grid.w]) |index| try out.writeByte(art.Grid.glyphs[index]);
        try out.writeByte('\n');
    }
}

fn color_of(index: u8) palette.Color {
    return @fromBackingInt(@as(u4, @intCast(index)));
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

fn patch(gpa: std.mem.Allocator, width: usize, height: usize, seed: u64, mix: Mix) !art.Grid {
    const grid = try art.Grid.init(gpa, width, height);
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

fn draw_flower(grid: art.Grid, spot: Placed, rng: *Rng) void {
    const head_w = head_width(spot.head);
    const head_h = head_height(spot.head);
    const mid = spot.x + @divFloor(head_w, 2);
    var step: i32 = 0;
    while (step < spot.stem) : (step += 1) grid.put(mid, spot.y + head_h + step, .green);
    if (spot.stem >= 3 and rng.below(3) == 0) {
        const side: i32 = if (rng.below(2) == 0) -1 else 1;
        grid.put(mid + side, spot.y + head_h + 1, .green);
    }
    for (spot.head.px, 0..) |row, row_index| for (row, 0..) |letter, column_index| {
        const index = art.Grid.glyph_index(letter).?;
        if (index == clear) continue;
        const at_x = spot.x + @as(i32, @intCast(column_index));
        const at_y = spot.y + @as(i32, @intCast(row_index));
        grid.put(at_x, at_y, color_of(index));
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
) !art.Grid {
    const grid = try art.Grid.init(gpa, width, height);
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
                    grid.put(x, y, if (from_top == 0) .lime else .green);
                    if (fraction > 0.42 and from_top > 1 and @mod(from_top, 2) == 0) {
                        const offset = if (@mod(from_top, 4) == 0) side else -side;
                        grid.put(x + offset, y, .pink);
                        grid.put(x + offset, y + 1, .purple);
                    }
                },
                .cattail => {
                    grid.put(
                        x,
                        y,
                        if (from_top != 0 and fraction < 0.4) .green else .lime,
                    );
                    if (from_top >= 2 and from_top < 7) {
                        grid.put(x, y, if (from_top == 2) .rust else .wine);
                        grid.put(x + 1, y, .rust);
                    }
                },
            }
        }
    }
    return grid;
}
const spike_low = 0.6;

const Bend = enum { parted, lean };

fn bend(gpa: std.mem.Allocator, src: art.Grid, how: Bend, most: i32) !art.Grid {
    const grid = try art.Grid.init(gpa, src.w, src.h);
    const height_f: f32 = @floatFromInt(src.h);
    for (0..src.h) |y| for (0..src.w) |x| {
        const index = src.at(x, y);
        if (index == clear) continue;
        const up = 1 - @as(f32, @floatFromInt(y)) / height_f;
        const away: i32 = @intFromFloat(@round(@as(f32, @floatFromInt(most)) * up * up));
        const left = how == .parted and x * 2 < src.w;
        const shift: i32 = if (left) -away else away;
        grid.put(@as(i32, @intCast(x)) + shift, @intCast(y), color_of(index));
    };
    return grid;
}

fn front(gpa: std.mem.Allocator, src: art.Grid, rows: usize, frame: u32) !art.Grid {
    const grid = try art.Grid.init(gpa, src.w, src.h);
    for (src.h - rows..src.h) |y| for (0..src.w) |x| {
        const index = src.at(x, y);
        if (index == clear) continue;
        const lift: i32 = @intFromBool(frame % 2 == 1 and x % 2 == 1 and y + 1 < src.h);
        grid.put(@intCast(x), @as(i32, @intCast(y)) - lift, color_of(index));
    };
    return grid;
}

// a flora grid file: palette letters, no hole
fn read_grid(gpa: std.mem.Allocator, text: []const u8) !art.Grid {
    var bad_line: usize = 0;
    const grid = try art.Grid.parse(gpa, text, &bad_line);
    if (std.mem.indexOfScalar(u8, grid.px, art.Grid.hole) != null) return error.BadGlyph;
    return grid;
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    if (words.len < 3) return error.Usage;
    const kind = words[0];
    const grid = blk: {
        if (std.mem.eql(u8, kind, "patch") and words.len == 5) break :blk try patch(
            arena,
            try art.cli.number(usize, words[1]),
            try art.cli.number(usize, words[2]),
            try art.cli.number(u64, words[3]),
            try art.cli.choice(Mix, words[4]),
        );
        if (std.mem.eql(u8, kind, "spikes") and words.len == 6) break :blk try spikes(
            arena,
            try art.cli.number(usize, words[1]),
            try art.cli.number(usize, words[2]),
            try art.cli.number(u64, words[3]),
            try art.cli.choice(Spike, words[4]),
            try art.cli.number(u32, words[5]),
        );
        const text = try std.Io.Dir.cwd().readFileAlloc(ctx.io, words[1], arena, .limited(1 << 20));
        const src = try read_grid(arena, text);
        if (std.mem.eql(u8, kind, "bend") and words.len == 4) {
            const how = try art.cli.choice(Bend, words[2]);
            break :blk try bend(arena, src, how, try art.cli.number(i32, words[3]));
        }
        if (std.mem.eql(u8, kind, "front") and words.len == 4) {
            const rows = try art.cli.number(usize, words[2]);
            break :blk try front(arena, src, rows, try art.cli.number(u32, words[3]));
        }
        return error.Usage;
    };
    try out.writeAll("# flora");
    for (words) |word| try out.print(" {s}", .{word});
    try out.writeAll("\n");
    try print_rows(grid, out);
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
            try std.testing.expect(c < palette.rgb.len);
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
    try expect_rows("g....g\ng....g\n.g..g.\n.g..g.\n", p);
    const l = try bend(gpa, src, .lean, 1);
    defer gpa.free(l.px);
    try expect_rows("..g..g\n..g..g\n.g..g.\n.g..g.\n", l);
    const f = try front(gpa, src, 2, 0);
    defer gpa.free(f.px);
    try expect_rows("......\n......\n.g..g.\n.g..g.\n", f);
}

fn expect_rows(want: []const u8, grid: art.Grid) !void {
    var out: std.Io.Writer.Allocating = .init(std.testing.allocator);
    defer out.deinit();
    try print_rows(grid, &out.writer);
    try std.testing.expectEqualStrings(want, out.written());
}

pub const commands = [_]PxCommand{
    .{
        .name = "flora",
        .args = "patch <w> <h> <seed> <meadow|poppy|buttercup|lavender> | spikes <w> <h> <seed> " ++
            "<foxglove|cattail> <count> | bend <grid> <parted|lean> <px> | front <grid> <rows> " ++
            "<frame>",
        .help =
        \\flower patches and tall plant cells as glyph grids from the user's heads
        \\(agent/workfiles/art/flora/patches/recipe.sh builds every flora grid)
        ,
        .run = command,
    },
};
