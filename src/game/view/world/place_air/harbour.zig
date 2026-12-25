//! what moves at the harbour: a barrel and a plank the tide lifts and lays down

const std = @import("std");
const Sorted = @import("engine:Sorted.zig");
const cells = @import("../../../art/land/drawn.zig").air_water;
const land_pack = @import("../../../art/land/pack.zig");
const Game = @import("../../../Game.zig");
const place_harbour = @import("../../../world/ambience/place/harbour.zig");
const Wet = @import("../../../overworld/Wet.zig");
const Scatter = @import("Scatter.zig");

const lying = [4]land_pack.Piece{ cells.barrel0, cells.barrel1, cells.barrel2, cells.barrel3 };
const swimming = [3]land_pack.Piece{
    cells.barrel_swims0, cells.barrel_swims1, cells.barrel_swims2,
};
const nodding = [3]land_pack.Piece{ cells.plank_b, cells.plank_a, cells.plank_c };

pub const max_sprites = std.enums.values(place_harbour.Float).len;
/// their shades, and the plank as it lies
pub const max_ground = max_sprites + 1;

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    if (cam[0] > place_harbour.right + 64 or cam[0] + view[0] < place_harbour.left - 64) return;
    if (cam[1] > place_harbour.foot + 64 or cam[1] + view[1] < place_harbour.lip - 64) return;
    const scatter: Scatter = .of(sorted, game, cam, view);
    const sea = Wet.level(&game.counters);
    for (std.enums.values(place_harbour.Float)) |thing| float(scatter, thing, sea);
}

fn float(scatter: Scatter, thing: place_harbour.Float, sea: f32) void {
    const at = place_harbour.place.get(thing);
    const deep = place_harbour.is_afloat(sea, thing);
    const off = place_harbour.nod(thing, scatter.tick);
    const x = at[0] + if (deep) off[0] else 0;
    const y = at[1] + if (deep) off[1] else 2;
    switch (thing) {
        .barrel => if (deep) {
            // it rides high and askew, the end that dips goes deeper as it nods
            const pose: usize = @intFromFloat(std.math.clamp(@round(off[1] * 0.6 + 1), 0, 2));
            scatter.draw(swimming[pose], x, y - 4, y + 14);
        } else {
            // it lies along the wall, so it rolls toward him and back; its staves go with it
            const gone = @round(place_harbour.rolled(scatter.tick));
            const turn: usize = @intFromFloat(@mod(gone, 4));
            scatter.draw(cells.barrel_shade, x, y + gone + 11, null);
            scatter.draw(lying[turn], x, y + gone, y + 15);
        },
        .plank => if (deep) {
            const tilt = std.math.clamp(@round(off[0]), -1, 1);
            scatter.draw(nodding[@intFromFloat(tilt + 1)], x, y - 4, y + 9);
        } else {
            scatter.draw(cells.plank_shade, x, y + 2, null);
            scatter.draw(cells.plank_dry, x, y + 2, null);
        },
    }
}

test "air water: the map's ground under what floats is as high as its afloat test takes it" {
    for (std.enums.values(place_harbour.Float)) |thing| {
        const at = place_harbour.place.get(thing);
        const spot: @Vector(2, i32) = .{ @intFromFloat(at[0] + 9), @intFromFloat(at[1] + 10) };
        const ground = -Wet.sea_at(0).depth(spot);
        const high = place_harbour.ground.get(thing) * Wet.step;
        try std.testing.expectEqual(high, @as(f32, @floatFromInt(ground)));
    }
}
