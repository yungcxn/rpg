//! tests: the particles the world and the player throw up

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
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

// open tiles of one ground a run test needs ahead of it
const run_tiles = 4;

test "particles: a run kicks up the ground behind the feet, by what it is made of" {
    const t = std.testing;
    const Case = struct { ground: test_util.Ground, kind: particle_kinds.Id };
    for ([_]Case{
        .{ .ground = .{ .surface = .path }, .kind = .dust },
        .{ .ground = .{ .surface = .sand }, .kind = .grain },
        .{ .ground = .{ .surface = .grass }, .kind = .blade },
        .{ .ground = .shallow, .kind = .drop },
    }) |c| {
        var g = Game.init();
        g.weather_forced = .{};
        test_util.feet_at(&g, test_util.ground_run(&g, c.ground, run_tiles));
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
    var g = Game.init();
    test_util.feet_at(&g, test_util.ground_run(&g, .{ .surface = .path }, run_tiles));
    g.step(test_util.press(.roll));
    try t.expect(g.parts.count(.dust) >= 2);
}

test "particles: a pounce lands in earth, a swing cuts grass, the cable sparks with its crackle" {
    const t = std.testing;
    var g = Game.init();
    g.weather_forced = .{};
    test_util.feet_at(&g, test_util.ground_run(&g, .{ .surface = .grass }, run_tiles));
    g.player.form = .wolf;
    g.player.mode = .run;
    g.step(test_util.press(.heavy));
    var clods: usize = 0;
    for (0..60) |_| {
        g.step(.empty);
        clods = @max(clods, g.parts.count(.clod));
    }
    try t.expect(clods >= 4);
    var h = Game.init();
    h.weather_forced = .{};
    test_util.feet_at(&h, test_util.ground_run(&h, .{ .surface = .grass }, run_tiles));
    h.step(test_util.press(.attack));
    var blades: usize = 0;
    for (0..20) |_| {
        h.step(.empty);
        blades = @max(blades, h.parts.count(.blade));
    }
    try t.expect(blades >= 2);
    var c = Game.init();
    c.weather_forced = .{};
    test_util.feet_at(&c, overworld.baked.buzz[0]);
    c.mobs.n = 0;
    while (!ambience.cable_spark(c.tick)) c.step(.empty);
    c.step(.empty);
    try t.expect(c.sounds.contains(.spark));
    try t.expectEqual(@as(usize, 1), c.parts.count(.arc));
    try t.expect(c.parts.count(.zap) >= 4 and c.parts.count(.zap) <= 4 + world_particles.zap_extra);
}

test "particles: wet crowns drip after rain, the lantern spits embers after dark" {
    const t = std.testing;
    var g = Game.init();
    g.weather_forced = .{ .kind = .rain, .strength = 1 };
    const tree = overworld.baked.trees[0];
    const tile = engine.layout.tile_px;
    test_util.feet_at(&g, .{ tree[0] + tile, tree[1] + 3 * tile });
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
    var m = Game.init();
    m.weather_forced = .{};
    test_util.feet_at(&m, overworld.baked.fireflies[0]);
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
        .{ .glowy_rule, .glowy_art },
    };
    const blades = [_]combat.Weapon{ .hedgecutter, .bridgebreaker, .glowy };
    for (blades, twigs) |w, twig| for (0..3) |level| {
        var g = Game.init_plain();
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
    var g = Game.init_plain();
    g.player.weapon = .fire;
    world_particles.blade_hit(&g, .{ 200, 200 }, 210, .{ 180, 204 });
    try t.expectEqual(@as(usize, 0), g.parts.count(.blade_hit));
}

test "Fallow's cut flings poison in a line, more a level, never back at the player" {
    const t = std.testing;
    var last: usize = 0;
    for (0..art_player.sword.looks) |level| {
        var g = Game.init_plain();
        g.player.weapon = .fallow;
        g.player.dir = .right;
        g.skilltree.set_blade_level(.fallow, @intCast(level + 1));
        world_particles.blade_hit(&g, .{ 200, 200 }, 210, .{ 180, 204 });
        const drops = g.parts.count(.poison_jet) + g.parts.count(.poison_glob);
        try t.expectEqual(g.parts.count(.poison_jet), g.parts.count(.poison_under));
        try t.expect(drops > last);
        last = drops;
        for (0..g.parts.n) |i| if (g.parts.kind[i] == .poison_jet or
            g.parts.kind[i] == .poison_glob)
        {
            try t.expect(g.parts.vx[i] > 0 and g.parts.vz[i] > 0);
        };
    }
}

test "Reach's heavies ring the bell's hit at every level, its jabs hit as their level" {
    const t = std.testing;
    for (0..art_player.sword.looks) |level| for (
        [_]combat.Move{ .light1, .heavy, .heavy2 },
    ) |move| {
        var g = Game.init_plain();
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
