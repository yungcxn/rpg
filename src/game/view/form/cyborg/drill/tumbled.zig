//! a small foe thrown end over end or held askew: its own cell turned, px by px

const std = @import("std");
const palette = @import("palette");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../../Game.zig");
const Layer = @import("../../../fight/Layer.zig");
const view_mob = @import("../../../mob.zig");
const base_sheet = @import("../../../../art/base/sheet.zig");
const Scratch = @import("../../../../art/form/cyborg/Scratch.zig");
const Purse = @import("../Purse.zig");
const columns = @import("columns.zig");

/// what one of them costs at most
pub const max_sprites = 260;

const cell_px = 64;
const half = cell_px / 2;
const window = cell_px * 3 / 2;

// `sides`: the columns it has ink in
const Cut = struct {
    // of these only `size` are written
    px: [cell_px][cell_px]u8,
    size: [2]f64,
    top: usize,
    feet: usize,
    sides: [2]usize,
};

/// in place of `sprite`, the foe as it is drawn now; false: it does not tumble
pub fn add(sorted: *Sorted, game: *const Game, i: usize, sprite: layout.Sprite, key: f32) bool {
    if (!game.runs.drill.awake) return false;
    const turn = game.runs.drill.tumble_of(i, game.tick) orelse return false;
    return lay(sorted, game, i, sprite, key, turn, .eighths);
}

/// how finely a turn is seen: thrown he goes over in jerks, in a hand he hangs as he hangs
const Fine = enum { eighths, whole };

/// in place of `sprite`, the foe turned over by `turn` of a whole one; false: he stands, or is too
/// big for it
pub fn lay(
    sorted: *Sorted,
    game: *const Game,
    i: usize,
    sprite: layout.Sprite,
    key: f32,
    turn: f32,
    fine: Fine,
) bool {
    const seen: f32 = switch (fine) {
        .eighths => 8,
        .whole => angles,
    };
    const angle: usize = @intFromFloat(@mod(@round(turn * seen) * (angles / seen), angles));
    const size: layout.Size = @bitCast(sprite.size);
    const fits = @max(size.w, size.h) <= cell_px / layout.tile_px and !size.second_page;
    var skins: [view_mob.most_skins]layout.Sprite = undefined;
    if (angle == 0 or !fits or view_mob.skins(game, i, &skins) > 0) return false;

    var cut: Cut = undefined;
    takes(&cut, sprite, size);
    var layer: Layer = undefined;
    var scratch: Scratch = undefined;
    const middle_row = (cut.top + cut.feet) / 2;
    const middle = [2]f64{
        @floatFromInt(@as(i32, size.w) * (layout.tile_px / 2) + size.feet_x),
        @floatFromInt(middle_row),
    };
    const center = [2]f64{ @floor(sprite.x) + middle[0], @floor(sprite.y) + middle[1] };
    const corner = [2]f64{ center[0] - window / 2, center[1] - window / 2 };
    layer.begin(.{ @floatCast(corner[0]), @floatCast(corner[1]) });
    var purse: Purse = .{ .sorted = sorted, .layer = &layer, .left = max_sprites };
    shade(&purse, fixed.px_float(game.mobs.feet(i)), key);

    scratch.begin(corner, .{ window, window });
    turned(&scratch, &cut, center, middle, angle);
    scratch.lay(layer.lit_pen(), .ink, std.math.inf(f64));
    columns.pay(&purse, key);
    purse.pay(key, max_sprites, .{});
    return true;
}

// its px as it stands, in the colours it is seen in now
fn takes(cut: *Cut, sprite: layout.Sprite, size: layout.Size) void {
    const shown: layout.Cell = @bitCast(sprite.cell);
    const map = palette.map_of(@fromBackingInt(@intCast(shown.tint)));
    const wide = @as(usize, size.w) * layout.tile_px;
    const high = @as(usize, size.h) * layout.tile_px;
    cut.size = .{ to_float(wide), to_float(high) };
    cut.top = high;
    cut.sides = .{ wide, 0 };
    cut.feet = high - 1 - @as(usize, @intCast(@max(0, size.feet_up)));
    for (cut.px[0..high], 0..) |*line, row| {
        for (line[0..wide], 0..) |*own, column| {
            const across = if (shown.flip) wide - 1 - column else column;
            const index = base_sheet.pixel(
                @as(usize, shown.tx) * layout.tile_px + across,
                @as(usize, shown.ty) * layout.tile_px + row,
            );
            own.* = if (index == 0) 0 else @backingInt(map[index]);
            if (index == 0) continue;
            cut.top = @min(cut.top, row);
            cut.sides = .{ @min(cut.sides[0], column), @max(cut.sides[1], column) };
        }
    }
}

const angles = 64;
const cosines = blk: {
    var out: [angles]f64 = undefined;
    for (&out, 0..) |*own, i| own.* = @cos(std.math.tau * @as(f64, @floatFromInt(i)) / angles);
    for (0..4) |quarter| out[quarter * angles / 4] = ([4]f64{ 1, 0, -1, 0 })[quarter];
    break :blk out;
};

fn turned(on: *Scratch, cut: *const Cut, center: [2]f64, from: [2]f64, angle: usize) void {
    const cosine = cosines[angle];
    const sine = cosines[(angle + angles * 3 / 4) % angles];
    const across = @max(from[0] - to_float(cut.sides[0]), to_float(cut.sides[1]) - from[0]);
    const up = @max(from[1] - to_float(cut.top), to_float(cut.feet) - from[1]);
    const reach = @min(half, @ceil(@sqrt(across * across + up * up)) + 1);
    var dy: f64 = -reach;
    while (dy <= reach) : (dy += 1) {
        var dx: f64 = -reach;
        while (dx <= reach) : (dx += 1) {
            const x = from[0] + @round(dx * cosine + dy * sine);
            const y = from[1] + @round(dy * cosine - dx * sine);
            if (x < 0 or y < 0 or x >= cut.size[0] or y >= cut.size[1]) continue;
            const index = cut.px[@intFromFloat(y)][@intFromFloat(x)];
            if (index == 0) continue;
            const tone: palette.Color = @fromBackingInt(@intCast(index));
            on.put(center[0] + dx, center[1] + dy, tone);
        }
    }
}

fn to_float(n: usize) f64 {
    return @floatFromInt(n);
}

// drawn so it throws no shadow of the sun: the dark under it on the grass
fn shade(purse: *Purse, feet: [2]f32, key: f32) void {
    const pen = purse.layer.lit_pen();
    for ([2]f64{ 7, 5 }, 1..) |wide, down| {
        const y = feet[1] + to_float(down);
        var dx = -wide;
        while (dx <= wide) : (dx += 1) pen.put(feet[0] + dx, y, .navy);
    }
    purse.pay(@min(key, @as(f32, @floatFromInt(purse.layer.corner[1]))), 4, .{});
}

test "tumbled: thrown, it goes over once and stands as it stood, the fifth shows its sides" {
    const t = std.testing;
    const test_util = @import("../../../../system/test_util.zig");
    const test_wheel = @import("../../../../system/weapon/test_wheel.zig");
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.player.form = .cyborg;
    game.skilltree.arms_undrawn = true;
    game.skilltree.put_arm_level(.drill, 3);
    game.player.arms.held = .drill;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    for (0..45) |_| game.step(.initOne(.heavy));
    test_wheel.placed(&game, .crab, 6, .{
        .{ 20, 0 }, .{ -20, 0 }, .{ 10, 8 }, .{ -10, 8 }, .{ 12, -8 }, .{ -12, -8 },
    });
    var buffers: Sorted.Buffers(1024, 0) = .{};
    var most: usize = 0;
    var at_once: usize = 0;
    var last: f32 = 0;
    var upside_down = false;
    var turned_ticks: usize = 0;
    for (0..60) |_| {
        for (0..6) |i| game.mobs.hp[i] = 10_000;
        game.step(.empty);
        var tumble: usize = 0;
        for (0..6) |i| {
            const turn = game.runs.drill.tumble_of(i, game.tick) orelse continue;
            tumble += 1;
            try t.expect(@abs(turn) <= 1);
            last = @max(last, @abs(turn));
            upside_down = upside_down or @abs(@abs(turn) - 0.5) < 0.03;
            var sorted = buffers.sorted();
            const drawn = add(&sorted, &game, i, view_mob.sprite(&game, i), 1);
            // as it leaves the ground and as it comes back it stands
            const stands = @abs(turn) < 0.06 or @abs(turn) > 0.94;
            try t.expect(drawn != stands or @abs(@abs(turn) - 0.94) < 0.01);
            most = @max(most, sorted.n);
            turned_ticks += @intFromBool(drawn);
        }
        at_once = @max(at_once, tumble);
    }
    errdefer std.debug.print("M tumbled {d} ticks, most {d}\n", .{ turned_ticks, most });
    try t.expectEqual(4, at_once);
    try t.expect(upside_down and last > 0.95 and turned_ticks > 100);
    try t.expect(most > 60 and most < max_sprites);
}
