//! breath made visible: a wisp out of a mouth in cold air

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("ink.zig");
const float = cyborg_ink.float;

// the strip frames a wisp lives
const wisp_frames = 13;

// breath in cold air: torn, bent, open to one side, never a ball
const first_wisp = [_][]const u8{
    ".nnn.",
    "nWWWn",
    ".nnWn",
    "..nyn",
    ".nyn.",
    ".nn..",
};
const wisps = [_][]const []const u8{ &.{
    "...nnnn.",
    "..nWWWWn",
    ".nWynnWn",
    ".nWn.nn.",
    ".nWyn...",
    "..nyWn..",
    "...nyn..",
    "..nyn...",
    "..nn....",
}, &.{
    ".nnn....",
    "nWWWn...",
    ".nnWWn..",
    "...nWWn.",
    "..nnWyn.",
    ".nWWyn..",
    ".nyyn...",
    "..nnyn..",
    "....n...",
}, &.{
    "....nn..",
    "..nnWWn.",
    ".nWWynn.",
    "nWynn...",
    "nWWyn...",
    ".nnWWnn.",
    "...nyyWn",
    "....nnn.",
} };
const torn_wisps = [_][]const []const u8{ &.{
    "...WW..",
    "..W..y.",
    ".......",
    ".y.....",
    "..yb...",
    ".......",
    "..b....",
}, &.{
    ".WW....",
    "...W...",
    ".......",
    "....y..",
    "..by...",
    ".b.....",
}, &.{
    "...WW..",
    ".y.....",
    "y......",
    "...by..",
    ".....b.",
} };

pub const Age = enum { first, whole, torn };

/// one of the wisps by `seed`, its middle `at`, nothing under the world's line `floor`
pub fn hook(pen: anytype, age: Age, seed: usize, at: [2]f64, flip: bool, floor: f64) void {
    const shape = seed % wisps.len;
    const rows: []const []const u8 = switch (age) {
        .first => &first_wisp,
        .whole => wisps[shape],
        .torn => torn_wisps[shape],
    };
    const wide = rows[0].len;
    const left = @round(at[0] - float(wide) / 2);
    const top = @round(at[1] - float(rows.len) / 2);
    for (rows, 0..) |row, j| for (row, 0..) |letter, i| {
        const color: palette.Color = switch (letter) {
            'W' => .snow,
            'y' => .sky,
            'b' => .blue,
            'n' => .navy,
            else => continue,
        };
        const y = top + float(j);
        if (y <= floor) pen.put(left + float(if (flip) wide - 1 - i else i), y, color);
    };
}

/// one breath out of a mouth: a hook that climbs, bends over and tears
pub fn wisp(pen: anytype, from: [2]f64, age: usize, side: f64, seed: usize) void {
    if (age >= wisp_frames) return;
    const u = float(age) / (wisp_frames - 1);
    const up = 13 * ease.out(.cubic, u);
    const at = [2]f64{ from[0] + side * (0.4 + 0.6 * u) + 1.5 * trig.sin(u * 5), from[1] - 2 - up };
    const stage: Age = switch (age) {
        0...2 => .first,
        3...8 => .whole,
        else => .torn,
    };
    hook(pen, stage, seed, at, false, std.math.inf(f64));
}
