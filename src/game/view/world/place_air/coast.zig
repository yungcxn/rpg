//! what is in the air at the coast: the lines the wind runs over sand and water

const std = @import("std");
const quick = @import("engine:quick.zig");
const ease = @import("engine:ease.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const cells = @import("../../../art/land/drawn.zig").air_water;
const land_pack = @import("../../../art/land/pack.zig");
const Game = @import("../../../Game.zig");
const game_overworld = @import("../../../overworld.zig");
const place_coast = @import("../../../world/ambience/place/coast.zig");
const Wet = @import("../../../overworld/Wet.zig");
const Scatter = @import("Scatter.zig");

const Piece = land_pack.Piece;
const roll = Scatter.roll;
const share = Scatter.share;
const smooth = ease.smoothstep;

const run_step = [2]i32{ 56, 22 };
/// px round the view a line may start and still run into it
const run_beside = 110;
const run_round = 150;
const run_from = 0.12;
// a second line beside the first, a little behind
const pair = [2][3]f32{ .{ 0, 0, 0 }, .{ 13, 6, 9 } };
const sand_lines = [5]Piece{
    cells.run_sand0, cells.run_sand1, cells.run_sand2, cells.run_sand3, cells.run_sand4,
};
const low_lines = [5]Piece{
    cells.run_low0, cells.run_low1, cells.run_low2, cells.run_low3, cells.run_low4,
};
const paws = [5]Piece{ cells.paw0, cells.paw1, cells.paw2, cells.paw3, cells.paw4 };

/// all of it lies on the ground
pub const max_sprites = 0;
/// far over what a strong wind stirs in the tallest view
pub const max_ground = 96;

// a line starts where a gust lifts the sand, runs with it and lies down again
pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    if (!place_coast.is_here(.{ cam[0] + view[0] / 2, cam[1] + view[1] / 2 })) return;
    const scatter: Scatter = .of(sorted, game, cam, view);
    const sea: Wet = .of(&game.counters);
    var spots = scatter.spots(run_step, run_beside);
    while (spots.next()) |spot| {
        const own = roll(spot[0], spot[1], 11);
        const clock = scatter.tick + own % run_round;
        const bits = roll(spot[0], spot[1], clock / run_round *% 7 + 12);
        const age: f32 = @floatFromInt(clock % run_round);
        const life = 80 + 50 * share(bits, 0);
        const x = @as(f32, @floatFromInt(spot[0] * run_step[0])) + share(bits, 8) * 50;
        const y = @as(f32, @floatFromInt(spot[1] * run_step[1])) + share(bits, 16) * 14;
        const pull = scatter.pull(scatter.tick - @min(scatter.tick, clock % run_round), x, y);
        if (pull < run_from + 0.2 * share(bits, 24)) continue;
        const lines: usize = if (pull > 0.3 and bits & 1 == 0) 2 else 1;
        for (pair[0..lines]) |beside| {
            const t = (age - beside[2]) / life;
            if (t < 0 or t >= 1) continue;
            const left = x + beside[0] - smooth(t) * (40 + 100 * @min(pull, 1));
            const top = y + beside[1] + @round(quick.sin(t * 5 + share(bits, 4) * 6)) - 8;
            if (!is_open(left + 1, top + 8) or !is_open(left + 30, top + 10)) continue;
            const stage: usize = @min(4, @as(usize, @intFromFloat(t * 5)));
            if (is_under(sea, left + 14, top + 8)) {
                // one roughened patch, not a pair of lines
                const all_wet = is_under(sea, left - 14, top + 7) and
                    is_under(sea, left + 46, top + 7);
                if (beside[0] == 0 and all_wet and bits >> 5 & 1 == 0) {
                    scatter.draw(paws[stage], left - 16, top, null);
                }
            } else {
                const lying = if (bits >> 6 & 1 == 0) &sand_lines else &low_lines;
                scatter.draw(lying[stage], left, top, null);
            }
        }
    }
}

/// the tide's own open ground: no wall, no quay, no lawn
fn is_open(x: f32, y: f32) bool {
    const tile = game_overworld.tile_index(.{ @floor(x), @floor(y) });
    const grids = game_overworld.grids;
    return grids.high[tile] != layout.Floor.land and !grids.solid.isSet(tile);
}

fn is_under(sea: Wet, x: f32, y: f32) bool {
    return sea.depth(.{ @floor(x), @floor(y) }) > 0;
}

test "air water: a storm in the tallest view does not come to the most lines there may be" {
    const view = [2]f32{ layout.max_view[0], layout.max_view[1] };
    var game = Game.init();
    game.weather_forced = .{ .kind = .rain, .strength = 1 };
    var most: usize = 0;
    for (0..12) |across| for (0..6) |down| for (0..60) |i| {
        const cam = [2]f32{
            @floatFromInt(480 * 16 + across * 300),
            @floatFromInt(815 * 16 + down * 330),
        };
        game.tick = @intCast(3000 + i * 41);
        var buffers: Sorted.Buffers(1, 1024) = .{};
        var sorted = buffers.sorted();
        add(&sorted, &game, cam, view);
        most = @max(most, sorted.n_ground);
    };
    try std.testing.expect(most > 0 and most < max_ground);
}
