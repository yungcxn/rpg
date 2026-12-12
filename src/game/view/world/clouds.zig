//! the clouds over the world: each kind's dithered 8 px patches, musk only to the wolf's nose

const std = @import("std");
const art_clouds = @import("../../art/clouds.zig");
const Clouds = @import("../../world/Clouds.zig");
const Game = @import("../../Game.zig");

// each kind's patches: smoke and mist share the haze patches; scent shows to nobody
const looks = std.EnumArray(Clouds.Kind, ?art_clouds.Look).init(.{
    .smoke = .{ .first = 0, .levels = 4, .tint = .snow },
    .dust = .{ .first = 4, .levels = 3, .tint = .sand },
    .mist = .{ .first = 0, .levels = 4, .tint = .sky },
    .chaff = .{ .first = 7, .levels = 3, .tint = .rust },
    .scent = null,
    .musk = .{ .first = 10, .levels = 2, .tint = .pink },
});

// a patch shows from this density on, so a cloud's rim thins out instead of ending square
const faint = 1.0;

pub fn draw(out: []engine.layout.Sprite, game: *const Game, cam: [2]f32, view: [2]f32) usize {
    const d = &game.clouds;
    const frame: u8 = @intFromFloat(@floor(d.slide / art_clouds.slide_px));
    const wolf = game.player.form == .wolf;
    const p: f32 = art_clouds.patch_px;
    var n: usize = 0;
    var y = @floor(cam[1] / p) * p;
    while (y < cam[1] + view[1]) : (y += p) {
        var x = @floor(cam[0] / p) * p;
        while (x < cam[0] + view[0]) : (x += p) {
            const mid = [2]f32{ x + p / 2, y + p / 2 };
            if (!d.any_near(mid)) continue;
            for (std.enums.values(Clouds.Kind)) |kind| {
                const look = looks.get(kind) orelse continue;
                if (kind == .musk and !wolf) continue;
                const v = d.sample(kind, mid);
                if (v < faint) continue;
                if (n == out.len) return n;
                const c = art_clouds.patch(look, level_of(v, look.levels), frame);
                const s = engine.cell.sprite(x, y, c, 1, 1);
                out[n] = tinted(engine.cell.flat(s), look.tint);
                n += 1;
            }
        }
    }
    return n;
}

fn level_of(v: f32, levels: u8) u8 {
    const l: u8 = @intFromFloat(@ceil(v * @as(f32, @floatFromInt(levels)) / Clouds.most));
    return std.math.clamp(l, 1, levels);
}

fn tinted(s: engine.layout.Sprite, color: @import("palette").Color) engine.layout.Sprite {
    var out = s;
    var size: engine.layout.Size = @bitCast(s.size);
    size.tint = @backingInt(color);
    out.size = @bitCast(size);
    return out;
}

const overworld = @import("../../world/overworld.zig");
const engine = @import("engine");
const grid = @import("../../world/overworld/grid.zig");

fn drawn(g: *const Game, buf: []engine.layout.Sprite) []engine.layout.Sprite {
    const at = g.player.feet_middle();
    const view = [2]f32{ 320, 180 };
    return buf[0..draw(buf, g, .{ at[0] - 160, at[1] - 90 }, view)];
}

fn count_tint(list: []const engine.layout.Sprite, color: @import("palette").Color) usize {
    var n: usize = 0;
    for (list) |s| n += @intFromBool(
        @as(engine.layout.Size, @bitCast(s.size)).tint == @backingInt(color),
    );
    return n;
}

test "each cloud kind draws flat patches in its own tint; scent never, musk only to the wolf" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.clouds = .{};
    const me = g.player.feet_middle();
    const open: grid.Tiles.Solid = @splat(false);
    var buf: [1024]engine.layout.Sprite = undefined;
    for (std.enums.values(Clouds.Kind)) |kind| {
        g.clouds = .{};
        g.clouds.add(&open, kind, .{ me[0] + 32, me[1] }, Clouds.most);
        g.player.form = .human;
        const list = drawn(&g, &buf);
        const look = looks.get(kind) orelse {
            try t.expectEqual(@as(usize, 0), list.len);
            continue;
        };
        if (kind == .musk) {
            try t.expectEqual(@as(usize, 0), list.len);
            g.player.form = .wolf;
        }
        const shown = drawn(&g, &buf);
        try t.expect(shown.len >= 4);
        try t.expectEqual(shown.len, count_tint(shown, look.tint));
        for (shown) |s| try t.expect(@as(engine.layout.Size, @bitCast(s.size)).flat);
    }
}

test "a thick cloud draws its thickest patch at the middle, thinner ones at the rim" {
    const t = std.testing;
    try t.expectEqual(@as(u8, 4), level_of(Clouds.most, 4));
    try t.expectEqual(@as(u8, 1), level_of(faint, 4));
    try t.expectEqual(@as(u8, 2), level_of(Clouds.smoked_at, 4));
    try t.expectEqual(@as(u8, 3), level_of(Clouds.most, 3));
}

const Source = struct { kind: Clouds.Kind, amount: u4, ticks: u32, most: usize };

// drawn 8 px patches of a kind round `at` (the view's rule: the sampled density at least faint)
fn footprint(d: *const Clouds, kind: Clouds.Kind, at: [2]f32) usize {
    const p: f32 = art_clouds.patch_px;
    var n: usize = 0;
    var y = @floor((at[1] - 160) / p) * p;
    while (y < at[1] + 160) : (y += p) {
        var x = @floor((at[0] - 240) / p) * p;
        while (x < at[0] + 80) : (x += p) {
            n += @intFromBool(d.sample(kind, .{ x + p / 2, y + p / 2 }) >= faint);
        }
    }
    return n;
}

// the user 2026-12-09: "smaller ... less ground but dont reduce too much"; measured before the
// cut (patches at most): cut chaff 16, arc smoke 7, bang dust 12, a mist step's trail 49
test "a single source's cloud covers little ground, calm or windy, and still shows" {
    const open: grid.Tiles.Solid = @splat(false);
    const bodies: Clouds.Bodies = .empty;
    const at = [2]f32{ 40 * 16 + 8, 30 * 16 + 8 };
    const sources = [_]Source{
        .{ .kind = .chaff, .amount = 7, .ticks = 1, .most = 12 },
        .{ .kind = .mist, .amount = 2, .ticks = 1, .most = 4 },
        .{ .kind = .smoke, .amount = 3, .ticks = 1, .most = 4 },
        .{ .kind = .dust, .amount = 5, .ticks = 1, .most = 8 },
        .{ .kind = .mist, .amount = 2, .ticks = 12, .most = 32 },
    };
    for (sources) |s| for ([_]f32{ 1, 2 }) |strength| {
        var d: Clouds = .{};
        var most: usize = 0;
        for (1..481) |tick| {
            const trail = [2]f32{ at[0] - @as(f32, @floatFromInt(tick)) * 3, at[1] };
            if (tick <= s.ticks) d.add(&open, s.kind, trail, s.amount);
            d.step(.{
                .tick = @intCast(tick),
                .strength = strength,
                .at = at,
                .cover = &open,
                .bodies = &bodies,
            });
            most = @max(most, footprint(&d, s.kind, at));
        }
        try std.testing.expect(most > 0 and most <= s.most);
    };
}
