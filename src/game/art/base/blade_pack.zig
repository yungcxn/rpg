//! the packed blade frames: every blade, claw and smear spec, packed under the sheet

// the specs are the source (assets/blades/<weapon>/<arc>_<facing>.txt, kb/blade-atlas.txt); the
// derive step renders each frame in the blade cell (blade_room.zig), keeps its inked tiles as one
// box and packs the boxes under the sheet; the game draws a box at its offset in the cell
const std = @import("std");
const blob = @import("blob");
const blade_room = @import("blade_room");

pub const facings = [_][]const u8{ "right", "down", "up" };
pub const max_frames = 5;
// each spec is rendered once a look (blade_room.looks); a look drawn the same as the first
// shares its boxes

/// a spec per facing: assets/blades/<name>_<facing>.txt, a name <weapon>/<arc>: swing is swung by
/// every arc without its own spec, smear_<smear> a move's crescent, <arc>_off Shears' off hand,
/// whirl a whirling move's turns
pub const names = [_][]const u8{
    "hedgecutter/swing",
    "hedgecutter/back",
    "hedgecutter/chop",
    "hedgecutter/thrust",
    "hedgecutter/sweep",
    "hedgecutter/back_cut",
    "hedgecutter/turn",
    "bridgebreaker/swing",
    "bridgebreaker/back",
    "bridgebreaker/chop",
    "bridgebreaker/thrust",
    "bridgebreaker/sweep",
    "bridgebreaker/long_lunge",
    "glowy/swing",
    "glowy/back",
    "glowy/chop",
    "glowy/thrust",
    "glowy/stab",
    "glowy/glowy_throw",
    "glowy/glowy_catch",
    "glowy/back_cut",
    "glowy/turn",
    "moon/swing",
    "moon/back",
    "moon/chop",
    "moon/thrust",
    "moon/sweep",
    "moon/long_lunge",
    "moon/cleave",
    "moon/broad_sweep",
    "fallow/swing",
    "fallow/reap",
    "fallow/back_reap",
    "fallow/hook",
    "fallow/dash",
    "fallow/spin",
    "fallow/whirl",
    "dreck/swing",
    "dreck/shiv",
    "dreck/shiv_low",
    "dreck/rip_back",
    "dreck/twist",
    "dreck/drag",
    "dreck/plunge",
    "dreck/clinch",
    "dreck/hamstring",
    "dreck/shiv_rise",
    "dreck/shiv_run",
    "dreck/shove_stab",
    "shears/swing",
    "shears/shears_cross",
    "shears/shears_back",
    "shears/shears_snap",
    "shears/shears_shear",
    "shears/shears_run",
    "shears/shears_cross_off",
    "shears/shears_back_off",
    "shears/shears_snap_off",
    "shears/shears_shear_off",
    "shears/shears_run_off",
    "reach/swing",
    "reach/reach_jab",
    "reach/reach_thrust",
    "reach/reach_level",
    "reach/reach_hook",
    "reach/reach_rake",
    "boulderhead/swing",
    "boulderhead/boulderhead_swing",
    "boulderhead/boulderhead_back",
    "boulderhead/boulderhead_slam",
    "boulderhead/boulderhead_spin",
    "boulderhead/boulderhead_drop",
    "wellchain/swing",
    "wellchain/wellchain_lash",
    "wellchain/wellchain_back",
    "wellchain/wellchain_whirl",
    "wellchain/wellchain_cast",
    "wellchain/wellchain_slam",
    "claws/swing",
    "claws/pounce",
    "hedgecutter/smear_late",
    "hedgecutter/smear_finisher",
    "hedgecutter/smear_lunge",
    "bridgebreaker/smear_finisher",
    "bridgebreaker/smear_late_heavy",
    "glowy/smear_late",
    "glowy/smear_finisher",
    "glowy/smear_lunge",
    "glowy/thrown",
    "glowy/thrown_fast",
    "moon/smear_finisher",
    "moon/smear_late_heavy",
};

/// a weapon swinging another's arcs: its names read the other's spec files, drawn in its look
/// (the moon sword on Bridgebreaker's hand marks, kb/design/weapons.txt moon sword)
pub const Borrow = struct { weapon: []const u8, from: []const u8 };
pub const borrows = [_]Borrow{.{ .weapon = "moon", .from = "bridgebreaker" }};

/// a name's spec file (assets/blades/<file>_<facing>.txt) and the look it is drawn as (null:
/// the spec's own)
pub const Spec = struct { file: []const u8, as: ?[]const u8 = null };
pub const specs = blk: {
    var out: [names.len]Spec = undefined;
    for (names, &out) |name, *spec| {
        spec.* = .{ .file = name };
        for (borrows) |borrow| {
            if (!std.mem.startsWith(u8, name, borrow.weapon ++ "/")) continue;
            spec.* = .{ .file = borrow.from ++ name[borrow.weapon.len..], .as = borrow.weapon };
        }
    }
    break :blk out;
};

pub const Source = std.math.IntFittingRange(0, names.len - 1);

/// each look's hit (tool/art/blade/look.zig hit, its cell blade_room.hit_cell_px), one per
/// weapon look (tool/art/blade/look.zig Weapon, art_player.sword's weapons: both check it)
pub const weapons = 10;

// each name compared char by char at comptime: the default quota ran out as the list grew
const lookup_quota = names.len * 64;

pub fn has(comptime name: []const u8) bool {
    @setEvalBranchQuota(lookup_quota);
    for (names) |n| if (std.mem.eql(u8, n, name)) return true;
    return false;
}

pub fn source(comptime name: []const u8) Source {
    @setEvalBranchQuota(lookup_quota);
    for (names, 0..) |n, i| if (std.mem.eql(u8, n, name)) return i;
    @compileError("no blade spec " ++ name);
}

/// the sprite's feet fields (engine:shader/layout.zig Size): a box's feet offsets must fit
/// them, so the pack grows a box toward the feet until they do
pub const FeetX = i5;
pub const FeetUp = i6;

/// a frame's box: sheet tile x, y and its size in tiles (w 0: nothing inked), its tile offset
/// in the blade cell and the blade's tip there (px; the inked px farthest from the hand)
pub const Frame = struct {
    tx: u8,
    ty: u8,
    w: u8,
    h: u8,
    cell_tx: u8,
    cell_ty: u8,
    tip_x: u8,
    tip_y: u8,
};
pub const Table = [names.len][blade_room.looks][facings.len][max_frames]Frame;
pub const Hits = [weapons][blade_room.looks][blade_room.hit_frames]Frame;

/// Well Chain's specs: each frame's hand and angle (spec px in the body's 48 px frame,
/// degrees), where the live links start and from which the head hangs (view/fight/wellchain.zig)
pub const wellchain_specs = [_][]const u8{
    "wellchain/swing",
    "wellchain/wellchain_lash",
    "wellchain/wellchain_back",
    "wellchain/wellchain_whirl",
    "wellchain/wellchain_cast",
    "wellchain/wellchain_slam",
};
pub const Grip = struct { x: i8, y: i8, ang: i16 };
pub const Grips = [wellchain_specs.len][facings.len][max_frames]Grip;
pub const Pack = struct { blades: Table, hits: Hits, grips: Grips };

// a lazy decl, not a comptime block: tool/derive/blade_pack.zig imports this for the names and
// the layout alone
const pack: Pack = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk blob.read(Pack, @embedFile("blade_pack"), null) catch |err|
        @compileError("blade_pack.bin: " ++ @errorName(err) ++ " (written for another layout?)");
};

pub fn frame(s: Source, look: blade_room.Look, facing: usize, f: usize) Frame {
    return pack.blades[s][look][facing][f];
}

pub fn hit(weapon: usize, look: blade_room.Look, f: usize) Frame {
    return pack.hits[weapon][look][f];
}

// a source's row in the grips, null: not a chain spec
const grip_rows = blk: {
    var out: [names.len]?u8 = @splat(null);
    for (wellchain_specs, 0..) |name, k| out[source(name)] = k;
    break :blk out;
};

pub fn grip(s: Source, facing: usize, f: usize) ?Grip {
    const row = grip_rows[s] orelse return null;
    return pack.grips[row][facing][f];
}
