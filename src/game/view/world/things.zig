//! the things lying in the world: objects, loose drops, interactables, pickups, laid items,
// heart pieces and the dummy
const overworld = @import("../../overworld.zig");
const items_catalog = @import("../../items/catalog.zig");
const EngineSorted = @import("engine:Sorted.zig");
const key_bias = @import("../key_bias.zig");
const timings = @import("../timings.zig");
const art_dummy = @import("../../art/dummy.zig");
const fx_particles = @import("../../fx/particles.zig");
const art_hud = @import("../../art/hud.zig");
const art_props = @import("../../art/props.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const EntitiesProgress = @import("../../entities/Progress.zig");
const PlayerCarry = @import("../../player/Carry.zig");
const ItemsUses = @import("../../items/Uses.zig");
const EntitiesDummy = @import("../../entities/Dummy.zig");

const dummy_back_from = 11;
const dummy_still_from = 4;
const laid_foot = [2]f32{ engine_shaders_layout.tile_px / 2, 13 };

pub fn add_objects(
    sorted: *EngineSorted,
    progress: *const EntitiesProgress,
    carry: *const PlayerCarry,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (overworld.baked.obj_pos, overworld.baked.obj_kind, 0..) |pos, kind, i| {
        if (progress.gone.isSet(i)) continue;
        const sprite = engine_sheet_cell.sprite(pos[0], pos[1], timings.object_cell(kind), 1, 1);
        if (engine_cull.casts_in(sprite, cam, view)) sorted.add(sprite);
    }

    if (carry.shot) |shot| {
        const cell = timings.object_cell(overworld.baked.obj_kind[shot.obj]);
        const at = [2]f32{
            shot.pos[0] - engine_shaders_layout.tile_px / 2,
            shot.pos[1] - engine_shaders_layout.tile_px - shot.z,
        };
        const sprite = engine_sheet_cell.sprite(at[0], at[1], cell, 1, 1);
        sorted.add_keyed(sprite, shot.pos[1] + key_bias.shot);
    }
}

pub fn add_loose(
    sorted: *EngineSorted,
    parts: *const fx_particles.Pool,
    carry: *const PlayerCarry,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (0..parts.n) |i| {
        const sprite = fx_particles.sprite(parts, i);
        if (engine_cull.visible(sprite, cam, view)) sorted.add_keyed(sprite, parts.ground(i)[1]);
    }

    for (carry.drops.items) |dropped| if (dropped.alive) {
        const icon = items_catalog.table.get(dropped.item).icon;
        sorted.add(engine_sheet_cell.sprite(dropped.pos[0], dropped.pos[1], icon, 1, 1));
    };
}

pub fn add_interactables(
    sorted: *EngineSorted,
    progress: *const EntitiesProgress,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (overworld.baked.interactable_pos, overworld.baked.interactable_kind, 0..) |pos, kind, i| {
        const s = switch (kind) {
            .sign => engine_sheet_cell.sprite(pos[0], pos[1], art_props.things.sign, 1, 1),
            .chest => chest: {
                const opened = progress.used.isSet(i);
                const cell = if (opened) art_props.things.chest_open else art_props.things.chest;
                break :chest engine_sheet_cell.sprite(pos[0], pos[1], cell, 1, 1);
            },
            .vending => engine_sheet_cell.sprite(pos[0], pos[1], art_props.things.vending, 1, 2),
            .well, .dish, .door => continue,
        };
        if (!engine_cull.casts_in(s, cam, view)) continue;
        sorted.add(s);
    }
}

pub fn add_pickups(
    sorted: *EngineSorted,
    progress: *const EntitiesProgress,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (overworld.baked.pickup_pos, overworld.baked.pickup_item, 0..) |pos, item, i| {
        if (progress.taken.isSet(i)) continue;
        const sprite = engine_sheet_cell.sprite(
            pos[0],
            pos[1],
            items_catalog.table.get(item).icon,
            1,
            1,
        );
        if (!engine_cull.casts_in(sprite, cam, view)) continue;
        sorted.add(sprite);
    }
}

// the burning flares and the bait lie on the ground as their icons, the icon's foot at the spot
pub fn add_laid(sorted: *EngineSorted, uses: *const ItemsUses, cam: [2]f32, view: [2]f32) void {
    for (uses.flares.items) |flare| {
        if (flare.live()) add_laid_one(sorted, flare.at, art_props.items.scare_em, cam, view);
    }
    if (uses.bait.left > 0) add_laid_one(sorted, uses.bait.at, art_props.items.ragebait, cam, view);
}

pub fn add_laid_one(sorted: *EngineSorted, at: [2]f32, icon: u32, cam: [2]f32, view: [2]f32) void {
    const sprite = engine_sheet_cell.sprite(at[0] - laid_foot[0], at[1] - laid_foot[1], icon, 1, 1);
    if (engine_cull.casts_in(sprite, cam, view)) sorted.add(sprite);
}

pub fn add_heart_pieces(
    sorted: *EngineSorted,
    progress: *const EntitiesProgress,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (overworld.baked.heart_piece_pos, 0..) |pos, i| {
        if (progress.pieces_taken.isSet(i)) continue;
        const sprite = engine_sheet_cell.sprite(pos[0], pos[1], art_hud.heart_full, 1, 1);
        if (!engine_cull.casts_in(sprite, cam, view)) continue;
        sorted.add(sprite);
    }
}

pub fn add_dummy(
    sorted: *EngineSorted,
    dummy: *const EntitiesDummy,
    cam: [2]f32,
    view: [2]f32,
) void {
    const dummy_at = overworld.baked.dummy;
    var cell: engine_shaders_layout.Cell = @bitCast(art_dummy.stand);
    if (dummy.wobble >= dummy_back_from) {
        cell = @bitCast(art_dummy.lean);
        cell.flip = dummy.side < 0;
    } else if (dummy.wobble >= dummy_still_from) {
        cell = @bitCast(art_dummy.lean_back);
        cell.flip = dummy.side < 0;
    }
    const sprite = engine_sheet_cell.sprite(dummy_at[0], dummy_at[1], @bitCast(cell), 1, 2);
    if (engine_cull.casts_in(sprite, cam, view)) sorted.add(sprite);
}
