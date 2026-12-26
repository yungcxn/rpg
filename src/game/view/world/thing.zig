//! the things lying in the world: objects, drops, interactables, pickups, laid items, hearts, dummy
const game_overworld = @import("../../overworld.zig");
const fixed = @import("engine:fixed.zig");
const item_catalog = @import("../../item/catalog.zig");
const Sorted = @import("engine:Sorted.zig");
const key_bias = @import("../key_bias.zig");
const timing = @import("../timing.zig");
const dummy = @import("../../art/dummy.zig");
const game_fx_particle = @import("../../fx/particle.zig");
const art_hud = @import("../../art/hud.zig");
const prop = @import("../../art/prop.zig");
const palette = @import("palette");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const Progress = @import("../../entity/Progress.zig");
const Carry = @import("../../player/Carry.zig");
const Uses = @import("../../item/Uses.zig");
const Dummy = @import("../../entity/Dummy.zig");

const dummy_back_from = 11;
const dummy_still_from = 4;
const laid_foot = [2]f32{ layout.tile_px / 2, 13 };

pub fn add_objects(
    sorted: *Sorted,
    progress: *const Progress,
    carry: *const Carry,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (game_overworld.built.obj_pos, game_overworld.built.obj_kind, 0..) |pos, kind, i| {
        if (progress.gone.isSet(i) or kind == .statue) continue;
        const at: @Vector(2, f32) = @floatFromInt(@as(@Vector(2, i32), pos));
        const sprite = cell.sprite(at[0], at[1], timing.object_cell(kind), 1, 1);
        if (cull.casts_in(sprite, cam, view)) sorted.add(sprite);
    }

    if (carry.shot) |shot| {
        const sheet_cell = timing.object_cell(game_overworld.built.obj_kind[shot.obj]);
        const ground = fixed.px_float(shot.pos);
        const lift: f32 = @floatFromInt(@divFloor(shot.z, fixed.one));
        const at = [2]f32{
            ground[0] - layout.tile_px / 2,
            ground[1] - layout.tile_px - lift,
        };
        const sprite = cell.sprite(at[0], at[1], sheet_cell, 1, 1);
        sorted.add_keyed(sprite, ground[1] + key_bias.shot);
    }
}

pub fn add_loose(
    sorted: *Sorted,
    parts: *const game_fx_particle.Pool,
    carry: *const Carry,
    cam: [2]f32,
    view: [2]f32,
) void {
    var dots: usize = 0;
    for (0..parts.n) |i| {
        const key = parts.ground(i)[1];
        if (game_fx_particle.line(parts, i)) |drawn| {
            const shown = @min(drawn.len, (game_fx_particle.line_dots_most - dots) / 2);
            for (0..shown) |k| for ([_]bool{ true, false }) |shaded| {
                const dot = game_fx_particle.line_dot(drawn, k, shaded);
                const over = key + game_fx_particle.line_over;
                if (cull.visible(dot, cam, view)) sorted.add_keyed(dot, over);
            };
            dots += 2 * shown;
            continue;
        }
        const sprite = game_fx_particle.sprite(parts, i);
        if (cull.visible(sprite, cam, view)) sorted.add_keyed(sprite, key);
    }

    for (carry.drops.items) |dropped| if (dropped.alive) {
        const icon = item_catalog.table.getPtrConst(dropped.item).icon;
        const at = fixed.px_float(dropped.pos);
        sorted.add(cell.sprite(at[0], at[1], icon, 1, 1));
    };
}

pub fn add_interactables(
    sorted: *Sorted,
    progress: *const Progress,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (
        game_overworld.built.interactable_pos,
        game_overworld.built.interactable_kind,
        0..,
    ) |spot, kind, i| {
        const pos: @Vector(2, f32) = @floatFromInt(@as(@Vector(2, i32), spot));
        const s = switch (kind) {
            .sign => cell.sprite(pos[0], pos[1], prop.things.sign, 1, 1),
            .chest => chest: {
                const opened = progress.used.isSet(i);
                const sheet_cell = if (opened) prop.things.chest_open else prop.things.chest;
                break :chest cell.sprite(pos[0], pos[1], sheet_cell, 1, 1);
            },
            .vending => cell.sprite(pos[0], pos[1], prop.things.vending, 1, 2),
            .well, .dish => continue,
        };
        if (!cull.casts_in(s, cam, view)) continue;
        sorted.add(s);
    }
}

pub fn add_pickups(
    sorted: *Sorted,
    progress: *const Progress,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (game_overworld.built.pickup_pos, game_overworld.built.pickup_item, 0..) |spot, item, i| {
        if (progress.taken.isSet(i)) continue;
        const pos: @Vector(2, f32) = @floatFromInt(@as(@Vector(2, i32), spot));
        const sprite = cell.sprite(
            pos[0],
            pos[1],
            item_catalog.table.getPtrConst(item).icon,
            1,
            1,
        );
        if (!cull.casts_in(sprite, cam, view)) continue;
        sorted.add(sprite);
    }
}

// the burning flares and the bait lie on the ground as their icons, the icon's foot at the spot
pub fn add_laid(sorted: *Sorted, uses: *const Uses, cam: [2]f32, view: [2]f32) void {
    for (uses.flares.items) |flare| {
        if (flare.live()) add_laid_one(sorted, flare.at, prop.items.scare_em, cam, view);
    }
    if (uses.bait.left > 0) add_laid_one(sorted, uses.bait.at, prop.items.ragebait, cam, view);
}

fn add_laid_one(sorted: *Sorted, spot: @Vector(2, i32), icon: u32, cam: [2]f32, view: [2]f32) void {
    const at = fixed.px_float(spot);
    const sprite = cell.sprite(at[0] - laid_foot[0], at[1] - laid_foot[1], icon, 1, 1);
    if (cull.casts_in(sprite, cam, view)) sorted.add(sprite);
}

pub fn add_heart_pieces(
    sorted: *Sorted,
    progress: *const Progress,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (game_overworld.built.heart_piece_pos, 0..) |spot, i| {
        if (progress.pieces_taken.isSet(i)) continue;
        const pos: @Vector(2, f32) = @floatFromInt(@as(@Vector(2, i32), spot));
        const sprite = cell.sprite(pos[0], pos[1], art_hud.heart_full, 1, 1);
        if (!cull.casts_in(sprite, cam, view)) continue;
        sorted.add(sprite);
    }
}

pub fn add_dummy(
    sorted: *Sorted,
    training_dummy: *const Dummy,
    tick: u32,
    cam: [2]f32,
    view: [2]f32,
) void {
    const dummy_at: @Vector(2, f32) = @floatFromInt(
        @as(@Vector(2, i32), game_overworld.built.dummy),
    );
    var sheet_cell: layout.Cell = @bitCast(dummy.stand);
    if (training_dummy.wobble >= dummy_back_from) {
        sheet_cell = @bitCast(dummy.lean);
        sheet_cell.flip = training_dummy.side < 0;
    } else if (training_dummy.wobble >= dummy_still_from) {
        sheet_cell = @bitCast(dummy.lean_back);
        sheet_cell.flip = training_dummy.side < 0;
    }
    if (training_dummy.whitened.shows(tick)) {
        sheet_cell.tint = @backingInt(palette.Tint.flash);
    }
    const sprite = cell.sprite(dummy_at[0], dummy_at[1], @bitCast(sheet_cell), 1, 2);
    if (cull.casts_in(sprite, cam, view)) sorted.add(sprite);
}
