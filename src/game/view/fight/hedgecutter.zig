//! Hedgecutter's hedge and what its blows leave, as drawn: line, rust, turf, the hook on its wire

const std = @import("std");
const trig = @import("engine:trig.zig");
const fixed = @import("engine:fixed.zig");
const FightSeen = @import("Seen.zig");
const Layer = @import("Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const BladeBeat = @import("../../art/weapon/BladeBeat.zig");
const Scratch = @import("../../art/form/cyborg/Scratch.zig");
const art_weapon_hedgecutter = @import("../../art/weapon/hedgecutter.zig");
const steel_burr = @import("../../art/weapon/hedgecutter/steel_burr.zig");
const bright_line = @import("../../art/weapon/hedgecutter/bright_line.zig");
const rust = @import("../../art/weapon/hedgecutter/rust.zig");
const mown = @import("../../art/weapon/hedgecutter/mown.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const game_overworld = @import("../../overworld.zig");
const Hedgecutter = @import("../../system/weapon/Hedgecutter.zig");
const Mark = Hedgecutter.Mark;
const turned_pen = @import("turned_pen.zig");
const GrassPen = @import("GrassPen.zig");

/// the marks and the hook at once, the test below finds the worst
pub const max_sprites = 6000;

const film_ticks = BladeBeat.film_ticks;
// px round a mark's place its drawing may reach
const farthest = 130;
const window = 2 * farthest;
// under whoever stands on it
const flat_key = -20;

pub fn add(sorted: *Sorted, seen: FightSeen) void {
    const hedgecutter = &seen.runs.hedgecutter;
    walls(sorted, seen);
    for (&hedgecutter.marks.items) |*mark| if (mark.live() and near(seen, mark.at)) {
        return drawn(sorted, seen);
    };
    if (hedgecutter.burr.live()) drawn(sorted, seen);
}

// apart: its layers are on the stack only while there is a mark
noinline fn drawn(sorted: *Sorted, seen: FightSeen) void {
    const hedgecutter = &seen.runs.hedgecutter;
    var layer: Layer = undefined;
    var scratch: Scratch = undefined;
    for (&hedgecutter.marks.items) |*mark| {
        if (!mark.live() or !near(seen, mark.at)) continue;
        layer.begin(seen.cam);
        const key = leaves(&layer, &scratch, mark);
        layer.put(sorted, key);
    }
    if (hedgecutter.burr.live()) {
        layer.begin(seen.cam);
        const key = flies(&layer, &scratch, &hedgecutter.burr);
        layer.put(sorted, key);
    }
}

fn near(seen: FightSeen, at: [2]f32) bool {
    for (at, seen.cam, seen.view) |place, corner, size| {
        if (place < corner - farthest or place > corner + size + farthest) return false;
    }
    return true;
}

// draws a mark, returns the key it sorts by
fn leaves(layer: *Layer, scratch: *Scratch, mark: *const Mark) f32 {
    const at = [2]f64{ @round(mark.at[0]), @round(mark.at[1]) };
    const frame = mark.age / film_ticks;
    const grass: GrassPen = .{ .pen = layer.lit_pen() };
    const turf = turned_pen.turned(grass, at, mark.dir);
    const earth = turned_pen.turned(layer.lit_pen(), at, mark.dir);
    const upright = mark.dir == .up or mark.dir == .down;
    const light = turned_pen.mirrored(layer.pen(), at, mark.dir);
    const back: f32 = if (mark.dir == .up) @floatFromInt(mark.long) else 0;
    const flat = mark.at[1] + flat_key - back;
    const held = [2]f64{ @floatFromInt(mark.hand[0]), @floatFromInt(mark.hand[1]) };
    const swung = [2]f64{ @floatFromInt(mark.swung[0]), @floatFromInt(mark.swung[1]) };
    scratch.begin(.{ at[0] - farthest, at[1] - Scratch.rows / 2 }, .{ window, Scratch.rows });
    switch (mark.kind) {
        .ray => return ray(layer, scratch, mark, at, held, frame),
        .plumb => {
            // toward the eye it is seen short: never over his face
            const long = bright_line.plumb_long[mark.level];
            const seen_long = if (mark.dir == .down) long * 2 / 3 else long;
            bright_line.plumb(scratch, at, mark.level, seen_long, if (upright) 0 else 0.42, frame);
            scratch.lay(light, .ink, no_floor);
            return mark.at[1] + 0.9;
        },
        .plates => {
            const shed = turned_pen.mirrored(layer.lit_pen(), at, mark.dir);
            rust.draw(shed, at, .{
                .level = mark.level,
                .seed = mark.seed,
                .dir = mark.dir,
                .hand = held,
                .swung = swung,
                .big = mark.big,
            }, mark.age);
            const reach: f32 = @floatCast(art_weapon_hedgecutter.reach[mark.level]);
            return mark.at[1] + 0.7 + if (mark.dir == .down) reach else 0;
        },
        .glint => {
            const angle = std.math.degreesToRadians(swung[0]);
            const reach = art_weapon_hedgecutter.reach[mark.level];
            const tip = [2]f64{
                at[0] + held[0] + trig.cos(angle) * reach,
                at[1] + held[1] + trig.sin(angle) * reach,
            };
            steel_burr.glint(scratch, tip, 2 + @as(i32, mark.level), frame);
            scratch.lay(light, .ink, no_floor);
            return mark.at[1] + 8;
        },
        .mown => mown.shorn(turf, at, .{
            .long = mark.long,
            .wide = @as(f64, @floatFromInt(mark.wide)) * @as(f64, if (upright) 1.2 else 1),
            .seed = mark.seed,
            .upright = upright,
        }, frame),
        .gash => mown.gash(earth, at, mark.level, mark.long, mark.seed, frame),
        .split => mown.split(earth, at, mark.level, mark.long, mark.seed, frame),
    }
    return flat;
}

const no_floor = std.math.floatMax(f64);

// it leaves the blade at the height of his hand
fn ray(
    layer: *Layer,
    scratch: *Scratch,
    mark: *const Mark,
    feet: [2]f64,
    held: [2]f64,
    frame: u32,
) f32 {
    const upright = mark.dir == .up or mark.dir == .down;
    const back: f64 = if (mark.reversed) 2 else 0;
    const at = [2]f64{ feet[0] + if (upright) held[0] + back else 0, feet[1] + held[1] + back };
    const long: f64 = @floatFromInt(mark.long);
    scratch.begin(.{ at[0] - farthest, at[1] - Scratch.rows / 2 }, .{ window, Scratch.rows });
    bright_line.ray(scratch, at, .{
        .level = mark.level,
        .from = if (upright) 7 else held[0] + 4,
        .to = long,
        .thick = @as(f64, @floatFromInt(mark.wide)) - @as(f64, if (upright) 1 else 0),
        .reversed = mark.reversed,
        .flipped = mark.dir == .down,
    }, frame);
    scratch.lay(turned_pen.turned(layer.pen(), at, mark.dir), .ink, no_floor);
    return mark.at[1] + switch (mark.dir) {
        .right, .left => 0.7,
        .down => @as(f32, @floatFromInt(mark.long)) + 14,
        .up => 2,
    };
}

// the hook out to its foe, sitting in it as the wire is pulled, or down in the grass
fn flies(layer: *Layer, scratch: *Scratch, burr: *const Hedgecutter.Burr) f32 {
    const Burr = Hedgecutter.Burr;
    const frame = burr.age / film_ticks;
    const flown = @min(1, @as(f64, @floatFromInt(burr.age + film_ticks)) / Burr.flies);
    const held = burr.mob != null;
    const high: f64 = burr.high;
    var at = [2]f64{
        @round(std.math.lerp(@as(f64, burr.from[0]), burr.to[0], flown)),
        @round(std.math.lerp(@as(f64, burr.from[1]), burr.to[1], flown)),
    };
    const ground: f32 = @floatCast(at[1]);
    const lies = burr.age >= Burr.hauls_at;
    const dropped = 0.75 * @as(f64, @floatFromInt(burr.age -| Burr.hauls_at));
    const sunk = if (held) high else @max(0, high - dropped);
    at[1] -= if (lies) sunk else high + trig.sin(flown * std.math.pi) * 7;
    at[1] = @round(at[1]);

    const wired_ticks: u16 = if (held) 2 * Burr.hauls_at else Burr.flies + film_ticks;
    const wired = burr.age < wired_ticks;
    if (wired) {
        const root = [2]f64{ burr.root[0], burr.root[1] - high };
        const taut = lies and burr.age < Burr.hauls_at + 10;
        const slack: f64 = if (lies) 5 else 3;
        const sag = if (taut) -1 else slack;
        begin_round(scratch, at);
        steel_burr.wire(scratch, root, at, sag, frame);
        scratch.lay(layer.pen(), .ink, no_floor);
    }
    const flickers = burr.age >= Burr.empty_ticks and frame % 2 == 0;
    if (!flickers) {
        begin_round(scratch, at);
        steel_burr.hook(scratch, at);
        scratch.lay(turned_pen.turned(layer.pen(), at, burr.dir), .ink, no_floor);
    }
    return @max(ground, burr.root[1]) + 4;
}

fn begin_round(scratch: *Scratch, at: [2]f64) void {
    scratch.begin(.{ at[0] - farthest, at[1] - Scratch.rows / 2 }, .{ window, Scratch.rows });
}

fn walls(sorted: *Sorted, seen: FightSeen) void {
    for (seen.runs.hedgecutter.walls.items) |wall| {
        if (!wall.stands()) continue;
        var up_tiles = wall.up.iterator(.{});
        while (up_tiles.next()) |tile| {
            const box = fixed.box_to_float(Hedgecutter.tile_box(wall.at[tile]));
            const sprite = cell.sprite(
                box[0],
                box[1],
                Hedgecutter.cell(wall, tile),
                1,
                1,
            );
            if (cull.casts_in(sprite, seen.cam, seen.view)) sorted.add(sprite);
        }
    }
}

pub fn hand(_: *Sorted, _: FightSeen, _: layout.Sprite, _: f32) bool {
    return false;
}

test "marks: bright blows without end, every level and facing, within their sprites" {
    const t = std.testing;
    const Game = @import("../../Game.zig");
    const fight = @import("../fight.zig");
    const test_util = @import("../../system/test_util.zig");
    var buffers: Sorted.Buffers(max_sprites * 3, 0) = .{};
    var most: usize = 0;
    for (std.enums.values(SheetStrip.Dir)) |dir| for (1..4) |blade| {
        var game = Game.init_plain();
        game.mobs.n = 0;
        game.skilltree.set_blade_level(.hedgecutter, @intCast(blade));
        const dummy = game_overworld.built.dummy;
        game.player.place(fixed.from_floats(.{ dummy[0] - 18, dummy[1] + 30 }));
        const place = game.player.feet_middle();
        var seen_at_all: usize = 0;
        for (0..200) |k| {
            game.player.dir = dir;
            test_util.feet_at(&game, place);
            game.player.edge.whet();
            game.step(if (k % 2 == 0) test_util.press(.attack) else .empty);
            const feet = fixed.px_float(game.player.feet_middle());
            var sorted = buffers.sorted();
            const view = [2]f32{ 427, 240 };
            add(&sorted, fight.seen(&game, .{ feet[0] - 213, feet[1] - 120 }, view));
            most = @max(most, sorted.n);
            seen_at_all = @max(seen_at_all, sorted.n);
        }
        errdefer std.debug.print("{t} {d}: {d}\n", .{ dir, blade, seen_at_all });
        try t.expect(seen_at_all > 100);
    };
    errdefer std.debug.print("most {d}\n", .{most});
    try t.expect(most > max_sprites / 2 and most < max_sprites);
}
