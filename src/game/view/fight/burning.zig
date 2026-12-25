//! what burns, a foe or him: tongues round its feet, one more and all higher with each stack

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Sorted = @import("engine:Sorted.zig");
const trig = @import("engine:trig.zig");
const Game = @import("../../Game.zig");
const Layer = @import("Layer.zig");
const Status = @import("../../entity/Status.zig");
const Tongues = @import("../../art/fx/Tongues.zig");

/// the most sprites a frame: some thirty foes burning in one view
pub const max_sprites = 3000;

const frame_ticks = 2;
const over = 2;
// the drawing's foe: a crab
const crab_px = 32;
const him_px = 20;
const first_tongues = 3;
const tongues_of = [_]Tongues.Tongue{
    .{ .x = -6, .y = -2, .high = 6, .wide = 1.9, .seed = 1 },
    .{ .x = 0, .y = -5, .high = 9, .wide = 2.6, .seed = 4 },
    .{ .x = 6, .y = -3, .high = 7, .wide = 2.0, .seed = 7 },
    .{ .x = -3, .y = 0, .high = 6, .wide = 1.8, .seed = 9 },
    .{ .x = 3, .y = 0, .high = 5, .wide = 1.8, .seed = 12 },
};
const higher_a_stack = 0.25;

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    var layer: Layer = undefined;
    var tongues: Tongues = undefined;
    const from = sorted.n;
    for (0..game.mobs.n) |i| {
        if (!game.mobs.alive(i)) continue;
        const carrier: Status.Carrier = .mob(i);
        const middle = fixed.float_of(game.mobs.drawn_middle(i)[0]);
        const at = [2]f32{ middle, fixed.float_of(game.mobs.foot_y(i)) };
        const reach = game.mobs.size_px(i);
        const seen_x = at[0] > cam[0] - reach and at[0] < cam[0] + view[0] + reach;
        const seen_y = at[1] > cam[1] - reach and at[1] < cam[1] + view[1] + reach;
        if (!seen_x or !seen_y) continue;
        burn(&layer, &tongues, sorted, game, carrier, at, reach / crab_px, cam);
        if (sorted.n - from >= max_sprites) break;
    }
    const feet = game.player.feet();
    const middle = fixed.float_of(game.player.feet_middle()[0]);
    const at = [2]f32{ middle, @floatFromInt(feet[1] + feet[3]) };
    burn(&layer, &tongues, sorted, game, .player, at, @as(f32, him_px) / crab_px, cam);
    sorted.n = @min(sorted.n, from + max_sprites);
}

fn burn(
    layer: *Layer,
    tongues: *Tongues,
    sorted: *Sorted,
    game: *const Game,
    carrier: Status.Carrier,
    at: [2]f32,
    scale: f64,
    cam: [2]f32,
) void {
    const stacks = game.statuses.stacks(carrier, .burn);
    // an armed one's flames are its own (view/mob/demon.zig)
    if (stacks == 0 or game.statuses.armed(carrier, .burn)) return;
    const now = game.tick / frame_ticks + carrier.place() * 5;
    const t: f64 = @floatFromInt(now);
    const higher = 1 + higher_a_stack * @as(f64, @floatFromInt(stacks - 1));
    const count = @min(tongues_of.len, first_tongues - 1 + @as(usize, stacks));
    tongues.begin();
    for (tongues_of[0..count]) |one| {
        const breath = 0.8 + 0.2 * trig.sin(t * 0.8 + one.seed);
        tongues.grow(.{
            .x = one.x * scale,
            .y = one.y * scale,
            .high = one.high * scale * higher * breath,
            .wide = one.wide * @max(0.8, scale),
            .seed = one.seed,
        }, t);
    }
    layer.begin(cam);
    tongues.draw(layer.pen(), .{ @round(at[0]), @round(at[1]) });
    layer.put(sorted, at[1] + over);
}

test "burning: tongues over what burns alone, more with each stack, none on one in ash" {
    const t = std.testing;
    var game = Game.init();
    const cam = [2]f32{
        fixed.float_of(game.mobs.middle(0)[0]) - 160,
        fixed.float_of(game.mobs.middle(0)[1]) - 90,
    };
    var buffers: Sorted.Buffers(max_sprites, 0) = .{};
    var last: usize = 0;
    for (0..4) |stacks| {
        if (stacks > 0) game.statuses.add(.mob(0), .burn, 600, 3);
        var sorted = buffers.sorted();
        add(&sorted, &game, cam, .{ 320, 180 });
        if (stacks == 0) try t.expectEqual(0, sorted.n) else try t.expect(sorted.n > last);
        last = sorted.n;
    }
    try t.expect(last < max_sprites / 10);
}
