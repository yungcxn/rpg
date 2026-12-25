//! the held blade as drawn: its frame on the body, the off hand's, the charge's glint

const std = @import("std");
const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const game_fx_particle = @import("../../fx/particle.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const combat = @import("../../fight/combat.zig");
const base_blade_pack = @import("../../art/base/blade_pack.zig");
const base_ink = @import("../../art/base/ink.zig");
const art_player = @import("../../art/player.zig");
const base_sheet = @import("../../art/base/sheet.zig");
const blade_room = @import("blade_room");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const player_look = @import("../../player/look.zig");

// the body's 48 px frame in the overlay: its corner from the body cell
const frame_offset = [2]f32{ -layout.tile_px, -layout.tile_px / 2 };

comptime {
    if (i5 != @FieldType(layout.Size, "feet_x")) {
        @compileError("pack feet x: Size's");
    }
    if (i6 != @FieldType(layout.Size, "feet_up")) {
        @compileError("pack feet up: Size's");
    }
}

pub fn held(
    player: *const Player,
    look: art_player.sword.BladeLook,
    figure: layout.Sprite,
) ?layout.Sprite {
    // turning through the facings, the left one's trail comes from below: its frame is the other
    const swung = player.swing_phase();
    const rounds = player_look.pose(player).rounds;
    const turning = player.mode == .attack and rounds > 0 and (swung == 1 or swung == 2);
    const phase: u32 = phase: {
        if (!turning) break :phase swung;
        if (player_look.shown_dir(player) == .left) break :phase 2;
        break :phase 1;
    };
    return framed(
        player,
        player_look.blade_block(player),
        player_look.smeared(player),
        look,
        figure,
        phase,
        .{ 0, 0 },
    );
}

// Shears' off hand blade: the far hand's but facing down
pub fn off_hand(
    player: *const Player,
    look: art_player.sword.BladeLook,
    figure: layout.Sprite,
) ?layout.Sprite {
    const block = player_look.off_blade(player) orelse return null;
    // the corner moves with the main hand
    const reach = player_look.reach(player);
    const apart: [2]f32 = .{
        @floatFromInt(reach.off[0] - reach.hand[0]),
        @floatFromInt(reach.off[1] - reach.hand[1]),
    };
    return framed(player, block, null, look, figure, player.swing_phase(), apart);
}

// the blade's frame of `phase`, moved by `shift` px (a chain head the game holds elsewhere)
pub fn framed(
    player: *const Player,
    block: art_player.sword.Source,
    own_smear: ?art_player.sword.Source,
    look: art_player.sword.BladeLook,
    figure: layout.Sprite,
    phase: u32,
    shift: [2]f32,
) ?layout.Sprite {
    // a scroll is read aloud, no blade comes out (the body strips hold the roll); the leopard
    // strikes bare, the sets of the vampire and the pirate draw their own (view/form/)
    const bare = player.fighter() == .strikes or player.shape().sets != .none;
    const bladeless = player.mode != .attack or bare or player.shape().arms or player.casts();
    if (bladeless) return null;
    const shown = art_player.sword.frame(
        block,
        own_smear,
        look,
        player_look.shown_dir(player),
        phase,
    ) orelse return null;
    var sheet_cell: layout.Cell = @bitCast(shown.cell);
    sheet_cell.flip = player_look.shown_dir(player) == .left;

    const corner = cell_corner(player, figure);
    const box_w = @as(u32, shown.w) * layout.tile_px;
    const cell_w = blade_room.cell_px[0];
    const box_x = if (sheet_cell.flip) cell_w - shown.at[0] - box_w else shown.at[0];
    const x = corner[0] + @as(f32, @floatFromInt(box_x)) + @round(shift[0]);
    const y = corner[1] + @as(f32, @floatFromInt(shown.at[1])) + @round(shift[1]);
    const sprite = cell.sprite(x, y, @bitCast(sheet_cell), shown.w, shown.h);
    const feet = box_feet(shown);
    const feet_x: i5 = @intCast(if (sheet_cell.flip) -feet[0] else feet[0]);
    return cell.feet_x(cell.feet_up(sprite, @intCast(feet[1])), feet_x);
}

// a blade's charge come full: a star twinkles on its tip, a step every `glint_step_ticks`
const glint_steps = [_]particle_kind.Shape{ .dot, .plus, .star, .star, .plus, .dot };
const glint_step_ticks = 2;

pub fn charge_glint(
    player: *const Player,
    look: art_player.sword.BladeLook,
    figure: layout.Sprite,
) ?layout.Sprite {
    const since = player.charge_full_for() orelse return null;
    const step = since / glint_step_ticks;
    if (step >= glint_steps.len) return null;
    const dir = player_look.shown_dir(player);
    const shown = art_player.sword.frame(
        player_look.blade_block(player),
        null,
        look,
        dir,
        player.swing_phase(),
    ) orelse return null;
    const cell_w = blade_room.cell_px[0];
    const tip_x = if (dir == .left) cell_w - 1 - shown.tip[0] else shown.tip[0];
    const corner = cell_corner(player, figure);
    const sheet_cell = game_fx_particle.shape_cell(glint_steps[step], .snow, true);
    return cell.sprite(
        corner[0] + @as(f32, @floatFromInt(tip_x)) - game_fx_particle.origin[0],
        corner[1] + @as(f32, @floatFromInt(shown.tip[1])) - game_fx_particle.origin[1],
        sheet_cell,
        1,
        1,
    );
}

// the blade cell's top left corner, the left facing mirrored about the body's frame, where the
// main hand holds it
pub fn cell_corner(player: *const Player, figure: layout.Sprite) [2]f32 {
    const room = blade_room.room;
    const before = if (player_look.shown_dir(player) == .left) room.right else room.left;
    const frame_left = figure.x + player_look.overhang(player) + frame_offset[0];
    const hand = player_look.reach(player).hand;
    const x = frame_left - @as(f32, @floatFromInt(before));
    const y = figure.y + frame_offset[1] - @as(f32, @floatFromInt(room.up));
    return .{ x + @as(f32, @floatFromInt(hand[0])), y + @as(f32, @floatFromInt(hand[1])) };
}

// the body's feet from a right facing box: px right of its middle, px above its bottom
fn box_feet(shown: art_player.sword.Shown) [2]i32 {
    const at = [2]i32{ @intCast(shown.at[0]), @intCast(shown.at[1]) };
    const middle = at[0] + @as(i32, shown.w) * (layout.tile_px / 2);
    const bottom = at[1] + @as(i32, shown.h) * layout.tile_px;
    return .{ blade_room.feet[0] - middle, bottom - blade_room.feet[1] };
}

// the player's attack ticks on to phase f, false when its move never shows it
fn swing_to(player: *Player, phase: usize) bool {
    player.mode_ticks = 0;
    while (player.mode_ticks < 1000) : (player.mode_ticks += 1) {
        if (player.swing_phase() == phase) return true;
    }
    return false;
}

test "the sword overlay stands on the player's feet (its shadow and light count from there)" {
    var game = Game.init();
    game.player.mode = .attack;
    const dirs = [_]SheetStrip.Dir{ .right, .left, .down, .up };
    for (dirs) |dir| for (0..art_player.sword.frames) |phase| {
        game.player.dir = dir;
        if (!swing_to(&game.player, phase)) continue;
        const figure = player_look.sprite_at(&game.player, 0);
        const blade = held(&game.player, 0, figure) orelse continue;
        const size: layout.Size = @bitCast(blade.size);
        try std.testing.expect(!size.flat);
        const feet_up: f32 = @floatFromInt(size.feet_up);
        const blade_feet = cull.bottom(blade) - feet_up;
        try std.testing.expectEqual(cull.bottom(figure), blade_feet);
        if (dir == .down or dir == .up) continue;
        const middle =
            blade.x + @as(f32, @floatFromInt(size.w)) * layout.tile_px / 2;
        const feet_x: f32 = @floatFromInt(size.feet_x);
        try std.testing.expectEqual(figure.x + layout.tile_px / 2, middle + feet_x);
    };
}

test "every packed blade frame's feet fit the sprite's feet fields, either facing" {
    const facings = [_]SheetStrip.Dir{ .right, .down, .up };
    const sources = base_blade_pack.names.len;
    for (0..sources) |source| for (0..blade_room.looks) |look_index| for (facings) |dir| {
        for (0..art_player.sword.frames) |frame| {
            const look: art_player.sword.BladeLook = @intCast(look_index);
            const shown = art_player.sword.frame(
                @intCast(source),
                null,
                look,
                dir,
                @intCast(frame),
            ) orelse
                continue;
            const feet = box_feet(shown);
            const x_most = std.math.maxInt(i5);
            try std.testing.expect(feet[0] >= -x_most and feet[0] <= x_most);
            try std.testing.expect(feet[1] >= std.math.minInt(i6));
            try std.testing.expect(feet[1] <= std.math.maxInt(i6));
        }
    };
}

test "a charge come full glints on its blade's tip in every facing, then stops" {
    var game = Game.init();
    const player = &game.player;
    const no_glint: ?layout.Sprite = null;
    player.mode = .attack;
    player.move = .charge;
    player.charge_from = .light1;
    for ([_]combat.Weapon{
        .hedgecutter,
        .bridgebreaker,
        .glowy,
        .moon,
        .wellchain,
    }) |weapon| {
        player.weapon = weapon;
        for ([_]SheetStrip.Dir{ .right, .left, .down, .up }) |dir| {
            player.dir = dir;
            player.mode_ticks = combat.charge_full - 1;
            const figure = player_look.sprite_at(player, 0);
            try std.testing.expectEqual(no_glint, charge_glint(player, 0, figure));
            player.mode_ticks = combat.charge_full + 2 * glint_step_ticks;
            const glint = charge_glint(player, 0, figure).?;
            const blade = held(player, 0, figure).?;
            const sheet_cell: layout.Cell = @bitCast(blade.cell);
            const size: layout.Size = @bitCast(blade.size);
            const box_w = @as(usize, size.w) * layout.tile_px;
            const in_x: usize = @intFromFloat(glint.x + game_fx_particle.origin[0] - blade.x);
            const in_y: usize = @intFromFloat(glint.y + game_fx_particle.origin[1] - blade.y);
            const sheet_x = @as(usize, sheet_cell.tx) * layout.tile_px +
                if (sheet_cell.flip) box_w - 1 - in_x else in_x;
            const sheet_y = @as(usize, sheet_cell.ty) * layout.tile_px + in_y;
            try std.testing.expect(base_sheet.pixel(sheet_x, sheet_y) != 0);
            player.mode_ticks = combat.charge_full + glint_steps.len * glint_step_ticks;
            try std.testing.expectEqual(no_glint, charge_glint(player, 0, figure));
        }
    }
}

// the lowest inked px of a frame's box, from the box's top (the sheet's ink per tile)
fn ink_bottom(shown: art_player.sword.Shown) ?u32 {
    const sheet_cell: layout.Cell = @bitCast(shown.cell);
    var row: u32 = shown.h;
    while (row > 0) {
        row -= 1;
        var lowest: ?u32 = null;
        for (0..shown.w) |col| {
            const ink = base_ink.tile(sheet_cell.tx + col, sheet_cell.ty + row);
            if (ink.y1 > ink.y0) lowest = @max(lowest orelse 0, ink.y1);
        }
        if (lowest) |y| return row * layout.tile_px + y;
    }
    return null;
}

test "facing up no blade reaches below the feet: behind the body it reads as through it" {
    const sources = base_blade_pack.names.len;
    const frames = art_player.sword.frames;
    for (0..sources) |source| for (0..blade_room.looks) |look_index| for (0..frames) |frame| {
        const look: art_player.sword.BladeLook = @intCast(look_index);
        const shown = art_player.sword.frame(
            @intCast(source),
            null,
            look,
            .up,
            @intCast(frame),
        ) orelse continue;
        const bottom = ink_bottom(shown) orelse continue;
        const under = @as(i32, @intCast(shown.at[1] + bottom)) - blade_room.feet[1];
        if (under > 0) std.debug.print("{s} look {d} frame {d}: {d} px under\n", .{
            base_blade_pack.names[source], look_index, frame, under,
        });
        try std.testing.expect(under <= 0);
    };
}

test "every blade frame's box lies in the blade cell at its place, the left facing mirrored" {
    var game = Game.init();
    game.player.mode = .attack;
    const dirs = [_]SheetStrip.Dir{ .right, .left, .down, .up };
    for (dirs) |dir| for (0..art_player.sword.frames) |phase| {
        game.player.dir = dir;
        if (!swing_to(&game.player, phase)) continue;
        const figure = player_look.sprite_at(&game.player, 0);
        const corner = cell_corner(&game.player, figure);
        const frame_left = figure.x + player_look.overhang(&game.player) + frame_offset[0];
        const room = blade_room.room;
        const before: f32 = @floatFromInt(if (dir == .left) room.right else room.left);
        const up: f32 = @floatFromInt(room.up);
        try std.testing.expectEqual(frame_left - before, corner[0]);
        try std.testing.expectEqual(figure.y + frame_offset[1] - up, corner[1]);
        const blade = held(&game.player, 0, figure) orelse continue;
        const size: layout.Size = @bitCast(blade.size);
        const cell_px: [2]f32 = .{
            @floatFromInt(blade_room.cell_px[0]),
            @floatFromInt(blade_room.cell_px[1]),
        };
        try std.testing.expect(blade.x >= corner[0] and blade.y >= corner[1]);
        const box = [2]f32{
            @floatFromInt(size.w * layout.tile_px),
            @floatFromInt(size.h * layout.tile_px),
        };
        try std.testing.expect(blade.x + box[0] <= corner[0] + cell_px[0]);
        try std.testing.expect(blade.y + box[1] <= corner[1] + cell_px[1]);
    };
}

test "a scroll is read aloud: no blade overlay through any phase of a cast" {
    var game = Game.init();
    game.player.mode = .attack;
    for ([_]combat.Weapon{ .fire, .thunder }) |weapon| {
        game.player.weapon = weapon;
        game.player.move = .light1;
        for (0..game.player.spec().total()) |tick| {
            game.player.mode_ticks = @intCast(tick);
            try std.testing.expectEqual(
                null,
                held(&game.player, 0, player_look.sprite_at(&game.player, 0)),
            );
        }
    }
}

test "Reach's rake: its blade turns with the body, the left one's trail its own frame" {
    var game = Game.init();
    game.player.weapon = .reach;
    game.player.mode = .attack;
    game.player.move = .charged;
    game.player.dir = .right;
    const spec = game.player.spec();
    const rake = player_look.blade_block(&game.player);
    var turned: usize = 0;
    for (spec.windup..spec.windup + spec.active) |tick| {
        game.player.mode_ticks = @intCast(tick);
        const dir = player_look.shown_dir(&game.player);
        const frame: u32 = if (dir == .left) 2 else 1;
        const want: layout.Cell = @bitCast(
            art_player.sword.frame(rake, null, 0, dir, frame).?.cell,
        );
        const blade = held(&game.player, 0, player_look.sprite_at(&game.player, 0)).?;
        const got: layout.Cell = @bitCast(blade.cell);
        try std.testing.expectEqual([2]u32{ want.tx, want.ty }, [2]u32{ got.tx, got.ty });
        try std.testing.expectEqual(dir == .left, got.flip);
        if (dir == .left) turned += 1;
    }
    try std.testing.expect(turned > 0);
}
