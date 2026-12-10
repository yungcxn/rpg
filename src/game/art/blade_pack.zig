//! the packed blade frames: every blade, claw and smear spec, packed under the sheet

// the specs are the source (assets/blades/<name>_<facing>.txt, kb/blade-atlas.txt); the derive step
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

/// a spec per facing: assets/blades/<name>_<facing>.txt
pub const names = [_][]const u8{
    "sword",
    "back_sword",
    "chop_sword",
    "thrust_sword",
    "sweep_sword",
    "back_cut_sword",
    "turn_sword",
    "great",
    "back_great",
    "chop_great",
    "thrust_great",
    "sweep_great",
    "long_lunge_great",
    "saber",
    "back_saber",
    "chop_saber",
    "thrust_saber",
    "stab_saber",
    "back_cut_saber",
    "turn_saber",
    "moon",
    "back_moon",
    "chop_moon",
    "thrust_moon",
    "sweep_moon",
    "long_lunge_moon",
    "cleave_moon",
    "broad_sweep_moon",
    "scythe",
    "reap_scythe",
    "back_reap_scythe",
    "hook_scythe",
    "dash_scythe",
    "spin_scythe",
    "dreck",
    "shiv_dreck",
    "shiv_low_dreck",
    "rip_back_dreck",
    "twist_dreck",
    "drag_dreck",
    "shears",
    "daggers_cross_shears",
    "daggers_back_shears",
    "daggers_snap_shears",
    "daggers_shear_shears",
    "daggers_run_shears",
    "daggers_cross_shears_off",
    "daggers_back_shears_off",
    "daggers_snap_shears_off",
    "daggers_shear_shears_off",
    "daggers_run_shears_off",
    "spear",
    "spear_jab_spear",
    "spear_thrust_spear",
    "spear_level_spear",
    "spear_hook_spear",
    "spear_rake_spear",
    "maul",
    "maul_swing_maul",
    "maul_back_maul",
    "maul_slam_maul",
    "maul_spin_maul",
    "maul_drop_maul",
    "chain",
    "chain_lash_chain",
    "chain_back_chain",
    "chain_whirl_chain",
    "chain_cast_chain",
    "chain_slam_chain",
    "claws",
    "pounce",
    "smear_late_sword",
    "smear_finisher_sword",
    "smear_lunge_sword",
    "smear_finisher_great",
    "smear_late_heavy_great",
    "smear_late_saber",
    "smear_finisher_saber",
    "smear_lunge_saber",
    "smear_finisher_moon",
    "smear_late_heavy_moon",
};

/// a weapon swinging another's arcs: its names read the other's spec files, drawn in its look
/// (the moon sword on the great sword's hand marks, kb/design.txt moon sword)
pub const Borrow = struct { weapon: []const u8, from: []const u8 };
pub const borrows = [_]Borrow{.{ .weapon = "moon", .from = "great" }};

/// a name's spec file (assets/blades/<file>_<facing>.txt) and the look it is drawn as (null:
/// the spec's own)
pub const Spec = struct { file: []const u8, as: ?[]const u8 = null };
pub const specs = blk: {
    var out: [names.len]Spec = undefined;
    for (names, &out) |name, *spec| {
        spec.* = .{ .file = name };
        for (borrows) |borrow| {
            const own = std.mem.eql(u8, name, borrow.weapon) or
                std.mem.endsWith(u8, name, "_" ++ borrow.weapon);
            if (!own) continue;
            const stem = name[0 .. name.len - borrow.weapon.len];
            spec.* = .{ .file = stem ++ borrow.from, .as = borrow.weapon };
        }
    }
    break :blk out;
};

pub const Source = std.math.IntFittingRange(0, names.len - 1);

/// each look's hit (tools/art/blade_hits.zig): frames around the contact at the middle of a cell,
/// one per weapon look (tools/art/blade_looks.zig Weapon, art.sword's weapons: both check it)
pub const weapons = 10;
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

/// Well Chain's specs: each frame's hand and angle (spec px in the body's 48 px frame,
/// degrees), where the live links start and from which the head hangs (view/scene/chain.zig)
pub const chain_specs = [_][]const u8{
    "chain",
    "chain_lash_chain",
    "chain_back_chain",
    "chain_whirl_chain",
    "chain_cast_chain",
    "chain_slam_chain",
};
pub const Grip = struct { x: i8, y: i8, ang: i16 };
pub const Grips = [chain_specs.len][facings.len][max_frames]Grip;
pub const Pack = struct { blades: Table, hits: Hits, grips: Grips };

// a lazy decl, not a comptime block: tools/derive/bladepack.zig imports this for the names and
// the layout alone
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

// a source's row in the grips, null: not a chain spec
const grip_rows = blk: {
    var out: [names.len]?u8 = @splat(null);
    for (chain_specs, 0..) |name, k| out[source(name)] = k;
    break :blk out;
};

pub fn grip(s: Source, facing: usize, f: usize) ?Grip {
    const row = grip_rows[s] orelse return null;
    return pack.grips[row][facing][f];
}
