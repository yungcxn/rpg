//! the werewolf's howl as drawn: torn land, what hangs in the air, the rags at his mouth

const fixed = @import("engine:fixed.zig");
const cell = @import("engine:sheet/cell.zig");
const Sorted = @import("engine:Sorted.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const player_form_wolf = @import("../../../player/form/wolf.zig");
const Player = @import("../../../Player.zig");
const Howl = @import("../../../system/weapon/Howl.zig");
const key_bias = @import("../../key_bias.zig");

/// the land he tore and what hangs in the air over it
pub fn add_field(sorted: *Sorted, howl: *const Howl) void {
    if (!howl.awake) return;
    for (&howl.torn.all) |*mark| {
        const frame = mark.frame() orelse continue;
        const at = fixed.px_float(mark.at);
        for (wolf_pack.pieces(frame)) |piece| {
            const drawn = player_form_wolf.placed_piece(piece, at, mark.flip);
            const kind = kinds[piece.layer];
            if (kind == .turf and !mark.grass) continue;
            if (kind == .air) sorted.add_keyed(drawn, at[1] + key_bias.shot) else {
                sorted.add_ground(cell.flat(drawn));
            }
        }
    }
    for (&howl.adrift.all) |*mark| {
        const at = fixed.px_float(mark.at);
        const up: f32 = @floatFromInt(mark.up orelse 0);
        put(sorted, mark, .{ at[0], at[1] - up }, mark.flip, at[1] + key_bias.shot);
    }
}

/// what hangs at his feet and mouth, his feet at `feet_key` of the order
pub fn add(sorted: *Sorted, howl: *const Howl, player: *const Player, feet_key: f32) void {
    if (!howl.awake or player.drawn_id() != .wolf) return;
    const feet = fixed.px_float(player.feet_middle());
    const left = player_form_wolf.mirrored(player);
    for (&howl.at_feet.all) |*mark| {
        put(sorted, mark, feet, mark.flip, feet_key - key_bias.sword_front);
    }
    const mouth = player_form_wolf.shown(player).look().mark(.mouth);
    const x: f32 = @floatFromInt(mouth[0]);
    const y: f32 = @floatFromInt(mouth[1]);
    const lift: f32 = @floatFromInt(player_form_wolf.lift(player));
    const at = [2]f32{ feet[0] + if (left) -x else x, feet[1] + y - lift };
    // looking away his own head is before it
    const over: f32 = if (player.dir == .up) -key_bias.sword_front else 2 * key_bias.sword_front;
    for (&howl.at_mouth.all) |*mark| put(sorted, mark, at, mark.flip, feet_key + over);
}

const Kind = enum { land, turf, air };
const kinds = blk: {
    @setEvalBranchQuota(20_000);
    var out: [wolf_pack.most_layers]Kind = @splat(.land);
    for ([_][]const u8{ "turf", "air" }, [_]Kind{ .turf, .air }) |name, kind| {
        for ([_][]const u8{ "", "far", "low", "lowfar" }) |half| {
            const layer = wolf_pack.layer_named(.howlfx, name ++ half) orelse continue;
            out[layer] = kind;
        }
    }
    break :blk out;
};

fn put(sorted: *Sorted, mark: anytype, at: [2]f32, flip: bool, key: f32) void {
    const frame = mark.frame() orelse return;
    const spot = [2]f32{ @round(at[0]), @round(at[1]) };
    for (wolf_pack.pieces(frame)) |piece| {
        sorted.add_keyed(player_form_wolf.placed_piece(piece, spot, flip), key);
    }
}
