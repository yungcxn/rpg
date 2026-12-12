//! what people and machines say: marked up sentences wrapped at compile time into pages

const std = @import("std");
const text = @import("text.zig");
const speakers = @import("../audio/speakers.zig");

pub const width = 298;
pub const rows = 3;
pub const page_break = '\x0c';

pub const Voice = enum { person, machine };
const reactions = @import("dialogue/reactions.zig");
const interactables = @import("../entities/interactables.zig");

pub const Speech = struct {
    who: []const u8,
    voice: Voice,
    speaker: *const speakers.Row,
    pages: []const []const u8,

    pub fn pace(s: Speech) speakers.Pace {
        return s.speaker.pace;
    }
};

pub const princess = speech("Princess", .person, &speakers.person, .{"Hey, how are _you_?"});

/// what each of the world's texts says (interactables.Text names them)
pub const signs = std.EnumArray(interactables.Text, Speech).init(.{
    .east_road = speech("Sign", .machine, &speakers.sign, .{
        "*East:* the old road and the pond. *West:* wrecks from the old days.",
    }),
    .live_cable = speech("Sign", .machine, &speakers.sign, .{
        "*Danger!* Live cable. The power came back, the linemen did _not._",
    }),
    .thorns = speech("Sign", .machine, &speakers.sign, .{
        "The thorns guard what the farmer hid. _Mind your step._",
    }),
    .dish = speech("Dish", .machine, &speakers.dish, .{
        "A dish fell from the sky long ago. At night it still listens to _something_ up there. " ++
            "The engineers called it the big ear. They aimed it at the dark and waited for an " ++
            "answer. Nobody wrote down what came back, and the last of them left the lights on " ++
            "and never returned.",
    }),
    .locked_door = speech("Door", .machine, &speakers.sign, .{
        "Locked. A note: _Gone to the city. Feed the crows._",
    }),
    .well = speech("Well", .machine, &speakers.sign, .{"Cool water. You feel better."}),
});
pub const vending_empty = speech("Machine", .machine, &speakers.machine, .{"*Clunk...* sold out."});

pub const letter_ticks = (speakers.Pace{}).letter;

pub fn cost(ch: u8, pace: speakers.Pace) u16 {
    return if (text.marker(ch) != null) 0 else pace.letter;
}

pub fn pause(ch: u8, pace: speakers.Pace) u16 {
    return switch (ch) {
        ',' => pace.comma,
        '.', '!', '?' => pace.stop,
        else => 0,
    };
}

pub fn shown(page: []const u8, ticks: u32, pace: speakers.Pace) usize {
    var elapsed: u32 = 0;
    for (page, 0..) |ch, i| {
        elapsed += cost(ch, pace);
        if (elapsed > ticks) return i;
        elapsed += pause(ch, pace);
    }
    return page.len;
}

pub fn type_ticks(page: []const u8, pace: speakers.Pace) u16 {
    var total: u16 = 0;
    for (page, 0..) |ch, i| {
        total += cost(ch, pace) + if (i + 1 < page.len) pause(ch, pace) else 0;
    }
    return total;
}

pub const Break = enum { first, space, row, page };
pub const Rows = struct {
    px: u16 = 0,
    open: bool = false,
    done: u8 = 0,
    limit: u16 = width,
    max_rows: u8 = rows,

    pub fn place(r: *Rows, w: u16) Break {
        if (!r.open) {
            r.open = true;
            r.px = w;
            return .first;
        }
        if (r.px + text.space + w <= r.limit) {
            r.px += text.space + w;
            return .space;
        }
        r.px = w;
        r.done += 1;
        if (r.done < r.max_rows) return .row;
        r.done = 0;
        return .page;
    }
};

pub fn speech(
    comptime who: []const u8,
    ink: Voice,
    speaker: *const speakers.Row,
    comptime said: anytype,
) Speech {
    @setEvalBranchQuota(1_000_000);
    text.check(who);
    if (banned(who)) |word| @compileError("\"" ++ word ++ "\" breaks the hard rule in: " ++ who);
    var out: []const []const u8 = &.{};
    for (said) |t| {
        text.check(t);
        if (banned(t)) |word| @compileError("\"" ++ word ++ "\" breaks the hard rule in: " ++ t);
        out = out ++ wrap(t);
    }
    return .{ .who = who, .voice = ink, .speaker = speaker, .pages = out };
}

// the hard rule (kb/hard-rules.txt): no gods, worship, shrines or rites, no angels, in any line
const forbidden = [_][]const u8{
    "god",        "gods",      "goddess", "deity",    "deities", "divine",  "worship", "worships",
    "worshipped", "shrine",    "shrines", "idol",     "idols",   "rite",    "rites",   "ritual",
    "offering",   "offerings", "altar",   "altars",   "temple",  "temples", "pray",    "prays",
    "prayer",     "prayers",   "holy",    "sacred",   "blessed", "bless",   "angel",   "angels",
    "heaven",     "priest",    "priests", "pantheon",
};

pub fn banned(t: []const u8) ?[]const u8 {
    @setEvalBranchQuota(100_000);
    var words = std.mem.tokenizeAny(u8, t, " \n*_.,!?:-'+");
    while (words.next()) |word| {
        if (word.len > 16) continue;
        var low: [16]u8 = undefined;
        for (word, 0..) |ch, i| low[i] = std.ascii.toLower(ch);
        for (forbidden) |bad| if (std.mem.eql(u8, low[0..word.len], bad)) return bad;
    }
    return null;
}

fn wrap(comptime t: []const u8) []const []const u8 {
    comptime {
        @setEvalBranchQuota(100_000);
        var laid: []const u8 = "";
        var r: Rows = .{};
        var s: text.Style = .plain;
        var words = std.mem.tokenizeScalar(u8, t, ' ');
        while (words.next()) |word| {
            const before = s;
            const w = text.word_px(word, &s);
            if (w > width) @compileError("word wider than a row in: " ++ t);
            switch (r.place(w)) {
                .first => {},
                .space => laid = laid ++ " ",
                .row => laid = laid ++ "\n",
                .page => {
                    if (before != .plain) @compileError("a style run over a page in: " ++ t);
                    laid = laid ++ [_]u8{page_break};
                },
            }
            laid = laid ++ word;
        }
        const fixed = laid[0..laid.len].*;
        var pages: []const []const u8 = &.{};
        var it = std.mem.splitScalar(u8, &fixed, page_break);
        while (it.next()) |page| pages = pages ++ .{page};
        return pages;
    }
}

test "wrap: rows fit the width, words stay whole and in order, pages hold three rows" {
    const long = comptime wrap("one two three four five six seven eight nine ten eleven " ++
        "twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen twenty " ++
        "twenty-one twenty-two twenty-three twenty-four twenty-five twenty-six");
    try std.testing.expect(long.len >= 2);
    var joined: [512]u8 = undefined;
    var n: usize = 0;
    for (long) |page| {
        var it = std.mem.splitScalar(u8, page, '\n');
        var k: usize = 0;
        while (it.next()) |row| : (k += 1) {
            try std.testing.expect(text.line_px(row) <= width);
            for (row) |ch| {
                joined[n] = ch;
                n += 1;
            }
            joined[n] = ' ';
            n += 1;
        }
        try std.testing.expect(k <= rows);
    }
    try std.testing.expectStringStartsWith(joined[0..n], "one two three four");
    try std.testing.expectEqualStrings("Hey, how are _you_?", princess.pages[0]);
}

test "the dish speaks long enough to turn a page, each page within the rows" {
    const dish = signs.values[3];
    try std.testing.expect(dish.pages.len >= 2);
    for (dish.pages) |page| {
        try std.testing.expect(std.mem.count(u8, page, "\n") < rows);
    }
}

test "typing: two ticks a letter, pauses after commas and sentence ends" {
    const p: speakers.Pace = .{};
    const page = "Hi, a.b";
    try std.testing.expectEqual(@as(usize, 0), shown(page, 1, p));
    try std.testing.expectEqual(@as(usize, 1), shown(page, 2, p));
    try std.testing.expectEqual(@as(usize, 3), shown(page, 6, p));
    try std.testing.expectEqual(@as(usize, 3), shown(page, 13, p));
    try std.testing.expectEqual(@as(usize, 4), shown(page, 14, p));
    try std.testing.expectEqual(@as(usize, 6), shown(page, 31, p));
    try std.testing.expectEqual(page.len, shown(page, 32, p));
    try std.testing.expectEqual(@as(u16, 32), type_ticks(page, p));
    try std.testing.expectEqual(@as(usize, 2), shown("a*b*", 2, p));
    try std.testing.expectEqual(@as(usize, 4), shown("a*b*", 4, p));
}

test "typing: each speaker at its own pace, a machine faster than the princess" {
    const page = "Hi, a.b";
    const slow: speakers.Pace = .{ .letter = 3, .comma = 9, .stop = 18 };
    try std.testing.expectEqual(@as(usize, 1), shown(page, 3, slow));
    try std.testing.expectEqual(@as(u16, 7 * 3 + 9 + 18), type_ticks(page, slow));
    const fast = vending_empty.pace();
    try std.testing.expect(fast.letter < princess.pace().letter);
    try std.testing.expect(type_ticks(page, fast) < type_ticks(page, princess.pace()));
}

test "the hard rule: a forbidden word is found in any case and style, others pass" {
    try std.testing.expectEqualStrings("shrine", banned("Mind the old *Shrine,* friend.").?);
    try std.testing.expectEqualStrings("gods", banned("_GODS_ above").?);
    try std.testing.expect(banned("Goodness, a godly rod. Honest folk don't pray-") != null);
    try std.testing.expect(banned("Goodness, a godly rod.") == null);
    for (signs.values ++ [_]Speech{ princess, vending_empty }) |s| {
        for (s.pages) |page| try std.testing.expect(banned(page) == null);
    }
}
