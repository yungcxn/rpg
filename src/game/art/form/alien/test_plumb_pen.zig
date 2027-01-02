//! tests: what Plumb's pen draws, px for px as the picked scenes drew it

const std = @import("std");
const palette = @import("palette");
const plumb_pen = @import("plumb_pen.zig");

const t = std.testing;
/// a line a case: <rule><level> <its numbers> : <x>,<y>,<letter> .., every letter a color;
/// written by agent/workfiles/art/alien/game/plumbpen_moves.py data
const picked = @embedFile("test_plumb_pen.txt");
const letters = ".kwnrugolspbiyeW";

const side = 400;
const middle = side / 2;
const Page = struct {
    px: [side][side]palette.Color = @splat(@splat(.clear)),

    pub fn put(self: *Page, x: f64, y: f64, color: palette.Color) void {
        self.px[@intFromFloat(y + middle)][@intFromFloat(x + middle)] = color;
    }
};

const Rule = enum {
    stone,
    cord,
    sliver,
    smear,
    grass,
    spiral,
    wake,
    steal,
    strokes,
    moon,
    needle,
    ring,
    glow,
    tie,
};

fn whole(number: f64) u32 {
    return @intFromFloat(number);
}

fn draw(page: *Page, rule: Rule, level: u2, q: []const f64) void {
    switch (rule) {
        .stone => plumb_pen.stone(page, level, .{
            .angle = q[0],
            .clock = whole(q[1]),
            .gap = q[2],
            .squash = q[3],
        }),
        .cord => plumb_pen.cord(page, level, .{ q[0], q[1] }, q[2], whole(q[3])),
        .sliver => {
            const counts = [2]u8{ @intCast(whole(q[1])), @intCast(whole(q[2])) };
            plumb_pen.slivers(page, level, whole(q[0]), counts[0], counts[1], q[3]);
        },
        .smear => {
            var places: [4][2]f64 = undefined;
            for (&places, 0..) |*place, nth| place.* = .{ q[2 * nth], q[2 * nth + 1] };
            plumb_pen.smear(page, level, &places);
        },
        .grass => plumb_pen.grass(page, level, q[0], q[1], whole(q[2])),
        .spiral => plumb_pen.spiral(page, level, q[0], q[1], whole(q[3])),
        .wake => plumb_pen.wake(page, level, .{ q[0], q[1] }, q[2], q[3], whole(q[4]), q[5]),
        .steal => plumb_pen.steal(page, level, .{ q[0], q[1] }, whole(q[2])),
        .strokes => plumb_pen.strokes(page, level, q[0], q[1], .{ q[2], q[3] }, q[4]),
        .moon => {
            const now = plumb_pen.moon_at(whole(q[0]), whole(q[1]));
            std.debug.assert(@abs(now.at[0] - q[2]) < 0.01 and @abs(now.at[1] - q[3]) < 0.01);
            std.debug.assert(now.before == (q[4] == 0));
            plumb_pen.chip(page, whole(q[0]));
        },
        .needle => plumb_pen.needle(page, q[0], q[1], q[2], .{ q[3], q[4] }),
        .ring => plumb_pen.ring(page, q[0], q[1], q[2], q[3], q[4] == 1),
        .glow => plumb_pen.glow(
            page,
            .{ q[0], q[1] },
            .{ q[2], q[3] },
            @intCast(whole(q[4])),
            whole(q[5]),
        ),
        .tie => plumb_pen.tie(page, .{ q[0], q[1] }, .{ q[2], q[3] }, whole(q[4])),
    }
}

test "plumb: every rule of his pen draws the px of the picked scenes" {
    var off: std.EnumArray(Rule, usize) = .initFill(0);
    var all: std.EnumArray(Rule, usize) = .initFill(0);
    var lines = std.mem.tokenizeScalar(u8, picked, '\n');
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const word = words.next().?;
        const name = std.mem.trimEnd(u8, word, "123");
        const rule = std.meta.stringToEnum(Rule, name).?;
        const level: u2 = if (name.len == word.len) 1 else @intCast(word[name.len] - '0');
        var numbers: [16]f64 = undefined;
        var count: usize = 0;
        while (words.next()) |own| : (count += 1) {
            if (own[0] == ':') break;
            numbers[count] = try std.fmt.parseFloat(f64, own);
        }
        var page: Page = .{};
        draw(&page, rule, level, numbers[0..count]);
        while (words.next()) |own| {
            var parts = std.mem.splitScalar(u8, own, ',');
            const x = try std.fmt.parseInt(i32, parts.next().?, 10);
            const y = try std.fmt.parseInt(i32, parts.next().?, 10);
            const letter = parts.next().?[0];
            const wanted: palette.Color =
                @fromBackingInt(@intCast(std.mem.findScalar(u8, letters, letter).?));
            const px = &page.px[@intCast(y + middle)][@intCast(x + middle)];
            all.getPtr(rule).* += 1;
            if (px.* != wanted) off.getPtr(rule).* += 1;
            px.* = .clear;
        }
        for (&page.px) |*row| for (row) |px| {
            if (px != .clear) off.getPtr(rule).* += 1;
        };
    }
    var strays = false;
    for (std.enums.values(Rule)) |rule| {
        // a half px that rounds the other way
        if (off.get(rule) * 300 <= all.get(rule)) continue;
        std.debug.print("{t}: {d} of {d} px off\n", .{ rule, off.get(rule), all.get(rule) });
        strays = true;
    }
    try t.expect(!strays);
}
