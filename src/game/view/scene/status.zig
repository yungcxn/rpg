//! status pips over a machine: a pip per stack, beside the fatigue pips or centred alone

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
};

// the first pip sits a fatigue gap right of the three fatigue pips, each next one a pip on
pub const first_dx = 2 * fatigue.gap_px;
pub const gap_px = 5;

fn cell_of(kind: Status.Kind) ?u32 {
    return switch (kind) {
        .slow => cells.slow,
        .baited => cells.baited,
        .poison => cells.poison,
        // the player's own: the balm shimmer shows it
        .mend => null,
    };
}

/// machine i's sprite, its colors a step cold while it is slowed
pub fn chilled(game: *const Game, i: usize, s: art.Sprite) art.Sprite {
    if (game.statuses.stacks(Status.Carrier.robot(i), .slow) == 0) return s;
    var out = s;
    var cell: art.Cell = @bitCast(s.cell);
    cell.chill = true;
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
