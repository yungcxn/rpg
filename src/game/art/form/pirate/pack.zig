//! the pirate's bodies: a hat's moves, and which body, hands and angles each of their frames has

// assets/pirate/<hat>_<level>.png is the source, written by agent/workfiles/art/pirate/game.py: a
// row of cells a move and facing (left mirrors right), a cell a frame; <hat>_<level>.txt a line a
// frame. swap/ holds what the change of hats shows beside him: the loose hats, the water and his
// fist. tool/derive/pirate_pack.zig puts the bodies into the store and writes the table
const std = @import("std");
const blob = @import("blob");

/// a cell of the png in px, and the px of it his feet stand on
pub const cell_px = 64;
pub const feet = [2]u8{ 32, 56 };
pub const levels = 3;

pub const Hat = enum { tricorn, bicorn, navy, feather, scarf };
pub const hats = std.enums.values(Hat).len;
pub const Facing = enum { down, up, right };
pub const facings = std.enums.values(Facing).len;

/// every hat has the first ten, the rest belong to one weapon each
pub const Move = enum {
    idle,
    walk,
    run,
    hurt,
    tired,
    rise,
    drown,
    skim,
    skim_back,
    swap,

    // the flag
    light1,
    light1_end,
    light2,
    light2_end,
    light3,
    light3_end,
    light4,
    light4_end,
    charge_in,
    charge,
    charge_end,
    tap,
    hold_up,
    hold1,
    hold2,
    hold3,
    hold_go,

    // the gun
    shove,
    turn,
    stamp,
    lay,
    aim,
    fire,
    brace,
    kick,
    low_kick,
    settle,
    ready,
    swing,
    heel,
    leap,
    skid,
    bring,
    mount,
    ride,
    burst,

    // the anchor
    walk_slung,
    run_slung,
    home,
    whirl,
    fling,
    digin,
    sink,
    steer,
    spring,
    torn,

    // cutlass and pistol
    light_held,
    about,
    coin_throw,
    coin_known,
    hip_draw,
    hip_bones,
    hip_kick,
    hip_skull,
    blade_catch,
    blade_catch_end,
    whirl_in,
    whirl_bones,
    whirl_skull,
    whirl_out,
    whirl_home,
    blade_pull,
    blade_pull_end,

    // the captain
    stab,
    butt,
    glass,
    glass_hold,
    glass_let,
    call,
    steer_ahead,
    steer_back,
    steer_left,
    steer_right,
    order,
    let,
};
pub const moves = std.enums.values(Move).len;

/// px round his feet of a hand that is not seen
pub const gone: [2]i8 = @splat(std.math.minInt(i8));
/// the angle of an empty hand; else degrees on the screen, 0 right, 90 down
pub const empty = std.math.minInt(i16);

/// bits of `Table.flags`
pub const Flag = enum(u8) {
    /// what the sword hand holds lies behind him, what the other holds
    behind = 1,
    off_behind = 2,
    /// a blow lands, a shot leaves
    hit = 4,
};

/// the frames of the move `swap` the loose hat is seen in, the old one before `swap_turn`, the new
/// one from it on
pub const loose_frames = 19;
pub const swap_turn = 9;
/// the water outlives the move
pub const pool_frames = 22;
/// a body no picture stands for: the hat is under water
pub const no_body = std.math.maxInt(u16);

/// frames `first .. first + count` of the lists; count 0: the hat has no such move
pub const Strip = struct { first: u16, count: u8 };

/// plain ints: a list of those is one copy at comptime (tool/blob.zig)
pub const Table = struct {
    first: [hats][levels][moves][facings]u16,
    count: [hats][levels][moves][facings]u8,
    /// the frames, every list as long: the body in the store, how its feet stand in its box
    /// (Size.feet_x, feet_up), how long it shows
    body: []const u16,
    foot: []const [2]i8,
    ticks: []const u8,
    hand: []const [2]i8,
    off: []const [2]i8,
    angle: []const i16,
    off_angle: []const i16,
    /// hundredths of its length each thing shows: 100 it lies in the picture, less: it
    /// points at the eye or away from it
    long: []const u8,
    off_long: []const u8,
    flags: []const u8,
    /// beside him in the swap, each picture's feet his own
    hat: [hats][levels][facings][loose_frames]u16,
    hat_foot: [hats][levels][facings][loose_frames][2]i8,
    fist: [facings][loose_frames]u16,
    fist_foot: [facings][loose_frames][2]i8,
    pool: [facings][pool_frames]u16,
    pool_foot: [facings][pool_frames][2]i8,
    /// px from his feet to the water's middle
    pool_at: [facings][2]i8,

    pub fn strip(t: *const Table, hat: Hat, level: u2, move: Move, facing: Facing) Strip {
        const at = .{ @backingInt(hat), level - 1, @backingInt(move), @backingInt(facing) };
        return .{
            .first = t.first[at[0]][at[1]][at[2]][at[3]],
            .count = t.count[at[0]][at[1]][at[2]][at[3]],
        };
    }
};

// a lazy decl: the build imports this file for the names and the layout alone
pub const table: Table = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk blob.read(Table, @embedFile("pirate_pack"), null) catch |err|
        @compileError("pirate_pack.bin: " ++ @errorName(err) ++ " (written for another layout?)");
};
