//! Ebur as drawn: the bow in the body's frames (art/player.zig ebur), alone over the drawn roll

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const FightSeen = @import("Seen.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const art_player = @import("../../art/player.zig");
const key_bias = @import("../key_bias.zig");
const player_look = @import("../../player/look.zig");
const Player = @import("../../Player.zig");

pub fn add(_: *Sorted, _: FightSeen) void {}

/// the bow over the rolling body (behind it from the back: the key), lit from level 2
pub fn hand(sorted: *Sorted, seen: FightSeen, figure: layout.Sprite, key: f32) bool {
    const bow = rolled(seen.player, figure) orelse return true;
    sorted.add_keyed(bow, key);
    if (seen.player.gain > 0) sorted.add_keyed(player_look.lit(bow), key + key_bias.lit);
    return true;
}

// the roll's bow cell, its middle on the figure's
fn rolled(player: *const Player, figure: layout.Sprite) ?layout.Sprite {
    if (player.mode != .roll or player.grip != null or player.flinching()) return null;
    const dir = player.dir;
    const strip = art_player.ebur.leveled(art_player.ebur.roll_bow.get(dir), player.gain);
    const size: layout.Size = @bitCast(figure.size);
    const overhang = @as(f32, @floatFromInt(@as(i32, strip.w) - size.w)) * layout.tile_px / 2;
    const at = strip.cell(player_look.frame(player));
    return cell.sprite(figure.x - overhang, figure.y, at, strip.w, strip.h);
}

test "the roll's bow sits on the rolling body's middle, a frame per body frame, per level" {
    var player = Player.init(fixed.from_px(.{ 37, 52 }));
    player.set_mode(.roll);
    for (std.enums.values(SheetStrip.Dir)) |dir| {
        player.dir = dir;
        player.gain = 2;
        const figure = player_look.sprite_at(&player, 1);
        const body = player_look.drawn(&player, figure);
        const bow = rolled(&player, figure).?;
        const body_size: layout.Size = @bitCast(body.size);
        const bow_size: layout.Size = @bitCast(bow.size);
        const body_middle = body.x + @as(f32, @floatFromInt(body_size.w)) * layout.tile_px / 2;
        const bow_middle = bow.x + @as(f32, @floatFromInt(bow_size.w)) * layout.tile_px / 2;
        try std.testing.expectEqual(body_middle, bow_middle);
        const strip = art_player.ebur.leveled(art_player.ebur.roll_bow.get(dir), 2);
        try std.testing.expectEqual(strip.cell(player_look.frame(&player)), bow.cell);
    }
    player.set_mode(.idle);
    try std.testing.expectEqual(null, rolled(&player, player_look.sprite_at(&player, 1)));
}
