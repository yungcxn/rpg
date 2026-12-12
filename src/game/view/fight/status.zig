//! status pips over a mob: a pip per stack, beside the fatigue pips or centred alone

const std = @import("std");
const Game = @import("../../Game.zig");
const Sorted = @import("../Sorted.zig");
const fatigue = @import("fatigue.zig");
const view_mobs = @import("../mobs.zig");
const palette = @import("palette");
const particles = @import("../../fx/particles.zig");
const art_fx = @import("../../art/fx.zig");
const engine = @import("engine");
const Status = @import("../../Game/fight/Status.zig");
const status = @import("../../fight/status.zig");

pub const cells = struct {
    pub const slow = engine.cell.at(20, 48);
    pub const annoying = engine.cell.at(21, 48);
    pub const poison = engine.cell.at(22, 48);
    pub const gunk = engine.cell.at(23, 48);
    pub const burn = engine.cell.at(24, 48);
    pub const charge = engine.cell.at(25, 48);
    pub const stun = engine.cell.at(33, 48);
};

// the first pip sits a fatigue gap right of the three fatigue pips, each next one a pip on
pub const first_dx = 2 * fatigue.gap_px;
pub const gap_px = 5;

fn cell_of(kind: status.Kind) ?u32 {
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

fn tint_of(kind: status.Kind) palette.Tint {
    return switch (kind) {
        .slow => .cold,
        .poison => .sap,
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
pub fn tint(game: *const Game, i: usize) palette.Tint {
    const c = Status.Carrier.mob(i);
    if (game.statuses.is_stunned(c)) return .dark;
    var shown: [std.enums.values(status.Kind).len]palette.Tint = undefined;
    var n: usize = 0;
    for (std.enums.values(status.Kind)) |kind| {
        if (tint_of(kind) == .none or game.statuses.stacks(c, kind) == 0) continue;
        shown[n] = tint_of(kind);
        n += 1;
    }
    if (n == 0) return .none;
    return shown[game.tick / tint_ticks % n];
}

/// mob i's sprite in its status tint
pub fn tinted(game: *const Game, i: usize, s: engine.layout.Sprite) engine.layout.Sprite {
    const t = tint(game, i);
    if (t == .none) return s;
    var out = s;
    var cell: engine.layout.Cell = @bitCast(s.cell);
    cell.tint = @backingInt(t);
    out.cell = @bitCast(cell);
    return out;
}

// a burning mob's hp: a thin bar the row under the mob bar's, its end draining smoothly (a
// part burnt off shows the end px darker)
fn hp_bar(sorted: *Sorted, game: *const Game, i: usize, key: f32) void {
    const mobs = &game.mobs;
    const c = Status.Carrier.mob(i);
    if (game.statuses.stacks(c, .burn) == 0) return;
    const hp = @as(f32, @floatFromInt(mobs.hp[i])) - game.statuses.burning(c);
    const most: f32 = @floatFromInt(mobs.row(i).hp);
    const fill = @min(view_mobs.bar_w * hp / most, view_mobs.bar_w);
    const pos = mobs.pos[i];
    const left = pos[0] + (mobs.row(i).size - view_mobs.bar_w) / 2 - particles.origin[0];
    const top = pos[1] + view_mobs.tops.get(
        mobs.kind[i],
    ) - view_mobs.bar_dy + 1 - particles.origin[1];
    for (0..view_mobs.bar_w) |x| {
        const at: f32 = @floatFromInt(x);
        const color: palette.Color = if (at + 1 <= fill) .red else if (at < fill) .wine else .ink;
        const cell = particles.shape_cell(.dot, color, color != .ink);
        const dot = engine.cell.flat(engine.cell.sprite(left + at, top, cell, 1, 1));
        sorted.add_keyed(dot, key + Sorted.key_bias.poise_bar);
    }
}

// a burning mob's flames: a flame a stack standing on its body, spread over it, flickering
// out of step, drawn over it
fn flames(sorted: *Sorted, game: *const Game, i: usize, key: f32) void {
    const n = game.statuses.stacks(Status.Carrier.mob(i), .burn);
    if (n == 0) return;
    const b = game.mobs.body_of(i);
    for (0..n) |k| {
        const share = (@as(f32, @floatFromInt(k)) + 0.5) / @as(f32, @floatFromInt(n));
        const x = b[0] + b[2] * share - 8;
        const sway: f32 = if ((game.tick / 6 + k) % 2 == 0) 0 else 1;
        const y = b[1] + b[3] * flame_on_body - 14 - sway;
        const frame = art_fx.flame[(game.tick / flame_frame_ticks + k * 2 + i) % art_fx.flame.len];
        sorted.add_keyed(engine.cell.sprite(@round(x), @round(y), frame, 1, 1), key + flame_over);
    }
}

// the flames stand this far down the body, drawn this much over it
const flame_on_body = 0.55;
const flame_over = 2;
const flame_frame_ticks = 5;

pub fn add(sorted: *Sorted, game: *const Game, i: usize, key: f32) void {
    const mobs = &game.mobs;
    if (!mobs.alive(i)) return;
    hp_bar(sorted, game, i, key);
    flames(sorted, game, i, key);
    const mid = [2]f32{
        mobs.pos[i][0] + mobs.row(i).size / 2,
        mobs.pos[i][1] + view_mobs.tops.get(mobs.kind[i]) - view_mobs.bar_dy - fatigue.lift_px,
    };
    const c = Status.Carrier.mob(i);
    var count: f32 = 0;
    for (std.enums.values(status.Kind)) |kind| {
        if (cell_of(kind) != null) count += @floatFromInt(game.statuses.stacks(c, kind));
    }
    const f = mobs.fatigue[i];
    const beside = f.marked() and f.shown() != null;
    const left = if (beside) mid[0] + first_dx else mid[0] - (count - 1) * gap_px / 2;
    var n: f32 = 0;
    for (std.enums.values(status.Kind)) |kind| {
        const cell = cell_of(kind) orelse continue;
        for (0..game.statuses.stacks(c, kind)) |_| {
            const x = @round(left + n * gap_px) - fatigue.mid_px;
            const y = @round(mid[1]) - fatigue.mid_px;
            const k = key + Sorted.key_bias.poise_bar;
            sorted.add_keyed(engine.cell.flat(engine.cell.sprite(x, y, cell, 1, 1)), k);
            n += 1;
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

test "a view_mobs's tint: cold slowed, sap poisoned, both in turn, none annoying" {
    const t = std.testing;
    const overworld = @import("../../world/overworld.zig");
    var g = Game.init_plain(&overworld.baked);
    const c = Status.Carrier.mob(0);
    try t.expectEqual(palette.Tint.none, tint(&g, 0));
    g.statuses.add(c, .annoying, 60, 1);
    try t.expectEqual(palette.Tint.none, tint(&g, 0));
    g.statuses.clear(c);
    g.statuses.add(c, .slow, 60, 1);
    try t.expectEqual(palette.Tint.cold, tint(&g, 0));
    g.statuses.add(c, .poison, 60, 1);
    var seen: std.EnumSet(palette.Tint) = .empty;
    for (0..2 * tint_ticks) |k| {
        g.tick = @intCast(k);
        seen.insert(tint(&g, 0));
    }
    try t.expect(seen.eql(.initMany(&.{ .cold, .sap })));
    const cell: engine.layout.Cell = @bitCast(tinted(&g, 0, view_mobs.sprite(&g, 0)).cell);
    try t.expect(cell.tint != 0);
}

test "a burning view_mobs's hp bar: red to its hp, the burning px darker, none unburnt" {
    const t = std.testing;
    const overworld = @import("../../world/overworld.zig");
    var g = Game.init_plain(&overworld.baked);
    const c = Status.Carrier.mob(0);
    var sorted: Sorted = .{};
    hp_bar(&sorted, &g, 0, 0);
    try t.expectEqual(0, sorted.n);
    g.statuses.add(c, .burn, 600, 3);
    const most = g.mobs.row(0).hp;
    g.mobs.hp[0] = most / 2;
    for (0..30) |_| _ = g.statuses.burn(c);
    hp_bar(&sorted, &g, 0, 0);
    try t.expectEqual(view_mobs.bar_w, sorted.n);
    var reds: usize = 0;
    var wines: usize = 0;
    for (sorted.items[0..sorted.n]) |k| {
        reds += @intFromBool(k.s.cell == particles.shape_cell(.dot, .red, true));
        wines += @intFromBool(k.s.cell == particles.shape_cell(.dot, .wine, true));
    }
    try t.expect(reds >= 3 and reds <= view_mobs.bar_w / 2);
    try t.expect(wines <= 1);
}
