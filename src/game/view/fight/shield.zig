//! the shield over a mob: its cracks drawn on it, the glint of a blow it stops, its split

const std = @import("std");
const game_fx_particle = @import("../../fx/particle.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Shield = @import("../../entity/mob/Shield.zig");
const Sorted = @import("engine:Sorted.zig");
const key_bias = @import("../key_bias.zig");
const view_mob = @import("../mob.zig");
const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");

const cells = struct {
    // by its cracks, none to hot
    const plate = [Shield.hot_at + 1]u32{
        cell.at(12, 48), cell.at(13, 48),
        cell.at(14, 48), cell.at(15, 48),
    };
    const hot = cell.at(16, 48);
    const glint = cell.at(17, 48);
    const split = [2]u32{ cell.at(18, 48), cell.at(19, 48) };
};

// the shield's middle pixel inside its tile, both axes, and its half size
const mid_px = 4;
pub const half_px = 3;
// the shield's middle over the mob bar's row (mob.bar_dy)
pub const lift_px = 6;
const pop_ticks = 6;
const glint_ticks = 8;
const blink_ticks = 12;
const split_ticks = 60;
const split_fade_ticks = 12;
const split_blink_ticks = 3;
const chips = 6;
const chip_ticks = 24;
const chip_gravity = 0.04;
pub const sprites_most = cells.split.len + chips;

/// the shield's middle over mob i
pub fn middle(mob_table: *const Mobs, i: usize) [2]f32 {
    return .{
        mob_table.drawn_at(i)[0] + mob_table.size_px(i) / 2,
        mob_table.drawn_at(i)[1] + view_mob.tops.get(mob_table.kind[i]) - view_mob.bar_dy - lift_px,
    };
}

/// it stands over the mob from the first blow or crack, its halves a while over the fallen one
pub fn shown(shield: Shield) bool {
    return switch (shield.news) {
        .none => false,
        .struck, .glint, .cracked => true,
        .split => shield.ago < split_ticks,
    };
}

pub fn add(sorted: *Sorted, mob_table: *const Mobs, i: usize, key: f32, tick: u32) void {
    const shield = mob_table.shield[i];
    if (!shown(shield)) return;
    const mid = middle(mob_table, i);
    const shield_key = key + key_bias.overhead;
    if (shield.news == .split) return split(sorted, shield.ago, mid, shield_key);
    const plate = cell_of(shield, tick);
    const popped = shield.news == .cracked and shield.ago < pop_ticks;
    sorted.add_keyed(sprite(if (popped) flashed(plate) else plate, mid), shield_key);
    const glints = shield.news == .glint and shield.ago < glint_ticks;
    if (glints) sorted.add_keyed(sprite(cells.glint, mid), shield_key);
}

/// the shield by its cracks, blinking hot once any blow ends the mob
fn cell_of(shield: Shield, tick: u32) u32 {
    const blink_hot = shield.hot() and tick / blink_ticks % 2 == 1;
    return if (blink_hot) cells.hot else cells.plate[shield.cracks];
}

fn flashed(cell_bits: u32) u32 {
    var sheet_cell: layout.Cell = @bitCast(cell_bits);
    sheet_cell.tint = @backingInt(palette.Tint.flash);
    return @bitCast(sheet_cell);
}

// the two halves drift apart and blink out; snow chips burst from the break
fn split(sorted: *Sorted, ago: u8, mid: [2]f32, key: f32) void {
    const fading = ago + split_fade_ticks >= split_ticks;
    if (!fading or ago / split_blink_ticks % 2 == 0) {
        const apart = 1 + @as(f32, @floatFromInt(@min(3, ago / pop_ticks))) * 0.5;
        sorted.add_keyed(sprite(cells.split[0], .{ mid[0] - apart, mid[1] }), key);
        sorted.add_keyed(sprite(cells.split[1], .{ mid[0] + apart, mid[1] }), key);
    }
    if (ago >= chip_ticks) return;
    const age_ticks: f32 = @floatFromInt(ago);
    const chip = game_fx_particle.shape_cell(.dot, .snow, true);
    for (0..chips) |spray| {
        const side = @as(f32, @floatFromInt(spray)) - @as(f32, chips - 1) / 2;
        const x = mid[0] + side * 0.15 * age_ticks;
        const rise = 0.5 + @as(f32, @floatFromInt(spray % 3)) * 0.1;
        const y = mid[1] - rise * age_ticks + chip_gravity * age_ticks * age_ticks / 2;
        const at = [2]f32{
            @round(x) - game_fx_particle.origin[0],
            @round(y) - game_fx_particle.origin[1],
        };
        sorted.add_keyed(view_mob.hud(cell.sprite(at[0], at[1], chip, 1, 1)), key);
    }
}

fn sprite(sheet_cell: u32, at: [2]f32) layout.Sprite {
    const x = @round(at[0]) - mid_px;
    const y = @round(at[1]) - mid_px;
    return view_mob.hud(cell.sprite(x, y, sheet_cell, 1, 1));
}

test "the shield shows its cracks, flashes on a fresh one, glints at the sliver, blinks hot" {
    const t = std.testing;
    var mob_table = Mobs.init(&.{.{ 64, 64 }}, &.{.banger});
    var buffers: Sorted.Buffers(4 * sprites_most, 0) = .{};
    var sorted = buffers.sorted();
    const shield = &mob_table.shield[0];
    const tint_of = struct {
        fn tint(cell_bits: u32) u3 {
            const sheet_cell: layout.Cell = @bitCast(cell_bits);
            return sheet_cell.tint;
        }
    }.tint;
    _ = shield.struck(1, 5);
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(2, sorted.n);
    try t.expectEqual(cells.plate[0], sorted.items[0].s.cell);
    try t.expectEqual(cells.glint, sorted.items[1].s.cell);
    shield.crack();
    sorted = buffers.sorted();
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(1, sorted.n);
    try t.expectEqual(@backingInt(palette.Tint.flash), tint_of(sorted.items[0].s.cell));
    for (0..pop_ticks) |_| shield.tick();
    sorted = buffers.sorted();
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(cells.plate[1], sorted.items[0].s.cell);
    for (1..Shield.hot_at) |_| shield.crack();
    try t.expectEqual(cells.plate[Shield.hot_at], cell_of(shield.*, 0));
    try t.expectEqual(cells.hot, cell_of(shield.*, blink_ticks));
}

test "no shield over an untouched mob, its halves and chips a while over the fallen one" {
    const t = std.testing;
    var mob_table = Mobs.init(&.{.{ 64, 64 }}, &.{.banger});
    var buffers: Sorted.Buffers(4 * sprites_most, 0) = .{};
    var sorted = buffers.sorted();
    const shield = &mob_table.shield[0];
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(0, sorted.n);
    for (0..Shield.hot_at) |_| shield.crack();
    _ = mob_table.hit(0, .{ 0, 0 }, 1, 0);
    try t.expect(!mob_table.alive(0));
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(sprites_most, sorted.n);
    try t.expectEqual(cells.split[0], sorted.items[0].s.cell);
    for (0..split_ticks) |_| shield.tick();
    sorted = buffers.sorted();
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(0, sorted.n);
}
