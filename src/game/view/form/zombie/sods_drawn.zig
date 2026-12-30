//! two rows of torn sods where a foe or a heavy thing was dragged over the grass

const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const number = @import("../../../art/base/number.zig");
const Sods = @import("../../../system/weapon/Gallows/Sods.zig");
const Layer = @import("../../fight/Layer.zig");
const bare_ground = @import("../pirate/bare_ground.zig");
const TellySeen = @import("TellySeen.zig");

const Color = palette.Color;

// the rule: Trail.step of agent/workfiles/art/zombie/gallowshungry.py
/// they close again
pub fn add(sorted: *Sorted, sods: *const Sods, cam: [2]f32) void {
    var layer: Layer = undefined;
    layer.begin(cam);
    layer.is_earth = true;
    var any = false;
    // pressed grass lies under every sod, whichever was torn first
    for ([_]bool{ true, false }) |pressed| for (&sods.ways) |*way| {
        if (!way.live()) continue;
        any = true;
        const at = [2]f64{ way.from[0], way.from[1] };
        draw_sods(bare_ground.on(layer.lit_pen(), at), way, pressed);
    };
    if (any) layer.put(sorted, TellySeen.on_ground);
}

const Way = Sods.Way;

fn draw_sods(pen: Layer.Pen, way: *const Way, pressed: bool) void {
    const goes = [2]f64{ way.to[0] - way.from[0], way.to[1] - way.from[1] };
    // rows run the way he was dragged, across or down the view
    const main: usize = if (@abs(goes[0]) >= @abs(goes[1])) 0 else 1;
    const side = 1 - main;
    const steps = @max(1, number.count_of(@abs(goes[main])));
    for (0..steps + 1) |i| {
        const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
        const along: i32 = @intFromFloat(number.half_even(way.from[main] + goes[main] * share));
        if (@mod(along, 2) != 0) continue;
        const across = way.from[side] + goes[side] * share;
        for ([_]f64{ -1.6, 2.4 }) |off| {
            const own = number.noise(along, @intFromFloat(number.half_even(off * 9)), 8);
            if (own > 0.72) continue;
            const wide = number.noise(
                @divFloor(along, 2),
                @intFromFloat(number.half_even(off * 5)),
                6,
            );
            const row: i32 = @intFromFloat(number.half_even(across + off + (wide - 0.5) * 4.4));
            const at = if (main == 0) [2]i32{ along, row } else [2]i32{ row, along };
            draw_sod(pen, way.age, at, own, pressed);
        }
    }
}

// a dark one, its lit edge, grass pressed flat round it
fn draw_sod(pen: Layer.Pen, age: u8, at: [2]i32, own: f64, pressed: bool) void {
    const Px = struct { i32, i32, Color };
    const flat = [_]Px{
        .{ 0, 1, .green },
        .{ -1, 0, .green },
        .{ 1, 0, if (own < 0.3) .clear else .green },
    };
    const torn = [_]Px{
        .{ 0, 0, .wine },
        .{ 1, 0, if (own < 0.3) .wine else .clear },
        .{ 1, -1, if (own < 0.2) .rust else .clear },
    };
    for (if (pressed) &flat else &torn) |px| {
        const x = at[0] + px[0];
        const y = at[1] + px[1];
        const stays = 88 + 44 * number.noise(@divFloor(x, 2), y, 8);
        if (@as(f64, @floatFromInt(age)) >= stays) continue;
        pen.put(@floatFromInt(x), @floatFromInt(y), px[2]);
    }
}
