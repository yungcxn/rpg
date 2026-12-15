//! status pips over a mob: a pip per stack, beside the fatigue pips or centred alone

const std = @import("std");
const EngineSorted = @import("engine:Sorted.zig");
const key_bias = @import("../key_bias.zig");
const fatigue = @import("fatigue.zig");
const mobs = @import("../mobs.zig");
const palette = @import("palette");
const fx_particles = @import("../../fx/particles.zig");
const art_fx = @import("../../art/fx.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const EntitiesStatus = @import("../../entities/Status.zig");
const fight_status = @import("../../fight/status.zig");
const EntitiesMobs = @import("../../entities/Mobs.zig");
const Game = @import("../../Game.zig");

pub const cells = struct {
    pub const slow = engine_sheet_cell.at(20, 48);
    pub const annoying = engine_sheet_cell.at(21, 48);
    pub const poison = engine_sheet_cell.at(22, 48);
    pub const gunk = engine_sheet_cell.at(23, 48);
    pub const burn = engine_sheet_cell.at(24, 48);
    pub const charge = engine_sheet_cell.at(25, 48);
    pub const stun = engine_sheet_cell.at(33, 48);
};

// the first pip sits a fatigue gap right of the three fatigue pips, each next one a pip on
pub const first_dx = 2 * fatigue.gap_px;
pub const gap_px = 5;

fn cell_of(kind: fight_status.Kind) ?u32 {
    return switch (kind) {
        .slow => cells.slow,
        .annoying => cells.annoying,
        .poison => cells.poison,
        .gunk => cells.gunk,
        .burn => cells.burn,
        .charge => cells.charge,
        .stun => cells.stun,
        // the player's own: the balm shimmer shows it
        .mend => null,
    };
}

fn tint_of(kind: fight_status.Kind) palette.Tint {
    return switch (kind) {
        .slow => .cold,
        .poison => .poison,
        .gunk => .grime,
        .burn => .burn,
        .charge => .charge,
        // dark only while it stands stunned (`tint`), not for the stacks held after
        .annoying, .mend, .stun => .none,
    };
}

// a mob under several tinting statuses shows each in turn, this many ticks a tint
pub const tint_ticks = 30;

/// mob i's status tint: its statuses' tints in turn, none without one
pub fn tint(statuses: *const EntitiesStatus, tick: u32, i: usize) palette.Tint {
    const carrier = EntitiesStatus.Carrier.mob(i);
    if (statuses.is_stunned(carrier)) return .dark;
    var shown: [std.enums.values(fight_status.Kind).len]palette.Tint = undefined;
    var tints: usize = 0;
    for (std.enums.values(fight_status.Kind)) |kind| {
        if (tint_of(kind) == .none or statuses.stacks(carrier, kind) == 0) continue;
        shown[tints] = tint_of(kind);
        tints += 1;
    }
    if (tints == 0) return .none;
    return shown[tick / tint_ticks % tints];
}

/// mob i's sprite in its status tint
pub fn tinted(
    statuses: *const EntitiesStatus,
    tick: u32,
    i: usize,
    sprite: engine_shaders_layout.Sprite,
) engine_shaders_layout.Sprite {
    const mob_tint = tint(statuses, tick, i);
    if (mob_tint == .none) return sprite;
    var out = sprite;
    var cell: engine_shaders_layout.Cell = @bitCast(sprite.cell);
    cell.tint = @backingInt(mob_tint);
    out.cell = @bitCast(cell);
    return out;
}

// a burning mob's hp: a thin bar the row under the mob bar's, its end draining smoothly (a
// part burnt off shows the end px darker)
fn hp_bar(
    sorted: *EngineSorted,
    mob_table: *const EntitiesMobs,
    statuses: *const EntitiesStatus,
    i: usize,
    key: f32,
) void {
    const carrier = EntitiesStatus.Carrier.mob(i);
    if (statuses.stacks(carrier, .burn) == 0) return;
    const hp = @as(f32, @floatFromInt(mob_table.hp[i])) - statuses.burning(carrier);
    const most: f32 = @floatFromInt(mob_table.row(i).hp);
    const fill = @min(mobs.bar_w * hp / most, mobs.bar_w);
    const pos = mob_table.pos[i];
    const left = pos[0] + (mob_table.row(i).size - mobs.bar_w) / 2 - fx_particles.origin[0];
    const kind_top = mobs.tops.get(mob_table.kind[i]);
    const top = pos[1] + kind_top - mobs.bar_dy + 1 - fx_particles.origin[1];
    for (0..mobs.bar_w) |column| {
        const at: f32 = @floatFromInt(column);
        const color: palette.Color = color: {
            if (at + 1 <= fill) break :color .red;
            if (at < fill) break :color .wine;
            break :color .ink;
        };
        const cell = fx_particles.shape_cell(.dot, color, color != .ink);
        const dot = engine_sheet_cell.flat(engine_sheet_cell.sprite(left + at, top, cell, 1, 1));
        sorted.add_keyed(dot, key + key_bias.poise_bar);
    }
}

// a burning mob's flames: a flame a stack standing on its body, spread over it, flickering
// out of step, drawn over it
fn flames(
    sorted: *EngineSorted,
    mob_table: *const EntitiesMobs,
    statuses: *const EntitiesStatus,
    tick: u32,
    i: usize,
    key: f32,
) void {
    const stacks = statuses.stacks(EntitiesStatus.Carrier.mob(i), .burn);
    if (stacks == 0) return;
    const body = mob_table.body_of(i);
    for (0..stacks) |flame| {
        const share = (@as(f32, @floatFromInt(flame)) + 0.5) / @as(f32, @floatFromInt(stacks));
        const x = body[0] + body[2] * share - 8;
        const sway: f32 = if ((tick / 6 + flame) % 2 == 0) 0 else 1;
        const y = body[1] + body[3] * flame_on_body - 14 - sway;
        const flicker = tick / flame_frame_ticks + flame * 2 + i;
        const frame = art_fx.flame[flicker % art_fx.flame.len];
        sorted.add_keyed(
            engine_sheet_cell.sprite(@round(x), @round(y), frame, 1, 1),
            key + flame_over,
        );
    }
}

// the flames stand this far down the body, drawn this much over it
const flame_on_body = 0.55;
const flame_over = 2;
const flame_frame_ticks = 5;

pub fn add(
    sorted: *EngineSorted,
    mob_table: *const EntitiesMobs,
    statuses: *const EntitiesStatus,
    tick: u32,
    i: usize,
    key: f32,
) void {
    if (!mob_table.alive(i)) return;
    hp_bar(sorted, mob_table, statuses, i, key);
    flames(sorted, mob_table, statuses, tick, i, key);
    const mid = [2]f32{
        mob_table.pos[i][0] + mob_table.row(i).size / 2,
        mob_table.pos[i][1] + mobs.tops.get(mob_table.kind[i]) - mobs.bar_dy - fatigue.lift_px,
    };
    const carrier = EntitiesStatus.Carrier.mob(i);
    var count: f32 = 0;
    for (std.enums.values(fight_status.Kind)) |kind| {
        if (cell_of(kind) != null) count += @floatFromInt(statuses.stacks(carrier, kind));
    }
    const mob_fatigue = mob_table.fatigue[i];
    const beside = mob_fatigue.marked() and mob_fatigue.shown() != null;
    const left = if (beside) mid[0] + first_dx else mid[0] - (count - 1) * gap_px / 2;
    var pip: f32 = 0;
    for (std.enums.values(fight_status.Kind)) |kind| {
        const cell = cell_of(kind) orelse continue;
        for (0..statuses.stacks(carrier, kind)) |_| {
            const x = @round(left + pip * gap_px) - fatigue.mid_px;
            const y = @round(mid[1]) - fatigue.mid_px;
            const pip_key = key + key_bias.poise_bar;
            sorted.add_keyed(
                engine_sheet_cell.flat(engine_sheet_cell.sprite(x, y, cell, 1, 1)),
                pip_key,
            );
            pip += 1;
        }
    }
}

test "a pip per stack, slow, annoying and poison, none for the player's mend" {
    const t = std.testing;
    try t.expectEqual(cells.slow, cell_of(.slow).?);
    try t.expectEqual(cells.annoying, cell_of(.annoying).?);
    try t.expectEqual(cells.poison, cell_of(.poison).?);
    try t.expectEqual(null, cell_of(.mend));
}

test "a mob's tint: cold slowed, green poisoned, both in turn, none annoying" {
    const t = std.testing;
    var game = Game.init_plain();
    const carrier = EntitiesStatus.Carrier.mob(0);
    try t.expectEqual(palette.Tint.none, tint(&game.statuses, game.tick, 0));
    game.statuses.add(carrier, .annoying, 60, 1);
    try t.expectEqual(palette.Tint.none, tint(&game.statuses, game.tick, 0));
    game.statuses.clear(carrier);
    game.statuses.add(carrier, .slow, 60, 1);
    try t.expectEqual(palette.Tint.cold, tint(&game.statuses, game.tick, 0));
    game.statuses.add(carrier, .poison, 60, 1);
    var seen: std.EnumSet(palette.Tint) = .empty;
    for (0..2 * tint_ticks) |tick| {
        game.tick = @intCast(tick);
        seen.insert(tint(&game.statuses, game.tick, 0));
    }
    try t.expect(seen.eql(.initMany(&.{ .cold, .poison })));
    const cell: engine_shaders_layout.Cell = @bitCast(
        tinted(&game.statuses, game.tick, 0, mobs.sprite(&game, 0)).cell,
    );
    try t.expect(cell.tint != 0);
}

test "a burning mob's hp bar: red to its hp, the burning px darker, none unburnt" {
    const t = std.testing;
    var game = Game.init_plain();
    const carrier = EntitiesStatus.Carrier.mob(0);
    var buffers: EngineSorted.Buffers(2 * mobs.bar_w + 2, 0) = .{};
    var sorted = buffers.sorted();
    hp_bar(&sorted, &game.mobs, &game.statuses, 0, 0);
    try t.expectEqual(0, sorted.n);
    game.statuses.add(carrier, .burn, 600, 3);
    const most = game.mobs.row(0).hp;
    game.mobs.hp[0] = most / 2;
    for (0..30) |_| _ = game.statuses.burn(carrier);
    hp_bar(&sorted, &game.mobs, &game.statuses, 0, 0);
    try t.expectEqual(mobs.bar_w, sorted.n);
    var reds: usize = 0;
    var wines: usize = 0;
    for (sorted.items[0..sorted.n]) |keyed| {
        reds += @intFromBool(keyed.s.cell == fx_particles.shape_cell(.dot, .red, true));
        wines += @intFromBool(keyed.s.cell == fx_particles.shape_cell(.dot, .wine, true));
    }
    try t.expect(reds >= 3 and reds <= mobs.bar_w / 2);
    try t.expect(wines <= 1);
}
