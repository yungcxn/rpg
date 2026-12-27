//! the dragon's sheets, his marks; how a form's bodies are kept: form_pack.zig

// assets/dragon is written by agent/workfiles/art/dragon/game.py and tight.py: every frame has him
// twice, black by day and white at night, the same px in both, and where the stars of dusk sit on
// him in it (view/form/dragon/stars.zig)
const std = @import("std");
const form_pack = @import("form_pack");

pub const name = "dragon";
pub const levels = 3;

pub const Sheet = enum {
    /// his body, by its level
    him,

    /// the px of a picture's cell the feet stand on
    pub fn feet(_: Sheet) [2]i32 {
        return .{ 104, 124 };
    }

    pub fn at_one_level(_: Sheet) bool {
        return false;
    }

    pub fn on_ground(_: Sheet) bool {
        return false;
    }

    pub fn on_bodies(_: Sheet) bool {
        return false;
    }

    pub fn moves_on_bodies(_: Sheet, _: []const u8) bool {
        return false;
    }
};
pub const sheets = std.enums.values(Sheet).len;

/// the stars of dusk a frame has room for: the first `shut_stars` as he stands with his cloak
/// shut, the rest where the open wings bare him
pub const stars = 64;
pub const shut_stars = 24;

/// px round his feet, y down: the knuckles he goes on; behind them in `Frame.marks` the stars
pub const Mark = enum { near, far };
const named = std.enums.values(Mark).len;
pub const marks = named + stars;
pub const mark_words = blk: {
    @setEvalBranchQuota(20_000);
    var words: [marks][]const u8 = undefined;
    for (std.enums.values(Mark), words[0..named]) |mark, *word| word.* = @tagName(mark);
    for (words[named..], 0..) |*word, i| word.* = std.fmt.comptimePrint("s{d}", .{i});
    break :blk words;
};
/// past every picture: his feet are a place too
pub const no_mark = [2]i8{ -128, -128 };

// lazy decls: the build imports this file for the names and the layout alone
pub const clips_file = @embedFile("dragon_clips");
pub const frames_file = @embedFile("dragon_frames");

pub const Tables = form_pack.Tables(@This());

pub const Coat = enum { day, night };

/// a frame's pictures in both coats, and the wing's half that a picture alone can not hold
pub const Pair = struct { day: form_pack.Piece, night: form_pack.Piece };
pub const most_pairs = 2;

pub fn pairs(frame: *const Tables.Frame, out: *[most_pairs]Pair) []const Pair {
    const Layer = Tables.Of(.him).Layer;
    var by_layer: std.enums.EnumArray(Layer, ?form_pack.Piece) = .initFill(null);
    for (Tables.pieces(frame)) |piece| {
        by_layer.set(@fromBackingInt(@intCast(piece.layer)), piece);
    }
    out[0] = .{ .day = by_layer.get(.body).?, .night = by_layer.get(.white).? };
    const wing = by_layer.get(.bodyb) orelse return out[0..1];
    out[1] = .{ .day = wing, .night = by_layer.get(.whiteb).? };
    return out;
}

/// where the stars sit on that frame, `no_mark`: that one is not on him now
pub fn stars_of(frame: *const Tables.Frame) *const [stars][2]i8 {
    return frame.marks[named..];
}

test "both coats of a frame lie on the same place, and he always has stars on him" {
    const t = std.testing;
    for (Tables.frames) |*frame| {
        var room: [most_pairs]Pair = undefined;
        for (pairs(frame, &room)) |pair| try t.expectEqual(pair.day.foot, pair.night.foot);
        var known: usize = 0;
        for (stars_of(frame)[0..shut_stars]) |at| known += @intFromBool(!std.meta.eql(at, no_mark));
        try t.expect(known >= 9);
    }
}
