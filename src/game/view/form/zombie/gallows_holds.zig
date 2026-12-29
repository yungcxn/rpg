//! what the dead one holds foes by besides its hands: her hair, the last one's rope; torn grass

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Gallows = @import("../../../system/weapon/Gallows.zig");
const number = @import("../../../art/base/number.zig");
const base_sheet = @import("../../../art/base/sheet.zig");
const hanged = @import("../../../art/form/zombie/hanged.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const Layer = @import("../../fight/Layer.zig");
const bare_ground = @import("../pirate/bare_ground.zig");
const view_mob = @import("../../mob.zig");
const gallows_drawn = @import("gallows_drawn.zig");
const TellySeen = @import("TellySeen.zig");

// the rule: Maw.hair, the rope in Maw.step and Trail.step of
// agent/workfiles/art/zombie/gallowshungry.py
const Seen = gallows_drawn.Seen;

pub fn add(sorted: *Sorted, layer: *Layer, seen: Seen) void {
    const crawl = &seen.run.crawl;
    for (&crawl.locks) |*lock| {
        const i = lock.mob orelse continue;
        add_hair(sorted, layer, seen, .of(seen.game, i), lock.grown, i);
    }
    if (crawl.tied) |i| add_tied(sorted, layer, seen, .of(seen.game, i));
}

/// who is held as it is drawn: what is wound round it lies on it, never beside
const Foe = struct {
    sprite: layout.Sprite,
    at: [2]f64,
    /// px from its feet to the top of its middle
    high: f64 = 0,
    half: f64,

    fn of(game: *const Game, i: usize) Foe {
        const at = fixed.to_float(game.mobs.feet(i));
        const sprite = view_mob.sprite(game, i);
        const size: layout.Size = @bitCast(sprite.size);
        var out: Foe = .{
            .sprite = sprite,
            .at = gallows_drawn.rounded(.{ at[0], at[1] }),
            .half = @as(f64, @floatFromInt(@as(u32, size.w) * layout.tile_px)) / 2,
        };
        const tall = @as(i32, size.h) * layout.tile_px;
        var y: i32 = -tall;
        while (y < 0 and !out.is_on(0, y)) y += 1;
        out.high = @floatFromInt(-y);
        return out;
    }

    // over all of it
    fn key(self: *const Foe) f64 {
        return cull.feet(self.sprite) + over_him;
    }

    /// px off its feet: ink of it, or a px beside some
    fn is_on(self: *const Foe, x: i32, y: i32) bool {
        for ([_]i32{ 0, -1, 1 }) |beside| if (self.has_ink(x + beside, y)) return true;
        return false;
    }

    fn has_ink(self: *const Foe, x: i32, y: i32) bool {
        const size: layout.Size = @bitCast(self.sprite.size);
        // bosses are on a page of their own: no rope is as long
        if (size.second_page) return false;
        const shown: layout.Cell = @bitCast(self.sprite.cell);
        const wide = @as(i32, size.w) * layout.tile_px;
        const column = x + @as(i32, @intFromFloat(self.at[0] - @floor(self.sprite.x)));
        const row = y + @as(i32, @intFromFloat(self.at[1] - @floor(self.sprite.y)));
        if (column < 0 or column >= wide) return false;
        if (row < 0 or row >= @as(i32, size.h) * layout.tile_px) return false;
        const across = if (shown.flip) wide - 1 - column else column;
        return base_sheet.pixel(
            @as(usize, shown.tx) * layout.tile_px + @as(usize, @intCast(across)),
            @as(usize, shown.ty) * layout.tile_px + @as(usize, @intCast(row)),
        ) != 0;
    }
};

const over_him = 1.7;

// a lock as thick as a rope: strands that part and meet, wound tight round what it has
fn add_hair(
    sorted: *Sorted,
    layer: *Layer,
    seen: Seen,
    foe: Foe,
    grown: f64,
    seed: u8,
) void {
    const tones = hanged.pen.colors("nbk");
    const neck = seen.view(seen.run.corpse.neck(), 0);
    const from = [2]f64{ neck[0] - foe.at[0], neck[1] - 5 - foe.at[1] };
    const to = [2]f64{ 0, -foe.high * 0.5 };
    const far = @max(1, hanged.pen.far_of(from, to));
    const way = [2]f64{ (to[0] - from[0]) / far, (to[1] - from[1]) / far };
    const whole = number.half_even(far * 1.6);
    const own: f64 = @floatFromInt(seed % 40);
    const now = @as(f64, @floatFromInt(seen.frame() % 0x10000)) * 0.25;
    var shape: ZombieShape = undefined;
    shape.clear();
    for (0..4) |j| {
        const strand: f64 = @floatFromInt(j);
        const off = (strand - 1.5) * 1.5;
        for (0..@max(4, number.count_of(far * 1.6 * grown))) |i| {
            const share = @as(f64, @floatFromInt(i)) / @max(1, whole);
            const belly = trig.sin(share * std.math.pi);
            const waves = trig.sin(share * 7 + now + own + strand) * 1.8 * (1.4 - grown);
            const reels = (1 - grown) * 6 * trig.sin(own);
            const bow = (off * 1.3 + waves + reels) * belly;
            const x = from[0] + way[0] * far * share - way[1] * bow;
            const y = from[1] + way[1] * far * share + way[0] * bow + belly * @min(5, far * 0.1);
            const shines = j == 1 and (i / 3 + seed) % 4 == 0;
            const plain = if (j % 3 != 0) tones[0] else tones[2];
            shape.put_at(x, y, if (shines) tones[1] else plain);
            shape.put_at(x, number.half_even(y) + 1, plain);
        }
    }
    if (grown >= 1) for (0..2) |j| {
        const up = foe.high * (0.3 + 0.38 * @as(f64, @floatFromInt(j)));
        const falls: f64 = if (j == 0) 0.2 else -0.2;
        draw_band(&shape, &foe, up, 2.5, falls, .{ tones[0], tones[0], tones[1] });
    };
    shape.outline(.ink);
    gallows_drawn.put_shape(sorted, layer, seen, &shape, foe.at, foe.key());
}

const Color = @import("palette").Color;

// once round a body
fn draw_band(
    shape: *ZombieShape,
    foe: *const Foe,
    up: f64,
    round: f64,
    falls: f64,
    tones: [3]Color,
) void {
    var x = -foe.half;
    while (x <= foe.half) : (x += 1) {
        const out = x / foe.half;
        const y = number.half_even(-up - out * out * round + x * falls);
        if (!foe.is_on(@intFromFloat(x), @intFromFloat(y))) continue;
        const nth: usize = @intFromFloat(number.past(x, 3));
        shape.put_at(x, y, tones[nth]);
    }
}

// the last one's rope, three times round the first it had
fn add_tied(sorted: *Sorted, layer: *Layer, seen: Seen, foe: Foe) void {
    var shape: ZombieShape = undefined;
    shape.clear();
    for (0..3) |j| {
        // a small one has room for fewer
        const up = 3 + 5 * @as(f64, @floatFromInt(j));
        if (up > foe.high) break;
        const falls: f64 = if (j % 2 == 0) 0.12 else -0.12;
        draw_band(&shape, &foe, up, 2, falls, hanged.pen.colors("uuw"));
    }
    shape.outline(.ink);
    gallows_drawn.put_shape(sorted, layer, seen, &shape, foe.at, foe.key());
}

/// two rows of torn sods where a foe was dragged; they close again
pub fn add_sods(sorted: *Sorted, run: *const Gallows, cam: [2]f32) void {
    var layer: Layer = undefined;
    layer.begin(cam);
    var any = false;
    // pressed grass lies under every sod, whichever was torn first
    for ([_]bool{ true, false }) |pressed| for (&run.crawl.sods.ways) |*way| {
        if (!way.live()) continue;
        any = true;
        const at = [2]f64{ way.from[0], way.from[1] };
        draw_sods(bare_ground.on(layer.lit_pen(), at), way, pressed);
    };
    if (any) layer.put(sorted, TellySeen.on_ground);
}

const Way = Gallows.Crawl.Sods.Way;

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
