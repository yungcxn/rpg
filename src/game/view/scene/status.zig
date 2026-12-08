//! status pips over a mob: a pip per stack, beside the fatigue pips or centred alone

const std = @import("std");
const art = @import("../../art/art.zig");
const Game = @import("../../Game.zig");
const Status = Game.Status;
const Dynamic = @import("dynamic.zig");
const fatigue = @import("fatigue.zig");
const poise = @import("poise.zig");
const robot = @import("robot.zig");

pub const cells = struct {
    pub const slow = art.cell(20, 48);
    pub const baited = art.cell(21, 48);
    pub const poison = art.cell(22, 48);
    pub const gunk = art.cell(23, 48);
};

// the first pip sits a fatigue gap right of the three fatigue pips, each next one a pip on
pub const first_dx = 2 * fatigue.gap_px;
pub const gap_px = 5;

fn cell_of(kind: Status.Kind) ?u32 {
    return switch (kind) {
        .slow => cells.slow,
        .baited => cells.baited,
        .poison => cells.poison,
        .gunk => cells.gunk,
        // the player's own: the balm shimmer shows it
        .mend => null,
    };
}

fn tint_of(kind: Status.Kind) art.Tint {
    return switch (kind) {
        .slow => .cold,
        .poison => .sap,
        .gunk => .grime,
        .baited, .mend => .none,
    };
}

// a machine under several tinting statuses shows each in turn, this many ticks a tint
pub const tint_ticks = 30;

/// machine i's status tint: its statuses' tints in turn, none without one
pub fn tint(game: *const Game, i: usize) art.Tint {
    const c = Status.Carrier.robot(i);
    var shown: [std.enums.values(Status.Kind).len]art.Tint = undefined;
    var n: usize = 0;
    for (std.enums.values(Status.Kind)) |kind| {
        if (tint_of(kind) == .none or game.statuses.stacks(c, kind) == 0) continue;
        shown[n] = tint_of(kind);
        n += 1;
    }
    if (n == 0) return .none;
    return shown[game.tick / tint_ticks % n];
}

/// machine i's sprite in its status tint
pub fn tinted(game: *const Game, i: usize, s: art.Sprite) art.Sprite {
    const t = tint(game, i);
    if (t == .none) return s;
    var out = s;
    var cell: art.Cell = @bitCast(s.cell);
    cell.tint = @backingInt(t);
    out.cell = @bitCast(cell);
    return out;
}

pub fn add(dyn: *Dynamic, game: *const Game, i: usize, key: f32) void {
    const robots = &game.robots;
    if (!robots.alive(i)) return;
    const mid = [2]f32{
        robots.pos[i][0] + robots.row(i).size / 2,
        robots.pos[i][1] + robot.tops.get(robots.kind[i]) - poise.bar_dy - fatigue.lift_px,
    };
    const c = Status.Carrier.robot(i);
    var count: f32 = 0;
    for (std.enums.values(Status.Kind)) |kind| {
        if (cell_of(kind) != null) count += @floatFromInt(game.statuses.stacks(c, kind));
    }
    const f = robots.fatigue[i];
    const beside = f.marked() and f.shown() != null;
    const left = if (beside) mid[0] + first_dx else mid[0] - (count - 1) * gap_px / 2;
    var n: f32 = 0;
    for (std.enums.values(Status.Kind)) |kind| {
        const cell = cell_of(kind) orelse continue;
        for (0..game.statuses.stacks(c, kind)) |_| {
            const x = @round(left + n * gap_px) - fatigue.mid_px;
            const y = @round(mid[1]) - fatigue.mid_px;
            const k = key + Dynamic.key_bias.poise_bar;
            dyn.add_keyed(art.flat(art.sprite(x, y, cell, 1, 1)), k);
            n += 1;
        }
    }
}

test "a pip per stack, slow, baited and poison, none for the player's mend" {
    const t = std.testing;
    try t.expectEqual(cells.slow, cell_of(.slow).?);
    try t.expectEqual(cells.baited, cell_of(.baited).?);
    try t.expectEqual(cells.poison, cell_of(.poison).?);
    try t.expectEqual(null, cell_of(.mend));
}

test "a machine's tint: cold slowed, sap poisoned, both in turn, none for a bait" {
    const t = std.testing;
    const world_mod = @import("../../land/world.zig");
    var g = Game.init_plain(&world_mod.overworld);
    const c = Status.Carrier.robot(0);
    try t.expectEqual(art.Tint.none, tint(&g, 0));
    g.statuses.add(c, .baited, 60, 1);
    try t.expectEqual(art.Tint.none, tint(&g, 0));
    g.statuses.add(c, .slow, 60, 1);
    try t.expectEqual(art.Tint.cold, tint(&g, 0));
    g.statuses.add(c, .poison, 60, 1);
    var seen: std.EnumSet(art.Tint) = .empty;
    for (0..2 * tint_ticks) |k| {
        g.tick = @intCast(k);
        seen.insert(tint(&g, 0));
    }
    try t.expect(seen.eql(.initMany(&.{ .cold, .sap })));
    const cell: art.Cell = @bitCast(tinted(&g, 0, robot.sprite(&g, 0)).cell);
    try t.expect(cell.tint != 0);
}
