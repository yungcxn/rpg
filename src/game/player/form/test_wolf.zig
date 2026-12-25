//! tests: the werewolf's body out of the store, his heights, his gaits

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Player = @import("../../Player.zig");
const world_grid = @import("../../world/grid.zig");
const player_look = @import("../look.zig");
const fight_form_wolf_claws = @import("../../fight/form/wolf/claws.zig");
const fight_form_wolf_tree = @import("../../fight/form/wolf/tree.zig");
const wolf_pack = @import("../../art/form/wolf/pack.zig");
const player_form_wolf = @import("wolf.zig");

const testing = std.testing;
const solid: *const world_grid.Tiles.Solid = &.empty;

fn wolf(level: u2) Player {
    var player: Player = .init(fixed.from_px(.{ 400, 400 }));
    player.form = .wolf;
    player.scariness = level;
    player.gain = level - 1;
    return player;
}

test "in every mode, level, height and facing he is drawn out of the store, mirrored left" {
    for (1..wolf_pack.levels + 1) |level| for (0..3) |height| {
        var player = wolf(@intCast(level));
        player.beast.how.count = @intCast(height);
        for (std.enums.values(Player.Mode)) |mode| for (0..60) |tick| {
            player.mode = mode;
            player.mode_ticks = if (mode == .roll) @intCast(@min(tick, 21)) else @intCast(tick);
            for (std.enums.values(SheetStrip.Dir)) |dir| {
                player.dir = dir;
                const figure = player_look.sprite(&player);
                const body = player_look.drawn(&player, figure);
                try testing.expect(layout.body_of(body) != null);
                const cell: layout.Cell = @bitCast(body.cell);
                try testing.expectEqual(player_form_wolf.mirrored(&player), cell.flip);
            }
        };
    };
}

test "standing on the ground his feet are where the figure's are" {
    for (1..wolf_pack.levels + 1) |level| for (std.enums.values(SheetStrip.Dir)) |dir| {
        var player = wolf(@intCast(level));
        player.dir = dir;
        const figure = player_look.sprite(&player);
        const body = player_look.drawn(&player, figure);
        const size: layout.Size = @bitCast(body.size);
        const up: f32 = @floatFromInt(size.feet_up);
        try testing.expectEqual(cull.bottom(figure), cull.bottom(body) - up);
    };
}

test "a landed blow lifts him a step, a miss does not, a dash and a gallop put him down" {
    var player = wolf(1);
    for ([_]u2{ 1, 2, 2 }) |want| {
        player.update(.{ .press = .light }, solid);
        try testing.expectEqual(.attack, player.mode);
        while (player.mode == .attack) player.update(.{ .landed = true }, solid);
        try testing.expectEqual(want, player.beast.how.count);
    }
    player.update(.{ .x = 1 }, solid);
    try testing.expectEqual(2, player.beast.how.count);
    player.update(.{ .press = .light }, solid);
    try testing.expectEqual(.light3, player.move);
    while (player.mode == .attack) player.update(.{}, solid);
    try testing.expectEqual(2, player.beast.how.count);
    player.update(.{ .x = 1, .run = true }, solid);
    try testing.expectEqual(0, player.beast.how.count);
    player.beast.how.count = 2;
    player.update(.{ .press = .roll, .x = 1 }, solid);
    try testing.expectEqual(0, player.beast.how.count);
}

test "light held sinks and rakes, heavy held rears, swats on and falls from up there" {
    var player = wolf(2);
    player.update(.{ .press = .light, .attack_held = true }, solid);
    for (0..40) |_| player.update(.{ .attack_held = true }, solid);
    try testing.expectEqual(fight_form_wolf_claws.sinks, player.move);
    player.update(.{}, solid);
    try testing.expectEqual(fight_form_wolf_claws.rakes, player.move);
    while (player.mode == .attack) player.update(.{ .landed = true }, solid);
    try testing.expectEqual(2, player.beast.how.count);

    player = wolf(2);
    player.update(.{ .press = .heavy, .heavy_held = true }, solid);
    for (0..60) |_| player.update(.{ .heavy_held = true }, solid);
    try testing.expectEqual(fight_form_wolf_claws.rears, player.move);
    try testing.expectEqual(2, player.beast.how.count);
    player.update(.{}, solid);
    try testing.expectEqual(fight_form_wolf_claws.high_fall, player.move);
    while (player.mode == .attack) player.update(.{}, solid);
    try testing.expectEqual(0, player.beast.how.count);
}

test "his gallop brakes and slides on, a few steps do not; land and halt last alike everywhere" {
    var player = wolf(1);
    for (0..30) |_| player.update(.{ .x = 1, .run = true }, solid);
    const from = player.pos[0];
    player.update(.{}, solid);
    const braking = player_form_wolf.shown(&player).strip;
    try testing.expectEqual(32, wolf_pack.ticks_of(braking));
    for (0..40) |_| player.update(.{}, solid);
    try testing.expectEqual(11, @divTrunc(player.pos[0] - from + fixed.one / 2, fixed.one));

    for (1..wolf_pack.levels + 1) |level| for (std.enums.values(wolf_pack.Facing)) |facing| {
        const Claws = wolf_pack.Of(.claws);
        try testing.expectEqual(16, Claws.ticks(.land, @intCast(level), facing));
        try testing.expectEqual(32, Claws.ticks(.halt, @intCast(level), facing));
    };
}

test "he is drawn as high as his strips have him: the gallop bounces, up his tree he stays there" {
    var player = wolf(3);
    var highest: f32 = 0;
    for (0..40) |_| {
        player.update(.{ .x = 1, .run = true }, solid);
        highest = @max(highest, player.hop_lift());
    }
    try testing.expectEqual(3, highest);

    player.beast.held.set = .tree;
    player.beast.how = .{ .tree = .stands };
    player.mode = .attack;
    player.move = fight_form_wolf_tree.climbs;
    const Tree = wolf_pack.Of(.tree);
    player.mode_ticks = Tree.ticks(.climb, 3, .right) + 4;
    try testing.expectEqual(29, player.hop_lift());

    // his shadow stays at the foot of it
    var figure = player_look.sprite_at(&player, 0);
    const ground = cull.bottom(figure);
    figure.y -= player.hop_lift();
    const drawn = player_form_wolf.sprite(&player, figure);
    const size: layout.Size = @bitCast(drawn.size);
    const up: f32 = @floatFromInt(size.feet_up);
    try testing.expectEqual(ground, cull.bottom(drawn) - up);
}

test "from the second level on his eyes shine in the dark" {
    var player = Player.init(.{ 0, 0 });
    player.form = .wolf;
    for (1..wolf_pack.levels + 1) |level| {
        player.scariness = @intCast(level);
        const drawn = player_form_wolf.sprite(&player, .{ .x = 0, .y = 0, .cell = 0, .size = 0 });
        try testing.expectEqual(level > 1, @as(layout.Cell, @bitCast(drawn.cell)).glow);
    }
}
