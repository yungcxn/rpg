//! tests: the anchor drawn out of states set by hand: all it has, where it is, within its sprites

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const Ground = @import("Ground.zig");
const Sorted = @import("engine:Sorted.zig");
const Dir = @import("engine:sheet/Strip.zig").Dir;
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const chained = @import("anchor/chained.zig");
const Sighting = @import("anchor/Sighting.zig");
const view_form_pirate_anchor = @import("anchor.zig");
const base_run = @import("../../../art/base/run.zig");
const game_overworld = @import("../../../overworld.zig");
const Whereabouts = @import("../../../system/weapon/Anchor/Whereabouts.zig");
const Breaks = @import("../../../system/weapon/Anchor/Breaks.zig");
const test_util = @import("../../../system/test_util.zig");
const test_wheel = @import("../../../system/weapon/test_wheel.zig");
const Rope = @import("../../../art/form/pirate/anchor/Rope.zig");
const Drips = @import("../../../art/form/pirate/anchor/Drips.zig");
const forged = @import("../../../art/form/pirate/anchor/forged.zig");
const wreck = @import("../../../art/form/pirate/anchor/wreck.zig");

const t = std.testing;
const max_sprites = view_form_pirate_anchor.max_sprites;
const Buffers = Sorted.Buffers(max_sprites * 2, Ground.max_shades);

/// he stands with the anchor's hat on, nothing of it awake yet
pub fn sailor(level: u2, dir: Dir) Game {
    var game = Game.init();
    game.mobs.n = 0;
    game.player.form = .pirate;
    game.player.hats.set = .navy;
    game.player.hats.levels.set(.navy, level);
    game.skilltree.set_blade_level(.anchor, level);
    game.player.dir = dir;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    game.runs.anchor = .{};
    game.tick = 1000;
    return game;
}

fn feet(game: *const Game) [2]f32 {
    return fixed.px_float(game.player.feet_middle());
}

fn beside(game: *const Game, off: [2]f32) [2]f32 {
    const at = feet(game);
    return .{ at[0] + off[0], at[1] + off[1] };
}

fn way_of(dir: Dir) [2]f32 {
    return .{ @floatFromInt(dir.way()[0]), @floatFromInt(dir.way()[1]) };
}

// the px drawn, as each sprite's row and run
const Drawn = struct {
    items: @FieldType(Sorted, "items"),

    fn of(buffers: *Buffers, game: *const Game) Drawn {
        const at = feet(game);
        var sorted = buffers.sorted();
        view_form_pirate_anchor.add(&sorted, game, .{}, .{ at[0] - 213, at[1] - 120 });
        return .{ .items = buffers.items[0..sorted.n] };
    }

    // px of it within `px` of a place on the field, what stands there up to `high`
    fn near(drawn: Drawn, at: [2]f32, px: f32, high: f32) usize {
        var n: usize = 0;
        for (drawn.items) |item| {
            const y = item.s.y + base_run.row;
            const inside = @abs(item.s.x - at[0]) < px and y < at[1] + px and y > at[1] - high;
            n += @intFromBool(inside);
        }
        return n;
    }

    fn colored(drawn: Drawn, color: palette.Color) usize {
        var n: usize = 0;
        for (drawn.items) |item| {
            n += @intFromBool(@as(layout.Size, @bitCast(item.s.size)).tint == @backingInt(color));
        }
        return n;
    }

    fn hash(drawn: Drawn, game: *const Game) u64 {
        const at = feet(game);
        var sum: u64 = 0;
        for (drawn.items) |item| {
            const size: layout.Size = @bitCast(item.s.size);
            const own = [4]i32{
                @intFromFloat(item.s.x - at[0]),         @intFromFloat(item.s.y - at[1]),
                @intFromFloat(@round(item.key - at[1])), size.tint,
            };
            sum = sum *% 0x100000001b3 +% std.hash.Wyhash.hash(0, std.mem.asBytes(&own));
        }
        return sum;
    }
};

test "anchor drawn: nothing awake draws nothing, another hat none of what he carries" {
    var buffers: Buffers = .{};
    var game = sailor(3, .right);
    try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
    game.runs.anchor.awake = true;
    hangs(&game, .back);
    try t.expect(Drawn.of(&buffers, &game).items.len > 60);
    game.player.hats.set = .tricorn;
    try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
}

test "anchor drawn: he blinks after a hit and what he carries with him, not what lies out there" {
    var buffers: Buffers = .{};
    var game = sailor(2, .right);
    for ([_]Whereabouts.Where{ .hand, .out }) |where| {
        hangs(&game, where);
        game.vitals.hurt_cool = 0;
        const whole = Drawn.of(&buffers, &game).items.len;
        game.vitals.hurt_cool = 4;
        const blinks = Drawn.of(&buffers, &game).items.len;
        if (where == .hand) try t.expectEqual(0, blinks) else try t.expect(blinks * 2 > whole);
    }
}

// the anchor somewhere ahead of him, or behind him where it stands or is towed
fn hangs(game: *Game, where: Whereabouts.Where) void {
    const anchor = &game.runs.anchor;
    anchor.* = .{ .awake = true };
    const way = way_of(game.player.dir);
    const far: f32 = switch (where) {
        .back, .towed => -26,
        .hand, .out => 28,
        .under, .risen => 44,
    };
    const at = beside(game, .{ way[0] * far, way[1] * far * 0.8 });
    const yaw: f64 = switch (game.player.dir) {
        .right, .left => 0,
        .down => 90,
        .up => -90,
    };
    anchor.iron = .{
        .where = where,
        .at = at,
        .up = switch (where) {
            .back => 30,
            .hand => 12,
            .out, .towed => 7,
            .under => 0,
            .risen => 44,
        },
        .turn = switch (where) {
            .back, .risen, .under => .{ .yaw = yaw - 24, .pitch = -96 },
            .hand, .out => .{ .yaw = yaw, .pitch = -9 },
            .towed => .{
                .yaw = yaw + 180,
                .pitch = -9,
                .roll = if (game.player.dir == .up or game.player.dir == .down) 90 else 0,
            },
        },
        .left = game.player.dir == .left,
    };
    if (where == .under) {
        anchor.dive = .{ .stage = 1, .way = way, .hump = 0.9 };
    }
    if (where == .back) return;
    const from = beside(game, .{ way[0] * 8, 0 });
    const hand = [3]f64{ from[0], from[1], 9 };
    const ring = [3]f64{ at[0], at[1], anchor.iron.up };
    var rope: Rope = .init(hand, ring, 46);
    for (0..12) |_| rope.step(hand, ring);
    anchor.rope = rope;
}

test "anchor drawn: everywhere it can be, every level and facing, it is there and chained to him" {
    var buffers: Buffers = .{};
    for (1..4) |level| for (std.enums.values(Dir)) |dir| {
        var game = sailor(@intCast(level), dir);
        for (std.enums.values(Whereabouts.Where)) |where| {
            hangs(&game, where);
            errdefer std.debug.print("{d} {t} {t}\n", .{ level, dir, where });
            const at = game.runs.anchor.iron.at;
            const drawn: Drawn = .of(&buffers, &game);
            try t.expect(drawn.near(.{ at[0], at[1] + 4 }, 34, 90) > 60);
            const whole = drawn.items.len;
            try t.expect(whole < 1500);
            const rope = game.runs.anchor.rope orelse continue;
            game.runs.anchor.rope = null;
            const unchained = Drawn.of(&buffers, &game).items.len;
            game.runs.anchor.rope = rope;
            // on his chain it is held short by itself
            try t.expect(whole > unchained + 10 or where == .hand);
        }
    };
}

test "anchor drawn: a chain that a jerk set swinging is seen to swing, to and fro" {
    var buffers: Buffers = .{};
    var game = sailor(2, .right);
    hangs(&game, .towed);
    var sums: [3]f64 = undefined;
    for (&sums, [_]f64{ 0, 5, 5 }, [_]bool{ false, false, true }) |*sum, hum, odd| {
        const rope = &game.runs.anchor.rope.?;
        rope.hum = hum;
        rope.odd = odd;
        sum.* = 0;
        for (Drawn.of(&buffers, &game).items) |item| sum.* += @as(f64, item.s.x) * item.s.y;
    }
    try t.expect(sums[0] != sums[1] and sums[1] != sums[2]);
}

test "anchor drawn: towed up or down the field both its arms are seen, no sword, no cross" {
    var buffers: Buffers = .{};
    for (1..4) |level| for ([_]Dir{ .down, .up }) |dir| {
        var game = sailor(@intCast(level), dir);
        hangs(&game, .towed);
        game.runs.anchor.rope = null;
        var low: f32 = std.math.inf(f32);
        var high: f32 = -std.math.inf(f32);
        for (Drawn.of(&buffers, &game).items) |item| {
            low = @min(low, item.s.x);
            const cells: layout.Cell = @bitCast(item.s.cell);
            const run: f32 = @floatFromInt(cells.tx - base_run.tx + 1);
            high = @max(high, item.s.x + run);
        }
        const arms: f32 = ([3]f32{ 9, 13, 14.5 })[level - 1];
        errdefer std.debug.print("{d} {t}: {d}\n", .{ level, dir, high - low });
        try t.expect(high - low > arms * 1.7);
    };
}

test "anchor drawn: who stands over its chain is before some links and behind others" {
    var buffers: Buffers = .{};
    var game = sailor(3, .down);
    hangs(&game, .under);
    const iron = &game.runs.anchor.iron;
    const lines = [2]f32{ feet(&game)[1] + 4, iron.at[1] + 4 };
    const one = linked(Drawn.of(&buffers, &game), lines);
    test_wheel.placed(&game, .crab, 1, .{.{ 20, 0 }});
    try t.expect(linked(Drawn.of(&buffers, &game), lines) > one);
}

// how many lines of the field between two the chain lies on
fn linked(drawn: Drawn, lines: [2]f32) usize {
    var n: usize = 0;
    var last: f32 = 0;
    for (drawn.items) |item| {
        if (item.key <= lines[0] or item.key >= lines[1] or item.key == last) continue;
        last = item.key;
        n += 1;
    }
    return n;
}

test "anchor drawn: every mark, level and stage is seen where it was left, then gone" {
    var buffers: Buffers = .{};
    var game = sailor(1, .right);
    for (std.enums.values(Breaks.Kind)) |kind| for (1..4) |level| for (0..4) |stage| {
        game.runs.anchor = .{ .awake = true };
        const at = beside(&game, .{ 60, 10 });
        const far: f32 = switch (kind) {
            .shock => 30,
            .dust => 7,
            .hole, .column, .splash, .slab, .dirt, .strike, .scrap, .links, .wreck => 1,
        };
        game.runs.anchor.marks.leave(game.tick, 0, .{
            .kind = kind,
            .at = at,
            .up = 6,
            .level = @intCast(level),
            .stage = @intCast(stage),
            .count = 6,
            .size = far,
            .life = if (kind == .slab) 13 else 0,
        });
        game.player.hats.set = .tricorn;
        errdefer std.debug.print("{t} {d} {d}\n", .{ kind, level, stage });
        game.tick += 4;
        const drawn: Drawn = .of(&buffers, &game);
        try t.expect(drawn.items.len > 0);
        try t.expectEqual(drawn.items.len, drawn.near(at, 60, 90));
        game.tick += 130;
        try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
        game.tick -= 134;
    };
}

test "anchor drawn: its track is torn and flooded where it went, then the grass has it back" {
    var buffers: Buffers = .{};
    var game = sailor(3, .right);
    game.player.hats.set = .tricorn;
    game.runs.anchor.awake = true;
    for ([_]@TypeOf(game.runs.anchor.track.list[0].kind){ .rip, .pool }) |kind| {
        const from = beside(&game, .{ 30, 12 });
        game.runs.anchor.track.lay(game.tick, .{
            .kind = kind,
            .from = from,
            .to = .{ from[0] + 24, from[1] },
            .wide = 5,
            .life = 40,
            .stage = 3,
        });
        game.tick += 10;
        const drawn: Drawn = .of(&buffers, &game);
        try t.expect(drawn.items.len > 20);
        // black water stands in it under white foam
        try t.expectEqual(kind == .pool, drawn.colored(.snow) > 0);
        try t.expectEqual(drawn.items.len, drawn.near(.{ from[0] + 12, from[1] + 4 }, 24, 24));
    }
    game.tick += 110;
    try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
}

test "anchor drawn: on sand torn turf is no green, weed stays what it is" {
    var buffers: Buffers = .{};
    var game = sailor(2, .right);
    const sandy = for (&game_overworld.grids.surface, 0..) |surface, i| {
        if (surface != .sand) continue;
        const corner = game_overworld.tile_corner(i);
        // the whole of a hole lies on sand
        const whole = for ([_][2]f32{ .{ -40, 0 }, .{ 40, 0 }, .{ 0, -32 }, .{ 0, 32 } }) |off| {
            const at = [2]f32{ corner[0] + off[0], corner[1] + off[1] };
            if (at[0] < 0 or at[1] < 0) break false;
            const tile = game_overworld.tile_index(.{
                @intFromFloat(at[0]), @intFromFloat(at[1]),
            });
            if (game_overworld.grids.surface[tile] != .sand) break false;
        } else true;
        if (whole) break corner;
    } else return error.NoSuchGround;
    game.player.hats.set = .tricorn;
    game.player.pos = fixed.from_px(.{ @intFromFloat(sandy[0] - 60), @intFromFloat(sandy[1]) });
    const at = [2]f32{ sandy[0] + 8, sandy[1] + 4 };
    for ([_]u2{ 1, 2 }) |level| {
        game.runs.anchor = .{ .awake = true };
        game.runs.anchor.marks.leave(game.tick, 0, .{
            .kind = .scrap,
            .at = at,
            .up = 6,
            .level = level,
            .count = 6,
            .power = 1.4,
        });
        game.tick += 8;
        const drawn: Drawn = .of(&buffers, &game);
        try t.expectEqual(level == 2, drawn.colored(.green) > 0);
        try t.expect(drawn.items.len > 5);
    }
}

test "anchor drawn: the hump lifts who stands on it and tips the big one, nobody beside it" {
    var game = sailor(2, .right);
    hangs(&game, .under);
    test_wheel.placed(&game, .crab, 2, .{ .{ 44, 0 }, .{ 44, 40 } });
    const plain: layout.Sprite = std.mem.zeroes(layout.Sprite);
    game.runs.anchor.dive.?.riders.set(0);
    game.runs.anchor.ground = game.runs.anchor.iron.at;
    for ([_]bool{ true, false }, 0..) |rides, i| {
        var sprite = plain;
        view_form_pirate_anchor.lift(&game, i, &sprite);
        try t.expectEqual(rides, sprite.y < plain.y);
    }
    game.runs.anchor.dive.?.tips = 1;
    game.runs.anchor.dive.?.tipping = 12;
    var tipped = plain;
    view_form_pirate_anchor.lift(&game, 1, &tipped);
    try t.expectEqual(-6, tipped.y);
}

/// the third stage springs out of the end of its own track among ten foes, `age` strip frames ago
pub fn springs(game: *Game, age: u32) void {
    const now = game.tick - 2 * age;
    hangs(game, .risen);
    const anchor = &game.runs.anchor;
    for (0..42) |i| {
        const from = on_track(game, i);
        const to = on_track(game, i + 1);
        const tick: u32 = @intCast(now + 2 * i - 84);
        anchor.track.lay(tick, .{ .from = from, .to = to, .wide = 4.9, .gone = @intCast(5 * i) });
        const life: u16 = @intCast(@min(40, 48 - i));
        anchor.track.lay(tick, .{
            .kind = .pool,
            .to = to,
            .wide = 12.3,
            .life = life,
            .stage = 3,
        });
    }
    const at = on_track(game, 42);
    anchor.iron.at = at;
    anchor.track.lay(now, .{ .kind = .pool, .to = at, .wide = 37, .life = 21, .stage = 3 });
    const blow: Breaks.Mark = .{ .kind = .hole, .at = at, .level = 3, .stage = 3, .count = 10 };
    const marks = &anchor.marks;
    marks.leave(now, 0, sized(blow, .hole, .{ 0, 0 }, 1.14));
    marks.leave(now, 0, sized(blow, .column, .{ 0, 0 }, 1.42));
    marks.leave(now, 0, sized(blow, .column, .{ -20, 3 }, 0.8));
    marks.leave(now, 0, sized(blow, .column, .{ 22, -3 }, 0.85));
    marks.leave(now, 0, sized(blow, .wreck, .{ 0, 0 }, 1));
    for (0..10) |i| {
        const aim = @as(f32, @floatFromInt(i)) * 0.63;
        const off = [2]f32{ 30 * @cos(aim), 17 * @sin(aim) };
        marks.leave(now, 0, sized(blow, .strike, off, 0.7));
        marks.leave(now, 0, sized(blow, .scrap, off, 1));
    }
}

fn sized(blow: Breaks.Mark, kind: Breaks.Kind, off: [2]f32, size: f32) Breaks.Mark {
    var mark = blow;
    mark.kind = kind;
    mark.at = .{ blow.at[0] + off[0], blow.at[1] + off[1] };
    mark.size = size;
    if (kind == .column) mark.tall = 1.25;
    if (kind == .strike or kind == .scrap) mark.up = 8;
    if (kind == .scrap) {
        mark.count = 3;
        mark.power = 2.6;
    }
    return mark;
}

fn on_track(game: *const Game, i: usize) [2]f32 {
    const aim = std.math.degreesToRadians(-150 + 3.6 * @as(f32, @floatFromInt(i)));
    return beside(game, .{ 80 * @cos(aim), 44 * @sin(aim) });
}

test "anchor drawn: the spring of the third stage in a crowd, within its sprites" {
    var buffers: Buffers = .{};
    var game = sailor(3, .right);
    var most: usize = 0;
    for (0..wreck.life) |age| {
        springs(&game, @intCast(age));
        most = @max(most, Drawn.of(&buffers, &game).items.len);
    }
    errdefer std.debug.print("most {d}\n", .{most});
    try t.expect(most <= max_sprites and most * 10 > max_sprites * 9);
}

test "anchor drawn: two springs at once are over its sprites, the farthest thrown goes, never it" {
    var buffers: Buffers = .{};
    var game = sailor(3, .right);
    springs(&game, 6);
    const marks = &game.runs.anchor.marks;
    const first = marks.*;
    for (&first.list) |*mark| if (mark.kind != .scrap and mark.live) {
        var other = mark.*;
        other.at[0] += 110;
        marks.leave(mark.tick, 0, other);
    };
    const drawn = Drawn.of(&buffers, &game);
    try t.expect(drawn.items.len <= max_sprites and drawn.items.len > max_sprites / 2);
    const iron = game.runs.anchor.iron.at;
    const crown = [2]f32{ iron[0], iron[1] + Sighting.soles_px };
    const whole = drawn.near(crown, 20, 90);
    try t.expect(whole > 100);
    const far = [2]f32{ crown[0] + 110, crown[1] };
    const left = drawn.near(far, 40, 90);
    marks.* = first;
    const alone = Drawn.of(&buffers, &game);
    try t.expectEqual(alone.near(crown, 20, 90), whole);
    // the far one alone has more of it
    for (&marks.list) |*mark| if (mark.kind != .scrap) {
        mark.at[0] += 110;
    };
    try t.expect(Drawn.of(&buffers, &game).near(far, 40, 90) > left);
}

test "anchor drawn: by night none of it is green or lime by itself, at rest, steered, sprung" {
    var buffers: Buffers = .{};
    for (1..4) |level| for (std.enums.values(Whereabouts.Where)) |where| {
        var game = sailor(@intCast(level), .right);
        if (where == .risen) springs(&game, 6) else hangs(&game, where);
        for ([_]Breaks.Kind{ .column, .hole, .splash, .scrap, .dirt }) |kind| {
            const at = beside(&game, .{ 30, 9 });
            game.runs.anchor.marks.leave(game.tick - 8, 0, .{
                .kind = kind,
                .at = at,
                .count = 5,
                .stage = 1,
                .level = @intCast(level),
            });
        }
        var green: usize = 0;
        for (Drawn.of(&buffers, &game).items) |item| {
            const size: layout.Size = @bitCast(item.s.size);
            const color: palette.Color = @fromBackingInt(@as(u4, @truncate(size.tint)));
            if (color != .green and color != .lime) continue;
            try t.expect(!size.unlit);
            green += 1;
        }
        try t.expect(green > 5);
    };
}

test "anchor drawn: a way seen from its edge draws no smear, on any side of the half turn" {
    var iron: Whereabouts = .{ .marked = true, .pasts = 2 };
    for ([_][3]f64{ .{ -90, -86, 1 }, .{ 178, -178, 1 }, .{ -90, -40, 0 } }) |case| {
        for (iron.past[0..2], case[0..2]) |*past, degrees| past.turn = .seen(degrees, 0.6);
        iron.marked = true;
        try t.expectEqual(case[2] == 1, chained.on_edge(&iron));
        iron.marked = false;
        try t.expect(!chained.on_edge(&iron));
    }
}

test "anchor drawn: facing up and down the smear hangs on its crown, as far round as it came" {
    const actions = @import("../../../input/control.zig").Actions;
    const deeds = @import("../../../fight/form/pirate/anchor.zig").deeds;
    const Deed = @TypeOf(deeds.get(.light1));
    var layer: Layer = .{};
    var buffers: Buffers = .{};
    for ([_]Dir{ .down, .up }) |dir| for (1..4) |level| {
        var seen_in: std.EnumSet(Deed) = .empty;
        for ([_]enum { taps, holds, sinks }{ .taps, .holds, .sinks }) |keys| {
            var game = sailor(@intCast(level), dir);
            game.player.gain = @intCast(level - 1);
            for (0..200) |tick| {
                var held: actions = .empty;
                switch (keys) {
                    .taps => if (tick % 6 < 2) held.insert(.attack),
                    .holds => held.insert(.attack),
                    .sinks => if (tick < 60) held.insert(.heavy),
                }
                game.step(held);
                const iron = &game.runs.anchor.iron;
                if (!iron.marked or !iron.smears or iron.pasts < 2) continue;
                seen_in.insert(deeds.get(game.player.move));
                const at = feet(&game);
                var sorted = buffers.sorted();
                const cam = [2]f32{ at[0] - 213, at[1] - 120 };
                const seen: Sighting = .of(&sorted, &layer, &game, .{}, cam);
                const pen = seen.begin();
                chained.smear(&seen, pen, seen.iron());
                // the smear ends where the last strip frame saw it, a tick ago at most
                const crown = tip(&seen, &iron.past[iron.pasts - 1]);
                var nearest: f64 = 99;
                var farthest: f64 = 0;
                for (&layer.px, layer.spans, 0..) |*row, span, y| {
                    if (span.from > span.to) continue;
                    for (row[span.from .. span.to + 1], span.from..) |px, x| if (px != 0) {
                        const off = [2]f64{
                            @as(f64, @floatFromInt(layer.corner[0] + @as(i32, @intCast(x)))) -
                                crown[0],
                            @as(f64, @floatFromInt(layer.corner[1] + @as(i32, @intCast(y)))) -
                                crown[1],
                        };
                        nearest = @min(nearest, @sqrt(off[0] * off[0] + off[1] * off[1]));
                        farthest = @max(farthest, @sqrt(off[0] * off[0] + off[1] * off[1]));
                    };
                }
                errdefer std.debug.print("{t} {d} {t} tick {d}: {d} to {d}\n", .{
                    dir, level, game.player.move, tick, nearest, farthest,
                });
                // shorter than the way it came in these strip frames, and its own breadth
                var came: f64 = 0;
                for (iron.past[0 .. iron.pasts - 1], iron.past[1..iron.pasts]) |*a, *b| {
                    const from = tip(&seen, a);
                    const to = tip(&seen, b);
                    came += @sqrt((to[0] - from[0]) * (to[0] - from[0]) +
                        (to[1] - from[1]) * (to[1] - from[1]));
                }
                try t.expect(nearest < 2.5);
                try t.expect(farthest < came * 1.3 + 30);
            }
        }
        for ([_]Deed{ .swing, .over, .whirl }) |deed|
            try t.expect(seen_in.contains(deed));
        if (level > 1) try t.expect(seen_in.contains(.drive));
    };
}

fn tip(seen: *const Sighting, past: *const Whereabouts.Past) [2]f64 {
    var own = seen.iron();
    own.at = Sighting.ground(past.at);
    own.up = past.up;
    own.turn = past.turn;
    const crown = forged.crown(own);
    return .{ crown[0], crown[1] - crown[2] };
}

test "anchor drawn: whole pictures stay as they were judged beside the strips" {
    var buffers: Buffers = .{};
    var layer: Layer = .{};
    var sums: [4]u64 = undefined;
    for (&sums, 1.., [_]Whereabouts.Where{ .towed, .hand, .out, .risen }) |*sum, i, where| {
        const level: u2 = @intCast(@min(3, i));
        var game = sailor(level, if (i == 1) .down else .right);
        if (where == .risen) springs(&game, 6) else hangs(&game, where);
        const iron = &game.runs.anchor.iron;
        const at = feet(&game);
        var sorted = buffers.sorted();
        const cam = [2]f32{ at[0] - 213, at[1] - 120 };
        var seen: Sighting = .of(&sorted, &layer, &game, .{}, cam);
        const own = seen.iron();
        var shed: Drips = .{};
        shed.begin(forged.crown(own));
        for (0..40) |k| {
            var moved = own;
            moved.at = .{ iron.at[0] - 2 * @as(f64, @floatFromInt(40 - k)), iron.at[1] };
            shed.step(moved, .{ .ploughs = true }, @intCast(k), 5);
        }
        seen.shed = &shed;
        view_form_pirate_anchor.draw(&seen);
        const drawn: Drawn = .{ .items = buffers.items[0..sorted.n] };
        sum.* = drawn.hash(&game);
        // risen it stands in its own water
        try t.expectEqual(where != .risen, sorted.n_ground > 0);
    }
    try t.expectEqual([4]u64{
        16952195675466568488,
        12724340467400547688,
        4201306847905970309,
        7943405644870529672,
    }, sums);
}
