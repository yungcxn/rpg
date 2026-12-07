//! the packed blade frames: every blade, claw and smear spec, packed under the sheet (px bladepack)

// the specs are the source (agent/art/<name>_<facing>.txt, kb/blade-atlas.txt); px bladepack
// renders each frame in the blade cell (blade_room.zig), keeps its inked tiles as one box and
// packs the boxes under the sheet; the game draws a box at its offset in the cell
const std = @import("std");
const blob = @import("blob");

pub const facings = [_][]const u8{ "right", "down", "up" };
pub const max_frames = 5;
/// a blade's level looks (kb/design.txt blade levels): each spec is rendered once a look; a look
/// drawn the same as the first shares its boxes
pub const looks = 3;
pub const Look = std.math.IntFittingRange(0, looks - 1);

/// a spec per facing: agent/art/<name>_<facing>.txt
pub const names = [_][]const u8{
    "sword",
    "blades/back_sword",
    "blades/chop_sword",
    "blades/thrust_sword",
    "blades/sweep_sword",
    "blades/back_cut_sword",
    "blades/turn_sword",
    "great",
    "blades/back_great",
    "blades/chop_great",
    "blades/thrust_great",
    "blades/sweep_great",
    "blades/long_lunge_great",
    "saber",
    "blades/back_saber",
    "blades/chop_saber",
    "blades/thrust_saber",
    "blades/stab_saber",
    "blades/back_cut_saber",
    "blades/turn_saber",
    "claws",
    "pounce",
    "blades/smear_late_sword",
    "blades/smear_finisher_sword",
    "blades/smear_lunge_sword",
    "blades/smear_finisher_great",
    "blades/smear_late_heavy_great",
    "blades/smear_late_saber",
    "blades/smear_finisher_saber",
    "blades/smear_lunge_saber",
};

pub const Source = std.math.IntFittingRange(0, names.len - 1);

/// each look's hit (px/blade_hits.zig): frames around the contact at the middle of a cell
pub const weapons = 3;
pub const hit_frames = 3;
pub const hit_cell_px = 48;

pub fn has(comptime name: []const u8) bool {
    for (names) |n| if (std.mem.eql(u8, n, name)) return true;
    return false;
}

pub fn source(comptime name: []const u8) Source {
    for (names, 0..) |n, i| if (std.mem.eql(u8, n, name)) return i;
    @compileError("no blade spec " ++ name);
}

/// the sprite's feet fields (layout.zig Size): a box's feet offsets must fit them, so the pack
/// grows a box toward the feet until they do
pub const FeetX = i5;
pub const FeetUp = i6;

/// a frame's box: sheet tile x, y and its size in tiles (w 0: nothing inked), and its tile
/// offset in the blade cell
pub const Frame = struct { tx: u8, ty: u8, w: u8, h: u8, cell_tx: u8, cell_ty: u8 };
pub const Table = [names.len][looks][facings.len][max_frames]Frame;
pub const Hits = [weapons][looks][hit_frames]Frame;
pub const Pack = struct { blades: Table, hits: Hits };

// a lazy decl, not a comptime block: px imports this file for the names and the layout alone
const pack: Pack = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk blob.read(Pack, @embedFile("blade_pack"), null) catch |err|
        @compileError("blade_pack.bin: " ++ @errorName(err) ++ " (written for another layout?)");
};

pub fn frame(s: Source, look: Look, facing: usize, f: usize) Frame {
    return pack.blades[s][look][facing][f];
}

pub fn hit(weapon: usize, look: Look, f: usize) Frame {
    return pack.hits[weapon][look][f];
}
