//! the things lying in the world: objects, drops, interactables, pickups, laid items, hearts, dummy
const overworld = @import("../../overworld.zig");
const engine_fixed = @import("engine:fixed.zig");
const item_catalog = @import("../../item/catalog.zig");
const EngineSorted = @import("engine:Sorted.zig");
const key_bias = @import("../key_bias.zig");
const timing = @import("../timing.zig");
const art_dummy = @import("../../art/dummy.zig");
const fx_particle = @import("../../fx/particle.zig");
const art_hud = @import("../../art/hud.zig");
const art_prop = @import("../../art/prop.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const EntityProgress = @import("../../entity/Progress.zig");
const PlayerCarry = @import("../../player/Carry.zig");
const ItemUses = @import("../../item/Uses.zig");
const EntityDummy = @import("../../entity/Dummy.zig");

const dummy_back_from = 11;
const dummy_still_from = 4;
const laid_foot = [2]f32{ engine_shader_layout.tile_px / 2, 13 };

pub fn add_objects(
    sorted: *EngineSorted,
    progress: *const EntityProgress,
    carry: *const PlayerCarry,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (overworld.baked.obj_pos, overworld.baked.obj_kind, 0..) |pos, kind, i| {
        if (progress.gone.isSet(i)) continue;
        const at: @Vector(2, f32) = @floatFromInt(@as(engine_fixed.Vec, pos));
        const sprite = engine_sheet_cell.sprite(at[0], at[1], timing.object_cell(kind), 1, 1);
        if (engine_cull.casts_in(sprite, cam, view)) sorted.add(sprite);
    }

    if (carry.shot) |shot| {
        const cell = timing.object_cell(overworld.baked.obj_kind[shot.obj]);
        const ground: @Vector(2, f32) = @floatFromInt(engine_fixed.px(shot.pos));
        const lift: f32 = @floatFromInt(engine_fixed.px(.{ 0, shot.z })[1]);
        const at = [2]f32{
            ground[0] - engine_shader_layout.tile_px / 2,
            ground[1] - engine_shader_layout.tile_px - lift,
        };
        const sprite = engine_sheet_cell.sprite(at[0], at[1], cell, 1, 1);
        sorted.add_keyed(sprite, ground[1] + key_bias.shot);
    }
}

pub fn add_loose(
    sorted: *EngineSorted,
    parts: *const fx_particle.Pool,
    carry: *const PlayerCarry,
    cam: [2]f32,
    view: [2]f32,
) void {
    var dots: usize = 0;
    for (0..parts.n) |i| {
        const key = parts.ground(i)[1];
        if (fx_particle.line(parts, i)) |drawn| {
            const shown = @min(drawn.len, (fx_particle.line_dots_most - dots) / 2);
            for (0..shown) |k| for ([_]bool{ true, false }) |shaded| {
                const dot = fx_particle.line_dot(drawn, k, shaded);
                const over = key + fx_particle.line_over;
                if (engine_cull.visible(dot, cam, view)) sorted.add_keyed(dot, over);
            };
            dots += 2 * shown;
            continue;
        }
        const sprite = fx_particle.sprite(parts, i);
        if (engine_cull.visible(sprite, cam, view)) sorted.add_keyed(sprite, key);
    }

    for (carry.drops.items) |dropped| if (dropped.alive) {
        const icon = item_catalog.table.getPtrConst(dropped.item).icon;
        const at: @Vector(2, f32) = @floatFromInt(engine_fixed.px(dropped.pos));
        sorted.add(engine_sheet_cell.sprite(at[0], at[1], icon, 1, 1));
    };
}

pub fn add_interactables(
    sorted: *EngineSorted,
    progress: *const EntityProgress,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (overworld.baked.interactable_pos, overworld.baked.interactable_kind, 0..) |spot, kind, i| {
        const pos: @Vector(2, f32) = @floatFromInt(@as(engine_fixed.Vec, spot));
        const s = switch (kind) {
            .sign => engine_sheet_cell.sprite(pos[0], pos[1], art_prop.things.sign, 1, 1),
            .chest => chest: {
                const opened = progress.used.isSet(i);
                const cell = if (opened) art_prop.things.chest_open else art_prop.things.chest;
                break :chest engine_sheet_cell.sprite(pos[0], pos[1], cell, 1, 1);
            },
            .vending => engine_sheet_cell.sprite(pos[0], pos[1], art_prop.things.vending, 1, 2),
            .well, .dish, .door => continue,
        };
        if (!engine_cull.casts_in(s, cam, view)) continue;
        sorted.add(s);
    }
}

pub fn add_pickups(
    sorted: *EngineSorted,
    progress: *const EntityProgress,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (overworld.baked.pickup_pos, overworld.baked.pickup_item, 0..) |pos, item, i| {
        if (progress.taken.isSet(i)) continue;
        const sprite = engine_sheet_cell.sprite(
            pos[0],
            pos[1],
            item_catalog.table.getPtrConst(item).icon,
            1,
            1,
        );
        if (!engine_cull.casts_in(sprite, cam, view)) continue;
        sorted.add(sprite);
    }
}

// the burning flares and the bait lie on the ground as their icons, the icon's foot at the spot
pub fn add_laid(sorted: *EngineSorted, uses: *const ItemUses, cam: [2]f32, view: [2]f32) void {
    for (uses.flares.items) |flare| {
        if (flare.live()) add_laid_one(sorted, flare.at, art_prop.items.scare_em, cam, view);
    }
    if (uses.bait.left > 0) add_laid_one(sorted, uses.bait.at, art_prop.items.ragebait, cam, view);
}

fn add_laid_one(sorted: *EngineSorted, at: [2]f32, icon: u32, cam: [2]f32, view: [2]f32) void {
    const sprite = engine_sheet_cell.sprite(at[0] - laid_foot[0], at[1] - laid_foot[1], icon, 1, 1);
    if (engine_cull.casts_in(sprite, cam, view)) sorted.add(sprite);
}

pub fn add_heart_pieces(
    sorted: *EngineSorted,
    progress: *const EntityProgress,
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
    dummy: *const EntityDummy,
    cam: [2]f32,
    view: [2]f32,
) void {
    const dummy_at: @Vector(2, f32) = @floatFromInt(@as(engine_fixed.Vec, overworld.baked.dummy));
    var cell: engine_shader_layout.Cell = @bitCast(art_dummy.stand);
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
