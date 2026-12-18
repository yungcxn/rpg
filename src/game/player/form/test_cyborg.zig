//! tests: the cyborg form: its cells, dash, saber, lance, cannon and punch, arm swaps

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const fight_combat = @import("../../fight/combat.zig");
const Player = @import("../../Player.zig");
const art_form_cyborg = @import("../../art/form/cyborg.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const Form = @import("../Form.zig");
const fight_form = @import("../../fight/form.zig");
const fight_form_cyborg = @import("../../fight/form/cyborg.zig");
const look = @import("../look.zig");
const world_grid = @import("../../world/grid.zig");
const overworld = &@import("../../overworld.zig").baked;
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
    var player = Player.init(overworld.spawn);
    player.form = .cyborg;
    for (std.enums.values(EngineSheetStrip.Dir)) |d| {
        player.dir = d;
        player.mode = .idle;
        try std.testing.expectEqual(art_form_cyborg.look.idle.get(d), look.strip(&player));
        player.mode = .walk;
        try std.testing.expectEqual(art_form_cyborg.look.move.get(d), look.strip(&player));
        player.mode = .run;
        try std.testing.expectEqual(art_form_cyborg.look.run.get(d), look.strip(&player));
        player.mode = .roll;
        try std.testing.expectEqual(art_form_cyborg.look.roll.get(d), look.strip(&player));
    }
    player.mode = .morph;
    player.morph_to = .human;
    try std.testing.expectEqual(art_form_cyborg.morph, look.strip(&player));
    player.form = .human;
    player.morph_to = .cyborg;
    try std.testing.expectEqual(art_form_cyborg.morph, look.strip(&player));
}

test "afterimages: three behind the cyborg's dash a stride apart, none for the others or at rest" {
    var player = Player.init(overworld.spawn);
    var found: [Player.trail_ticks / Player.trail_gap]@Vector(2, f32) = undefined;
    player.form = .cyborg;
    try std.testing.expectEqual(@as(usize, 0), player.afterimages(&found, 1).len);
    player.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
    try std.testing.expectEqual(@as(usize, 0), player.afterimages(&found, 1).len);
    var most: usize = 0;
    const dash = @as(f32, @floatFromInt(Form.forms.get(.cyborg).dash)) / engine_fixed.one;
    while (player.mode == .roll) : (player.update(.{ .x = 1 }, &overworld.solid)) {
        const shown = player.afterimages(&found, 1);
        most = @max(most, shown.len);
        for (shown, 0..) |at, i| {
            const gap = engine_fixed.to_float(player.pos)[0] - at[0];
            const strides: f32 = @floatFromInt((i + 1) * Player.trail_gap);
            try std.testing.expectApproxEqAbs(dash * strides, gap, 0.001);
        }
        if (shown.len == 3) for (player.afterimages(&found, 0), 0..) |at, i| {
            const strides: f32 = @floatFromInt((i + 1) * Player.trail_gap);
            const gap = engine_fixed.to_float(player.prev_pos)[0] - at[0];
            try std.testing.expectApproxEqAbs(dash * strides, gap, 0.001);
        };
    }
    try std.testing.expectEqual(@as(usize, 3), most);
    try std.testing.expectEqual(@as(usize, 0), player.afterimages(&found, 1).len);
    for ([_]fight_form.Id{ .human, .wolf }) |id| {
        var other = Player.init(overworld.spawn);
        other.form = id;
        other.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
        run(&other, .{ .x = 1 }, 8);
        try std.testing.expectEqual(@as(usize, 0), other.afterimages(&found, 1).len);
    }
}

test "the cyborg stands as one tile wide and is drawn on its own 2 by 3 tile cell" {
    var player = Player.init(overworld.spawn);
    player.form = .cyborg;
    const size: engine_shader_layout.Size =
        @bitCast(look.drawn(&player, look.sprite(&player)).size);
    try std.testing.expectEqual(@as(u8, 2), size.w);
    try std.testing.expectEqual(@as(u8, 3), size.h);
    try std.testing.expectEqual(@as(f32, 0), look.overhang(&player));
}

test "the cyborg's attack keys: the saber chops, then thrusts; the dash works" {
    var player = Player.init(overworld.spawn);
    player.form = .cyborg;
    try std.testing.expectEqual(fight_combat.Weapon.beam_blue, player.fighter());
    player.update(.{ .press = .light }, &overworld.solid);
    try std.testing.expect(player.mode == .attack and player.events.started == .light1);
    try std.testing.expectEqual(fight_combat.Motion.chop, player.spec().motion);
    while (player.mode_ticks < player.spec().chain_from) player.update(.{}, &overworld.solid);
    player.update(.{ .press = .light }, &overworld.solid);
    try std.testing.expectEqual(@as(?fight_combat.Move, .light2), player.events.started);
    try std.testing.expectEqual(fight_combat.Motion.thrust, player.spec().motion);
    while (player.mode == .attack) player.update(.{}, &overworld.solid);
    const x = player.pos[0];
    player.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
    try std.testing.expect(player.mode == .roll and player.events.rolled);
    try std.testing.expectEqual(x + Form.forms.get(.cyborg).dash, player.pos[0]);
}

test "the saber's level is its blade: blue, red, green" {
    var player = Player.init(overworld.spawn);
    player.form = .cyborg;
    for (fight_form_cyborg.beams, 1..) |w, level| {
        player.arms.levels.set(.saber, @intCast(level));
        try std.testing.expectEqual(w, player.fighter());
    }
}

test "the lance: the body eases ahead its distance over the blade's time, fast first" {
    for (fight_form_cyborg.beams, 1..) |w, level| {
        var player = Player.init(engine_fixed.from_floats(.{ 30 * 16, 30 * 16 }));
        player.form = .cyborg;
        player.dir = .right;
        player.arms.levels.set(.saber, @intCast(level));
        try std.testing.expectEqual(w, player.fighter());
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
        const went = @as(f32, @floatFromInt(player.pos[0] - x0)) / engine_fixed.one;
        try std.testing.expectApproxEqAbs(move_spec.niche.lance, went, 0.05);
        try std.testing.expect(steps[0] > 3 * steps[n - 1]);
        for (steps[1..n], steps[0 .. n - 1]) |b, a| try std.testing.expect(b <= a);
    }
}

test "cannon and punch: the attack key held charges in any mode, the release goes off" {
    var player = Player.init(overworld.spawn);
    player.form = .cyborg;
    player.arms.levels = fight_form_cyborg.full;
    run(&player, .{ .cycle_right = true }, 1);
    try std.testing.expectEqual(fight_combat.Weapon.cannon, player.fighter());
    player.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    try std.testing.expect(player.mode == .idle and player.events.started == null);
    try std.testing.expect(player.arms.charge == 1);
    run(&player, .{ .attack_held = true, .x = 1, .run = true }, fight_form_cyborg.charge_at[2]);
    try std.testing.expect(player.mode == .run and player.charge_level() == 3);
    player.update(.{ .x = 1, .run = true }, &overworld.solid);
    try std.testing.expectEqual(
        @as(?fight_combat.Move, fight_form_cyborg.release(3)),
        player.events.started,
    );
    try std.testing.expectEqual(@as(u16, 0), player.arms.charge);
    while (player.mode == .attack) player.update(.{}, &overworld.solid);
    // a tap is level 1; the heavy key does nothing
    player.update(.{ .press = .heavy }, &overworld.solid);
    try std.testing.expect(player.mode == .idle and player.events.started == null);
    player.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    player.update(.{}, &overworld.solid);
    try std.testing.expectEqual(
        @as(?fight_combat.Move, fight_form_cyborg.release(1)),
        player.events.started,
    );
}

test "a hold let go mid dash goes off as the dash ends" {
    var player = Player.init(overworld.spawn);
    player.form = .cyborg;
    player.arms.held = .punch;
    player.arms.levels = fight_form_cyborg.full;
    run(&player, .{ .attack_held = true }, fight_form_cyborg.charge_at[1]);
    player.update(.{ .press = .roll, .x = 1, .attack_held = true }, &overworld.solid);
    try std.testing.expect(player.mode == .roll and player.charge_level() == 2);
    player.update(.{ .x = 1 }, &overworld.solid);
    try std.testing.expect(player.mode == .roll and player.buffered == .light);
    while (player.mode == .roll) player.update(.{}, &overworld.solid);
    try std.testing.expectEqual(
        @as(?fight_combat.Move, fight_form_cyborg.release(2)),
        player.events.started,
    );
}

test "a hold never goes past the arm's level" {
    var player = Player.init(overworld.spawn);
    player.form = .cyborg;
    player.arms.held = .cannon;
    player.arms.levels.set(.cannon, 2);
    run(&player, .{ .attack_held = true }, 1000);
    try std.testing.expectEqual(@as(u3, 2), player.charge_level());
    player.update(.{}, &overworld.solid);
    try std.testing.expectEqual(
        @as(?fight_combat.Move, fight_form_cyborg.release(2)),
        player.events.started,
    );
}

test "the swap key cycles the cyborg's owned arms, never the human's; the human still swaps" {
    var player = Player.init(overworld.spawn);
    change_into(&player, .cyborg);
    const kept = player.weapon;
    try std.testing.expect(player.armed() and player.arms.held == .saber);
    for ([_]fight_form_cyborg.Arm{ .cannon, .punch, .saber }) |want| {
        run(&player, .{ .cycle_right = true }, 1);
        try std.testing.expect(player.events.swapped and player.arms.held == want);
    }
    player.arms.levels.set(.punch, 0);
    run(&player, .{ .cycle_right = true }, 1);
    run(&player, .{ .cycle_right = true }, 1);
    try std.testing.expectEqual(fight_form_cyborg.Arm.saber, player.arms.held);
    try std.testing.expectEqual(kept, player.weapon);

    change_into(&player, .human);
    run(&player, .{ .cycle_right = true }, 1);
    try std.testing.expect(kept != player.weapon);
}
