//! Well Chain drawn: its links live from hand to head, the head on their end

const std = @import("std");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const FightSeen = @import("Seen.zig");
const fight_blade = @import("blade.zig");
const Player = @import("../../Player.zig");
const Wellchain = @import("../../system/weapon/Wellchain.zig");
const base_blade_pack = @import("../../art/base/blade_pack.zig");
const blade_room = @import("blade_room");
const chain_links = @import("../chain_links.zig");
const player_look = @import("../../player/look.zig");

pub fn add(_: *Sorted, _: FightSeen) void {}

// the hand in a swing: the links from the hand along the frame's angle to the head, or to the
// head the game holds (the cast's line, the catch, the leap's hold, the slam's ring), the
// contact frame's head moved there; slack hangs most at the ends of a swing
const head_hook_px = 5;
const contact_phase = 2;
const pull_frame = 4;
const slack = [_]f32{ 3, 1, 0, 2, 5 };
const slam_rest_slack = 3;

pub fn hand(
    sorted: *Sorted,
    seen: FightSeen,
    figure: layout.Sprite,
    key: f32,
) bool {
    const player = seen.player;
    if (player.mode != .attack) return false;
    const look = seen.blade_look;
    const phase = player.swing_phase();
    const grip_frame = if (player.move == .reel) pull_frame else phase;
    const held = grip_at(player, figure, grip_frame) orelse return true;
    var head = held.head;
    var sag = slack[@min(phase, slack.len - 1)];
    var shift = [2]f32{ 0, 0 };
    var head_phase = phase;
    if (Wellchain.head(
        &seen.runs.wellchain,
        player,
        seen.mobs,
        seen.skilltree,
        seen.carry,
    )) |tip| {
        const away = player.dir.ahead();
        head = .{ tip[0] - away[0] * head_hook_px, tip[1] - away[1] * head_hook_px };
        head_phase = contact_phase;
        const resting = player.move == .charged and phase > contact_phase;
        sag = if (resting) slam_rest_slack else 0;
        const drawn = (grip_at(player, figure, contact_phase) orelse return true).head;
        shift = .{ head[0] - drawn[0], head[1] - drawn[1] };
    }
    chain_links.add(sorted, .{ .hand = held.hand, .head = head, .sag = sag }, look, key);
    const swung = fight_blade.framed(
        player,
        player_look.blade_block(player),
        player_look.smeared(player),
        look,
        figure,
        head_phase,
        shift,
    );
    if (swung) |sprite| sorted.add_keyed(sprite, key);
    if (fight_blade.charge_glint(player, look, figure)) |glint| sorted.add_keyed(glint, key);
    return true;
}

// a chain frame's hand in the world and where its head starts, the left facing mirrored
fn grip_at(
    player: *const Player,
    figure: layout.Sprite,
    frame: u32,
) ?struct { hand: [2]f32, head: [2]f32 } {
    const facing: usize = switch (player.dir) {
        .right, .left => 0,
        .down => 1,
        .up => 2,
    };
    const block = player_look.blade_block(player);
    const grip = base_blade_pack.grip(block, facing, frame) orelse return null;
    const flip = player.dir == .left;
    const corner = fight_blade.cell_corner(player, figure);
    const cell_x = @as(f32, @floatFromInt(@as(i32, blade_room.room.left) + grip.x)) + 0.5;
    const cell_w: f32 = @floatFromInt(blade_room.cell_px[0]);
    const hand_at = [2]f32{
        corner[0] + if (flip) cell_w - cell_x else cell_x,
        corner[1] + @as(f32, @floatFromInt(@as(i32, blade_room.room.up) + grip.y)) + 0.5,
    };
    const degrees: f32 = @floatFromInt(if (flip) 180 - @as(i32, grip.ang) else grip.ang);
    const radians = degrees * std.math.pi / 180;
    const len = blade_room.wellchain_len;
    return .{
        .hand = hand_at,
        .head = .{ hand_at[0] + @cos(radians) * len, hand_at[1] + @sin(radians) * len },
    };
}
