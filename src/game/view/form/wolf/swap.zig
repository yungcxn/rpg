//! the werewolf's change of weapon as drawn: the one he let go, its pieces, the ring's wolves

const cell = @import("engine:sheet/cell.zig");
const Sorted = @import("engine:Sorted.zig");
const palette = @import("palette");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const player_form_wolf = @import("../../../player/form/wolf.zig");
const Player = @import("../../../Player.zig");
const fight_form_wolf = @import("../../../fight/form/wolf.zig");
const FightFormWolfChange = @import("../../../fight/form/wolf/Change.zig");
const Swap = @import("../../../system/weapon/Swap.zig");
const key_bias = @import("../../key_bias.zig");
const view_form_wolf_night = @import("night.zig");

const hole = wolf_pack.layer_named(.swap, wolf_pack.hole).?;
const blink = wolf_pack.layer_named(.hound, "blink").?;
const round_eyes = [_][2]f32{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } };
/// the most flat sprites a frame: holes and their turf, two pools of night with rims and stars
pub const max_ground = 2 * 8 + 4 + 40;
const eyes = @backingInt(palette.Color.sand);

/// the night that comes off him or over him is the day's hole, as in its own sheet
pub fn part_of(layer: u8) view_form_wolf_night.Part {
    return if (layer == hole) .stars else .plain;
}

pub fn add(sorted: *Sorted, swap: *const Swap, player: *const Player, tick: u32) void {
    const levels = player.beast.held.levels;
    const night = fight_form_wolf.level_of(levels, .night);
    view_form_wolf_night.add_blots(sorted, &swap.pools, night, tick);
    for (&swap.left) |*left| add_left(sorted, left);
    if (lies_open(player)) |jaw| add_left(sorted, &jaw);
    for (&swap.pieces) |*piece| {
        if (!piece.live()) continue;
        const at = [2]f32{ @round(piece.at[0]), @round(piece.at[1] - piece.at[2]) };
        put(sorted, piece.frame(), at, piece.flip, piece.at[1]);
    }
    for (&swap.hounds) |*hound| add_hound(sorted, hound);
}

// the jaw he is about to put his snout in
fn lies_open(player: *const Player) ?Swap.Left {
    if (player.form != .wolf or !player_form_wolf.changes(player)) return null;
    const change = &player.beast.change;
    const waits = change.half == .on and change.to == .jaw and
        player.mode_ticks < FightFormWolfChange.jaw_worn_at;
    if (!waits) return null;
    const level = fight_form_wolf.level_of(player.beast.held.levels, .jaw);
    return .of(player, .left_jaw, level, Swap.Left.opened_at);
}

fn add_left(sorted: *Sorted, left: *const Swap.Left) void {
    const frame = left.frame() orelse return;
    put(sorted, frame, left.at, left.flip, left.at[1] - left.behind());
}

fn add_hound(sorted: *Sorted, hound: *const Swap.Hound) void {
    if (hound.state == .none) return;
    const at = [2]f32{ @round(hound.at[0]), @round(hound.at[1]) };
    for (wolf_pack.pieces(hound.frame())) |piece| {
        const drawn = player_form_wolf.placed_piece(piece, at, hound.flip);
        if (hound.state != .hides) {
            if (piece.layer != blink) sorted.add_keyed(drawn, at[1]);
        } else if (piece.layer == blink and hound.looks()) {
            // dark round them, on light grass they were lost
            for (round_eyes) |off| {
                var dark = cell.tinted(drawn, @backingInt(palette.Color.ink));
                dark.x += off[0];
                dark.y += off[1];
                sorted.add_keyed(cell.unlit(dark), at[1]);
            }
            sorted.add_keyed(cell.unlit(cell.tinted(drawn, eyes)), at[1] + key_bias.lit);
        }
    }
}

fn put(sorted: *Sorted, frame: *const wolf_pack.Frame, at: [2]f32, flip: bool, key: f32) void {
    for (wolf_pack.pieces(frame)) |piece| {
        sorted.add_keyed(player_form_wolf.placed_piece(piece, at, flip), key);
    }
}

test "the jaw lies open till it is on him, eyes come before the wolves" {
    const t = @import("std").testing;
    const Game = @import("../../../Game.zig");
    const Change = FightFormWolfChange;
    var game = Game.init_plain();
    const player = &game.player;
    player.form = .wolf;
    player.mode = .swap;
    player.beast.change = .{ .half = .on, .from = .night, .to = .jaw };
    const count = struct {
        fn drawn(of: *const Game) usize {
            var room: Sorted.Buffers(256, 256) = .{};
            var out = room.sorted();
            add(&out, &of.runs.swap, &of.player, 0);
            return out.n;
        }
    }.drawn;
    player.mode_ticks = Change.jaw_worn_at - 1;
    try t.expectEqual(1, count(&game));
    player.mode_ticks = Change.jaw_worn_at;
    try t.expectEqual(0, count(&game));

    const hound = &game.runs.swap.hounds[0];
    hound.* = .hidden(player, 1, 0);
    try t.expectEqual(1 + round_eyes.len, count(&game));
    hound.rises();
    try t.expectEqual(1, count(&game));
}
