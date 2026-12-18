//! the clouds over the world: each kind's dithered 8 px patches, musk only to the wolf's nose

const std = @import("std");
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
    // FIXME perf: every frame walks every 8 px patch of the view (~940 at 320x180), 4 bounds
    //   checked cell reads each, even with no cloud on the map (the common frame): 1.3 us release,
    //   ~22 us debug
    //   fix: Clouds keeps a live cell count (step, add, clear) and draw returns 0 when it is 0
    //   gain: 1.2 us release, 20 us debug on cloudless frames
    var y = @floor(cam[1] / patch) * patch;
    while (y < cam[1] + view[1]) : (y += patch) {
        var x = @floor(cam[0] / patch) * patch;
        while (x < cam[0] + view[0]) : (x += patch) {
            const mid = [2]f32{ x + patch / 2, y + patch / 2 };
            if (!clouds.any_near(mid)) continue;
            for (std.enums.values(WorldClouds.Kind)) |kind| {
                const look = looks.get(kind) orelse continue;
                if (kind == .musk and !wolf) continue;
                // FIXME perf: per cloudy patch any_near reads 4 bounds checked cells, then each of
                //   the 4-5 drawn kinds reads the same 4 words again and redoes the floor, u and v:
                //   20-24 reads where 4 do
                //   fix: read the 4 words once a patch (any_near becomes c00|c10|c01|c11 == 0),
                //   unpack to @Vector(8, f32), lerp once, the kind loop an inline for
                //   gain: measured 32.1k -> 21.7k tsc over 1190 patches
                //   (probe/micro-view/world/cloud_fused.zig), byte identical: ~3 us a heavy cloud
                //   frame
                const density = clouds.sample(kind, mid);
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
    const at = game.player.feet_middle();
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
    const feet = game.player.feet_middle();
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
