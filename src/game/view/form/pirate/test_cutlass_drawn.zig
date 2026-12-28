//! tests: the cutlass drawn out of states set by hand: all it has, where it is, within its sprites

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const Ground = @import("Ground.zig");
const Sorted = @import("engine:Sorted.zig");
const Dir = @import("engine:sheet/Strip.zig").Dir;
const Game = @import("../../../Game.zig");
const cull = @import("engine:cull.zig");
const view_mob = @import("../../mob.zig");
const view_scene = @import("../../scene.zig");
const game_overworld = @import("../../../overworld.zig");
const view_form_pirate_cutlass = @import("cutlass.zig");
const Glimpse = @import("cutlass/Glimpse.zig");
const Layer = @import("../../fight/Layer.zig");
const base_run = @import("../../../art/base/run.zig");
const world_grid = @import("../../../world/grid.zig");
const entity_mob = @import("../../../entity/mob.zig");
const Litter = @import("../../../system/weapon/Cutlass/Litter.zig");
const foe = @import("../../../system/weapon/foe.zig");
const cloak = @import("../../../art/form/pirate/pistol/cloak.zig");
const test_util = @import("../../../system/test_util.zig");
const test_wheel = @import("../../../system/weapon/test_wheel.zig");

const t = std.testing;
const Buffers = Sorted.Buffers(view_form_pirate_cutlass.max_sprites * 3, Ground.max_shades);
pub const now = 1000;

/// he stands with the cutlass's hat on, nothing of it awake yet, `mobs` foes ahead of him
pub fn thief(level: u2, dir: Dir) Game {
    var game = Game.init();
    game.mobs.n = 0;
    game.player.form = .pirate;
    game.player.hats.set = .feather;
    game.player.hats.levels.set(.feather, level);
    game.skilltree.set_blade_level(.cutlass, level);
    game.player.gain = level - 1;
    game.player.dir = dir;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    game.tick = now + 1;
    game.runs.cutlass = .{ .awake = true };
    return game;
}

pub fn feet(game: *const Game) [2]f32 {
    return fixed.px_float(game.player.feet_middle());
}

pub fn beside(game: *const Game, off: [2]f32) [2]f32 {
    const at = feet(game);
    return .{ at[0] + off[0], at[1] + off[1] };
}

/// foe i `off` his feet, standing, wearing so many parts of an x since long ago
pub fn stands(game: *Game, i: usize, kind: entity_mob.Kind, off: [2]i32, parts: u8) void {
    const feet_px = fixed.px(game.player.feet_middle()) + @as(@Vector(2, i32), off);
    game.mobs.n = @intCast(@max(game.mobs.n, i + 1));
    game.mobs.kind[i] = kind;
    game.mobs.hp[i] = 10_000;
    game.mobs.shield[i] = .{ .cracks = 3 };
    test_util.still(game, i);
    game.mobs.face[i] = .{ -fixed.one, 0 };
    game.mobs.pos[i] = .{ 0, 0 };
    const own = fixed.px(game.mobs.feet(i));
    game.mobs.pos[i] = fixed.from_px(feet_px - own);
    if (parts > 0) _ = game.statuses.inflict(i, .x_mark, 2, parts);
    game.runs.cutlass.brands.of[i] = .{ .struck_at = game.tick - 100 };
}

/// so many foes shot in the whirl under the skull within twenty frames, the latest first
pub fn bursts(game: *Game, comptime foes: usize) void {
    const run = &game.runs.cutlass;
    run.volley = .{ .side = .skull, .whirls = true, .coat = cloak.widest };
    run.volley.?.armed = .{ true, true };
    run.blade = .{ .where = .loose, .since = now - 20, .at = beside(game, .{ -11, 0 }), .up = 21 };
    run.blade.frames = 40;
    for (0..foes) |i| {
        const aim = @as(f32, @floatFromInt(i)) * std.math.tau / @as(f32, foes) + 0.2;
        const near: f32 = if (i % 2 == 0) 1 else 0.6;
        const at = beside(game, .{ @cos(aim) * 110 * near, @sin(aim) * 70 * near });
        const look: Dir = if (@cos(aim) < 0) .left else .right;
        const shot: u32 = now - 4 * @as(u32, @intCast(i % 10));
        const mouth = beside(game, .{ if (look == .left) -22 else 22, 0 });
        const whats = [_]Litter.What{
            .{ .bark = .{ .degrees = std.math.radiansToDegrees(aim), .size = 1.1 } },
            .{ .bolt = .{ .to = at, .to_up = 9, .takes = 2, .half = 2.4 } },
            .{ .bite = .{ .marked = true } },
            .{ .split = .{ .big = false } },
            .{ .pay = 6 },
            .{ .broken = .{ .mob = .crab, .dir = .left } },
        };
        for (whats, 0..) |what, k| run.marks.leave(shot, 0, .{
            .what = what,
            .at = if (k < 2) mouth else at,
            .up = if (k < 2) 12 else 9,
            .look = look,
            .level = 3,
        });
        if (i % 2 == 0) run.marks.leave(shot, 0, .{
            .what = .{ .thrown = .{ .hand = 0, .beat = @intCast(i) } },
            .at = feet(game),
            .look = look,
            .level = 3,
        });
    }
}

const Drawn = struct {
    items: @FieldType(Sorted, "items"),
    // his own feet
    at: [2]f32,

    fn of(buffers: *Buffers, game: *const Game) Drawn {
        return within(buffers, game, null);
    }

    // `room`: in place of the sprites it may take in a frame
    fn within(buffers: *Buffers, game: *const Game, room: ?u32) Drawn {
        const at = feet(game);
        var sorted = buffers.sorted();
        for (0..game.mobs.n) |i| {
            const key = cull.feet(view_mob.sprite(game, i));
            view_form_pirate_cutlass.add_worn(&sorted, game, i, key);
        }
        const cam = [2]f32{ at[0] - 213, at[1] - 120 };
        var layer: Layer = undefined;
        var seen: Glimpse = undefined;
        if (room) |sprites| {
            seen.read(&sorted, &layer, game, .{}, cam);
            view_form_pirate_cutlass.draw(&seen, sprites);
        } else view_form_pirate_cutlass.add(&sorted, game, .{}, cam);
        return .{ .items = buffers.items[0..sorted.n], .at = at };
    }

    // sprites within `px` of a place `off` his feet
    fn near(drawn: Drawn, off: [2]f32, px: f32) usize {
        var n: usize = 0;
        for (drawn.items) |item| {
            const x = item.s.x - drawn.at[0] - off[0];
            const y = item.s.y + base_run.row - drawn.at[1] - off[1];
            n += @intFromBool(@abs(x) < px and @abs(y) < px);
        }
        return n;
    }

    fn colored(drawn: Drawn, colors: []const palette.Color) usize {
        var n: usize = 0;
        for (drawn.items) |item| for (colors) |color| {
            n += @intFromBool(@as(layout.Size, @bitCast(item.s.size)).tint == @backingInt(color));
        };
        return n;
    }

    fn hash(drawn: Drawn) u64 {
        var sum: u64 = 0;
        for (drawn.items) |item| {
            const size: layout.Size = @bitCast(item.s.size);
            const own = [4]i32{
                @intFromFloat(item.s.x - drawn.at[0]),
                @intFromFloat(item.s.y - drawn.at[1]),
                @intFromFloat(@round(item.key - drawn.at[1])),
                size.tint,
            };
            sum = sum *% 0x100000001b3 +% std.hash.Wyhash.hash(0, std.mem.asBytes(&own));
        }
        return sum;
    }
};

test "cutlass drawn: asleep it draws nothing; awake, blade and pistol are his alone" {
    var buffers: Buffers = .{};
    for (std.enums.values(Dir)) |dir| for (1..4) |level| {
        var game = thief(@intCast(level), dir);
        try t.expect(Drawn.of(&buffers, &game).near(.{ 0, -16 }, 40) > 30);
        game.vitals.hurt_cool = 4;
        try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
        game.vitals.hurt_cool = 0;
        game.player.hats.set = .navy;
        try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
        game.player.hats.set = .feather;
        game.runs.cutlass.awake = false;
        try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
    };
}

test "cutlass drawn: in the turf the blade stands where he let go, loose it is high over him" {
    var buffers: Buffers = .{};
    for (1..4) |level| {
        var game = thief(@intCast(level), .right);
        const armed = Drawn.of(&buffers, &game).items.len;
        const blade = &game.runs.cutlass.blade;
        blade.* = .{ .where = .stuck, .since = now - 40, .up = 20 };
        blade.at = beside(&game, .{ -40, 0 });
        const stuck = Drawn.of(&buffers, &game);
        try t.expect(stuck.near(.{ -40, -8 }, 16) > 20 and stuck.items.len < armed * 2);
        blade.where = .loose;
        blade.since = now - 30;
        blade.frames = 40;
        try t.expect(Drawn.of(&buffers, &game).near(.{ 0, -42 }, 26) > 20);
        blade.since = now - 90;
        try t.expectEqual(0, Drawn.of(&buffers, &game).near(.{ 0, -50 }, 20));
    }
}

const kinds = [_]Litter.What{
    .{ .bark = .{ .degrees = 0 } },
    .{ .bite = .{ .marked = true } },
    .{ .scar = .ball },
    .{ .scar = .stray },
    .{ .part = 1 },
    .{ .part = 2 },
    .spray,
    .{ .split = .{ .big = false } },
    .{ .pay = 4 },
    .grave,
    .{ .dropped = .bones },
    .{ .dropped = .struck },
    .{ .gold = .seen },
    .{ .gold = .bursts },
    .gust,
    .{ .earth = .goes_in },
    .{ .earth = .kicked },
    .{ .broken = .{ .mob = .crab, .dir = .left } },
    .{ .broken = .{ .mob = .crab, .dir = .left, .sinks = true } },
    .{ .thrown = .{ .hand = 1, .beat = 0 } },
    .{ .plates = 3 },
};

test "cutlass drawn: every mark, level and way is seen where it was left, not before, then gone" {
    var buffers: Buffers = .{};
    for (kinds) |what| for (1..4) |level| for (std.enums.values(Dir)) |look| {
        var game = thief(@intCast(level), .right);
        game.player.hats.set = .navy;
        const marks = &game.runs.cutlass.marks;
        marks.leave(now + 4, 0, .{
            .what = what,
            .at = beside(&game, .{ 60, -20 }),
            .up = 9,
            .look = look,
            .level = @intCast(level),
        });
        errdefer std.debug.print("{any} {d} {t}\n", .{ what, level, look });
        try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
        game.tick = now + 9;
        try t.expect(Drawn.of(&buffers, &game).near(.{ 60, -26 }, 48) > 0);
        game.tick = marks.ends[0] + 1;
        try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
    };
}

test "cutlass drawn: the x by its parts and moments, over the foe, none at the end of it" {
    var buffers: Buffers = .{};
    var game = thief(3, .right);
    game.player.hats.set = .navy;
    stands(&game, 0, .crab, .{ 50, 0 }, 0);
    try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);

    stands(&game, 0, .crab, .{ 50, 0 }, 1);
    const brand = &game.runs.cutlass.brands.of[0];
    brand.struck_at = now;
    try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
    const never = std.math.maxInt(u32);
    var seen: [8]u64 = undefined;
    for (&seen, 0..) |*sum, moment| {
        if (moment == 3) stands(&game, 0, .crab, .{ 50, 0 }, 1);
        brand.* = .{ .struck_at = now - @as(u32, if (moment == 0 or moment == 3) 8 else 200) };
        switch (moment) {
            2 => brand.struck_at = now - 12,
            5 => brand.hot_at = now - 8,
            6 => brand.kept_at = now - 2,
            7 => brand.kept_at = now - 60,
            else => {},
        }
        const drawn = Drawn.of(&buffers, &game);
        try t.expect(drawn.near(.{ 50, -10 }, 22) > 10);
        sum.* = drawn.hash();
        for (seen[0..moment]) |other| try t.expect(other != sum.*);
    }
    brand.* = .{ .struck_at = now - 200, .beaten_at = now - 2 };
    try t.expect(Drawn.of(&buffers, &game).hash() != seen[4]);
    try t.expectEqual(never, brand.kept_at);
}

fn on_screen(list: []layout.Sprite, game: *const Game) []const layout.Sprite {
    const at = feet(game);
    const view = [2]f32{ 427, 240 };
    return view_scene.sprites(list, game, .{}, .{ at[0] - 213, at[1] - 120 }, view, &.{}, &.{});
}

test "cutlass drawn: thrown up a foe takes his x along, on every kind" {
    const list = try t.allocator.alloc(layout.Sprite, layout.max_sprites);
    defer t.allocator.free(list);
    for (std.enums.values(entity_mob.Kind)) |kind| {
        var game = thief(1, .right);
        game.player.hats.set = .navy;
        game.weather_forced = .{};
        stands(&game, 0, kind, .{ 50, 0 }, 2);
        // no shot throws a big one
        if (!foe.light(&game.mobs, 0)) continue;
        var heights: [2]f32 = undefined;
        for (&heights, [2]f32{ 0, 24 }) |*height, up| {
            game.runs.cutlass.tosses.list[0] =
                .{ .live = true, .mob = 0, .tick = now - 10, .up = up, .ticks = 20 };
            height.* = 0;
            for (on_screen(list, &game)) |sprite| {
                const size: layout.Size = @bitCast(sprite.size);
                const is_gold = size.tint == @backingInt(palette.Color.sand) and size.unlit;
                if (is_gold and !size.screen and !size.flat) height.* = @min(height.*, -sprite.y);
            }
        }
        errdefer std.debug.print("{t} {any}\n", .{ kind, heights });
        try t.expectEqual(24, heights[1] - heights[0]);
    }
}

test "cutlass drawn: no side of the coin is told before it is known, then each has its own" {
    var buffers: Buffers = .{};
    var game = thief(2, .right);
    const run = &game.runs.cutlass;
    run.flip = .{
        .thrown_at = now - 30,
        .thumb = .{ .at = beside(&game, .{ 9, 0 }), .up = 17 },
        .palm = .{ .at = beside(&game, .{ 14, 0 }), .up = 16 },
    };
    const up = Drawn.of(&buffers, &game).hash();
    run.flip.?.known_at = now - 10;
    try t.expectEqual(up, Drawn.of(&buffers, &game).hash());
    run.flip.?.side = .skull;
    const skull = Drawn.of(&buffers, &game).hash();
    run.flip.?.side = .bones;
    const bones = Drawn.of(&buffers, &game).hash();
    try t.expect(up != skull and up != bones and skull != bones);
}

test "cutlass drawn: on sand nothing torn is green, no shade either" {
    var buffers: Buffers = .{};
    var game = thief(3, .right);
    const surfaces = &game_overworld.grids.surface;
    const width = world_grid.w;
    const tile = for (surfaces, 0..) |surface, i| {
        if (surface != .sand or i < 3 * width or i + 3 * width > surfaces.len) continue;
        const all = for ([_]isize{ -3, -2, -1, 0, 1, 2 }) |row| {
            const from: usize = @intCast(@as(isize, @intCast(i)) + row * width - 3);
            if (!std.mem.allEqual(@TypeOf(surface), surfaces[from..][0..7], .sand)) break false;
        } else true;
        if (all) break i;
    } else return error.NoSand;
    const at = game_overworld.tile_corner(tile);
    test_util.feet_at(&game, fixed.from_px(.{ @intFromFloat(at[0]), @intFromFloat(at[1]) }));
    game.player.hats.set = .navy;
    for (kinds) |what| {
        game.runs.cutlass = .{ .awake = true };
        game.runs.cutlass.blade = .{ .where = .stuck, .since = now, .at = feet(&game), .up = 20 };
        game.runs.cutlass.marks.leave(now - 8, 0, .{ .what = what, .at = feet(&game), .up = 9 });
        errdefer std.debug.print("{any}\n", .{what});
        const drawn = Drawn.of(&buffers, &game);
        // the gust blows in from past the sand: a blade is green over grass alone
        for (drawn.items) |item| {
            const size: layout.Size = @bitCast(item.s.size);
            const is_green = size.tint == @backingInt(palette.Color.green) or
                size.tint == @backingInt(palette.Color.lime);
            if (!is_green) continue;
            const under = game_overworld.tile_index(.{
                @intFromFloat(@floor(item.s.x)), @intFromFloat(@floor(item.s.y + base_run.row)),
            });
            try t.expectEqual(.grass, surfaces[under]);
        }
        // steel has no earth in it
        if (what != .plates) try t.expect(drawn.colored(&.{.orange}) > 0);
    }
}

test "cutlass drawn: twelve foes shot at once lose nothing, of more the farthest goes, never his" {
    var buffers: Buffers = .{};
    var game = thief(3, .right);
    game.tick = now + 3;
    const alone = Drawn.of(&buffers, &game).items.len;
    bursts(&game, 12);
    const twelve = Drawn.of(&buffers, &game);
    errdefer std.debug.print("{d}\n", .{twelve.items.len});
    try t.expect(twelve.items.len > view_form_pirate_cutlass.max_sprites * 2 / 3);
    try t.expect(twelve.items.len <= view_form_pirate_cutlass.max_sprites);
    try t.expect(twelve.near(.{ 108, 14 }, 26) > 60);
    const all = twelve.items.len;
    const plenty = 3 * view_form_pirate_cutlass.max_sprites;
    try t.expectEqual(all, Drawn.within(&buffers, &game, plenty).items.len);
    const his = Drawn.within(&buffers, &game, view_form_pirate_cutlass.his_most).items.len;
    try t.expect(his > 200 and his <= view_form_pirate_cutlass.his_most);
    game.runs.cutlass = .{ .awake = true };
    for (0..24) |i| {
        const column: i32 = @intCast(i % 8);
        stands(&game, i, .crab, .{ column * 40 - 150, @intCast(i * 5) }, 2);
    }
    bursts(&game, 18);
    const crowd = Drawn.of(&buffers, &game);
    try t.expect(crowd.items.len <= view_form_pirate_cutlass.max_sprites);
    // the loose blade over him
    try t.expect(crowd.near(.{ 0, -42 }, 26) > alone / 4);
    const near = crowd.near(.{ 0, -10 }, 24);
    const whole = Drawn.within(&buffers, &game, plenty);
    try t.expect(whole.items.len > view_form_pirate_cutlass.max_sprites);
    try t.expectEqual(whole.near(.{ 0, -10 }, 24), near);
}

test "cutlass drawn: his shots, the grave and the skull light the night, nothing by day" {
    var game = thief(3, .right);
    const run = &game.runs.cutlass;
    var out: [8]layout.Light = undefined;
    const night = [3]f32{ 0, 0, 0 };
    try t.expectEqual(0, view_form_pirate_cutlass.lights(&game, night, &out));
    const bark: Litter.What = .{ .bark = .{ .degrees = 0 } };
    run.marks.leave(now, 0, .{ .what = bark, .at = feet(&game), .up = 12 });
    run.marks.leave(now - 20, 0, .{ .what = .grave, .at = beside(&game, .{ 40, 0 }) });
    const palm: @TypeOf(run.flip.?.palm) = .{ .at = feet(&game), .up = 16 };
    run.flip = .{ .thrown_at = 0, .thumb = palm, .palm = palm, .side = .skull, .known_at = now };
    try t.expectEqual(3, view_form_pirate_cutlass.lights(&game, night, &out));
    try t.expectEqual(20, out[0].radius);
    try t.expectEqual(0, view_form_pirate_cutlass.lights(&game, .{ 1, 1, 1 }, &out));
    try t.expectEqual(2, view_form_pirate_cutlass.lights(&game, night, out[0..2]));
    game.tick = now + 41;
    try t.expectEqual(0, view_form_pirate_cutlass.lights(&game, night, &out));
}

test "cutlass drawn: turned in his hand, the blade in the turf and his moon show the other edge" {
    var buffers: Buffers = .{};
    var game = thief(3, .right);
    game.player.hats.set = .navy;
    const run = &game.runs.cutlass;
    var stuck: [2]u64 = undefined;
    var moon: [2]u64 = undefined;
    for (&stuck, &moon, [2]bool{ false, true }) |*turf, *swing, turned| {
        game.player.hats.set = .navy;
        run.* = .{ .awake = true };
        run.blade = .{ .where = .stuck, .since = now - 40, .at = feet(&game), .up = 20 };
        run.blade.turned = turned;
        turf.* = Drawn.of(&buffers, &game).hash();
        run.blade = .{};
        game.player.hats.set = .feather;
        run.swept.begin(3, false, turned);
        for (0..8) |i| run.swept.goes(now - 14 + 2 * @as(u32, @intCast(i)), .{
            .hand = beside(&game, .{ -11 + 3 * @as(f32, @floatFromInt(i)), -16 }),
            .degrees = 180 + 26 * @as(f32, @floatFromInt(i)),
        });
        swing.* = Drawn.of(&buffers, &game).hash();
    }
    try t.expect(stuck[0] != stuck[1]);
    try t.expect(moon[0] != moon[1]);
}

test "cutlass drawn: whole pictures stay as they were judged beside the strips" {
    var buffers: Buffers = .{};
    var sums: [6]u64 = undefined;
    for (sums[0..4], std.enums.values(Dir)) |*sum, dir| {
        var game = thief(3, dir);
        sum.* = Drawn.of(&buffers, &game).hash();
    }
    var game = thief(3, .right);
    game.tick = now + 3;
    bursts(&game, 6);
    sums[4] = Drawn.of(&buffers, &game).hash();
    game.runs.cutlass = .{ .awake = true };
    for (0..8) |i|
        game.runs.cutlass.swept.goes(now - 14 + 2 * @as(u32, @intCast(i)), .{
            .hand = beside(&game, .{ -11 + 3 * @as(f32, @floatFromInt(i)), -16 }),
            .degrees = 180 + 26 * @as(f32, @floatFromInt(i)),
        });
    game.runs.cutlass.swept.level = 3;
    sums[5] = Drawn.of(&buffers, &game).hash();
    try t.expectEqual([6]u64{
        1789042677749337013,
        13141037874361953467,
        13368889195247636106,
        11878881087885748826,
        13229304951349020455,
        10751735818718688573,
    }, sums);
}
