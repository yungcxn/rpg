// what people and machines say: sentences with markup (*bold*, _cursive_, text.zig),
// wrapped at compile time by px width into pages of up to `rows` rows (rows split by
// '\n', pages by `page_break`), and how fast they type: each speaker at its own pace
// (voice.zig).
const std = @import("std");
const text = @import("text.zig");
const voice = @import("voice.zig");

// px of a text row, rows of a page
pub const width = 190;
pub const rows = 3;
pub const page_break = '\x0c';

pub const Voice = enum { person, machine };

pub const Speech = struct {
    who: []const u8,
    voice: Voice,
    speaker: *const voice.Row,
    pages: []const []const u8,

    pub fn pace(s: Speech) Pace {
        return s.speaker.pace;
    }
};

pub const princess = speech("Princess", .person, &voice.person, .{"Hey, how are _you_?"});

// signs and machines, by the index a world thing carries
pub const signs = [_]Speech{
    speech("Sign", .machine, &voice.sign, .{
        "*East:* the old road and the pond. *West:* wrecks from the old days.",
    }),
    speech("Sign", .machine, &voice.sign, .{
        "*Danger!* Live cable. The power came back, the linemen did _not._",
    }),
    speech("Sign", .machine, &voice.sign, .{
        "The thorns guard what the farmer hid. _Mind your step._",
    }),
    speech("Dish", .machine, &voice.dish, .{
        "A dish fell from the sky long ago. At night it still listens to _something_ up there.",
    }),
    speech("Door", .machine, &voice.sign, .{"Locked. A note: _Gone to the city. Feed the crows._"}),
    speech("Well", .machine, &voice.sign, .{"Cool water. You feel better."}),
};
pub const vending_empty = speech("Machine", .machine, &voice.machine, .{"*Clunk...* sold out."});

// letters type one every `pace.letter` ticks, a comma holds `pace.comma` more, an end of a
// sentence `pace.stop` more; markers show with the char before them
pub const Pace = voice.Pace;
pub const letter_ticks = (Pace{}).letter;

pub fn cost(ch: u8, pace: Pace) u16 {
    return if (text.marker(ch) != null) 0 else pace.letter;
}

pub fn pause(ch: u8, pace: Pace) u16 {
    return switch (ch) {
        ',' => pace.comma,
        '.', '!', '?' => pace.stop,
        else => 0,
    };
}

// chars of `page` shown `ticks` after it began typing
pub fn shown(page: []const u8, ticks: u32, pace: Pace) usize {
    var elapsed: u32 = 0;
    for (page, 0..) |ch, i| {
        elapsed += cost(ch, pace);
        if (elapsed > ticks) return i;
        elapsed += pause(ch, pace);
    }
    return page.len;
}

// ticks until the whole page shows
pub fn type_ticks(page: []const u8, pace: Pace) u16 {
    var total: u16 = 0;
    for (page, 0..) |ch, i| {
        total += cost(ch, pace) + if (i + 1 < page.len) pause(ch, pace) else 0;
    }
    return total;
}

// greedy row breaks over word widths in px, rows grouped into pages (proofs/Proofs/Wrap.lean)
pub const Break = enum { first, space, row, page };
pub const Rows = struct {
    px: u16 = 0,
    open: bool = false,
    // rows done on this page
    done: u8 = 0,

    // where a word `w` px wide goes: the first, on the open row, a new row or a new page
    pub fn place(r: *Rows, w: u16) Break {
        if (!r.open) {
            r.open = true;
            r.px = w;
            return .first;
        }
        if (r.px + text.space + w <= width) {
            r.px += text.space + w;
            return .space;
        }
        r.px = w;
        r.done += 1;
        if (r.done < rows) return .row;
        r.done = 0;
        return .page;
    }
};

// each string starts a new page and runs over as many pages as it needs
fn speech(
    comptime who: []const u8,
    ink: Voice,
    speaker: *const voice.Row,
    comptime said: anytype,
) Speech {
    @setEvalBranchQuota(1_000_000);
    text.check(who);
    var out: []const []const u8 = &.{};
    for (said) |t| {
        text.check(t);
        out = out ++ wrap(t);
    }
    return .{ .who = who, .voice = ink, .speaker = speaker, .pages = out };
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

test "typing: two ticks a letter, pauses after commas and sentence ends" {
    const p: Pace = .{};
    const page = "Hi, a.b";
    try std.testing.expectEqual(@as(usize, 0), shown(page, 1, p));
    try std.testing.expectEqual(@as(usize, 1), shown(page, 2, p));
    // the comma shows at 6, then holds 6 more
    try std.testing.expectEqual(@as(usize, 3), shown(page, 6, p));
    try std.testing.expectEqual(@as(usize, 3), shown(page, 13, p));
    try std.testing.expectEqual(@as(usize, 4), shown(page, 14, p));
    // "a" at 16, "." at 18, then the stop: "b" at 32
    try std.testing.expectEqual(@as(usize, 6), shown(page, 31, p));
    try std.testing.expectEqual(page.len, shown(page, 32, p));
    try std.testing.expectEqual(@as(u16, 32), type_ticks(page, p));
    // markers take no time: they show with the char before them
    try std.testing.expectEqual(@as(usize, 2), shown("a*b*", 2, p));
    try std.testing.expectEqual(@as(usize, 4), shown("a*b*", 4, p));
}

test "typing: each speaker at its own pace, a machine faster than the princess" {
    const page = "Hi, a.b";
    const slow: Pace = .{ .letter = 3, .comma = 9, .stop = 18 };
    try std.testing.expectEqual(@as(usize, 1), shown(page, 3, slow));
    try std.testing.expectEqual(@as(u16, 7 * 3 + 9 + 18), type_ticks(page, slow));
    const fast = vending_empty.pace();
    try std.testing.expect(fast.letter < princess.pace().letter);
    try std.testing.expect(type_ticks(page, fast) < type_ticks(page, princess.pace()));
}
