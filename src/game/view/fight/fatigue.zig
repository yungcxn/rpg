//! the fatigue plate over a mob: its most cracked face's cracks drawn on it, the snap's split

const std = @import("std");
const fx_particle = @import("../../fx/particle.zig");
const EntityMobs = @import("../../entity/Mobs.zig");
const EntityMobFatigue = @import("../../entity/mob/Fatigue.zig");
const EngineSorted = @import("engine:Sorted.zig");
const key_bias = @import("../key_bias.zig");
const mob = @import("../mob.zig");
const palette = @import("palette");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

pub const cells = struct {
    // by the shown face's cracks, none to crazed
    pub const plate = [EntityMobFatigue.crazed_at + 1]u32{
        engine_sheet_cell.at(12, 48), engine_sheet_cell.at(13, 48),
        engine_sheet_cell.at(14, 48), engine_sheet_cell.at(15, 48),
    };
    pub const hot = engine_sheet_cell.at(16, 48);
    pub const glint = engine_sheet_cell.at(17, 48);
    pub const split = [2]u32{ engine_sheet_cell.at(18, 48), engine_sheet_cell.at(19, 48) };
};

// the plate's middle pixel inside its tile, both axes, and its half size
const mid_px = 4;
pub const half_px = 3;
// the plate's middle over the mob bar's row (mob.bar_dy)
pub const lift_px = 6;
const pop_ticks = 6;
const blink_ticks = 12;
const split_ticks = 60;
const split_fade_ticks = 12;
const split_blink_ticks = 3;
const chips = 6;
const chip_ticks = 24;
const chip_gravity = 0.04;
pub const sprites_most = cells.split.len + chips;

/// the plate's middle over mob i
pub fn middle(mob_table: *const EntityMobs, i: usize) [2]f32 {
    return .{
        mob_table.drawn_at(i)[0] + mob_table.size_px(i) / 2,
        mob_table.drawn_at(i)[1] + mob.tops.get(mob_table.kind[i]) - mob.bar_dy - lift_px,
    };
}

fn splitting(fatigue: EntityMobFatigue) bool {
    return fatigue.news == .snapped and fatigue.ago < split_ticks;
}

/// the plate or its split halves stand over the mob
pub fn shown(fatigue: EntityMobFatigue) bool {
    return splitting(fatigue) or (fatigue.marked() and fatigue.shown() != null);
}

pub fn add(
    sorted: *EngineSorted,
    mob_table: *const EntityMobs,
    i: usize,
    key: f32,
    tick: u32,
) void {
    if (!mob_table.alive(i)) return;
    const fatigue = mob_table.fatigue[i];
    const mid = middle(mob_table, i);
    const plate_key = key + key_bias.overhead;
    if (splitting(fatigue)) return split(sorted, fatigue.ago, mid, plate_key);
    if (!fatigue.marked()) return;
    const face = fatigue.shown() orelse return;
    var plate = sprite(cell_of(fatigue.plates.get(face), tick), mid);
    if (fresh(fatigue, face)) plate.cell = flashed(plate.cell);
    sorted.add_keyed(plate, plate_key);
    if (fatigue.plates.get(face).hard) sorted.add_keyed(sprite(cells.glint, mid), plate_key);
}

/// the plate by its cracks, blinking hot once crazed
pub fn cell_of(plate: EntityMobFatigue.Plate, tick: u32) u32 {
    const blink_hot = plate.crazed() and tick / blink_ticks % 2 == 1;
    return if (blink_hot) cells.hot else cells.plate[plate.cracks];
}

// a crack just landed on the shown face: the plate flashes snow, its cracks stay ink
fn fresh(fatigue: EntityMobFatigue, face: EntityMobFatigue.Face) bool {
    const cracked = fatigue.news == .cracked or fatigue.news == .crazed;
    return cracked and face == fatigue.last_face and fatigue.ago < pop_ticks;
}

fn flashed(cell_bits: u32) u32 {
    var cell: engine_shader_layout.Cell = @bitCast(cell_bits);
    cell.tint = @backingInt(palette.Tint.flash);
    return @bitCast(cell);
}

// the two halves drift apart and blink out; snow chips burst from the break
fn split(sorted: *EngineSorted, ago: u8, mid: [2]f32, key: f32) void {
    const fading = ago + split_fade_ticks >= split_ticks;
    if (!fading or ago / split_blink_ticks % 2 == 0) {
        const apart = 1 + @as(f32, @floatFromInt(@min(3, ago / pop_ticks))) * 0.5;
        sorted.add_keyed(sprite(cells.split[0], .{ mid[0] - apart, mid[1] }), key);
        sorted.add_keyed(sprite(cells.split[1], .{ mid[0] + apart, mid[1] }), key);
    }
    if (ago >= chip_ticks) return;
    const age_ticks: f32 = @floatFromInt(ago);
    const chip = fx_particle.shape_cell(.dot, .snow, true);
    for (0..chips) |spray| {
        const side = @as(f32, @floatFromInt(spray)) - @as(f32, chips - 1) / 2;
        const x = mid[0] + side * 0.15 * age_ticks;
        const rise = 0.5 + @as(f32, @floatFromInt(spray % 3)) * 0.1;
        const y = mid[1] - rise * age_ticks + chip_gravity * age_ticks * age_ticks / 2;
        const at = [2]f32{ @round(x) - fx_particle.origin[0], @round(y) - fx_particle.origin[1] };
        sorted.add_keyed(mob.hud(engine_sheet_cell.sprite(at[0], at[1], chip, 1, 1)), key);
    }
}

fn sprite(cell: u32, at: [2]f32) engine_shader_layout.Sprite {
    const x = @round(at[0]) - mid_px;
    const y = @round(at[1]) - mid_px;
    return mob.hud(engine_sheet_cell.sprite(x, y, cell, 1, 1));
}

test "the plate shows the cracks, blinks hot crazed, flashes on a fresh crack, glints hard" {
    const t = std.testing;
    var mob_table = EntityMobs.init(&.{.{ 64, 64 }}, &.{.banger});
    var buffers: EngineSorted.Buffers(4 * sprites_most, 0) = .{};
    var sorted = buffers.sorted();
    const fatigue = &mob_table.fatigue[0];
    const tint_of = struct {
        fn tint(cell_bits: u32) u3 {
            const cell: engine_shader_layout.Cell = @bitCast(cell_bits);
            return cell.tint;
        }
    }.tint;
    _ = fatigue.land(.front, EntityMobFatigue.Blow.push, 1);
    _ = fatigue.land(.front, EntityMobFatigue.Blow.push, 1);
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(2, sorted.n);
    try t.expectEqual(cells.plate[0], sorted.items[0].s.cell);
    try t.expectEqual(cells.glint, sorted.items[1].s.cell);
    _ = fatigue.land(.front, .{ .way = .left }, 1);
    _ = fatigue.land(.front, .{ .way = .right }, 1);
    _ = fatigue.land(.front, .{ .way = .left }, 1);
    _ = fatigue.land(.front, .{ .way = .right }, 1);
    sorted = buffers.sorted();
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(1, sorted.n);
    try t.expectEqual(@backingInt(palette.Tint.flash), tint_of(sorted.items[0].s.cell));
    try t.expectEqual(1, fatigue.plates.get(.front).cracks);
    for (0..pop_ticks) |_| fatigue.tick();
    sorted = buffers.sorted();
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(0, tint_of(sorted.items[0].s.cell));
    try t.expectEqual(cells.plate[1], sorted.items[0].s.cell);
    for (0..EntityMobFatigue.crazed_at - 1) |_| {
        _ = fatigue.land(.front, .{ .way = .left }, 1);
        _ = fatigue.land(.front, .{ .way = .right }, 1);
    }
    const plate = fatigue.plates.get(.front);
    try t.expectEqual(cells.plate[3], cell_of(plate, 0));
    try t.expectEqual(cells.hot, cell_of(plate, blink_ticks));
}

test "the plate stands over a hit mob only, the split halves and chips after a snap" {
    const t = std.testing;
    var mob_table = EntityMobs.init(&.{.{ 64, 64 }}, &.{.banger});
    var buffers: EngineSorted.Buffers(4 * sprites_most, 0) = .{};
    var sorted = buffers.sorted();
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(0, sorted.n);
    try t.expect(!shown(mob_table.fatigue[0]));
    _ = mob_table.fatigue[0].land(.front, EntityMobFatigue.Blow.push, 1);
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(1, sorted.n);
    try t.expect(shown(mob_table.fatigue[0]));
    mob_table.fatigue[0].plates.set(.front, .{ .cracks = EntityMobFatigue.crazed_at });
    _ = mob_table.fatigue[0].land(.front, .{ .way = .in, .heavy = true }, 1);
    sorted = buffers.sorted();
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(sprites_most, sorted.n);
    try t.expectEqual(cells.split[0], sorted.items[0].s.cell);
    for (0..split_ticks) |_| mob_table.fatigue[0].tick();
    sorted = buffers.sorted();
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(1, sorted.n);
    try t.expectEqual(cells.plate[0], sorted.items[0].s.cell);
}
