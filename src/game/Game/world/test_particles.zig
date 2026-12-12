//! tests: the particles the world and the player throw up

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const controls = @import("../../input/controls.zig");
const lighting = @import("../../world/lighting.zig");
const ambience = @import("../../audio/ambience.zig");
const combat = @import("../../fight/combat.zig");
const particles = @import("../../fx/particles.zig");
const Game = @import("../../Game.zig");
const world_particles = @import("particles.zig");
const test_util = @import("../test_util.zig");
const art_player = @import("../../art/player.zig");
const engine = @import("engine");
const particle_kinds = @import("../../fx/particles/kinds.zig");

// FIXME: the tests stand on fixed map tiles ({26, 30} is dust, {13, 11} grain, {61, 29} a
// cable ...; test_world.zig does the same): a map edit breaks them for no fault. A search for
// the first tile of the wanted surface or thing (a test_util helper) keeps them map proof
test "particles: a run kicks up the ground behind the feet, by what it is made of" {
    const t = std.testing;
    const Case = struct { tile: [2]i32, kind: particle_kinds.Id };
    for ([_]Case{
        .{ .tile = .{ 26, 30 }, .kind = .dust },
        .{ .tile = .{ 13, 11 }, .kind = .grain },
        .{ .tile = .{ 40, 26 }, .kind = .blade },
        .{ .tile = .{ 32, 17 }, .kind = .drop },
    }) |c| {
        var g = Game.init(&overworld.baked);
        g.weather_forced = .{};
        g.teleport(c.tile[0], c.tile[1]);
        var run = test_util.press(.right);
        run.insert(.run);
        var seen: usize = 0;
        var behind = true;
        for (0..60) |_| {
            g.step(run);
            seen = @max(seen, g.parts.count(c.kind));
            const x = g.player.feet_middle()[0];
            for (0..g.parts.n) |i| {
                const k = g.parts.kind[i];
                if (k == c.kind and k != .drop) behind = behind and g.parts.ground(i)[0] < x + 4;
            }
        }
        try t.expect(seen > 0);
        try t.expect(behind);
    }
    var g = Game.init(&overworld.baked);
    g.teleport(26, 30);
    g.step(test_util.press(.roll));
    try t.expect(g.parts.count(.dust) >= 2);
}

test "particles: the same inputs give the same particles (replays, golden frames)" {
    var a = Game.init(&overworld.baked);
    var b = Game.init(&overworld.baked);
    for ([_]*Game{ &a, &b }) |g| {
        g.teleport(26, 30);
        g.day_tick = 22 * lighting.ticks_per_hour;
        _ = g.inventory.add(.lantern, 1);
        if (g.inventory.held() != .lantern) g.inventory.put_left(.lantern);
        g.weather_forced = .{ .kind = .rain, .strength = 1 };
    }
    var run = test_util.press(.right);
    run.insert(.run);
    for (0..240) |i| {
        const moving: controls.Actions = if (i < 120) run else .empty;
        const in: controls.Actions = if (i % 50 == 10) test_util.press(.roll) else moving;
        a.step(in);
        b.step(in);
        try std.testing.expectEqual(a.parts.n, b.parts.n);
        for (0..a.parts.n) |k| {
            const want = particles.sprite(&a.parts, k);
            try std.testing.expectEqual(want, particles.sprite(&b.parts, k));
        }
    }
}

test "particles: a pounce lands in earth, a swing cuts grass, the cable sparks with its crackle" {
    const t = std.testing;
    var g = Game.init(&overworld.baked);
    g.weather_forced = .{};
    g.teleport(40, 26);
    g.player.form = .wolf;
    g.player.mode = .run;
    g.step(test_util.press(.heavy));
    var clods: usize = 0;
    for (0..60) |_| {
        g.step(.empty);
        clods = @max(clods, g.parts.count(.clod));
    }
    try t.expect(clods >= 4);
    var h = Game.init(&overworld.baked);
    h.weather_forced = .{};
    h.teleport(40, 26);
    h.step(test_util.press(.attack));
    var blades: usize = 0;
    for (0..20) |_| {
        h.step(.empty);
        blades = @max(blades, h.parts.count(.blade));
    }
    try t.expect(blades >= 2);
    var c = Game.init(&overworld.baked);
    c.weather_forced = .{};
    c.teleport(61, 29);
    c.mobs.n = 0;
    while (!ambience.cable_spark(c.tick)) c.step(.empty);
    c.step(.empty);
    try t.expect(c.sounds.contains(.spark));
    try t.expectEqual(@as(usize, 1), c.parts.count(.arc));
    try t.expect(c.parts.count(.zap) >= 4 and c.parts.count(.zap) <= 4 + world_particles.zap_extra);
}

test "particles: wet crowns drip after rain, the lantern spits embers after dark" {
    const t = std.testing;
    var g = Game.init(&overworld.baked);
    g.weather_forced = .{ .kind = .rain, .strength = 1 };
    g.teleport(47, 24);
    for (0..480) |_| g.step(.empty);
    g.weather_forced = .{};
    var drips: usize = 0;
    for (0..72) |_| {
        g.step(.empty);
        drips += g.parts.count(.drip);
    }
    try t.expect(drips > 0);
    g.vitals.wetness = 0;
    g.day_tick = 23 * lighting.ticks_per_hour;
    for (0..60) |_| g.step(.empty);
    try t.expectEqual(@as(usize, 0), g.parts.count(.ember));
    _ = g.inventory.add(.lantern, 1);
    if (g.inventory.held() != .lantern) g.inventory.put_left(.lantern);
    var embers: usize = 0;
    for (0..120) |_| {
        g.step(.empty);
        embers = @max(embers, g.parts.count(.ember));
    }
    try t.expect(embers > 0);
    var m = Game.init(&overworld.baked);
    m.weather_forced = .{};
    m.teleport(37, 29);
    m.day_tick = 9 * lighting.ticks_per_hour;
    for (0..400) |_| m.step(.empty);
    try t.expect(m.parts.count(.mote) >= 3);
    m.weather_forced = .{ .kind = .rain, .strength = 1 };
    for (0..400) |_| m.step(.empty);
    try t.expectEqual(@as(usize, 0), m.parts.count(.mote));
}

test "a blade hit shows its level's look at the contact, three frames, mirrored facing left" {
    const t = std.testing;
    const twigs = [3][2]@import("../../skilltree/nodes.zig").Id{
        .{ .hedgecutter_rule, .hedgecutter_art },
        .{ .bridgebreaker_rule, .bridgebreaker_art },
        .{ .wren_rule, .wren_art },
    };
    const blades = [_]combat.Weapon{ .hedgecutter, .bridgebreaker, .wren };
    for (blades, twigs) |w, twig| for (0..3) |level| {
        var g = Game.init_plain(&overworld.baked);
        g.player.weapon = w;
        g.player.dir = if (level == 1) .left else .right;
        for (twig[0..level]) |node| g.skilltree.owned.insert(node);
        world_particles.blade_hit(&g, .{ 200, 200 }, 210, .{ 180, 204 });
        try t.expectEqual(@as(usize, 1), g.parts.count(.blade_hit));
        try t.expectEqual(w == .bridgebreaker and level == 2, g.parts.count(.paint) > 0);
        var i: usize = 0;
        while (g.parts.kind[i] != .blade_hit) i += 1;
        var cells: [art_player.sword.hit_frames]u32 = undefined;
        for (&cells, 0..) |*c, f| {
            g.parts.age[i] = @intCast(f * g.parts.life[i] / art_player.sword.hit_frames);
            const cell: engine.layout.Cell = @bitCast(particles.sprite(&g.parts, i).cell);
            try t.expectEqual(level == 1, cell.flip);
            c.* = particles.sprite(&g.parts, i).cell;
        }
        try t.expect(cells[0] != cells[1] and cells[1] != cells[2]);
    };
    var g = Game.init_plain(&overworld.baked);
    g.player.weapon = .fire;
    world_particles.blade_hit(&g, .{ 200, 200 }, 210, .{ 180, 204 });
    try t.expectEqual(@as(usize, 0), g.parts.count(.blade_hit));
}

test "Reach's heavies ring the bell's hit at every level, its jabs hit as their level" {
    const t = std.testing;
    for (0..art_player.sword.looks) |level| for (
        [_]combat.Move{ .light1, .heavy, .heavy2 },
    ) |move| {
        var g = Game.init_plain(&overworld.baked);
        g.player.weapon = .reach;
        g.player.move = move;
        g.player.dir = .right;
        g.skilltree.set_blade_level(.reach, @intCast(level + 1));
        world_particles.blade_hit(&g, .{ 200, 200 }, 210, .{ 180, 204 });
        var i: usize = 0;
        while (g.parts.kind[i] != .blade_hit) i += 1;
        const want: art_player.sword.BladeLook = if (move == .light1) @intCast(level) else 1;
        const shown: engine.layout.Cell = @bitCast(particles.sprite(&g.parts, i).cell);
        const drawn: engine.layout.Cell = @bitCast(
            art_player.sword.hit(art_player.sword.reach, want, 0).cell,
        );
        try t.expectEqual([2]u32{ drawn.tx, drawn.ty }, [2]u32{ shown.tx, shown.ty });
    };
}
