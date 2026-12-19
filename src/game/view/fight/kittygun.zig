//! Kittygun as drawn: the cat in the arms over the body, out of them in its leap and its rakes
const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const EngineSorted = @import("engine:Sorted.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const palette = @import("palette");
const art_player = @import("../../art/player.zig");
const art_fx = @import("../../art/fx.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const key_bias = @import("../key_bias.zig");
const player_look = @import("../../player/look.zig");
const SystemWeaponKittygun = @import("../../system/weapon/Kittygun.zig");
const Seen = @import("Seen.zig");
const Player = @import("../../Player.zig");

const cat_tiles = art_player.kitty.cell_tiles;
const cat_half: f32 = art_player.kitty.cell_px / 2;

pub fn add(sorted: *EngineSorted, seen: Seen) void {
    const cat = &seen.runs.kittygun;
    const frame: art_player.kitty.CatFrame, const dir = switch (cat.leap) {
        .home => return,
        .out => .{ .leap, cat.dir },
        .back => .{ .leap, cat.dir.opposite() },
        .rake => .{ if (clawing(cat.ticks)) .rake else .leap, cat.dir },
    };
    const level = seen.skilltree.blade_gain(.kittygun);
    const mouth = art_player.kitty.flash_at[level].get(cat.dir);
    const at = engine_fixed.to_float(cat.pos);
    const corner = at - @Vector(2, f32){ @floatFromInt(mouth[0]), @floatFromInt(mouth[1]) };
    const look = art_player.kitty.cats[level].get(dir);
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

/// the cat over the body frame that holds it, behind the body from the back (the key), white in
/// the hurt flash; the arms hold no blade, and none while the cat is out
pub fn hand(
    sorted: *EngineSorted,
    seen: Seen,
    figure: engine_shader_layout.Sprite,
    key: f32,
) bool {
    const player = seen.player;
    if (player.niche.cat_out) return true;
    const body = player_look.strip(player);
    const held = art_player.kitty.carried(body, player_look.frame(player)) orelse return true;
    const level = seen.skilltree.blade_gain(.kittygun);
    const look = art_player.kitty.cats[level].get(player_look.shown_dir(player));
    const corner = corner_on(figure) + @Vector(2, f32){
        @floatFromInt(held.nudge[0]),
        @floatFromInt(held.nudge[1]),
    };
    var cell: engine_shader_layout.Cell = @bitCast(look.cell(@backingInt(held.cat)));
    if (held.flash) cell.tint = @backingInt(palette.Tint.flash);
    const shown: u32 = @bitCast(cell);
    const sprite = engine_sheet_cell.sprite(corner[0], corner[1], shown, cat_tiles, cat_tiles);
    sorted.add_keyed(sprite, key);
    const facing = player_look.shown_dir(player);
    const aiming = std.meta.eql(body, art_player.kitty.aim_body.get(facing));
    if (aiming) if (SystemWeaponKittygun.last_round(player)) |fired| {
        var at: @Vector(2, i8) = art_player.kitty.flash_at[level].get(facing);
        if (held.cat == .kick) at += art_player.kitty.kick_mouth.get(facing);
        add_flash(sorted, fired, at, corner, facing, key);
    };
    return true;
}

// a burst's flash strobes with its rounds (a frame a tick, out the third), a blast's lingers
fn add_flash(
    sorted: *EngineSorted,
    fired: SystemWeaponKittygun.Fired,
    at: @Vector(2, i8),
    cat_corner: @Vector(2, f32),
    facing: EngineSheetStrip.Dir,
    key: f32,
) void {
    const flash = art_fx.muzzle_flash;
    const kind: flash.Kind = if (fired.kind == .bullet) .burst else .blast;
    const frame = fired.ticks / flash_frame_ticks.get(kind);
    if (frame >= flash.frames.get(kind)) return;
    const mouth = flash.mouth(facing);
    const x = cat_corner[0] + @as(f32, @floatFromInt(@as(i16, at[0]) - mouth[0]));
    const y = cat_corner[1] + @as(f32, @floatFromInt(@as(i16, at[1]) - mouth[1]));
    const sprite = engine_sheet_cell.sprite(x, y, flash.cell(kind, facing, frame), 1, 1);
    sorted.add_keyed(sprite, key + key_bias.muzzle_flash);
}

const flash_frame_ticks = std.EnumArray(art_fx.muzzle_flash.Kind, u16).init(.{
    .burst = 1,
    .blast = 2,
});

// the held cat cell's top left on the drawn body: its middle over the body's
fn corner_on(figure: engine_shader_layout.Sprite) @Vector(2, f32) {
    const size: engine_shader_layout.Size = @bitCast(figure.size);
    const middle = figure.x + @as(f32, @floatFromInt(size.w)) * engine_shader_layout.tile_px / 2;
    return .{ middle - cat_half, figure.y };
}

test "the cat leaps out of the arms from where they held it, its rounds from its mouth" {
    var player = Player.init(engine_fixed.from_floats(.{ 37, 52 }));
    for (std.enums.values(EngineSheetStrip.Dir)) |facing| for (0..3) |level| {
        player.dir = facing;
        const on_body = corner_on(player_look.sprite_at(&player, 1));
        const at = art_player.kitty.flash_at[level].get(facing);
        const mouth = engine_fixed.to_float(SystemWeaponKittygun.mouth(&player, @intCast(level)));
        const from = mouth - @Vector(2, f32){ @floatFromInt(at[0]), @floatFromInt(at[1]) };
        try std.testing.expectEqual(on_body, from);
    };
}
