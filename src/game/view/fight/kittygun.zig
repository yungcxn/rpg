//! Kittygun as drawn: the cat in the arms over the body, out of them in its leap and its rakes
const std = @import("std");
const EngineSorted = @import("engine:Sorted.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const art_player = @import("../../art/player.zig");
const player_look = @import("../../player/look.zig");
const SystemWeaponKittygun = @import("../../system/weapon/Kittygun.zig");
const Seen = @import("Seen.zig");
const Player = @import("../../Player.zig");

// a cat cell is 2 tiles square, its middle over the body's (art/player.zig kitty)
const cat_tiles = 2;
const cat_half: f32 = cat_tiles * engine_shader_layout.tile_px / 2;

pub fn add(sorted: *EngineSorted, seen: Seen) void {
    const cat = &seen.runs.kittygun;
    const frame: art_player.kitty.CatFrame, const dir = switch (cat.leap) {
        .home => return,
        .out => .{ .leap, cat.dir },
        .back => .{ .leap, cat.dir.opposite() },
        .rake => .{ if (clawing(cat.ticks)) .rake else .leap, cat.dir },
    };
    const corner = cat.pos + held_corner(seen.player) -
        SystemWeaponKittygun.muzzle_over(seen.player.feet_middle(), cat.dir.ahead());
    const look = art_player.kitty.cats[seen.skilltree.blade_gain(.kittygun)].get(dir);
    const cell = look.cell(@backingInt(frame));
    const top_left = @round(corner);
    const sprite = engine_sheet_cell.sprite(top_left[0], top_left[1], cell, cat_tiles, cat_tiles);
    if (engine_cull.casts_in(sprite, seen.cam, seen.view)) {
        sorted.add_keyed(sprite, engine_cull.bottom(sprite));
    }
}

// on its mob the cat strikes out each rake and draws back for the next
fn clawing(ticks: u16) bool {
    return ticks % SystemWeaponKittygun.rake_ticks < SystemWeaponKittygun.rake_ticks / 2;
}

// the held cat cell's top left: its middle over the feet's, on the body's ground
fn held_corner(player: *const Player) @Vector(2, f32) {
    return .{ player.feet_middle()[0] - cat_half, player.pos[1] };
}

/// the cat over the body frame that holds it, behind the body from the back (the key); the arms
/// hold no blade, and none while the cat is out
pub fn hand(
    sorted: *EngineSorted,
    seen: Seen,
    figure: engine_shader_layout.Sprite,
    key: f32,
) bool {
    const player = seen.player;
    const body = player_look.strip(player);
    const held = art_player.kitty.carried(body, player_look.frame(player)) orelse return true;
    const level = seen.skilltree.blade_gain(.kittygun);
    const look = art_player.kitty.cats[level].get(player_look.shown_dir(player));
    const corner = corner_on(figure) + @Vector(2, f32){
        @floatFromInt(held.nudge[0]),
        @floatFromInt(held.nudge[1]),
    };
    const cell = look.cell(@backingInt(held.cat));
    const sprite = engine_sheet_cell.sprite(corner[0], corner[1], cell, cat_tiles, cat_tiles);
    sorted.add_keyed(sprite, key);
    return true;
}

// the held cat cell's top left on the drawn body: its middle over the body's
fn corner_on(figure: engine_shader_layout.Sprite) @Vector(2, f32) {
    const size: engine_shader_layout.Size = @bitCast(figure.size);
    const middle = figure.x + @as(f32, @floatFromInt(size.w)) * engine_shader_layout.tile_px / 2;
    return .{ middle - cat_half, figure.y };
}

test "the cat leaps out of the arms from where they held it" {
    const player = Player.init(.{ 37, 52 });
    const on_body = corner_on(player_look.sprite_at(&player, 1));
    try std.testing.expectEqual(held_corner(&player), on_body);
}
