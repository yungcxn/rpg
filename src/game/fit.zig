// the one fit and align routine every text box goes through: a text's drawn px read from the
// font sheet per face (shadow, cursive lean, wave), the box's inner size taken from the art's
// own edges, a margin of `margin` px between any drawn px and the box edge, the proven rows
// (dialogue.Rows) for the wrap, left, center or right alignment, and a comptime check of the
// widest content: an overflow is a compile error, never a runtime clip
const std = @import("std");
const art = @import("art.zig");
const text = @import("text.zig");
const dialogue = @import("dialogue.zig");

const tile_px = art.tile_px;
const glyph_count = art.font.chars.len;

pub const margin = 1;
pub const Align = enum { left, center, right };

pub const Look = struct {
    plain: art.font.Face = .plain,
    bold: art.font.Face = .bold,
    drop: bool = false,
    line: u8 = art.font.line,
};

const Inked = struct { x0: u8, x1: u8, y0: u8, y1: u8 };

const inked = blk: {
    @setEvalBranchQuota(10_000_000);
    var table: std.EnumArray(art.font.Face, [glyph_count]Inked) = .initUndefined();
    for (std.enums.values(art.font.Face)) |face| {
        var row: [glyph_count]Inked = undefined;
        const top = @as(usize, art.font.rows.get(face)) * tile_px;
        for (&row, 0..) |*box, i| {
            box.* = .{ .x0 = tile_px, .x1 = 0, .y0 = tile_px, .y1 = 0 };
            for (0..tile_px) |y| for (0..tile_px) |x| {
                if (art.pixel(i * tile_px + x, top + y) == 0) continue;
                box.x0 = @min(box.x0, x);
                box.x1 = @max(box.x1, x + 1);
                box.y0 = @min(box.y0, y);
                box.y1 = @max(box.y1, y + 1);
            };
        }
        table.set(face, row);
    }
    break :blk table;
};

pub const Extent = struct {
    left: i32 = std.math.maxInt(i32),
    right: i32 = std.math.minInt(i32),
    top: i32 = std.math.maxInt(i32),
    bottom: i32 = std.math.minInt(i32),

    pub fn empty(self: Extent) bool {
        return self.left > self.right;
    }

    pub fn width(self: Extent) i32 {
        return if (self.empty()) 0 else self.right - self.left;
    }

    pub fn height(self: Extent) i32 {
        return if (self.empty()) 0 else self.bottom - self.top;
    }

    fn take(self: *Extent, x0: i32, x1: i32, y0: i32, y1: i32) void {
        self.left = @min(self.left, x0);
        self.right = @max(self.right, x1);
        self.top = @min(self.top, y0);
        self.bottom = @max(self.bottom, y1);
    }
};

fn faces_of(style: text.Style, look: Look) [2]?art.font.Face {
    return switch (style) {
        .plain => .{ look.plain, null },
        .bold => .{ look.bold, if (look.bold == .bold) .gild else null },
        .cursive => .{ .cursive, null },
    };
}

pub fn extent(block: []const u8, look: Look) Extent {
    var found: Extent = .{};
    var style: text.Style = .plain;
    var row: i32 = 0;
    var word_x: i32 = 0;
    var pen: text.Pen = .{};
    for (block) |ch| {
        if (ch == '\n' or ch == ' ') {
            word_x += pen.right + text.space;
            if (ch == '\n') {
                row += 1;
                word_x = 0;
            }
            pen = .{};
            continue;
        }
        if (text.marker(ch)) |marked| {
            style = text.toggle(style, marked);
            continue;
        }

        const glyph = art.glyph_index(ch) orelse continue;
        const plain_gild = style == .plain and look.plain == .gild;
        const put = pen.put(text.width(glyph, if (plain_gild) .bold else style), style);
        const lead: i32 = if (style == .cursive) art.font.cursive_lead else 0;
        const x = word_x + put - lead;
        const y = row * look.line;
        const rise: i32 = if (style == .cursive) text.wave_rise else 0;
        const fall: i32 = if (look.drop) text.drop_px else 0;
        for (faces_of(style, look)) |maybe| {
            const face = maybe orelse continue;
            const box = inked.get(face)[glyph];
            found.take(x + box.x0, x + box.x1, y + box.y0 - rise, y + box.y1 + fall);
        }
    }

    return found;
}

fn bleed(look: Look, used: std.EnumSet(text.Style)) struct { left: i32, right: i32 } {
    @setEvalBranchQuota(1_000_000);
    var left: i32 = 0;
    var right: i32 = 0;
    for (std.enums.values(text.Style)) |style| {
        if (!used.contains(style)) continue;
        const lead: i32 = if (style == .cursive) art.font.cursive_lead else 0;
        const lean: i32 = if (style == .cursive) text.slant else 0;
        const plain_gild = style == .plain and look.plain == .gild;
        for (0..glyph_count) |glyph| {
            const pen_width = text.width(@intCast(glyph), if (plain_gild) .bold else style);
            for (faces_of(style, look)) |maybe| {
                const face = maybe orelse continue;
                const box = inked.get(face)[glyph];
                left = @max(left, lead - box.x0);
                right = @max(right, box.x1 - lead - pen_width - lean);
            }
        }
    }

    return .{ .left = left, .right = right };
}

pub const Space = struct {
    w: u16,
    h: u16 = 0,
    edge: u8 = margin,

    pub fn limit(self: Space, look: Look, used: std.EnumSet(text.Style), from: ?u16) u16 {
        const b = bleed(look, used);
        const start: i32 = if (from) |x| x else self.edge + b.left;
        return @intCast(@max(0, @as(i32, self.w) - self.edge - b.right - start));
    }

    pub fn x_at(self: Space, e: Extent, how: Align) i32 {
        const room: i32 = self.w;
        return switch (how) {
            .left => self.edge - e.left,
            .center => @divFloor(room - e.width(), 2) - e.left,
            .right => room - self.edge - e.right,
        };
    }

    pub fn x_of(self: Space, row: []const u8, look: Look, how: Align) i32 {
        const e = extent(row, look);
        if (e.empty()) return 0;
        return self.x_at(e, how);
    }

    pub fn y_at(self: Space, e: Extent) i32 {
        return @divFloor(@as(i32, self.h) - e.height(), 2) - e.top;
    }

    pub fn y_of(self: Space, block: []const u8, look: Look) i32 {
        const e = extent(block, look);
        if (e.empty()) return 0;
        return self.y_at(e);
    }

    pub fn fits_at(self: Space, x: i32, y: i32, block: []const u8, look: Look) bool {
        const e = extent(block, look);
        if (e.empty()) return true;
        if (!self.across(x, e)) return false;
        if (self.h == 0) return true;
        return y + e.top >= self.edge and y + e.bottom <= @as(i32, self.h) - self.edge;
    }

    pub fn across(self: Space, x: i32, e: Extent) bool {
        return x + e.left >= self.edge and x + e.right <= @as(i32, self.w) - self.edge;
    }

    pub const Stack = struct {
        above: ?Extent = null,
        index: i32 = 0,
        whole: Extent = .{},

        pub fn push(self: *Stack, space: Space, e: Extent, how: Align, line: i32) bool {
            const x = if (e.empty()) 0 else space.x_at(e, how);
            const placed: Extent = if (e.empty()) .{} else .{
                .left = e.left,
                .right = e.right,
                .top = e.top + self.index * line,
                .bottom = e.bottom + self.index * line,
            };
            const apart = if (self.above) |prev|
                e.empty() or prev.bottom <= placed.top
            else
                true;
            self.above = if (e.empty()) null else placed;
            self.index += 1;
            if (!e.empty()) self.whole.take(placed.left, placed.right, placed.top, placed.bottom);
            return space.across(x, e) and apart;
        }

        pub fn done(self: Stack, space: Space) bool {
            return space.h == 0 or self.whole.height() + 2 * space.edge <= space.h;
        }
    };

    pub fn fits(self: Space, block: []const u8, look: Look, how: Align) bool {
        var rows = std.mem.splitScalar(u8, block, '\n');
        var stack: Stack = .{};
        var ok = true;
        while (rows.next()) |row| ok = stack.push(self, extent(row, look), how, look.line) and ok;
        return ok and stack.done(self);
    }

    pub fn require(
        comptime self: Space,
        comptime block: []const u8,
        comptime look: Look,
        comptime how: Align,
        comptime what: []const u8,
    ) void {
        if (self.fits(block, look, how)) return;

        const e = extent(block, look);
        const msg = "{s}: text over its box ({d}x{d} drawn px, box {d}x{d}, margin {d}): {s}";
        @compileError(std.fmt.comptimePrint(msg, .{
            what, e.width(), e.height(), self.w, self.h, self.edge, block,
        }));
    }

    pub fn require_at(
        comptime self: Space,
        comptime x: i32,
        comptime y: i32,
        comptime block: []const u8,
        comptime look: Look,
        comptime what: []const u8,
    ) void {
        if (self.fits_at(x, y, block, look)) return;

        const e = extent(block, look);
        const msg = "{s}: text over its box (drawn x {d} to {d}, y {d} to {d} from origin " ++
            "{d},{d}, box {d}x{d}, margin {d}): {s}";
        @compileError(std.fmt.comptimePrint(msg, .{
            what, e.left, e.right, e.top, e.bottom, x, y, self.w, self.h, self.edge, block,
        }));
    }

    pub const WrapError = error{ WordTooWide, TooManyRows };

    pub fn try_wrap(
        comptime self: Space,
        comptime words: []const u8,
        comptime look: Look,
        comptime from: ?u16,
        comptime max_rows: u8,
    ) WrapError![]const u8 {
        comptime {
            @setEvalBranchQuota(1_000_000);
            var used: std.EnumSet(text.Style) = .initOne(.plain);
            for (words) |ch| if (text.marker(ch)) |marked| used.insert(marked);

            const px_limit = self.limit(look, used, from);
            var laid: []const u8 = "";
            var rows: dialogue.Rows = .{ .limit = px_limit, .max_rows = max_rows };
            var style: text.Style = if (look.plain == .gild) .bold else .plain;
            var it = std.mem.tokenizeScalar(u8, words, ' ');
            while (it.next()) |word| {
                const w = text.word_px(word, &style);
                if (w > px_limit) return error.WordTooWide;

                switch (rows.place(w)) {
                    .first => {},
                    .space => laid = laid ++ " ",
                    .row => laid = laid ++ "\n",
                    .page => return error.TooManyRows,
                }
                laid = laid ++ word;
            }

            return laid;
        }
    }

    pub fn wrap(
        comptime self: Space,
        comptime words: []const u8,
        comptime look: Look,
        comptime from: ?u16,
        comptime max_rows: u8,
    ) []const u8 {
        return self.try_wrap(words, look, from, max_rows) catch |err| {
            const msg = "{s} in a box of {d} px, {d} rows at most: {s}";
            const args = .{ @errorName(err), self.w, max_rows, words };
            @compileError(std.fmt.comptimePrint(msg, args));
        };
    }
};
pub const Rect = struct { x: u16, y: u16, w: u16, h: u16 };

pub const Atlas = enum { sheet, menu };

fn atlas_pixel(comptime atlas: Atlas, x: usize, y: usize) u8 {
    if (atlas == .sheet) return art.pixel(x, y);

    const word = art.menu.texels[y * art.menu.w + x / 8];
    return @intCast(word >> @intCast(x % 8 * 4) & 0xf);
}

pub fn runs_around(pixels: anytype, seed_x: usize, seed_y: usize) Rect {
    const color = pixels.at(seed_x, seed_y);
    var x0: usize = seed_x;
    while (x0 > 0 and pixels.at(x0 - 1, seed_y) == color) x0 -= 1;

    var x1: usize = seed_x + 1;
    while (pixels.at(x1, seed_y) == color) x1 += 1;

    var y0: usize = seed_y;
    while (y0 > 0 and pixels.at(seed_x, y0 - 1) == color) y0 -= 1;

    var y1: usize = seed_y + 1;
    while (pixels.at(seed_x, y1) == color) y1 += 1;

    return .{
        .x = @intCast(x0),
        .y = @intCast(y0),
        .w = @intCast(x1 - x0),
        .h = @intCast(y1 - y0),
    };
}

pub fn flat_rect(
    comptime atlas: Atlas,
    comptime cell: u32,
    comptime seed_x: u16,
    comptime seed_y: u16,
) Rect {
    @setEvalBranchQuota(1_000_000);
    const origin: art.Cell = @bitCast(cell);
    const Pixels = struct {
        left: usize,
        top: usize,

        fn at(self: @This(), x: usize, y: usize) u8 {
            return atlas_pixel(atlas, self.left + x, self.top + y);
        }
    };
    const pixels: Pixels = .{
        .left = @as(usize, origin.tx) * tile_px,
        .top = @as(usize, origin.ty) * tile_px,
    };
    return runs_around(pixels, seed_x, seed_y);
}

pub fn px_bounds(s: art.Sprite) [4]f32 {
    const at: art.Cell = @bitCast(s.cell);
    var b = [4]f32{ tile_px, tile_px, 0, 0 };
    for (0..tile_px) |y| for (0..tile_px) |x| {
        const left = @as(usize, at.tx) * tile_px;
        const top = @as(usize, at.ty) * tile_px;
        if (art.pixel(left + x, top + y) == 0) continue;
        const fx: f32 = @floatFromInt(x);
        const fy: f32 = @floatFromInt(y);
        b = .{ @min(b[0], fx), @min(b[1], fy), @max(b[2], fx + 1), @max(b[3], fy + 1) };
    };
    return .{ s.x + b[0], s.y + b[1], s.x + b[2], s.y + b[3] };
}

test "extent: the drawn px of every look match the sprites ink draws" {
    const ink = @import("scene/ink.zig");
    const samples = [_][]const u8{
        "Ag", "Hello, _world_ and *bold*", "Grain\nAgainst", "x _y_z", "*Feather*weight _j_",
    };
    const looks = [_]Look{ .{}, .{ .plain = .gild }, .{ .plain = .dark }, .{ .drop = true } };
    var buf: [64]art.Sprite = undefined;
    for (looks) |look| for (samples) |sample| {
        const setting: ink.Ink = .{ .plain = look.plain, .bold = look.bold };
        const n = ink.text_at(&buf, sample, 0, 0, setting);
        var want = [4]f32{ 1e9, 1e9, -1e9, -1e9 };
        for (buf[0..n]) |s| {
            const b = px_bounds(s);
            want[0] = @min(want[0], b[0]);
            want[1] = @min(want[1], b[1]);
            want[2] = @max(want[2], b[2]);
            want[3] = @max(want[3], b[3]);
        }
        const e = extent(sample, look);
        try std.testing.expectEqual(@as(i32, @intFromFloat(want[0])), e.left);
        try std.testing.expectEqual(@as(i32, @intFromFloat(want[2])), e.right);
        try std.testing.expect(e.top <= @as(i32, @intFromFloat(want[1])));
        try std.testing.expect(e.bottom >= @as(i32, @intFromFloat(want[3])));
    };
}

test "extent: a shadow face reaches one px past the pen, a dark one does not" {
    const a = art.glyph_index('A').?;
    const pen: i32 = text.width(a, .plain);
    try std.testing.expectEqual(pen + 1, extent("A", .{}).right);
    try std.testing.expectEqual(pen, extent("A", .{ .plain = .dark }).right);
    try std.testing.expect(extent("", .{}).empty());
    try std.testing.expectEqual(@as(i32, 0), extent(" ", .{}).width());
}

test "space: the margin is a px on every side, shadow included" {
    const look: Look = .{};
    const drawn: u16 = @intCast(extent("Hello", look).width());
    try std.testing.expect(!(Space{ .w = drawn + 1 }).fits("Hello", look, .center));
    try std.testing.expect((Space{ .w = drawn + 2 }).fits("Hello", look, .center));
    try std.testing.expect(!(Space{ .w = drawn + 1 }).fits("Hello", look, .left));
    try std.testing.expect((Space{ .w = drawn + 2, .edge = 0 }).fits("Hello", look, .left));
    const tall = extent("Hello", look).height();
    try std.testing.expect(!(Space{ .w = 99, .h = @intCast(tall + 1) }).fits("Hello", look, .left));
    try std.testing.expect((Space{ .w = 99, .h = @intCast(tall + 2) }).fits("Hello", look, .left));
}

test "space: left, center and right put the drawn px to the margin, the middle, the far margin" {
    const look: Look = .{};
    const space: Space = .{ .w = 60, .h = 20 };
    const e = extent("Go on", look);
    try std.testing.expectEqual(@as(i32, margin), space.x_of("Go on", look, .left) + e.left);
    try std.testing.expectEqual(
        @as(i32, 60 - margin),
        space.x_of("Go on", look, .right) + e.right,
    );
    const centered = space.x_of("Go on", look, .center);
    const gap_left = centered + e.left;
    const gap_right = 60 - (centered + e.right);
    try std.testing.expect(gap_left == gap_right or gap_left + 1 == gap_right);
    const y = space.y_of("Go on", look);
    const room_top = y + extent("Go on", look).top;
    const room_bottom = 20 - (y + extent("Go on", look).bottom);
    try std.testing.expect(room_top == room_bottom or room_top + 1 == room_bottom);
}

test "space: rows do not overlap, a tight pitch does not fit" {
    const tight: Look = .{ .line = 9 };
    try std.testing.expect(!(Space{ .w = 99 }).fits("Ag\nAg", tight, .left));
    try std.testing.expect((Space{ .w = 99 }).fits("Ag\nAg", .{}, .left));
}

test "wrap: rows within the box by the proven rows, a long word or too many rows is an error" {
    const space: Space = .{ .w = 60 };
    const look: Look = .{};
    const laid = comptime space.wrap("one two three four five six seven", look, null, 6);
    var rows = std.mem.splitScalar(u8, laid, '\n');
    while (rows.next()) |row| try std.testing.expect(space.fits(row, look, .left));
    try std.testing.expect(std.mem.count(u8, laid, "\n") >= 1);
    const long = comptime space.try_wrap("Supercalifragilisticexpialidocious", look, null, 6);
    try std.testing.expectError(error.WordTooWide, long);
    const many = comptime space.try_wrap("one two three four five six seven", look, null, 2);
    try std.testing.expectError(error.TooManyRows, many);
    const narrow: Space = .{ .w = 1, .edge = 2 };
    const squeezed = comptime narrow.try_wrap("a", look, null, 6);
    try std.testing.expectError(error.WordTooWide, squeezed);
    try std.testing.expectEqual(@as(u16, 0), narrow.limit(look, .initOne(.plain), 40));
}

test "flat_rect: the run of one color around a seed, in sprite px" {
    const P = art.plate;
    const left = comptime flat_rect(.sheet, P.middle[0][0], 15, 8);
    try std.testing.expectEqual(@as(u16, 5), left.x);
}
