//! tests: the cyborg form: its cells, dash, saber, lance, cannon and punch, arm swaps

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const input_control = @import("../../input/control.zig");
const Player = @import("../../Player.zig");
const Game = @import("../../Game.zig");
const test_util = @import("../../system/test_util.zig");
const test_wheel = @import("../../system/weapon/test_wheel.zig");
const art_form_cyborg = @import("../../art/form/cyborg.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const Form = @import("../Form.zig");
const fight_form = @import("../../fight/form.zig");
const load = @import("../../fight/form/cyborg/load.zig");
const fight_form_cyborg = @import("../../fight/form/cyborg.zig");
const arm_band = @import("../../art/form/cyborg/arm_band.zig");
const player_look = @import("../look.zig");
const player_form_cyborg = @import("cyborg.zig");
const worn_pack = @import("../../art/form/cyborg/worn_pack.zig");
const WornPx = @import("../../art/form/cyborg/WornPx.zig");
const BodyRows = @import("engine:sheet/body_runs.zig").Rows;
const base_sheet = @import("../../art/base/sheet.zig");
const cyborg_drawn = @import("../../art/form/cyborg/drawn.zig");
const cyborg_band = @import("../../art/form/cyborg_band.zig");
const world_grid = @import("../../world/grid.zig");
const game_overworld = @import("../../overworld.zig");
const solid = &game_overworld.grids.solid;
const empty: world_grid.Tiles.Solid = .empty;

fn run(player: *Player, input: Player.Input, n: usize) void {
    for (0..n) |_| player.update(input, solid);
}

fn change_into(player: *Player, target: fight_form.Id) void {
    player.form = if (target == .human) .wolf else .human;
    player.update(.{ .morph = true, .ring = target }, solid);
    while (player.mode == .morph) player.update(.{}, solid);
}

test "the cyborg draws its own cells in every mode" {
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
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
}

test {
    _ = @import("cyborg/test_change.zig");
}

test "afterimages: three behind the cyborg's dash a stride apart, none for the others or at rest" {
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
    var found: [Player.trail_ticks / Player.trail_gap]@Vector(2, f32) = undefined;
    player.form = .cyborg;
    try std.testing.expectEqual(@as(usize, 0), player.afterimages(&found, 1).len);
    player.update(.{ .press = .roll, .x = 1 }, solid);
    try std.testing.expectEqual(@as(usize, 0), player.afterimages(&found, 1).len);
    var most: usize = 0;
    const dash = @as(f32, @floatFromInt(Form.forms.get(.cyborg).dash)) / fixed.one;
    while (player.mode == .roll) : (player.update(.{ .x = 1 }, solid)) {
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
        var other = Player.init(fixed.from_px(game_overworld.built.spawn));
        other.form = id;
        other.update(.{ .press = .roll, .x = 1 }, solid);
        run(&other, .{ .x = 1 }, 8);
        try std.testing.expectEqual(@as(usize, 0), other.afterimages(&found, 1).len);
    }
}

test "the cyborg stands as one tile wide and is drawn on its own 2 by 3 tile cell" {
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
    player.form = .cyborg;
    const size: layout.Size =
        @bitCast(player_look.drawn(&player, player_look.sprite(&player)).size);
    try std.testing.expectEqual(@as(u8, 2), size.w);
    try std.testing.expectEqual(@as(u8, 3), size.h);
    try std.testing.expectEqual(@as(f32, 0), player_look.overhang(&player));
}

test "the cyborg's attack keys: the saber's light goes on, the dash works" {
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
    player.form = .cyborg;
    try std.testing.expectEqual(combat.Weapon.saber, player.fighter());
    player.update(.{ .press = .light }, solid);
    try std.testing.expect(player.mode == .attack and player.events.started == .light1);
    while (player.mode_ticks < player.spec().chain_from) player.update(.{}, solid);
    player.update(.{ .press = .light }, solid);
    try std.testing.expectEqual(@as(?combat.Move, .light2), player.events.started);
    while (player.mode == .attack) player.update(.{}, solid);
    const x = player.pos[0];
    player.update(.{ .press = .roll, .x = 1 }, solid);
    try std.testing.expect(player.mode == .roll and player.events.rolled);
    try std.testing.expectEqual(x + Form.forms.get(.cyborg).dash, player.pos[0]);
}

test "the lance: the body eases ahead its distance over the blade's time, fast first" {
    for (1..fight_form_cyborg.levels_most + 1) |level| {
        var player = Player.init(fixed.from_px(.{ 30 * 16, 30 * 16 }));
        player.form = .cyborg;
        player.dir = .right;
        player.arms.held = .staff;
        player.arms.levels.set(.staff, @intCast(level));
        player.gain = @intCast(level - 1);
        player.mode = .attack;
        player.move = .light1;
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
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
    player.form = .cyborg;
    player.arms.levels = fight_form_cyborg.full;
    run(&player, .{ .cycle_right = true }, 1);
    try std.testing.expectEqual(combat.Weapon.buster, player.fighter());
    player.update(.{ .press = .light, .attack_held = true }, solid);
    try std.testing.expect(player.mode == .idle and player.events.started == null);
    try std.testing.expect(player.arms.charge == 1);
    run(&player, .{ .attack_held = true, .x = 1, .run = true }, load.at[2]);
    try std.testing.expect(player.mode == .run and player.charge_stage() == 3);
    player.update(.{ .x = 1, .run = true }, solid);
    try std.testing.expectEqual(
        @as(?combat.Move, load.release(3)),
        player.events.started,
    );
    try std.testing.expectEqual(@as(u16, 0), player.arms.charge);
    while (player.mode == .attack) player.update(.{}, solid);
    player.update(.{ .press = .light, .attack_held = true }, solid);
    player.update(.{}, solid);
    try std.testing.expectEqual(
        @as(?combat.Move, load.release(0)),
        player.events.started,
    );
}

test "a hold let go mid dash goes off as the dash ends" {
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
    player.form = .cyborg;
    player.arms.held = .punch;
    player.arms.levels = fight_form_cyborg.full;
    run(&player, .{ .attack_held = true }, load.at[1]);
    player.update(.{ .press = .roll, .x = 1, .attack_held = true }, solid);
    try std.testing.expect(player.mode == .roll and player.charge_stage() == 2);
    player.update(.{ .x = 1 }, solid);
    try std.testing.expect(player.mode == .roll and player.buffered == .light);
    while (player.mode == .roll) player.update(.{}, solid);
    try std.testing.expectEqual(
        @as(?combat.Move, load.release(2)),
        player.events.started,
    );
}

test "a hold never goes past the stages the arm's level opens" {
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
    player.form = .cyborg;
    player.arms.held = .buster;
    player.arms.levels.set(.buster, 2);
    run(&player, .{ .attack_held = true }, 1000);
    try std.testing.expectEqual(@as(u3, 3), player.charge_stage());
    player.update(.{}, solid);
    try std.testing.expectEqual(
        @as(?combat.Move, load.release(3)),
        player.events.started,
    );
}

test "the swap key cycles the cyborg's owned arms, never the human's; the human still swaps" {
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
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
        var player = Player.init(fixed.from_px(game_overworld.built.spawn));
        player.form = .cyborg;
        player.arms.held = arm;
        if (player.releases()) continue;
        player.update(.{ .press = .light, .riposte_ok = true }, solid);
        const want: combat.Move = if (arm == .saber) .riposte else player.keys().?.light.starts().?;
        try std.testing.expectEqual(@as(?combat.Move, want), player.events.started);
    }
}

// a frame without its body would show level 1's in the middle of a move
test "the cyborg's levels 2 and 3 have a body of their own for every frame of the sheet's" {
    const t = std.testing;
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
    player.form = .cyborg;
    const look = art_form_cyborg.look;
    const strips = [_]SheetStrip.Strips{
        look.idle, look.move, look.roll, look.hurt, look.hurt_flash,
    };
    for (strips) |facings| for (std.enums.values(SheetStrip.Dir)) |dir| {
        const strip = facings.get(dir);
        for (0..strip.frames) |frame| try dressed(&player, strip.cell(@intCast(frame)));
    };
    for (0..cyborg_band.afterimage_ages) |age| {
        for (std.enums.values(SheetStrip.Dir)) |dir| {
            try dressed(&player, art_form_cyborg.afterimage(dir, age));
        }
    }
    const bodies = cyborg_drawn.bodies;
    inline for (@typeInfo(bodies).@"struct".decl_names) |name| {
        const band = arm_band.named(name).?;
        const poses = @field(bodies, name).poses;
        for (poses, 0..) |pose, index| for (std.enums.values(arm_band.Facing)) |facing| {
            for (0..pose.frames.len) |frame| {
                const tile = band.tile_of(facing, band.spot_of(poses, index) + frame);
                const at: layout.Cell = .{ .tx = tile[0], .ty = tile[1] };
                try dressed(&player, @bitCast(at));
            }
        };
    }
    try t.expect(worn_pack.table.shown(2, .{ 1, 1 }) == null);
}

fn dressed(player: *Player, sheet_cell: u32) !void {
    const t = std.testing;
    const figure = player_look.sprite_at(player, 0);
    player.chassis = 1;
    try t.expectEqual(null, player_form_cyborg.sprite(player, sheet_cell, figure));
    for (worn_pack.first..worn_pack.levels + 1) |level| {
        player.chassis = @intCast(level);
        if (player_form_cyborg.sprite(player, sheet_cell, figure) != null) continue;
        std.debug.print("level {d}: no body for {any}\n", .{
            level, @as(layout.Cell, @bitCast(sheet_cell)),
        });
        return error.TestUnexpectedResult;
    }
}

// the weapons draw his hand, his head and his shadow once more from these px
test "the cyborg's px as his weapons read them lie where his body of that level is drawn" {
    const t = std.testing;
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
    player.form = .cyborg;
    player.arms.held = .staff;
    const spots = [_]usize{ 0, 3, 7 };
    for ([_]SheetStrip.Dir{ .right, .left, .down, .up }) |dir| for (spots) |spot| {
        const facing: arm_band.Facing = switch (dir) {
            .right, .left => .right,
            .down => .down,
            .up => .up,
        };
        const tile = arm_band.bands.get(.staff).tile_of(facing, spot);
        const at: layout.Cell = .{ .tx = tile[0], .ty = tile[1], .flip = dir == .left };
        const side = arm_band.cell;
        const frame = cell.sprite(200, 100, @bitCast(at), side, side);
        for (worn_pack.first..worn_pack.levels + 1) |level| {
            player.chassis = @intCast(level);
            const body = player_form_cyborg.sprite(&player, frame.cell, frame).?;
            var px: WornPx = undefined;
            px.read(@intCast(level), frame);
            var inked: usize = 0;
            for (0..side * layout.tile_px) |y| for (0..side * layout.tile_px) |x| {
                if (px.at(x, y) != .clear) inked += 1;
            };
            const box = base_sheet.bodies.bodies[layout.body_of(body).?];
            var buffer: BodyRows = undefined;
            const rows = base_sheet.bodies.rows(layout.body_of(body).?, &buffer);
            const wide = @as(usize, box.w) * layout.tile_px;
            var drawn: usize = 0;
            for (rows, 0..) |row, i| for (0..layout.tile_px) |along| {
                const color = row >> @intCast(along * layout.color_bits) & 15;
                if (color == 0) continue;
                drawn += 1;
                const column = i % box.w * layout.tile_px + along;
                const across = if (at.flip) wide - 1 - column else column;
                const x: usize = @intFromFloat(body.x + @as(f32, @floatFromInt(across)) - 200);
                const y: usize = @intFromFloat(body.y + @as(f32, @floatFromInt(i / box.w)) - 100);
                try t.expectEqual(color, @backingInt(px.at(x, y)));
            };
            try t.expect(drawn > 200);
            try t.expectEqual(drawn, inked);
        }
    };
}

test "cyborg: a blow pressed in any tick of the dash comes out of it, with every arm and key" {
    const keys = [_]input_control.Action{ .attack, .heavy };
    for (std.enums.values(arm_band.Arm)) |arm| for (keys) |key| {
        for (1..Player.roll_ticks) |pressed| {
            var game: Game = Game.init();
            game.mobs.n = 0;
            game.player.form = .cyborg;
            game.skilltree.arms_undrawn = true;
            game.skilltree.put_arm_level(arm, 1);
            game.player.arms.held = arm;
            test_util.feet_at(&game, test_wheel.open_ground(&game));
            game.step(.empty);
            game.step(test_util.press(.roll));
            var answered: ?usize = null;
            for (1..60) |tick| {
                game.step(if (tick == pressed) test_util.press(key) else .empty);
                if (game.player.mode != .attack) continue;
                answered = tick;
                break;
            }
            errdefer std.debug.print("M {t} {t} pressed {d}\n", .{ arm, key, pressed });
            const tick = answered orelse return error.PressLost;
            try std.testing.expect(tick <= @max(pressed, player_form_cyborg.strikes_from) + 3);
        }
    };
}

// what he does and what is heard: a press that changes nothing of it was lost
const Shown = struct {
    mode: Player.Mode,
    move: combat.Move,
    ticks: u32,
    heard: usize,

    fn of(game: *const Game) Shown {
        const player = &game.player;
        const move = if (player.mode == .attack) player.move else .light1;
        const heard = game.sounds.slice().len;
        return .{ .mode = player.mode, .move = move, .ticks = player.mode_ticks, .heard = heard };
    }
};

// presses he takes for something else, or never: early in the wind up they are lost by the rule of
// every form (kb/design/combat.txt press buffer)
fn takes_none(player: *const Player, arm: arm_band.Arm, key: input_control.Action) bool {
    if (player.mode != .attack) return true;
    if (player.mode_ticks + combat.buffer_ticks <= player.spec().windup) return true;
    return switch (arm) {
        // no jaw stands there yet, a load in the beat waits for its end
        .buster => player.move != .light1,
        // below the ground, the key is still down
        .drill => player.move == .arm_heavy2,
        // the row of leaps is full, but in the last drop
        .staff => key == .heavy and player.move == .heavy and player.mode_ticks < 46,
        // the puff goes on into the bat, that is its blow
        .pipe => player.move == .heavy and player.mode_ticks < player.spec().windup,
        .saber, .punch, .fangs, .iron, .wheel, .umbrella, .thrower, .fork => false,
    };
}

test "cyborg: pressed as a blow comes out or later no key is lost, with every arm" {
    const t = std.testing;
    const longest = 90;
    const keys = [_]input_control.Action{ .attack, .heavy };
    const plain = try t.allocator.create([longest * 3]Shown);
    defer t.allocator.destroy(plain);
    for (std.enums.values(arm_band.Arm)) |arm| for (keys) |first| {
        var before = armed(arm);
        for (0..2) |_| before.step(test_util.press(first));
        var alone = before;
        for (plain) |*shown| {
            alone.step(.empty);
            shown.* = .of(&alone);
        }
        for (0..longest) |pressed| {
            defer before.step(.empty);
            // at 0 the first key is still down
            if (pressed == 0 or pressed % 2 == 1) continue;
            for (keys) |key| {
                if (takes_none(&before.player, arm, key)) continue;
                var game = before;
                const waited = for (0..longest) |wait| {
                    game.step(if (wait < 2) test_util.press(key) else .empty);
                    if (!std.meta.eql(Shown.of(&game), plain[pressed + wait])) break wait;
                } else longest;
                errdefer std.debug.print("M {t}: {t}, then {t} at {t} {d}\n", .{
                    arm, first, key, before.player.move, before.player.mode_ticks,
                });
                try t.expect(waited < longest);
            }
        }
    };
}

fn armed(arm: arm_band.Arm) Game {
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.player.form = .cyborg;
    game.skilltree.arms_undrawn = true;
    game.skilltree.put_arm_level(arm, 3);
    game.player.arms.held = arm;
    game.player.dir = .right;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    return game;
}
