//! the cyborg: its cells, speeds and gauge, its own arms, and its sounds

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Form = @import("../Form.zig");
const health = @import("../health.zig");
const player_pace = @import("../pace.zig");
const Kit = @import("../../audio/Kit.zig");
const art_form_cyborg = @import("../../art/form/cyborg.zig");
const Player = @import("../../Player.zig");
const stored = @import("../../art/base/stored.zig");
const worn_pack = @import("../../art/form/cyborg/worn_pack.zig");

pub const row: Form = .{
    .weapon = null,
    .arms = true,
    .look = art_form_cyborg.look,
    .levels = &levels,
    .tiles_wide = 1,
    .walk = fixed.sub(1.1),
    .run = fixed.sub(2.0),
    .dash = fixed.sub(3.0),
    .dash_cost = 4,
    .trail = .{ .images = 3 },
    .idle_ticks = player_pace.idle_frame_ticks,
    .drain = health.part,
    .can_parry = false,
    .lantern = true,
    .digs = false,
    .kit = &kit,
};

/// tick of the dash from which a blow asked for in it goes off
pub const strikes_from = 14;

/// his body's level: how he looks, and how many rockets he carries (system/weapon/Rockets.zig)
pub fn body_level(player: *const Player) u8 {
    return std.math.clamp(player.chassis, 1, worn_pack.levels);
}

/// he is drawn out of the store, not off the sheet
pub fn is_worn(player: *const Player) bool {
    return body_level(player) >= worn_pack.first;
}

/// the body of his level for a cell of the sheet, standing where the figure `placed` does; null:
/// the sheet's own is shown, or the cell is none of his
pub fn sprite(player: *const Player, sheet_cell: u32, placed: layout.Sprite) ?layout.Sprite {
    if (!is_worn(player)) return null;
    const tile: layout.Cell = @bitCast(sheet_cell);
    const table = &worn_pack.table;
    const body = table.shown(body_level(player), .{ tile.tx, tile.ty }) orelse return null;
    return stored.standing(stored.stand(placed), @intCast(body.body), body.foot, tile.flip);
}

/// what of that body shines by itself, round the feet of the figure he stands as; null: nothing
pub fn shining(player: *const Player, sheet_cell: u32) ?worn_pack.Shown {
    if (!is_worn(player)) return null;
    const tile: layout.Cell = @bitCast(sheet_cell);
    return worn_pack.table.shining(body_level(player), .{ tile.tx, tile.ty });
}

/// where the exhausts of his body open, on the world, for a figure that stands at `stand`; null:
/// the pose hides it, or his level has no such pipe
pub fn mouths(
    player: *const Player,
    sheet_cell: u32,
    stand: [2]f32,
) [worn_pack.pipes_most]?[2]f32 {
    var out: [worn_pack.pipes_most]?[2]f32 = @splat(null);
    if (!is_worn(player)) return out;
    const tile: layout.Cell = @bitCast(sheet_cell);
    const own = worn_pack.table.mouths_of(body_level(player), .{ tile.tx, tile.ty }) orelse
        return out;
    for (own, &out) |mouth, *at| {
        if (std.meta.eql(mouth, worn_pack.shut)) continue;
        const ahead: f32 = @floatFromInt(mouth[0]);
        const up: f32 = @floatFromInt(mouth[1]);
        // a cell mirrors about the line left of its middle px
        at.* = .{ stand[0] + if (tile.flip) -1 - ahead else ahead, stand[1] + up };
    }
    return out;
}

const levels = [1]Form.Cells{.{ .look = art_form_cyborg.look }};

// the cyborg (plans/forms.txt sound signature): the dash a relay clack and a thruster jet
// with the servo spinning up on it, the boots coming down small; the rest the human's for now
pub const kit: Kit = .{
    .step = .initFill(.{ .layers = &.{
        .cyborg_body_step_1,
        .cyborg_body_step_2,
        .cyborg_body_step_3,
    } }),
    .roll = .{ .own = .cyborg_dash, .gain = Kit.under_layer, .layers = &.{
        .cyborg_body_dash_1,
        .cyborg_body_dash_2,
        .cyborg_body_dash_3,
    } },
    .dash_land = .{ .gain = 0, .layers = &.{
        .cyborg_body_land_1,
        .cyborg_body_land_2,
        .cyborg_body_land_3,
    } },
};
