//! the clouds over the world: each kind's dithered 8 px patches, musk only to the wolf's nose

const engine_vecmath = @import("engine:vecmath.zig");
const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const art_cloud = @import("../../art/cloud.zig");
const WorldClouds = @import("../../world/Clouds.zig");
const Game = @import("../../Game.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const world_grid = @import("../../world/grid.zig");
const Player = @import("../../Player.zig");

// each kind's patches: smoke and mist share the haze patches; scent shows to nobody
const looks = std.EnumArray(WorldClouds.Kind, ?art_cloud.Look).init(.{
    .smoke = .{ .first = 0, .levels = 4, .tint = .snow },
    .dust = .{ .first = 4, .levels = 3, .tint = .sand },
    .mist = .{ .first = 0, .levels = 4, .tint = .sky },
    .chaff = .{ .first = 7, .levels = 3, .tint = .rust },
    .scent = null,
    .musk = .{ .first = 10, .levels = 2, .tint = .pink },
});

// the kinds every form sees; musk joins them for the wolf
const seen_kinds = blk: {
    var kinds: u32 = 0;
    for (std.enums.values(WorldClouds.Kind)) |kind| {
        if (looks.get(kind) != null and kind != .musk) kinds |= WorldClouds.nibble(kind);
    }
    break :blk kinds;
};

// a patch shows from this density on, so a cloud's rim thins out instead of ending square
const faint_density = 1.0;

pub fn draw(
    out: []engine_shader_layout.Sprite,
    clouds: *const WorldClouds,
    player: *const Player,
    cam: [2]f32,
    view: [2]f32,
) usize {
    const frame: u8 = @intFromFloat(@floor(clouds.slide / art_cloud.slide_px));
    const wolf = player.form == .wolf;
    const patch: f32 = art_cloud.patch_px;
    var n: usize = 0;
    if (!clouds.live) return 0;
    const seen = seen_kinds | if (wolf) WorldClouds.nibble(.musk) else 0;
    const first = [2]f32{ @floor(cam[0] / patch) * patch, @floor(cam[1] / patch) * patch };
    const window = [2][2]i32{
        .{ WorldClouds.first_tile(first[0]), WorldClouds.first_tile(first[1]) },
        .{
            WorldClouds.first_tile(cam[0] + view[0] + patch) + 1,
            WorldClouds.first_tile(cam[1] + view[1] + patch) + 1,
        },
    };
    const held = clouds.holding(seen, window) orelse return 0;
    var y = first[1];
    while (y < cam[1] + view[1]) : (y += patch) {
        const ty = WorldClouds.first_tile(y + patch / 2);
        if (ty + 1 < held[0][1] or ty > held[1][1]) continue;
        var x = first[0];
        while (x < cam[0] + view[0]) : (x += patch) {
            const tx = WorldClouds.first_tile(x + patch / 2);
            if (tx + 1 < held[0][0] or tx > held[1][0]) continue;
            const mid = [2]f32{ x + patch / 2, y + patch / 2 };
            const near = clouds.patch(mid);
            if (near.empty()) continue;
            for (std.enums.values(WorldClouds.Kind)) |kind| {
                const look = looks.getPtrConst(kind).* orelse continue;
                if (kind == .musk and !wolf) continue;
                const density = near.sample(kind);
                if (density < faint_density) continue;
                if (n == out.len) return n;
                const cell = art_cloud.patch(look, level_of(density, look.levels), frame);
                const sprite = engine_sheet_cell.sprite(x, y, cell, 1, 1);
                const flat = engine_sheet_cell.flat(sprite);
                out[n] = engine_sheet_cell.tinted(flat, @backingInt(look.tint));
                n += 1;
            }
        }
    }
    return n;
}

fn level_of(density: f32, levels: u8) u8 {
    const level: u8 = @intFromFloat(@ceil(density * @as(
        f32,
        @floatFromInt(levels),
    ) / WorldClouds.most));
    return std.math.clamp(level, 1, levels);
}

fn drawn(game: *const Game, buf: []engine_shader_layout.Sprite) []engine_shader_layout.Sprite {
    const at = engine_vecmath.middle(game.player.feet());
    const view = [2]f32{ 320, 180 };
    return buf[0..draw(buf, &game.clouds, &game.player, .{ at[0] - 160, at[1] - 90 }, view)];
}

fn count_tint(list: []const engine_shader_layout.Sprite, color: @import("palette").Color) usize {
    var n: usize = 0;
    for (list) |sprite| n += @intFromBool(
        @as(engine_shader_layout.Size, @bitCast(sprite.size)).tint == @backingInt(color),
    );
    return n;
}

test "each cloud kind draws flat patches in its own tint; scent never, musk only to the wolf" {
    const t = std.testing;
    var game = Game.init_plain();
    game.clouds = .{};
    const feet = engine_vecmath.middle(game.player.feet());
    const open: world_grid.Tiles.Solid = @splat(false);
    var buf: [1024]engine_shader_layout.Sprite = undefined;
    for (std.enums.values(WorldClouds.Kind)) |kind| {
        game.clouds = .{};
        game.clouds.add(&open, kind, .{ feet[0] + 32, feet[1] }, WorldClouds.most);
        game.player.form = .human;
        const list = drawn(&game, &buf);
        const look = looks.get(kind) orelse {
            try t.expectEqual(@as(usize, 0), list.len);
            continue;
        };
        if (kind == .musk) {
            try t.expectEqual(@as(usize, 0), list.len);
            game.player.form = .wolf;
        }
        const shown = drawn(&game, &buf);
        try t.expect(shown.len >= 4);
        try t.expectEqual(shown.len, count_tint(shown, look.tint));
        for (shown) |sprite| try t.expect(@as(
            engine_shader_layout.Size,
            @bitCast(sprite.size),
        ).flat);
    }
}

test "a thick cloud draws its thickest patch at the middle, thinner ones at the rim" {
    const t = std.testing;
    try t.expectEqual(@as(u8, 4), level_of(WorldClouds.most, 4));
    try t.expectEqual(@as(u8, 1), level_of(faint_density, 4));
    try t.expectEqual(@as(u8, 2), level_of(WorldClouds.smoked_at, 4));
    try t.expectEqual(@as(u8, 3), level_of(WorldClouds.most, 3));
}

const Source = struct { kind: WorldClouds.Kind, amount: u4, ticks: u32, most: usize };

// drawn 8 px patches of a kind round `at` (the sampled density at least faint_density)
fn footprint(clouds: *const WorldClouds, kind: WorldClouds.Kind, at: [2]f32) usize {
    const patch: f32 = art_cloud.patch_px;
    var n: usize = 0;
    var y = @floor((at[1] - 160) / patch) * patch;
    while (y < at[1] + 160) : (y += patch) {
        var x = @floor((at[0] - 240) / patch) * patch;
        while (x < at[0] + 80) : (x += patch) {
            const density = clouds.sample(kind, .{ x + patch / 2, y + patch / 2 });
            n += @intFromBool(density >= faint_density);
        }
    }
    return n;
}

// the user 2026-12-09: "smaller ... less ground but dont reduce too much"; measured before the
// cut (patches at most): cut chaff 16, arc smoke 7, bang dust 12, a mist step's trail 49
test "a single source's cloud covers little ground, calm or windy, and still shows" {
    const open: world_grid.Tiles.Solid = @splat(false);
    const bodies: WorldClouds.Bodies = .empty;
    const at = [2]f32{ 40 * 16 + 8, 30 * 16 + 8 };
    const sources = [_]Source{
        .{ .kind = .chaff, .amount = 7, .ticks = 1, .most = 12 },
        .{ .kind = .mist, .amount = 2, .ticks = 1, .most = 4 },
        .{ .kind = .smoke, .amount = 3, .ticks = 1, .most = 4 },
        .{ .kind = .dust, .amount = 5, .ticks = 1, .most = 8 },
        .{ .kind = .mist, .amount = 2, .ticks = 12, .most = 32 },
    };
    for (sources) |source| for ([_]f32{ 1, 2 }) |strength| {
        var clouds: WorldClouds = .{};
        var most: usize = 0;
        for (1..481) |tick| {
            const trail = [2]f32{ at[0] - @as(f32, @floatFromInt(tick)) * 3, at[1] };
            if (tick <= source.ticks) clouds.add(&open, source.kind, trail, source.amount);
            clouds.step(.{
                .tick = @intCast(tick),
                .strength = strength,
                .at = at,
                .cover = &open,
                .bodies = &bodies,
            });
            most = @max(most, footprint(&clouds, source.kind, at));
        }
        try std.testing.expect(most > 0 and most <= source.most);
    };
}

// every patch of the view sampled, no tile skipped: what draw must match
fn every_patch(clouds: *const WorldClouds, wolf: bool, cam: [2]f32, view: [2]f32) usize {
    const patch: f32 = art_cloud.patch_px;
    var n: usize = 0;
    var y = @floor(cam[1] / patch) * patch;
    while (y < cam[1] + view[1]) : (y += patch) {
        var x = @floor(cam[0] / patch) * patch;
        while (x < cam[0] + view[0]) : (x += patch) {
            for (std.enums.values(WorldClouds.Kind)) |kind| {
                if (looks.get(kind) == null or (kind == .musk and !wolf)) continue;
                const density = clouds.sample(kind, .{ x + patch / 2, y + patch / 2 });
                n += @intFromBool(density >= faint_density);
            }
        }
    }
    return n;
}

test "skipping the tiles without a seen cloud draws every patch a full sweep draws" {
    const open: world_grid.Tiles.Solid = @splat(false);
    const bodies: WorldClouds.Bodies = .empty;
    var clouds: WorldClouds = .{};
    const sources = [_]struct { WorldClouds.Kind, [2]f32 }{
        .{ .dust, .{ 300, 200 } },
        .{ .smoke, .{ 8, 8 } },
        .{ .scent, .{ 600, 400 } },
        .{ .musk, .{ 700, 300 } },
        .{ .chaff, .{ 1530, 1020 } },
    };
    for (sources) |source| clouds.add(&open, source[0], source[1], WorldClouds.most);
    for (1..61) |tick| clouds.step(.{
        .tick = @intCast(tick),
        .strength = 1,
        .at = .{ 600, 400 },
        .cover = &open,
        .bodies = &bodies,
    });
    var player = Player.init(engine_fixed.from_floats(.{ 0, 0 }));
    var buf: [2048]engine_shader_layout.Sprite = undefined;
    const view = [2]f32{ 329, 180 };
    var drawn_any: usize = 0;
    for ([_]bool{ false, true }) |wolf| {
        player.form = if (wolf) .wolf else .human;
        var y: f32 = -150;
        while (y < world_grid.h * engine_shader_layout.tile_px) : (y += 43) {
            var x: f32 = -300;
            while (x < world_grid.w * engine_shader_layout.tile_px) : (x += 61) {
                const want = every_patch(&clouds, wolf, .{ x, y }, view);
                try std.testing.expectEqual(want, draw(&buf, &clouds, &player, .{ x, y }, view));
                drawn_any += want;
            }
        }
    }
    try std.testing.expect(drawn_any > 0);
}
