//! tests: what gun, flag, anchor and cutlass leave on water, a sheet by rows over a bank

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Ground = @import("Ground.zig");
const RowPen = @import("RowPen.zig");
const view_form_pirate_gun = @import("gun.zig");
const view_form_pirate_flag = @import("flag.zig");
const view_form_pirate_anchor = @import("anchor.zig");
const view_form_pirate_cutlass = @import("cutlass.zig");
const fight_form_pirate = @import("../../../fight/form/pirate.zig");
const input_control = @import("../../../input/control.zig");
const Weave = @import("../../../art/form/pirate/flag/Cloth/Weave.zig");
const number = @import("../../../art/base/number.zig");
const game_overworld = @import("../../../overworld.zig");
const world_grid = @import("../../../world/grid.zig");
const Breaks = @import("../../../system/weapon/Anchor/Breaks.zig");
const Colours = @import("../../../system/weapon/Flag/Colours.zig");
const Marks = @import("../../../system/weapon/Gun/Marks.zig");
const Litter = @import("../../../system/weapon/Cutlass/Litter.zig");
const test_util = @import("../../../system/test_util.zig");
const view_form_pirate_captain = @import("captain.zig");
const view_form_pirate_under = @import("under.zig");
const middle_of = @import("test_captain_drawn.zig").middle_of;

const t = std.testing;
const now = 200;
const Buffers = Sorted.Buffers(view_form_pirate_cutlass.max_sprites, Ground.max_shades);
const of_earth = [_]palette.Color{ .lime, .green, .rust, .wine };

// he has another hat on, a little beside `at`, where his things lie
fn standing(at: [2]f32) Game {
    var game = Game.init();
    game.mobs.n = 0;
    game.player.form = .pirate;
    game.player.pos = fixed.from_px(.{ @intFromFloat(at[0] - 60), @intFromFloat(at[1]) });
    game.tick = now;
    return game;
}

fn earth_in(buffers: *Buffers, game: *const Game, at: [2]f32, comptime add: anytype) usize {
    var sorted = buffers.sorted();
    add(&sorted, game, .{}, .{ at[0] - 213, at[1] - 120 });
    var n: usize = 0;
    for (buffers.items[0..sorted.n]) |item| for (of_earth) |color| {
        n += @intFromBool(@as(layout.Size, @bitCast(item.s.size)).tint == @backingInt(color));
    };
    return n;
}

test "ground: on shallow and deep water nothing of earth lies or flies, on grass it does" {
    const grids = game_overworld.grids;
    const dry = try grass();
    for ([_][2]f32{
        dry, try middle_of(&grids.shallow), try middle_of(&grids.water),
    }, [_]bool{ true, false, false }) |at, has_earth| {
        errdefer std.debug.print("earth {}\n", .{has_earth});
        try gun_leaves(at, has_earth);
        try flag_leaves(at, has_earth);
        try anchor_leaves(at, has_earth);
        try cutlass_leaves(at, has_earth);
    }
}

// nothing but grass as far as any mark reaches
fn grass() ![2]f32 {
    const surfaces = &game_overworld.grids.surface;
    const w = world_grid.w;
    return for (3 * w + 4..surfaces.len - 4 * w) |i| {
        const whole = for (0..7) |row| {
            const from = i + row * w - 3 * w - 4;
            const nine = surfaces[from..][0..9];
            if (!std.mem.allEqual(@TypeOf(nine[0]), nine, .grass)) break false;
            for (from..from + 9) |tile| {
                if (game_overworld.grids.water.isSet(tile)) break;
                if (game_overworld.grids.shallow.isSet(tile)) break;
            } else continue;
            break false;
        } else true;
        if (whole) break game_overworld.tile_corner(i);
    } else error.NoSuchGround;
}

fn gun_leaves(at: [2]f32, has_earth: bool) !void {
    var buffers: Buffers = .{};
    var game = standing(at);
    game.player.hats.set = .navy;
    const add = view_form_pirate_gun.add;
    for ([_]Marks.Kind{ .crown, .scar, .plough, .furrow, .scorch, .turf, .dirt }) |kind| {
        errdefer std.debug.print("{t}\n", .{kind});
        game.runs.gun = .{ .awake = true };
        _ = game.runs.gun.marks.leave(now - 12, 0, .{
            .kind = kind,
            .at = .{ at[0] - 8, at[1] },
            .level = 1,
            .size = if (kind == .scorch) 9 else 1,
            .far = 24,
            .life = 6,
        });
        try t.expectEqual(has_earth, earth_in(&buffers, &game, at, add) > 0);
    }
}

fn flag_leaves(at: [2]f32, has_earth: bool) !void {
    var buffers: Buffers = .{};
    var game = standing(at);
    game.player.hats.set = .navy;
    for ([_]Colours.Mark.Kind{ .hem, .gust, .torn }) |kind| {
        errdefer std.debug.print("{t}\n", .{kind});
        game.runs.flag = .{ .awake = true };
        game.runs.flag.colours.leave(kind, 30, .{ .age = 6, .at = .{ at[0], at[1] }, .size = 9 });
        const drawn = earth_in(&buffers, &game, at, view_form_pirate_flag.add);
        try t.expectEqual(has_earth, drawn > 0);
    }
}

fn anchor_leaves(at: [2]f32, has_earth: bool) !void {
    var buffers: Buffers = .{};
    var game = standing(at);
    game.player.hats.set = .tricorn;
    for ([_]Breaks.Kind{ .hole, .column, .slab, .dirt, .dust }) |kind| {
        errdefer std.debug.print("{t}\n", .{kind});
        game.runs.anchor = .{ .awake = true };
        game.runs.anchor.marks.leave(now - 8, 0, .{
            .kind = kind,
            .at = at,
            .up = 2,
            .stage = 1,
            .count = 6,
            .size = if (kind == .dust) 7 else 1,
            .life = if (kind == .slab) 13 else 0,
        });
        const drawn = earth_in(&buffers, &game, at, view_form_pirate_anchor.add);
        try t.expectEqual(has_earth, drawn > 0);
    }
}

fn cutlass_leaves(at: [2]f32, has_earth: bool) !void {
    var buffers: Buffers = .{};
    var game = standing(at);
    game.player.hats.set = .navy;
    for ([_]Litter.What{ .{ .scar = .ball }, .gust, .{ .earth = .kicked } }) |what| {
        errdefer std.debug.print("{any}\n", .{what});
        game.runs.cutlass = .{ .awake = true };
        game.runs.cutlass.marks.leave(now - 9, 0, .{ .what = what, .at = at, .up = 9 });
        const drawn = earth_in(&buffers, &game, at, view_form_pirate_cutlass.add);
        try t.expectEqual(has_earth, drawn > 0);
    }
}

test "ground: a sheet by rows is the one px by px over a bank, none of its earth on the water" {
    const grids = game_overworld.grids;
    const w = world_grid.w;
    const bank = for (w..grids.surface.len - w) |i| {
        if (grids.surface[i] == .grass and !grids.shallow.isSet(i) and !grids.water.isSet(i) and
            grids.water.isSet(i + 2)) break game_overworld.tile_corner(i);
    } else return error.NoSuchGround;
    const cam = [2]f32{ bank[0] - 60, bank[1] - 60 };
    const game = Game.init();
    const ground: Ground = .of(&game, cam);
    try t.expect(ground.has_water);
    var rolls: number.Rolls = .init(5);
    var by_row: Layer = .{};
    var by_px: Layer = .{};
    for ([_]enum { earth, shade }{ .earth, .shade }) |part| {
        by_row.begin(cam);
        by_px.begin(cam);
        const rows: RowPen = .{ .layer = &by_row };
        const own = if (part == .earth) ground.earth(rows) else ground.shade(rows);
        const plain: RowPen = .{ .layer = &by_px };
        const single = if (part == .earth) ground.earth(plain) else ground.shade(plain);
        var wet: usize = 0;
        for (0..layout.tile_px) |line| {
            var row: [Weave.word]u8 = undefined;
            for (&row) |*color| color.* = @intCast(1 + rolls.below(15));
            const at = [2]i32{
                @intFromFloat(bank[0] - 5),
                @as(i32, @intFromFloat(bank[1])) + @as(i32, @intCast(line)),
            };
            own.put_row(at, ~@as(u64, 0), &row);
            for (row, 0..) |color, x| {
                const place = [2]f64{
                    @floatFromInt(at[0] + @as(i32, @intCast(x))), @floatFromInt(at[1]),
                };
                single.put(place[0], place[1], @fromBackingInt(@as(u4, @intCast(color))));
                if (!ground.is_wet(place)) continue;
                wet += 1;
                const shown = by_row.px[60 + line][55 + x];
                if (part == .earth) try t.expect(by_row.spans[60 + line].to < 55 + x or shown == 0);
            }
        }
        try t.expect(wet > 100);
        try t.expectEqualDeep(by_px.spans, by_row.spans);
        for (&by_px.px, &by_row.px, by_px.spans) |*want, *got, span| {
            if (span.from <= span.to) try t.expectEqualSlices(u6, want, got);
        }
    }
}

test "ground: a shade falls on grass, sand and water alike, and on what lies there" {
    const grids = game_overworld.grids;
    const game = Game.init();
    var layer: Layer = .{};
    const sand = game_overworld.tile_corner(std.mem.indexOfScalar(
        @TypeOf(grids.surface[0]),
        &grids.surface,
        .sand,
    ).?);
    for ([_][2]f32{ try grass(), sand, try middle_of(&grids.water) }) |place| {
        const cam = [2]f32{ place[0] - 60, place[1] - 60 };
        layer.begin(cam);
        const ground: Ground = .of(&game, cam);
        const pen = ground.stands(layer.lit_pen(), .{ place[0], place[1] });
        pen.put(place[0] + 1, place[1], .sand);
        const shade = ground.shade(layer.pen());
        for ([2]f32{ 0, 1 }) |x| shade.put(place[0] + x, place[1], .green);
        const row = layer.px[60][60..62];
        try t.expectEqual(Layer.shade_bit, row[0]);
        const lit = 16 | @as(u6, @backingInt(palette.Color.sand));
        try t.expectEqual(Layer.shade_bit | lit, row[1]);
    }
}

test "pirate in the sea: no row of what he holds, throws or changes in is under for itself" {
    for ([_]Hat{ .tricorn, .bicorn, .navy, .feather, .scarf }) |hat| {
        for ([_]input_control.Action{ .attack, .heavy, .morph }) |pressed| {
            var game = Game.init();
            game.mobs.n = 0;
            game.player.form = .pirate;
            game.player.hats.set = hat;
            game.player.hats.levels.set(hat, 3);
            game.skilltree.set_blade_level(fight_form_pirate.weapon_of(hat), 3);
            game.player.gain = 2;
            game.player.dir = .left;
            // water four tiles to each side
            test_util.feet_at(&game, test_util.open_sea() + fixed.from_px(.{ 64, 0 }));
            for (0..20) |_| game.step(.empty);
            game.step(test_util.press(pressed));
            var seen: usize = 0;
            for (0..60) |_| {
                game.step(.empty);
                seen += try all_stand(&game);
            }
            try t.expect(seen > 1000);
        }
    }
}

const Hat = @FieldType(@FieldType(@FieldType(Game, "player"), "hats"), "set");

// how many sprites were looked at
fn all_stand(game: *const Game) !usize {
    var buffers: Sorted.Buffers(20_000, Ground.max_shades * 5) = .{};
    var sorted = buffers.sorted();
    const feet = fixed.px_float(game.player.feet_middle());
    const cam = [2]f32{ feet[0] - 213, feet[1] - 120 };
    view_form_pirate_flag.add(&sorted, game, .{}, cam);
    view_form_pirate_gun.add(&sorted, game, .{}, cam);
    view_form_pirate_anchor.add(&sorted, game, .{}, cam);
    view_form_pirate_cutlass.add(&sorted, game, .{}, cam);
    view_form_pirate_captain.add(&sorted, game, .{}, cam);
    view_form_pirate_under.add(&sorted, game, cam);
    // of a thing that stands one row lies on its foot, no other says so of itself
    var on_foot: std.AutoHashMapUnmanaged(u32, f32) = .empty;
    defer on_foot.deinit(t.allocator);
    for (sorted.items[0..sorted.n]) |item| {
        const size: layout.Size = @bitCast(item.s.size);
        if (size.flat or size.feet_up != 0) continue;
        // one of the flag's men may stand on the beach
        if (!Ground.Sea.at(game, .{ item.s.x, item.key }).wet) continue;
        const row = try on_foot.getOrPutValue(t.allocator, @bitCast(item.key), item.s.y);
        try t.expectEqual(row.value_ptr.*, item.s.y);
    }
    return sorted.n;
}
