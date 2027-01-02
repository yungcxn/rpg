//! what Fallow leaves on the land: stalks lying, standing, falling, heads on a foe, dead ground

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const Color = @import("palette").Color;
const world_grid = @import("../../world/grid.zig");
const game_overworld = @import("../../overworld.zig");
const Surface = @import("../../world/ground.zig").Surface;
const Cutout = @import("../../art/weapon/Cutout.zig");
const stalk = @import("../../art/weapon/fallow/stalk.zig");
const swathe = @import("../../art/weapon/fallow/swathe.zig");
const Fallow = @import("../../system/weapon/Fallow.zig");
const FightSeen = @import("Seen.zig");
const Layer = @import("Layer.zig");
const Sorted = @import("engine:Sorted.zig");

pub const hand = @import("plain.zig").hand;
pub const max_sprites = 3600;

const film_ticks = Fallow.film_ticks;
// px past the view something is still seen of a stalk
const farthest = 40;
// what lies goes under all that stands
const flat_key = -20;
// ticks after a stalk began to fall
const settled = Fallow.falls_ticks + 14;
// a row of standing stalks sorts as one
const row_px = 4;

/// the sprites of what lies and stands of Fallow's blows
pub fn add(sorted: *Sorted, seen: FightSeen) void {
    const fallow = &seen.runs.fallow;
    if (awake(fallow)) drawn(sorted, seen, fallow);
}

fn awake(fallow: *const Fallow) bool {
    const now = fallow.clock;
    for (&fallow.lying) |*one| if (one.until > now) return true;
    for (&fallow.standing) |*one| if (one.until > now) return true;
    for (&fallow.smear) |*one| if (live(one, now)) return true;
    for (&fallow.dead) |*one| if (one.until > now) return true;
    for (&fallow.pops) |*one| if (one.until > now) return true;
    for (&fallow.clings) |one| if (one.n > 0) return true;
    return false;
}

fn live(one: *const Fallow.Stretch, now: u32) bool {
    return one.frames > 0 and now < one.born + @as(u32, one.frames) * film_ticks;
}

// apart: its layer is on the stack only while there is something
noinline fn drawn(sorted: *Sorted, seen: FightSeen, fallow: *const Fallow) void {
    var layer: Layer = undefined;
    lies(sorted, seen, fallow, &layer);
    stands(sorted, seen, fallow, &layer);
    smears(sorted, seen, fallow, &layer);
    clings(sorted, seen, fallow, &layer);
}

fn near(seen: FightSeen, at: [2]f32) bool {
    for (at, seen.cam, seen.view) |place, corner, size| {
        if (place < corner - farthest or place > corner + size + farthest) return false;
    }
    return true;
}

// 1 whole to 0 gone over the last ticks of its time
fn left_of(now: u32, until: u32) f64 {
    return @min(1, num(until - now) / Fallow.fades);
}

fn num(v: u32) f64 {
    return @floatFromInt(v);
}

// what is left of each ground as it dies: its heart, the dull rim round it; planks do not die
const died = std.EnumArray(Surface, ?[2]Color).init(.{
    .grass = .{ .rust, .navy },
    .path = .{ .wine, .rust },
    .sand = .{ .rust, .orange },
    .wood = null,
});

const DeadPen = struct {
    pen: Layer.Pen,

    pub fn put(self: DeadPen, x: f64, y: f64, part: swathe.Dead) void {
        const column = @floor(x / layout.tile_px);
        const row = @floor(y / layout.tile_px);
        if (column < 0 or row < 0 or column >= world_grid.w or row >= world_grid.h) return;
        const at: usize = @intFromFloat(row * world_grid.w + column);
        const own = died.get(game_overworld.grids.surface[at]) orelse return;
        self.pen.put(x, y, switch (part) {
            .heart => own[0],
            .rim => own[1],
            .spore => .purple,
        });
    }
};

// the dead ground, over it what lies across the way and the fallen
fn lies(sorted: *Sorted, seen: FightSeen, fallow: *const Fallow, layer: *Layer) void {
    const now = fallow.clock;
    layer.begin(seen.cam);
    const ground: DeadPen = .{ .pen = layer.lit_pen() };
    for (&fallow.dead) |*one| {
        if (one.until <= now or !near(seen, one.at)) continue;
        swathe.dead(ground, .{
            .at = .{ one.at[0], one.at[1] },
            .round = one.round,
            .age = @floor(num(now - one.born) / film_ticks),
            .left = @floor(num(one.until - now) / film_ticks),
        });
    }
    const pen = layer.lit_pen();
    for (&fallow.lying) |*one| {
        if (one.until <= now or !near(seen, one.at)) continue;
        // one after the other is gone as the swath fades
        if ((@as(f64, @floatFromInt(one.look)) + 0.5) / 24 > left_of(now, one.until)) continue;
        var bits: stalk.Bits = undefined;
        bits.begin();
        const fresh = num(now - one.born) / film_ticks;
        const drops = @max(0, 3 - @floor(fresh));
        stalk.lying(&bits, .{ one.at[0], one.at[1] - drops }, .{
            .level = one.level,
            .look = one.look,
            .turned = one.turned,
            .broken = one.trodden != null,
        });
        if (fresh < 4) bits.inked(pen) else bits.bare(pen);
    }
    for (&fallow.standing) |*one| {
        if (one.until <= now or !is_down(one, now) or !near(seen, one.at)) continue;
        if (one.roll > left_of(now, one.until)) continue;
        // it settles: no outline, the foe and the ground over it are seen
        var bits: stalk.Bits = undefined;
        raise(&bits, one, now);
        if (now < one.over + settled) bits.inked(pen) else bits.bare(pen);
    }
    layer.put(sorted, seen.cam[1] + flat_key);
}

fn is_down(one: *const Fallow.Stalk, now: u32) bool {
    return now >= one.over + Fallow.falls_ticks;
}

fn raise(bits: *stalk.Bits, one: *const Fallow.Stalk, now: u32) void {
    const age = @floor(num(now - one.born) / film_ticks);
    const roll: f64 = one.roll;
    const grows = @min(1, 0.5 + age * 0.25);
    var lean = stalk.sways(age, num(now / film_ticks % 4000), roll);
    var way = one.way;
    var high: f64 = one.high * grows;
    if (now > one.over) {
        const going = stalk.falls(@floor(num(now - one.over) / film_ticks));
        const from = if (going.over < 0.3) lean else 4;
        lean = from + (90 - from) * going.over - going.bounce;
        way = one.falls;
        // what stood short before a foe is long again as it lies
        if (one.high < 15) high *= 1 + 0.5 * going.over;
    }
    bits.begin();
    stalk.standing(bits, .{ one.at[0], one.at[1] }, .{
        .level = one.level,
        .nth = one.nth,
        .way = way,
        .lean = lean,
        .high = high,
        .lies = is_down(one, now),
        .round = one.round,
    });
}

// what stands, a row of it a layer: a foe is between the rows
fn stands(sorted: *Sorted, seen: FightSeen, fallow: *const Fallow, layer: *Layer) void {
    const now = fallow.clock;
    var order: [Fallow.standing_most]u8 = undefined;
    var n: usize = 0;
    for (&fallow.standing, 0..) |*one, i| {
        if (one.until <= now or is_down(one, now) or !near(seen, one.at)) continue;
        // the far ones first: few stand out of order, they come up row by row
        var at = n;
        while (at > 0 and higher_up(fallow, @intCast(i), order[at - 1])) : (at -= 1) {
            order[at] = order[at - 1];
        }
        order[at] = @intCast(i);
        n += 1;
    }
    var row: ?f32 = null;
    var bits: stalk.Bits = undefined;
    for (order[0..n]) |i| {
        const one = &fallow.standing[i];
        const own = @floor(one.at[1] / row_px);
        if (row != own) {
            if (row) |last| layer.put(sorted, last * row_px + 2);
            layer.begin(seen.cam);
            row = own;
        }
        raise(&bits, one, now);
        bits.inked(layer.lit_pen());
    }
    if (row) |last| layer.put(sorted, last * row_px + 2);
}

fn higher_up(fallow: *const Fallow, a: u8, b: u8) bool {
    return fallow.standing[a].at[1] < fallow.standing[b].at[1];
}

fn smears(sorted: *Sorted, seen: FightSeen, fallow: *const Fallow, layer: *Layer) void {
    const now = fallow.clock;
    var last: ?*const Fallow.Stretch = null;
    for (&fallow.smear) |*one| if (live(one, now)) {
        if (last == null or one.born > last.?.born) last = one;
    };
    const at = (last orelse return).at;
    var sheets: swathe.Sheets = undefined;
    sheets.begin();
    for (&fallow.smear) |*one| if (live(one, now)) swathe.draw(&sheets, .{
        .level = one.level,
        .from = one.from,
        .to = one.to,
        .far = one.far,
        .at = .{ one.at[0] - at[0], one.at[1] - at[1] - one.up - 2 },
        .age = @floor(num(now - one.born) / film_ticks),
        .frames = @floatFromInt(one.frames),
        .seed = one.seed,
    });
    sheets.outline();
    const player = seen.player;
    const foot = [2]f64{ @round(at[0]), @round(at[1]) };
    for ([3]*const Cutout{ &sheets.behind, &sheets.before, &sheets.lip }, [3]f32{
        -9, -1, 8,
    }) |sheet, key| {
        if (sheet.from[0] >= sheet.to[0]) continue;
        layer.begin(seen.cam);
        var pen = layer.lit_pen();
        if (player.dir == .left) pen.mirror = foot[0];
        sheet.stamp(pen, foot);
        layer.put(sorted, at[1] + key);
    }
}

fn clings(sorted: *Sorted, seen: FightSeen, fallow: *const Fallow, layer: *Layer) void {
    const mobs = seen.mobs;
    for (fallow.clings[0..mobs.n], 0..) |own, i| {
        if (own.n == 0 or !mobs.alive(i)) continue;
        const feet = @as(f32, @floatFromInt(mobs.foot_y(i))) / 256;
        layer.begin(seen.cam);
        const pen = layer.lit_pen();
        for (0..own.n) |nth| {
            const at = Fallow.head_at(mobs, i, nth);
            stalk.burr(pen, .{ @round(at[0]), @round(at[1]) }, nth);
        }
        layer.put(sorted, feet + 1);
    }
    layer.begin(seen.cam);
    var any = false;
    for (&fallow.pops) |*one| if (one.until > fallow.clock) {
        any = true;
        const share = num(fallow.clock - one.born) / Fallow.pop_ticks;
        stalk.pop(layer.pen(), .{ @round(one.at[0]), @round(one.at[1]) }, share);
    };
    if (any) layer.put(sorted, seen.cam[1] + seen.view[1] + 1);
}

test "fallow: every blow over and over at every level and facing, all of it within its sprites" {
    const t = std.testing;
    const Game = @import("../../Game.zig");
    const fight = @import("../fight.zig");
    const test_util = @import("../../system/test_util.zig");
    var buffers: Sorted.Buffers(max_sprites * 2, 0) = .{};
    var most: usize = 0;
    const Dir = @import("engine:sheet/Strip.zig").Dir;
    for (1..4) |level| for ([_]Dir{ .right, .left, .down, .up }) |dir| {
        var game = Game.init_plain();
        game.player.weapon = .fallow;
        game.skilltree.set_blade_level(.fallow, @intCast(level));
        game.player.dir = dir;
        _ = test_util.mob_target(&game, 30);
        game.mobs.hp[0] = 9000;
        for (0..420) |tick| {
            game.vitals.stamina = 9000;
            const heavy = tick / 40 % 3 == 0;
            const key = if (heavy) test_util.press(.heavy) else test_util.press(.attack);
            game.step(if (tick % 8 == 0) key else .empty);
            const feet = @import("engine:fixed.zig").px_float(game.player.feet_middle());
            const seen = fight.seen(&game, .{ feet[0] - 160, feet[1] - 90 }, .{ 320, 180 });
            var sorted = buffers.sorted();
            add(&sorted, seen);
            most = @max(most, sorted.n);
        }
    };
    try t.expect(most > 200 and most <= max_sprites);
}
