//! tests: the cyborg form: its cells, dash, saber, lance, cannon and punch, arm swaps

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const Player = @import("../../Player.zig");
const art_form_cyborg = @import("../../art/form/cyborg.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const Form = @import("../Form.zig");
const fight_form = @import("../../fight/form.zig");
const load = @import("../../fight/form/cyborg/load.zig");
const fight_form_cyborg = @import("../../fight/form/cyborg.zig");
const arm_band = @import("../../art/form/cyborg/arm_band.zig");
const player_look = @import("../look.zig");
const world_grid = @import("../../world/grid.zig");
const overworld = &@import("../../overworld.zig").built;
const empty: world_grid.Tiles.Solid = @splat(false);

fn run(player: *Player, input: Player.Input, n: usize) void {
    for (0..n) |_| player.update(input, &overworld.solid);
}

fn change_into(player: *Player, target: fight_form.Id) void {
    player.form = if (target == .human) .wolf else .human;
    player.update(.{ .morph = true, .ring = target }, &overworld.solid);
    while (player.mode == .morph) player.update(.{}, &overworld.solid);
}

test "the cyborg draws its own cells in every mode and keeps the morph strip of its change" {
    var player = Player.init(fixed.from_px(overworld.spawn));
    player.form = .cyborg;
    for (std.enums.values(SheetStrip.Dir)) |d| {
        player.dir = d;
        player.mode = .idle;
        try std.testing.expectEqual(art_form_cyborg.look.idle.get(d), player_look.strip(&player));
        player.mode = .walk;
        try std.testing.expectEqual(art_form_cyborg.look.move.get(d), player_look.strip(&player));
        player.mode = .run;
        try std.testing.expectEqual(art_form_cyborg.look.run.get(d), player_look.strip(&player));
        player.mode = .roll;
        try std.testing.expectEqual(art_form_cyborg.look.roll.get(d), player_look.strip(&player));
    }
    player.mode = .morph;
    player.morph_to = .human;
    try std.testing.expectEqual(art_form_cyborg.morph, player_look.strip(&player));
    player.form = .human;
    player.morph_to = .cyborg;
    try std.testing.expectEqual(art_form_cyborg.morph, player_look.strip(&player));
}

test "afterimages: three behind the cyborg's dash a stride apart, none for the others or at rest" {
    var player = Player.init(fixed.from_px(overworld.spawn));
    var found: [Player.trail_ticks / Player.trail_gap]@Vector(2, f32) = undefined;
    player.form = .cyborg;
    try std.testing.expectEqual(@as(usize, 0), player.afterimages(&found, 1).len);
    player.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
    try std.testing.expectEqual(@as(usize, 0), player.afterimages(&found, 1).len);
    var most: usize = 0;
    const dash = @as(f32, @floatFromInt(Form.forms.get(.cyborg).dash)) / fixed.one;
    while (player.mode == .roll) : (player.update(.{ .x = 1 }, &overworld.solid)) {
        const shown = player.afterimages(&found, 1);
        most = @max(most, shown.len);
        for (shown, 0..) |at, i| {
            const gap = fixed.to_float(player.pos)[0] - at[0];
            const strides: f32 = @floatFromInt((i + 1) * Player.trail_gap);
            try std.testing.expectApproxEqAbs(dash * strides, gap, 0.001);
        }
        if (shown.len == 3) for (player.afterimages(&found, 0), 0..) |at, i| {
            const strides: f32 = @floatFromInt((i + 1) * Player.trail_gap);
            const gap = fixed.to_float(player.prev_pos)[0] - at[0];
            try std.testing.expectApproxEqAbs(dash * strides, gap, 0.001);
        };
    }
    try std.testing.expectEqual(@as(usize, 3), most);
    try std.testing.expectEqual(@as(usize, 0), player.afterimages(&found, 1).len);
    for ([_]fight_form.Id{ .human, .wolf }) |id| {
        var other = Player.init(fixed.from_px(overworld.spawn));
        other.form = id;
        other.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
        run(&other, .{ .x = 1 }, 8);
        try std.testing.expectEqual(@as(usize, 0), other.afterimages(&found, 1).len);
    }
}

test "the cyborg stands as one tile wide and is drawn on its own 2 by 3 tile cell" {
    var player = Player.init(fixed.from_px(overworld.spawn));
    player.form = .cyborg;
    const size: layout.Size =
        @bitCast(player_look.drawn(&player, player_look.sprite(&player)).size);
    try std.testing.expectEqual(@as(u8, 2), size.w);
    try std.testing.expectEqual(@as(u8, 3), size.h);
    try std.testing.expectEqual(@as(f32, 0), player_look.overhang(&player));
}

test "the cyborg's attack keys: the saber chops, then thrusts; the dash works" {
    var player = Player.init(fixed.from_px(overworld.spawn));
    player.form = .cyborg;
    try std.testing.expectEqual(combat.Weapon.saber, player.fighter());
    player.update(.{ .press = .light }, &overworld.solid);
    try std.testing.expect(player.mode == .attack and player.events.started == .light1);
    try std.testing.expectEqual(combat.Motion.chop, player.spec().motion);
    while (player.mode_ticks < player.spec().chain_from) player.update(.{}, &overworld.solid);
    player.update(.{ .press = .light }, &overworld.solid);
    try std.testing.expectEqual(@as(?combat.Move, .light2), player.events.started);
    try std.testing.expectEqual(combat.Motion.thrust, player.spec().motion);
    while (player.mode == .attack) player.update(.{}, &overworld.solid);
    const x = player.pos[0];
    player.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
    try std.testing.expect(player.mode == .roll and player.events.rolled);
    try std.testing.expectEqual(x + Form.forms.get(.cyborg).dash, player.pos[0]);
}

test "the lance: the body eases ahead its distance over the blade's time, fast first" {
    for (1..fight_form_cyborg.levels_most + 1) |level| {
        var player = Player.init(fixed.from_px(.{ 30 * 16, 30 * 16 }));
        player.form = .cyborg;
        player.dir = .right;
        player.arms.levels.set(.saber, @intCast(level));
        player.gain = @intCast(level - 1);
        player.mode = .attack;
        player.move = .light2;
        player.mode_ticks = 0;
        const move_spec = player.spec();
        const x0 = player.pos[0];
        var steps: [32]i32 = undefined;
        var n: usize = 0;
        while (player.mode == .attack and player.mode_ticks < move_spec.windup + move_spec.active) {
            const before = player.pos[0];
            player.update(.{}, &empty);
            if (player.mode_ticks > move_spec.windup) {
                steps[n] = player.pos[0] - before;
                n += 1;
            }
        }
        try std.testing.expectEqual(move_spec.niche.lance, player.pos[0] - x0);
        try std.testing.expect(steps[0] > 3 * steps[n - 1]);
        for (steps[1..n], steps[0 .. n - 1]) |b, a| try std.testing.expect(b <= a);
    }
}

test "cannon and punch: the attack key held charges in any mode, the release goes off" {
    var player = Player.init(fixed.from_px(overworld.spawn));
    player.form = .cyborg;
    player.arms.levels = fight_form_cyborg.full;
    run(&player, .{ .cycle_right = true }, 1);
    try std.testing.expectEqual(combat.Weapon.buster, player.fighter());
    player.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    try std.testing.expect(player.mode == .idle and player.events.started == null);
    try std.testing.expect(player.arms.charge == 1);
    run(&player, .{ .attack_held = true, .x = 1, .run = true }, load.at[2]);
    try std.testing.expect(player.mode == .run and player.charge_stage() == 3);
    player.update(.{ .x = 1, .run = true }, &overworld.solid);
    try std.testing.expectEqual(
        @as(?combat.Move, load.release(3)),
        player.events.started,
    );
    try std.testing.expectEqual(@as(u16, 0), player.arms.charge);
    while (player.mode == .attack) player.update(.{}, &overworld.solid);
    player.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    player.update(.{}, &overworld.solid);
    try std.testing.expectEqual(
        @as(?combat.Move, load.release(0)),
        player.events.started,
    );
}

test "a hold let go mid dash goes off as the dash ends" {
    var player = Player.init(fixed.from_px(overworld.spawn));
    player.form = .cyborg;
    player.arms.held = .punch;
    player.arms.levels = fight_form_cyborg.full;
    run(&player, .{ .attack_held = true }, load.at[1]);
    player.update(.{ .press = .roll, .x = 1, .attack_held = true }, &overworld.solid);
    try std.testing.expect(player.mode == .roll and player.charge_stage() == 2);
    player.update(.{ .x = 1 }, &overworld.solid);
    try std.testing.expect(player.mode == .roll and player.buffered == .light);
    while (player.mode == .roll) player.update(.{}, &overworld.solid);
    try std.testing.expectEqual(
        @as(?combat.Move, load.release(2)),
        player.events.started,
    );
}

test "a hold never goes past the stages the arm's level opens" {
    var player = Player.init(fixed.from_px(overworld.spawn));
    player.form = .cyborg;
    player.arms.held = .buster;
    player.arms.levels.set(.buster, 2);
    run(&player, .{ .attack_held = true }, 1000);
    try std.testing.expectEqual(@as(u3, 3), player.charge_stage());
    player.update(.{}, &overworld.solid);
    try std.testing.expectEqual(
        @as(?combat.Move, load.release(3)),
        player.events.started,
    );
}

test "the swap key cycles the cyborg's owned arms, never the human's; the human still swaps" {
    var player = Player.init(fixed.from_px(overworld.spawn));
    change_into(&player, .cyborg);
    const kept = player.weapon;
    try std.testing.expect(player.armed() and player.arms.held == .saber);
    const arms = std.enums.values(arm_band.Arm);
    for (arms[1..]) |want| {
        run(&player, .{ .cycle_right = true }, 1);
        try std.testing.expect(player.events.swapped and player.arms.held == want);
    }
    player.arms.levels.set(.saber, 0);
    run(&player, .{ .cycle_right = true }, 1);
    try std.testing.expectEqual(arm_band.Arm.buster, player.arms.held);
    try std.testing.expectEqual(kept, player.weapon);

    change_into(&player, .human);
    run(&player, .{ .cycle_right = true }, 1);
    try std.testing.expect(kept != player.weapon);
}

test "a held move: he walks at its pace, his facing kept, till the key is let go or he is spent" {
    const t = std.testing;
    var start = Player.init(fixed.from_px(.{ 30 * 16, 30 * 16 }));
    start.form = .cyborg;
    start.dir = .right;
    start.arms.held = .wheel;
    const held: Player.Input = .{ .heavy_held = true, .y = 1 };
    start.update(.{ .press = .heavy, .heavy_held = true }, &empty);
    try t.expectEqual(@as(?combat.Move, .arm_heavy1), start.events.started);
    var player = start;
    const y = player.pos[1];
    run(&player, held, 200);
    try t.expect(player.move == .arm_heavy1 and player.dir == .right and player.pos[1] > y);
    player.update(.{ .press = .light, .heavy_held = true }, &empty);
    try t.expectEqual(combat.Press.light, player.events.pressed.?.press);
    var spent = player;
    player.update(.{}, &empty);
    try t.expectEqual(@as(?combat.Move, .arm_heavy2), player.events.started);
    try t.expect(player.niche.held_ticks > 200);
    spent.update(.{ .heavy_held = true, .tired = true }, &empty);
    try t.expectEqual(combat.Move.arm_heavy2, spent.move);
    var rolls = start;
    run(&rolls, held, 20);
    rolls.update(.{ .heavy_held = true, .press = .roll, .x = 1 }, &empty);
    try t.expect(rolls.mode == .roll);
}

test "a push takes the steps of a held move, not its keys: it runs on and hears a press" {
    const t = std.testing;
    var player = Player.init(fixed.from_px(.{ 30 * 16, 30 * 16 }));
    player.form = .cyborg;
    player.arms.held = .wheel;
    player.update(.{ .press = .heavy, .heavy_held = true }, &empty);
    run(&player, .{ .heavy_held = true }, 20);
    player.knock = fixed.from_px(.{ 3, 0 });
    player.update(.{ .press = .light, .heavy_held = true }, &empty);
    try t.expectEqual(combat.Press.light, player.events.pressed.?.press);
    run(&player, .{ .heavy_held = true }, 10);
    try t.expectEqual(combat.Move.arm_heavy1, player.move);
}

test "a foe laid open: the saber ripostes, an arm without one strikes its own light" {
    for (std.enums.values(arm_band.Arm)) |arm| {
        var player = Player.init(fixed.from_px(overworld.spawn));
        player.form = .cyborg;
        player.arms.held = arm;
        if (player.releases()) continue;
        player.update(.{ .press = .light, .riposte_ok = true }, &overworld.solid);
        const want: combat.Move = if (arm == .saber) .riposte else player.keys().?.light.starts().?;
        try std.testing.expectEqual(@as(?combat.Move, want), player.events.started);
    }
}
