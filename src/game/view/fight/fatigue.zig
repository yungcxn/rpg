//! the fatigue pips over a mob: its most cracked face as three diamonds, the snap's split

const std = @import("std");
const fx_particles = @import("../../fx/particles.zig");
const EntitiesMobs = @import("../../entities/Mobs.zig");
const EntitiesMobsFatigue = @import("../../entities/mobs/Fatigue.zig");
const EngineSorted = @import("engine:Sorted.zig");
const key_bias = @import("../key_bias.zig");
const mobs = @import("../mobs.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

pub const cells = struct {
    pub const empty = engine_sheet_cell.at(12, 48);
    pub const hard = engine_sheet_cell.at(13, 48);
    pub const cracked = engine_sheet_cell.at(14, 48);
    pub const crazed = [2]u32{ engine_sheet_cell.at(15, 48), engine_sheet_cell.at(16, 48) };
    pub const pop = engine_sheet_cell.at(17, 48);
    pub const split = [2]u32{ engine_sheet_cell.at(18, 48), engine_sheet_cell.at(19, 48) };
};

// the diamond's middle pixel inside its tile, both axes
pub const mid_px = 4;
pub const gap_px = 6;
// the pips' middle over the view_mobs bar's row
pub const lift_px = 5;
pub const pop_ticks = 6;
pub const blink_ticks = 12;
pub const split_ticks = 60;
pub const split_fade_ticks = 12;
pub const split_blink_ticks = 3;
pub const chips_per_pip = 3;
pub const chip_ticks = 24;
const chip_gravity = 0.04;
pub const sprites_most = cells.split.len + EntitiesMobsFatigue.crazed_at * chips_per_pip;

pub fn add(
    sorted: *EngineSorted,
    mob_table: *const EntitiesMobs,
    i: usize,
    key: f32,
    tick: u32,
) void {
    if (!mob_table.alive(i)) return;
    const fatigue = mob_table.fatigue[i];
    const mid = [2]f32{
        mob_table.pos[i][0] + mob_table.row(i).size / 2,
        mob_table.pos[i][1] + mobs.tops.get(mob_table.kind[i]) - mobs.bar_dy - lift_px,
    };
    const pips_key = key + key_bias.poise_bar;
    const splitting = fatigue.news == .snapped and fatigue.ago < split_ticks;
    if (splitting) return split(sorted, fatigue.ago, mid, pips_key);
    if (!fatigue.marked()) return;
    const face = fatigue.shown() orelse return;
    for (0..EntitiesMobsFatigue.crazed_at) |pip| {
        const x = mid[0] + (@as(f32, @floatFromInt(pip)) - 1) * gap_px;
        put(sorted, cell_of(fatigue, face, pip, tick), .{ x, mid[1] }, pips_key);
    }
}

pub fn cell_of(
    fatigue: EntitiesMobsFatigue,
    face: EntitiesMobsFatigue.Face,
    pip: usize,
    tick: u32,
) u32 {
    const plate = fatigue.plates.get(face);
    if (pip >= plate.cracks) return if (plate.hard) cells.hard else cells.empty;
    if (plate.crazed()) return engine_sheet_cell.glowing(cells.crazed[tick / blink_ticks % 2]);
    const just_cracked = fatigue.news == .cracked and face == fatigue.last_face;
    const fresh = just_cracked and fatigue.ago < pop_ticks;
    return engine_sheet_cell.glowing(if (fresh and pip + 1 ==
        plate.cracks) cells.pop else cells.cracked);
}

// the two halves of a plate drift apart and blink out; each pip bursts into snow chips
fn split(sorted: *EngineSorted, ago: u8, mid: [2]f32, key: f32) void {
    const fading = ago + split_fade_ticks >= split_ticks;
    if (!fading or ago / split_blink_ticks % 2 == 0) {
        const apart = 2 + @as(f32, @floatFromInt(@min(3, ago / pop_ticks))) * 0.5;
        put(sorted, cells.split[0], .{ mid[0] - apart, mid[1] }, key);
        put(sorted, cells.split[1], .{ mid[0] + apart, mid[1] }, key);
    }
    if (ago >= chip_ticks) return;
    const age_ticks: f32 = @floatFromInt(ago);
    const chip = fx_particles.shape_cell(.dot, .snow, true);
    for (0..EntitiesMobsFatigue.crazed_at) |pip| for (0..chips_per_pip) |spray| {
        const side = @as(f32, @floatFromInt(spray)) - 1;
        const x = mid[0] + (@as(f32, @floatFromInt(pip)) - 1) * gap_px + side * 0.2 * age_ticks;
        const rise = 0.5 + @as(f32, @floatFromInt(spray)) * 0.1;
        const y = mid[1] - rise * age_ticks + chip_gravity * age_ticks * age_ticks / 2;
        const at = [2]f32{ @round(x) - fx_particles.origin[0], @round(y) - fx_particles.origin[1] };
        sorted.add_keyed(
            engine_sheet_cell.flat(engine_sheet_cell.sprite(at[0], at[1], chip, 1, 1)),
            key,
        );
    };
}

fn put(sorted: *EngineSorted, cell: u32, at: [2]f32, key: f32) void {
    const x = @round(at[0]) - mid_px;
    const y = @round(at[1]) - mid_px;
    sorted.add_keyed(engine_sheet_cell.flat(engine_sheet_cell.sprite(x, y, cell, 1, 1)), key);
}

test "the pips fill per crack, blink crazed, pop on the fresh crack and glint on a hard face" {
    const t = std.testing;
    var fatigue: EntitiesMobsFatigue = .{};
    try t.expectEqual(cells.empty, cell_of(fatigue, .front, 0, 0));
    _ = fatigue.land(.front, EntitiesMobsFatigue.Blow.push, 1);
    _ = fatigue.land(.front, EntitiesMobsFatigue.Blow.push, 1);
    try t.expectEqual(cells.hard, cell_of(fatigue, .front, 0, 0));
    _ = fatigue.land(.front, .{ .way = .left }, 1);
    _ = fatigue.land(.front, .{ .way = .right }, 1);
    _ = fatigue.land(.front, .{ .way = .left }, 1);
    _ = fatigue.land(.front, .{ .way = .right }, 1);
    try t.expectEqual(engine_sheet_cell.glowing(cells.pop), cell_of(fatigue, .front, 0, 0));
    try t.expectEqual(cells.empty, cell_of(fatigue, .front, 1, 0));
    for (0..pop_ticks) |_| fatigue.tick();
    try t.expectEqual(engine_sheet_cell.glowing(cells.cracked), cell_of(fatigue, .front, 0, 0));
    for (0..EntitiesMobsFatigue.crazed_at - 1) |_| {
        _ = fatigue.land(.front, .{ .way = .left }, 1);
        _ = fatigue.land(.front, .{ .way = .right }, 1);
    }
    const lit = cell_of(fatigue, .front, 2, 0);
    try t.expectEqual(engine_sheet_cell.glowing(cells.crazed[0]), lit);
    try t.expect(lit != cell_of(fatigue, .front, 2, blink_ticks));
}

test "the pips stand over a hit mob only, the split plate and its chips after a snap" {
    const t = std.testing;
    var mob_table = EntitiesMobs.init(&.{.{ 64, 64 }}, &.{.banger});
    var buffers: EngineSorted.Buffers(4 * sprites_most, 0) = .{};
    var sorted = buffers.sorted();
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(@as(usize, 0), sorted.n);
    _ = mob_table.fatigue[0].land(.front, EntitiesMobsFatigue.Blow.push, 1);
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(@as(usize, EntitiesMobsFatigue.crazed_at), sorted.n);
    mob_table.fatigue[0].plates.set(.front, .{ .cracks = EntitiesMobsFatigue.crazed_at });
    _ = mob_table.fatigue[0].land(.front, .{ .way = .in, .heavy = true }, 1);
    sorted = buffers.sorted();
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(@as(usize, sprites_most), sorted.n);
    for (0..split_ticks) |_| mob_table.fatigue[0].tick();
    sorted = buffers.sorted();
    add(&sorted, &mob_table, 0, 0, 0);
    try t.expectEqual(@as(usize, EntitiesMobsFatigue.crazed_at), sorted.n);
    try t.expectEqual(cells.empty, sorted.items[0].s.cell);
}
