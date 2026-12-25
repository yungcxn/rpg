//! the werewolf's bone as drawn: how sharp it is, its grave, and what flies off it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const cell = @import("engine:sheet/cell.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Sorted = @import("engine:Sorted.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const Player = @import("../../../Player.zig");
const player_form_wolf = @import("../../../player/form/wolf.zig");
const Bone = @import("../../../system/weapon/Bone.zig");
const key_bias = @import("../../key_bias.zig");
const fight_form_wolf_bone = @import("../../../fight/form/wolf/bone.zig");

const none = 0xff;
// blunt, chipped, sharp, a stump; what of it did not fit the picture
const by_count = blk: {
    @setEvalBranchQuota(20_000);
    var out: [4][2]u8 = undefined;
    for (&out, 0..) |*pair, count| {
        const name = "bone" ++ [1]u8{'0' + count};
        pair.* = .{
            wolf_pack.layer_named(.bone, name) orelse none,
            wolf_pack.layer_named(.bone, name ++ "b") orelse none,
        };
    }
    break :blk out;
};

/// whether a layer of his frame is seen
pub fn shows(player: *const Player, layer: u8) bool {
    for (by_count, 0..) |pair, count| {
        if (layer != pair[0] and layer != pair[1]) continue;
        const buried = player.mode == .attack and
            fight_form_wolf_bone.in_ground(player.move, player.mode_ticks, player.gain);
        return !buried and count == player.beast.how.count;
    }
    return true;
}

const mound = wolf_pack.layer_named(.grave, "mound").?;
const stick = wolf_pack.layer_named(.grave, "stick").?;
const back = wolf_pack.layer_named(.grave, "back").?;
const brow = wolf_pack.layer_named(.grave, "brow").?;
const brow_far = wolf_pack.layer_named(.grave, "browb").?;
/// px before and behind who stands in it: what comes up round them, the fallen arm over them
const round: f32 = 9;
const over: f32 = 5;
const arm_past: f32 = 20;

pub fn add(sorted: *Sorted, bone: *const Bone) void {
    if (!bone.awake) return;
    if (bone.grave.state != .none) add_grave(sorted, bone);
    for (&bone.bits) |*bit| {
        const frame = bit.frame() orelse continue;
        const at = [2]f32{ @round(bit.at[0]), @round(bit.at[1] - bit.at[2]) };
        for (wolf_pack.pieces(frame)) |piece| {
            const drawn = player_form_wolf.placed_piece(piece, at, bit.flip);
            if (bit.down) sorted.add_ground(cell.flat(drawn)) else {
                sorted.add_keyed(drawn, bit.at[1] + key_bias.shot);
            }
        }
    }
}

fn add_grave(sorted: *Sorted, bone: *const Bone) void {
    const grave = &bone.grave;
    const at = fixed.px_float(grave.at);
    const flip = grave.mirrored();
    for (wolf_pack.pieces(grave.frame())) |piece| {
        const drawn = player_form_wolf.placed_piece(piece, at, flip);
        switch (piece.layer) {
            mound => sorted.add_ground(cell.flat(drawn)),
            stick => if (!grave.taken) sorted.add_keyed(drawn, at[1]),
            back => sorted.add_keyed(drawn, at[1] - round),
            brow, brow_far => add_brow(sorted, bone, piece),
            else => sorted.add_keyed(drawn, at[1] + if (grave.arm_out()) over else round),
        }
    }
    const tugged = grave.brow_frame() orelse return;
    for (wolf_pack.pieces(tugged)) |piece| {
        if (piece.layer == brow or piece.layer == brow_far) add_brow(sorted, bone, piece);
    }
}

fn add_brow(sorted: *Sorted, bone: *const Bone, piece: wolf_pack.Piece) void {
    const at = fixed.px_float(bone.grave.brow_at());
    const drawn = player_form_wolf.placed_piece(piece, at, bone.grave.mirrored());
    // facing up its arm falls past the brow: who lies under it is seen
    const past: f32 = if (bone.grave.dir == .up) arm_past else 0;
    sorted.add_keyed(drawn, at[1] - past);
}

test "the grave draws its mound and the bone in it, the bone only while the ground has it" {
    const t = std.testing;
    var bone: Bone = .{ .awake = true };
    bone.grave = .{ .level = 2, .parts = 2 };
    bone.grave.opens(.open, fixed.from_px(.{ 200, 200 }), .right);
    for (0..14) |_| _ = bone.grave.step();
    var stood: usize = 0;
    for ([_]bool{ false, true }) |taken| {
        bone.grave.taken = taken;
        var room: Sorted.Buffers(64, 64) = .{};
        var out = room.sorted();
        add(&out, &bone);
        if (taken) try t.expectEqual(stood - 1, out.n) else stood = out.n;
    }
}

test "facing up, who lies under its arm is drawn before the brow, to other sides behind it" {
    const t = std.testing;
    for ([_]SheetStrip.Dir{ .up, .right }) |dir| {
        var bone: Bone = .{ .awake = true };
        bone.grave = .{ .level = 3, .brow = 21 };
        bone.grave.opens(.arm_lies, fixed.from_px(.{ 200, 200 }), dir);
        var room: Sorted.Buffers(64, 64) = .{};
        var out = room.sorted();
        add(&out, &bone);
        var furthest: f32 = 1000;
        for (out.items[0..out.n]) |item| furthest = @min(furthest, item.key);
        // under the hand, at the arm's far end
        const foe_at: f32 = 200 - 49;
        try t.expectEqual(dir == .up, furthest < foe_at);
    }
}
