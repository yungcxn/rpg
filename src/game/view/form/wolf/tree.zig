//! the werewolf's tree as drawn: the earth it holds now, the planted one, lumps, crows

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const cell = @import("engine:sheet/cell.zig");
const Sorted = @import("engine:Sorted.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const player_form_wolf = @import("../../../player/form/wolf.zig");
const Player = @import("../../../Player.zig");
const WeaponTree = @import("../../../system/weapon/Tree.zig");
const key_bias = @import("../../key_bias.zig");

// the tree with 0 to 3 lumps in its roots, and what of it did not fit the picture
const by_load = blk: {
    @setEvalBranchQuota(20_000);
    var out: [4][2]u8 = undefined;
    for (&out, 0..) |*pair, load| {
        const name = "tree" ++ [1]u8{'0' + load};
        pair.* = .{
            wolf_pack.layer_named(.tree, name) orelse none,
            wolf_pack.layer_named(.tree, name ++ "b") orelse none,
        };
    }
    break :blk out;
};
const none = 0xff;

pub const Part = enum { hidden, shown, behind };

/// a layer of his frame with `load` lumps in the roots, the crows that `tree` has up left out
pub fn part_of(tree: *const WeaponTree, layer: u8, load: u2) Part {
    for (by_load, 0..) |pair, of| {
        if (layer != pair[0] and layer != pair[1]) continue;
        return if (of == load) .shown else .hidden;
    }
    for (WeaponTree.carried_crows, &tree.crows) |crow_layer, *crow| {
        if (layer == crow_layer) return if (crow.up == 0) .shown else .hidden;
    }
    return if (layer == under) .behind else .shown;
}
const under = wolf_pack.layer_named(.tree, "under").?;

pub fn add(sorted: *Sorted, tree: *const WeaponTree, player: *const Player) void {
    if (!tree.awake) return;
    if (tree.stood.state != .none) add_stood(sorted, tree);
    for (&tree.lumps) |*lump| {
        if (!lump.live) continue;
        const at = [2]f32{ @round(lump.at[0]), @round(lump.at[1] - lump.at[2]) };
        put(sorted, lump.frame(), at, lump.flip, lump.at[1] + key_bias.shot);
    }
    if (player.gain == 2) for (&tree.crows, 0..) |*crow, nth| {
        if (crow.up == 0) continue;
        const at = [2]f32{ @round(crow.at[0]), @round(crow.at[1] - crow.at[2]) };
        put(sorted, crow.frame(nth), at, crow.left, crow.at[1] + key_bias.shot);
    };
}

fn add_stood(sorted: *Sorted, tree: *const WeaponTree) void {
    const stood = &tree.stood;
    const at = fixed.px_float(stood.at);
    const flip = stood.mirrored();
    for (wolf_pack.pieces(stood.frame())) |piece| {
        const drawn = player_form_wolf.placed_piece(piece, at, flip);
        // on the ground lies the torn patch and what it smears over it
        if (std.mem.indexOfScalar(u8, &flat, piece.layer) != null) {
            sorted.add_ground(cell.flat(drawn));
            continue;
        }
        const sits = for (WeaponTree.stood_crows, &tree.crows) |layer, *crow| {
            if (piece.layer == layer) break crow.up == 0;
        } else true;
        if (sits) sorted.add_keyed(drawn, at[1]);
    }
}
const flat = [_]u8{
    wolf_pack.layer_named(.stand, "torn").?,
    wolf_pack.layer_named(.stand, "under").?,
    wolf_pack.layer_named(.stand, "farunder").?,
};

fn put(sorted: *Sorted, frame: *const wolf_pack.Frame, at: [2]f32, flip: bool, key: f32) void {
    for (wolf_pack.pieces(frame)) |piece| {
        sorted.add_keyed(player_form_wolf.placed_piece(piece, at, flip), key);
    }
}

test "every frame shows the one tree of the load, never another" {
    const t = std.testing;
    const Strips = wolf_pack.Of(.tree);
    const tree: WeaponTree = .{};
    for (1..wolf_pack.levels + 1) |level| {
        const strip = Strips.strip(.idle, @intCast(level), .right);
        for (wolf_pack.frames[strip.first..][0..strip.count]) |*frame| for (0..level + 1) |load| {
            var seen: usize = 0;
            for (wolf_pack.pieces(frame)) |piece| {
                const own = by_load[load][0] == piece.layer;
                const shown = part_of(&tree, piece.layer, @intCast(load)) == .shown;
                if (own) try t.expect(shown);
                for (by_load) |pair| seen += @intFromBool(shown and piece.layer == pair[0]);
            }
            try t.expectEqual(1, seen);
        };
    }
}
