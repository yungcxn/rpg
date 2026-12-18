//! text layout over a game's font: the pen, the walk, drawn extents, boxes that fit and wrap

// the pen and the row breaks over its widths are proven in proofs/Proofs/Wrap.lean
// (test/vector.zig ties the model to this code)
const std = @import("std");

pub const Align = enum { left, center, right };
// the px kept clear inside a box on every side
pub const margin = 1;

// what Font declares:
// - Style: the markup styles, an enum with a plain tag; marker(ch) ?Style: the char that
//   toggles one (it draws nothing)
// - Look: a box's faces, with a line field (the row pitch, px)
// - gap: px between glyphs, space: px between words, kern: px after a leaning run
// - glyph_index(ch) ?u8 and glyph_count; width(glyph, Style) u8: the pen's advance
// - pen_style(Style, Look) Style: the style whose widths a style takes in a look
// - lean(Style) u8: px a style reaches right of its pen (a slant), lead(Style) i32: px it
//   draws left of it, rise(Style) i32: px it may lift, drop(Look) i32: px a look may sink
// - faces(Style, Look) [2]?Face: the faces drawn for a style; box(Face, glyph) with the inked
//   x0, x1, y0, y1 of that glyph's cell
pub fn Layout(comptime Font: type) type {
    return struct {
        const Style = Font.Style;
        const Look = Font.Look;

        pub const Pen = struct {
            x: u16 = 0,
            right: u16 = 0,
            prev: ?Style = null,

            pub fn put(self: *Pen, glyph_width: u8, style: Style) u16 {
                if (self.prev) |prev| {
                    if (prev != style and Font.lean(prev) > 0) self.x += Font.kern;
                }

                const glyph_x = self.x;
                self.x += glyph_width + Font.gap;
                self.right = glyph_x + glyph_width + Font.lean(style);
                self.prev = style;
                return glyph_x;
            }
        };

        pub fn toggle(current: Style, marked: Style) Style {
            return if (current == marked) .plain else marked;
        }

        // a char of a text where the pen put it: x from the text's left, its row; glyph null
        // for a space, a row break, a marker or a char the font lacks
        pub const Placed = struct { ch: u8, glyph: ?u8, style: Style, x: i32, row: u16 };

        // every char of a text in order, glyphs placed by the pen, words a space apart
        pub const Walk = struct {
            chars: []const u8,
            look: Look,
            i: usize = 0,
            style: Style = .plain,
            row: u16 = 0,
            word_x: i32 = 0,
            pen: Pen = .{},

            // FIXME perf: not inlined: a call and a 16 B ?Placed through memory per char (lettering
            //   text_at and extent)
            //   fix: `inline fn` (2-3 callers)
            //   gain: text_at 3.0-3.4 -> 2.3 ns a char (probe/micro-view/ui/tb_inl): ~0.3 us a menu
            //   frame
            pub fn next(self: *Walk) ?Placed {
                if (self.i == self.chars.len) return null;
                const ch = self.chars[self.i];
                self.i += 1;

                if (ch == '\n' or ch == ' ') {
                    self.word_x += self.pen.right + Font.space;
                    if (ch == '\n') {
                        self.row += 1;
                        self.word_x = 0;
                    }
                    self.pen = .{};
                    return self.blank(ch);
                }
                if (Font.marker(ch)) |marked| {
                    self.style = toggle(self.style, marked);
                    return self.blank(ch);
                }

                const glyph = Font.glyph_index(ch) orelse return self.blank(ch);
                const advance = Font.width(glyph, Font.pen_style(self.style, self.look));
                const put = self.pen.put(advance, self.style);
                const x = self.word_x + put;
                return .{ .ch = ch, .glyph = glyph, .style = self.style, .x = x, .row = self.row };
            }

            fn blank(self: *const Walk, ch: u8) Placed {
                const x = self.word_x;
                return .{ .ch = ch, .glyph = null, .style = self.style, .x = x, .row = self.row };
            }
        };

        pub fn word_px(word: []const u8, style: *Style) u16 {
            var pen: Pen = .{};
            for (word) |ch| {
                if (Font.marker(ch)) |marked| {
                    style.* = toggle(style.*, marked);
                    continue;
                }

                const glyph = Font.glyph_index(ch) orelse continue;
                _ = pen.put(Font.width(glyph, style.*), style.*);
            }
            return pen.right;
        }

        pub fn line_px(line: []const u8) u16 {
            return line_px_from(line, .plain);
        }

        pub fn line_px_from(line: []const u8, from: Style) u16 {
            var style = from;
            var px: u16 = 0;
            var words = std.mem.tokenizeScalar(u8, line, ' ');
            var first = true;
            while (words.next()) |word| {
                if (!first) px += Font.space;
                px += word_px(word, &style);
                first = false;
            }
            return px;
        }

        // a compile error for a char the font lacks or a style run left open or nested
        pub fn check(comptime words: []const u8) void {
            comptime var style: Style = .plain;
            inline for (words) |ch| {
                if (comptime Font.marker(ch)) |marked| {
                    if (style != .plain and style != marked) {
                        @compileError("a style run inside another in: " ++ words);
                    }
                    style = toggle(style, marked);
                    continue;
                }

                const lacks_glyph = ch != ' ' and ch != '\n' and Font.glyph_index(ch) == null;
                if (lacks_glyph) {
                    @compileError("no glyph for '" ++ [_]u8{ch} ++ "' in: " ++ words);
                }
            }
            if (style != .plain) @compileError("a style run left open in: " ++ words);
        }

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

        // the px a block draws in a look, from its pen origin
        pub fn extent(block: []const u8, look: Look) Extent {
            var found: Extent = .{};
            var walk: Walk = .{ .chars = block, .look = look };
            while (walk.next()) |at| {
                const glyph = at.glyph orelse continue;

                const x = at.x - Font.lead(at.style);
                const y = @as(i32, at.row) * look.line;
                const rise = Font.rise(at.style);
                const fall = Font.drop(look);

                for (Font.faces(at.style, look)) |maybe| {
                    const face = maybe orelse continue;
                    const box = Font.box(face, glyph);
                    found.take(x + box.x0, x + box.x1, y + box.y0 - rise, y + box.y1 + fall);
                }
            }

            return found;
        }

        // the most any glyph of the styles used draws past its pen, left and right
        fn bleed(look: Look, used: std.EnumSet(Style)) struct { left: i32, right: i32 } {
            @setEvalBranchQuota(1_000_000);
            var left: i32 = 0;
            var right: i32 = 0;
            for (std.enums.values(Style)) |style| {
                if (!used.contains(style)) continue;

                const lead = Font.lead(style);
                const lean: i32 = Font.lean(style);
                for (0..Font.glyph_count) |glyph| {
                    const pen_width = Font.width(@intCast(glyph), Font.pen_style(style, look));
                    for (Font.faces(style, look)) |maybe| {
                        const face = maybe orelse continue;
                        const box = Font.box(face, glyph);
                        left = @max(left, lead - box.x0);
                        right = @max(right, box.x1 - lead - pen_width - lean);
                    }
                }
            }

            return .{ .left = left, .right = right };
        }

        // a box text is fitted, aligned and wrapped in; h 0 leaves the height free
        pub const Space = struct {
            w: u16,
            h: u16 = 0,
            edge: u8 = margin,

            // the px a row may take from `from` (else the left edge) to the right edge
            pub fn limit(self: Space, look: Look, used: std.EnumSet(Style), from: ?u16) u16 {
                const reach = bleed(look, used);
                const start: i32 = if (from) |x| x else self.edge + reach.left;
                return @intCast(@max(0, @as(i32, self.w) - self.edge - reach.right - start));
            }

            pub fn x_at(self: Space, drawn: Extent, how: Align) i32 {
                const room: i32 = self.w;
                return switch (how) {
                    .left => self.edge - drawn.left,
                    .center => @divFloor(room - drawn.width(), 2) - drawn.left,
                    .right => room - self.edge - drawn.right,
                };
            }

            pub fn x_of(self: Space, row: []const u8, look: Look, how: Align) i32 {
                const drawn = extent(row, look);
                if (drawn.empty()) return 0;
                return self.x_at(drawn, how);
            }

            pub fn y_at(self: Space, drawn: Extent) i32 {
                return @divFloor(@as(i32, self.h) - drawn.height(), 2) - drawn.top;
            }

            pub fn y_of(self: Space, block: []const u8, look: Look) i32 {
                const drawn = extent(block, look);
                if (drawn.empty()) return 0;
                return self.y_at(drawn);
            }

            fn fits_at(self: Space, x: i32, y: i32, block: []const u8, look: Look) bool {
                const drawn = extent(block, look);
                if (drawn.empty()) return true;
                if (!self.across(x, drawn)) return false;
                if (self.h == 0) return true;

                const bottom_limit = @as(i32, self.h) - self.edge;
                return y + drawn.top >= self.edge and y + drawn.bottom <= bottom_limit;
            }

            pub fn across(self: Space, x: i32, drawn: Extent) bool {
                const right_limit = @as(i32, self.w) - self.edge;
                return x + drawn.left >= self.edge and x + drawn.right <= right_limit;
            }

            // rows placed one under another: each within the box across, none overlapping
            // the one above, all of them within its height
            pub const Stack = struct {
                above: ?Extent = null,
                index: i32 = 0,
                whole: Extent = .{},

                pub fn push(self: *Stack, space: Space, row: Extent, how: Align, line: i32) bool {
                    const shift = self.index * line;
                    self.index += 1;
                    if (row.empty()) {
                        self.above = null;
                        return true;
                    }

                    const placed: Extent = .{
                        .left = row.left,
                        .right = row.right,
                        .top = row.top + shift,
                        .bottom = row.bottom + shift,
                    };
                    const apart = if (self.above) |above| above.bottom <= placed.top else true;
                    self.above = placed;
                    self.whole.take(placed.left, placed.right, placed.top, placed.bottom);
                    return space.across(space.x_at(row, how), row) and apart;
                }

                pub fn done(self: Stack, space: Space) bool {
                    return space.h == 0 or self.whole.height() + 2 * space.edge <= space.h;
                }
            };

            pub fn fits(self: Space, block: []const u8, look: Look, how: Align) bool {
                var rows = std.mem.splitScalar(u8, block, '\n');
                var stack: Stack = .{};
                var all_fit = true;
                while (rows.next()) |row| {
                    all_fit = stack.push(self, extent(row, look), how, look.line) and all_fit;
                }
                return all_fit and stack.done(self);
            }

            pub fn require(
                comptime self: Space,
                comptime block: []const u8,
                comptime look: Look,
                comptime how: Align,
                comptime what: []const u8,
            ) void {
                if (self.fits(block, look, how)) return;

                const drawn = extent(block, look);
                const msg = "{s}: text over its box ({d}x{d} drawn px, box {d}x{d}, " ++
                    "margin {d}): {s}";
                @compileError(std.fmt.comptimePrint(msg, .{
                    what, drawn.width(), drawn.height(), self.w, self.h, self.edge, block,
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

                const drawn = extent(block, look);
                const msg = "{s}: text over its box (drawn x {d} to {d}, y {d} to {d} " ++
                    "from origin {d},{d}, box {d}x{d}, margin {d}): {s}";
                @compileError(std.fmt.comptimePrint(msg, .{
                    what,   drawn.left, drawn.right, drawn.top, drawn.bottom, x, y,
                    self.w, self.h,     self.edge,   block,
                }));
            }

            const WrapError = error{ WordTooWide, TooManyRows };

            pub fn try_wrap(
                comptime self: Space,
                comptime words: []const u8,
                comptime look: Look,
                comptime from: ?u16,
                comptime max_rows: u8,
            ) WrapError![]const u8 {
                comptime {
                    @setEvalBranchQuota(1_000_000);
                    var used: std.EnumSet(Style) = .initOne(.plain);
                    for (words) |ch| if (Font.marker(ch)) |marked| used.insert(marked);

                    const px_limit = self.limit(look, used, from);
                    var laid: []const u8 = "";
                    var rows: Rows = .{ .limit = px_limit, .max_rows = max_rows };
                    var style = Font.pen_style(.plain, look);
                    var tokens = std.mem.tokenizeScalar(u8, words, ' ');
                    while (tokens.next()) |word| {
                        const word_width = word_px(word, &style);
                        if (word_width > px_limit) return error.WordTooWide;

                        switch (rows.place(word_width)) {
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

        const Break = enum { first, space, row, page };

        // words of known widths into rows of `limit` px a space apart, `max_rows` a page
        pub const Rows = struct {
            px: u16 = 0,
            open: bool = false,
            done: u8 = 0,
            limit: u16,
            max_rows: u8,

            pub fn place(self: *Rows, word_width: u16) Break {
                if (!self.open) {
                    self.open = true;
                    self.px = word_width;
                    return .first;
                }
                if (self.px + Font.space + word_width <= self.limit) {
                    self.px += Font.space + word_width;
                    return .space;
                }

                self.px = word_width;
                self.done += 1;
                if (self.done < self.max_rows) return .row;

                self.done = 0;
                return .page;
            }
        };
    };
}

// a font of 4 px wide glyphs (j 2 px) in a 1 px shadow face, inked a row down to the baseline
// 6; underscores mark a style leaning 2 px that draws 1 px left of its pen
const TestFont = struct {
    pub const Style = enum { plain, lean };
    pub const Face = enum { ink, shadow };
    pub const Look = struct { line: u8 = 8, shadow: bool = true };
    pub const gap = 1;
    pub const space = 3;
    pub const kern = 1;
    pub const glyph_count = 3;

    pub fn marker(ch: u8) ?Style {
        return if (ch == '_') .lean else null;
    }

    pub fn glyph_index(ch: u8) ?u8 {
        return switch (ch) {
            'a' => 0,
            'g' => 1,
            'j' => 2,
            else => null,
        };
    }

    pub fn width(glyph: u8, _: Style) u8 {
        return if (glyph == 2) 2 else 4;
    }

    fn pen_style(style: Style, _: Look) Style {
        return style;
    }

    pub fn lean(style: Style) u8 {
        return if (style == .lean) 2 else 0;
    }

    pub fn lead(style: Style) i32 {
        return if (style == .lean) 1 else 0;
    }

    pub fn rise(_: Style) i32 {
        return 0;
    }

    pub fn drop(_: Look) i32 {
        return 0;
    }

    pub fn faces(_: Style, look: Look) [2]?Face {
        return .{ .ink, if (look.shadow) .shadow else null };
    }

    pub fn box(face: Face, glyph: usize) struct { x0: i32, x1: i32, y0: i32, y1: i32 } {
        const glyph_width: i32 = width(@intCast(glyph), .plain);
        const deep: i32 = if (glyph == 1) 8 else 6;
        const shade: i32 = @intFromBool(face == .shadow);
        return .{ .x0 = shade, .x1 = glyph_width + shade, .y0 = 1 + shade, .y1 = deep + shade };
    }
};
const test_layout = Layout(TestFont);

test "pen: gaps between glyphs, a kern after a leaning run, its lean past the last glyph" {
    const t = std.testing;
    var pen: test_layout.Pen = .{};
    try t.expectEqual(@as(u16, 0), pen.put(4, .plain));
    try t.expectEqual(@as(u16, 5), pen.put(3, .lean));
    try t.expectEqual(@as(u16, 10), pen.right);
    try t.expectEqual(@as(u16, 9), pen.put(2, .lean));
    try t.expectEqual(@as(u16, 13), pen.put(1, .plain));
    try t.expectEqual(@as(u16, 14), pen.right);
}

test "words: markers take no px, styles carry over to the next word, words a space apart" {
    const t = std.testing;
    var style: TestFont.Style = .plain;
    try t.expectEqual(@as(u16, 4), test_layout.word_px("a", &style));
    try t.expectEqual(@as(u16, 6), test_layout.word_px("_a", &style));
    try t.expectEqual(TestFont.Style.lean, style);
    try t.expectEqual(@as(u16, 6), test_layout.word_px("a_", &style));
    try t.expectEqual(TestFont.Style.plain, style);
    try t.expectEqual(@as(u16, 4 + 3 + 4), test_layout.line_px("a a"));
    var walk: test_layout.Walk = .{ .chars = "a _j\na", .look = .{} };
    const want_xs = [_]?i32{ 0, null, null, 7, null, 0 };
    for (want_xs) |want| {
        const at = walk.next().?;
        if (want) |x| try t.expectEqual(x, at.x) else try t.expectEqual(@as(?u8, null), at.glyph);
    }
    try t.expectEqual(@as(u16, 1), walk.row);
    try t.expectEqual(@as(?test_layout.Placed, null), walk.next());
}

test "extent: the inked px of every face, a leaning glyph drawn left of its pen" {
    const t = std.testing;
    const drawn = test_layout.extent("ag", .{});
    try t.expectEqual(@as(i32, 0), drawn.left);
    try t.expectEqual(@as(i32, 4 + 1 + 4 + 1), drawn.right);
    try t.expectEqual(@as(i32, 1), drawn.top);
    try t.expectEqual(@as(i32, 9), drawn.bottom);
    try t.expectEqual(@as(i32, 9), test_layout.extent("ag", .{ .shadow = false }).right);
    try t.expectEqual(@as(i32, -1), test_layout.extent("_a_", .{ .shadow = false }).left);
    try t.expect(test_layout.extent("", .{}).empty());
    try t.expectEqual(@as(i32, 0), test_layout.extent(" ", .{}).width());
}

test "space: the margin on every side, left center right, rows apart, wrap and its errors" {
    const t = std.testing;
    const Space = test_layout.Space;
    const look: TestFont.Look = .{};
    const drawn: u16 = @intCast(test_layout.extent("aa", look).width());
    try t.expect(!(Space{ .w = drawn + 1 }).fits("aa", look, .center));
    try t.expect((Space{ .w = drawn + 2 }).fits("aa", look, .center));
    try t.expect((Space{ .w = drawn + 1, .edge = 0 }).fits("aa", look, .left));
    const tall = test_layout.extent("aa", look).height();
    try t.expect(!(Space{ .w = 99, .h = @intCast(tall + 1) }).fits("aa", look, .left));
    try t.expect((Space{ .w = 99, .h = @intCast(tall + 2) }).fits("aa", look, .left));

    const box: Space = .{ .w = 40, .h = 20 };
    const aj = test_layout.extent("aj", look);
    try t.expectEqual(@as(i32, margin), box.x_of("aj", look, .left) + aj.left);
    try t.expectEqual(@as(i32, 40 - margin), box.x_of("aj", look, .right) + aj.right);
    const gap_left = box.x_of("aj", look, .center) + aj.left;
    const gap_right = 40 - (box.x_of("aj", look, .center) + aj.right);
    try t.expect(gap_left == gap_right or gap_left + 1 == gap_right);
    const room_top = box.y_of("aj", look) + aj.top;
    const room_bottom = 20 - (box.y_of("aj", look) + aj.bottom);
    try t.expect(room_top == room_bottom or room_top + 1 == room_bottom);

    // g reaches 9 px down: on a 7 px pitch it meets the row under it
    try t.expect(!(Space{ .w = 99 }).fits("g\ng", .{ .line = 7 }, .left));
    try t.expect((Space{ .w = 99 }).fits("g\ng", look, .left));

    const narrow: Space = .{ .w = 24 };
    const laid = comptime narrow.wrap("a a a a a a", look, null, 6);
    var rows = std.mem.splitScalar(u8, laid, '\n');
    while (rows.next()) |row| try t.expect(narrow.fits(row, look, .left));
    try t.expect(std.mem.count(u8, laid, "\n") >= 1);
    const long = comptime narrow.try_wrap("aaaaaa", look, null, 6);
    try t.expectError(error.WordTooWide, long);
    const many = comptime narrow.try_wrap("a a a a a a a a a a", look, null, 2);
    try t.expectError(error.TooManyRows, many);
    const squeezed: Space = .{ .w = 1, .edge = 2 };
    try t.expectEqual(@as(u16, 0), squeezed.limit(look, .initOne(.plain), 40));
}
