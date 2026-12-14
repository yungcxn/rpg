//! px argument parsing shared by the commands: rects

const std = @import("std");
const art = @import("art");

/// a px rect written x,y,w,h
pub fn comma_rect(comptime T: type, text: []const u8) ![4]T {
    var fields = std.mem.tokenizeScalar(u8, text, ',');
    var v: [4]T = undefined;
    for (&v) |*n| n.* = try art.cli.number(T, fields.next() orelse return error.Usage);
    return v;
}

pub fn rect(words: []const []const u8) !art.Rect {
    if (words.len < 4) return error.Usage;
    var n: [4]usize = undefined;
    for (&n, words[0..4]) |*v, word| v.* = try art.cli.number(usize, word);
    return art.Rect.tiles(n[0], n[1], n[2], n[3]);
}
