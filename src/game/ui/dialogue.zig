//! what people and machines say: marked up sentences wrapped at compile time into pages

const std = @import("std");
const text = @import("text.zig");
const speakers = @import("speakers.zig");
const TextStrings = @import("text/Strings.zig");

pub const width = 298;
pub const rows = 3;
pub const page_break = '\x0c';

pub const Voice = enum { person, machine };
const entities_interactables = @import("../entities/interactables.zig");

pub const Speech = struct {
    who: []const u8,
    voice: Voice,
    speaker: *const speakers.Row,
    pages: []const []const u8,

    pub fn pace(self: Speech) speakers.Pace {
        return self.speaker.pace;
    }
};

pub const princess = signs_and_people(text.lang).princess;
pub const vending_empty = signs_and_people(text.lang).vending;
pub const signs = signs_of(text.lang);

// whose voice each of the world's texts is read in
const sign_speakers = std.EnumArray(entities_interactables.Text, *const speakers.Row).init(.{
    .east_road = &speakers.sign,
    .live_cable = &speakers.sign,
    .thorns = &speakers.sign,
    .dish = &speakers.dish,
    .locked_door = &speakers.sign,
    .well = &speakers.sign,
});

/// what each of the world's texts says in a language (entities_interactables.Text names them)
pub fn signs_of(comptime strings: *const TextStrings) std.EnumArray(
    entities_interactables.Text,
    Speech,
) {
    var out: std.EnumArray(entities_interactables.Text, Speech) = undefined;
    for (std.enums.values(entities_interactables.Text)) |sign| {
        out.set(sign, speech(strings.signs.get(sign), .machine, sign_speakers.get(sign)));
    }
    return out;
}

fn signs_and_people(comptime strings: *const TextStrings) struct {
    princess: Speech,
    vending: Speech,
} {
    return .{
        .princess = speech(strings.replies.get(.princess).get(.human).?, .person, &speakers.person),
        .vending = speech(strings.replies.get(.vending).get(.human).?, .machine, &speakers.machine),
    };
}

pub const letter_ticks = (speakers.Pace{}).letter;

pub fn cost(letter: u8, pace: speakers.Pace) u16 {
    return if (text.marker(letter) != null) 0 else pace.letter;
}

pub fn pause(letter: u8, pace: speakers.Pace) u16 {
    return switch (letter) {
        ',' => pace.comma,
        '.', '!', '?' => pace.stop,
        else => 0,
    };
}

pub fn shown(page: []const u8, ticks: u32, pace: speakers.Pace) usize {
    var elapsed: u32 = 0;
    for (page, 0..) |letter, i| {
        elapsed += cost(letter, pace);
        if (elapsed > ticks) return i;
        elapsed += pause(letter, pace);
    }
    return page.len;
}

pub fn type_ticks(page: []const u8, pace: speakers.Pace) u16 {
    var total: u16 = 0;
    for (page, 0..) |letter, i| {
        total += cost(letter, pace) + if (i + 1 < page.len) pause(letter, pace) else 0;
    }
    return total;
}

pub fn speech(comptime words: TextStrings.Said, ink: Voice, speaker: *const speakers.Row) Speech {
    const who = words.who;
    const said = words.said;
    @setEvalBranchQuota(1_000_000);
    text.layout.check(who);
    if (banned(who)) |word| @compileError("\"" ++ word ++ "\" breaks the hard rule in: " ++ who);
    var out: []const []const u8 = &.{};
    for (said) |t| {
        text.layout.check(t);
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

pub fn banned(said: []const u8) ?[]const u8 {
    @setEvalBranchQuota(100_000);
    var words = std.mem.tokenizeAny(u8, said, " \n*_.,!?:-'+");
    while (words.next()) |word| {
        if (word.len > 16) continue;
        var low: [16]u8 = undefined;
        for (word, 0..) |letter, i| low[i] = std.ascii.toLower(letter);
        for (forbidden) |bad| if (std.mem.eql(u8, low[0..word.len], bad)) return bad;
    }
    return null;
}

fn wrap(comptime said: []const u8) []const []const u8 {
    comptime {
        @setEvalBranchQuota(100_000);
        var laid: []const u8 = "";
        var placer: text.layout.Rows = .{ .limit = width, .max_rows = rows };
        var style: text.Style = .plain;
        var words = std.mem.tokenizeScalar(u8, said, ' ');
        while (words.next()) |word| {
            const before = style;
            const word_width = text.layout.word_px(word, &style);
            if (word_width > width) @compileError("word wider than a row in: " ++ said);
            switch (placer.place(word_width)) {
                .first => {},
                .space => laid = laid ++ " ",
                .row => laid = laid ++ "\n",
                .page => {
                    if (before != .plain) @compileError("a style run over a page in: " ++ said);
                    laid = laid ++ [_]u8{page_break};
                },
            }
            laid = laid ++ word;
        }
        const fixed = laid[0..laid.len].*;
        var pages: []const []const u8 = &.{};
        var split = std.mem.splitScalar(u8, &fixed, page_break);
        while (split.next()) |page| pages = pages ++ .{page};
        return pages;
    }
}

test "wrap: rows fit the width, words stay whole and in order, pages hold three rows" {
    const long = comptime wrap("one two three four five six seven eight nine ten eleven " ++
        "twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen twenty " ++
        "twenty-one twenty-two twenty-three twenty-four twenty-five twenty-six");
    try std.testing.expect(long.len >= 2);
    var joined: [512]u8 = undefined;
    var count: usize = 0;
    for (long) |page| {
        var split = std.mem.splitScalar(u8, page, '\n');
        var row_count: usize = 0;
        while (split.next()) |row| : (row_count += 1) {
            try std.testing.expect(text.layout.line_px(row) <= width);
            for (row) |letter| {
                joined[count] = letter;
                count += 1;
            }
            joined[count] = ' ';
            count += 1;
        }
        try std.testing.expect(row_count <= rows);
    }
    try std.testing.expectStringStartsWith(joined[0..count], "one two three four");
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
    for (signs.values ++ [_]Speech{ princess, vending_empty }) |said| {
        for (said.pages) |page| try std.testing.expect(banned(page) == null);
    }
}
