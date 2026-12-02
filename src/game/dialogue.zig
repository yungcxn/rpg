// what people say: plain sentences, wrapped at compile time into pages of up to `rows` rows
// of up to `cols` glyphs (rows split by '\n'); only glyphs of the font in `art.font`.
const std = @import("std");
const art = @import("art.zig");

pub const cols = 30;
pub const rows = 3;

pub const Speech = struct {
    who: []const u8,
    pages: []const []const u8,
};

pub const princess = speech("PRINCESS", .{"HEY, HOW ARE YOU?"});

// signs and machines, by the index a world thing carries
pub const signs = [_]Speech{
    speech("SIGN", .{"EAST: THE OLD ROAD AND THE POND. WEST: WRECKS FROM THE OLD DAYS."}),
    speech("SIGN", .{"DANGER! LIVE CABLE. THE POWER CAME BACK, THE LINEMEN DID NOT."}),
    speech("SIGN", .{"THE THORNS GUARD WHAT THE FARMER HID. MIND YOUR STEP."}),
    speech("DISH", .{
        "A DISH FELL FROM THE SKY LONG AGO. AT NIGHT IT STILL LISTENS TO SOMETHING UP THERE.",
    }),
    speech("DOOR", .{"LOCKED. A NOTE: GONE TO THE CITY. FEED THE CROWS."}),
    speech("WELL", .{"COOL WATER. YOU FEEL BETTER."}),
};
pub const vending_empty = speech("MACHINE", .{"CLUNK... SOLD OUT."});

// each string starts a new page and runs over as many pages as it needs
fn speech(comptime who: []const u8, comptime said: anytype) Speech {
    @setEvalBranchQuota(100_000);
    check_glyphs(who);
    var out: []const []const u8 = &.{};
    for (said) |text| {
        check_glyphs(text);
        out = out ++ wrap(text);
    }
    return .{ .who = who, .pages = out };
}

fn check_glyphs(comptime text: []const u8) void {
    for (text) |ch| if (ch != ' ' and art.glyph(ch) == null)
        @compileError("no glyph for '" ++ [_]u8{ch} ++ "' in: " ++ text);
}

// greedy word wrap into rows, rows grouped into pages (proven in proofs/Proofs/Wrap.lean)
pub fn wrap(comptime text: []const u8) []const []const u8 {
    comptime {
        var buf: [text.len]u8 = undefined;
        const laid = layout(text, &buf) catch @compileError("word longer than a row in: " ++ text);
        const fixed = laid[0..laid.len].*;
        var pages: []const []const u8 = &.{};
        var it = std.mem.splitScalar(u8, &fixed, page_break);
        while (it.next()) |page| pages = pages ++ .{page};
        return pages;
    }
}

pub const page_break = '\x0c';

// the wrap as one string: rows split by '\n', pages by `page_break`; `out` holds text.len
pub fn layout(text: []const u8, out: []u8) error{WordTooLong}![]u8 {
    var len: usize = 0;
    var row_len: usize = 0;
    var n_rows: usize = 0;
    var words = std.mem.tokenizeScalar(u8, text, ' ');
    while (words.next()) |word| {
        if (word.len > cols) return error.WordTooLong;
        if (row_len > 0) {
            if (row_len + 1 + word.len > cols) {
                n_rows += 1;
                out[len] = if (n_rows == rows) page_break else '\n';
                if (n_rows == rows) n_rows = 0;
                row_len = 0;
            } else {
                out[len] = ' ';
                row_len += 1;
            }
            len += 1;
        }
        @memcpy(out[len..][0..word.len], word);
        len += word.len;
        row_len += word.len;
    }
    return out[0..len];
}

test "wrap: rows fit, words stay whole, pages hold three rows" {
    const long = comptime wrap("ONE TWO THREE FOUR FIVE SIX SEVEN EIGHT NINE TEN ELEVEN " ++
        "TWELVE THIRTEEN FOURTEEN FIFTEEN SIXTEEN SEVENTEEN EIGHTEEN NINETEEN TWENTY");
    try std.testing.expect(long.len == 2);
    for (long) |page| {
        var it = std.mem.splitScalar(u8, page, '\n');
        var n: usize = 0;
        while (it.next()) |row| : (n += 1) try std.testing.expect(row.len <= cols);
        try std.testing.expect(n <= rows);
    }
    try std.testing.expectEqualStrings("HEY, HOW ARE YOU?", princess.pages[0]);
}
