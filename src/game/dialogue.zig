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

pub const princess = speech("PRINCESS", .{
    "OH! A VISITOR. NOBODY WALKS THE OLD ROAD ANYMORE.",
    "WHEN THE SUN GOES DOWN, FOLLOW THE SUNFLOWERS. THEY GLOW IN THE DARK.",
});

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

// greedy word wrap into rows, rows grouped into pages
fn wrap(comptime text: []const u8) []const []const u8 {
    var pages_out: []const []const u8 = &.{};
    var page: []const u8 = "";
    var row: []const u8 = "";
    var n_rows = 0;
    var words = std.mem.tokenizeScalar(u8, text, ' ');
    while (words.next()) |word| {
        if (word.len > cols) @compileError("word longer than a row: " ++ word);
        if (row.len > 0 and row.len + 1 + word.len > cols) {
            page = if (n_rows == 0) row else page ++ "\n" ++ row;
            n_rows += 1;
            row = "";
            if (n_rows == rows) {
                pages_out = pages_out ++ .{page};
                page = "";
                n_rows = 0;
            }
        }
        row = if (row.len == 0) word else row ++ " " ++ word;
    }
    page = if (n_rows == 0) row else page ++ "\n" ++ row;
    return pages_out ++ .{page};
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
    const first = "OH! A VISITOR. NOBODY WALKS\nTHE OLD ROAD ANYMORE.";
    try std.testing.expectEqualStrings(first, princess.pages[0]);
}
