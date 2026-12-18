//! tests: the player's rules: speeds, roll, collision, chains, holds, casts, branches, wolf moves

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const fight_combat = @import("../fight/combat.zig");
const fight_class = @import("../fight/class.zig");
const fight_branch = @import("../fight/branch.zig");
const Player = @import("../Player.zig");
const pace = @import("pace.zig");
const art_player = @import("../art/player.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const look = @import("look.zig");
const Form = @import("Form.zig");
const overworld = &@import("../overworld.zig").baked;
const Skilltree = @import("../Skilltree.zig");

fn run_ticks(player: *Player, input: Player.Input, n: usize) void {
    for (0..n) |_| player.update(input, &overworld.solid);
}

test "walk, run and diagonal speed" {
    const testing = std.testing;
    var player = Player.init(overworld.spawn);
    run_ticks(&player, .{ .x = 1 }, 10);
    try testing.expectEqual(overworld.spawn[0] + 10 * pace.walk_speed, player.pos[0]);
    try testing.expectEqual(Player.Mode.walk, player.mode);
    try testing.expectEqual(EngineSheetStrip.Dir.right, player.dir);

    player = Player.init(overworld.spawn);
    run_ticks(&player, .{ .x = -1, .run = true }, 10);
    try testing.expectEqual(overworld.spawn[0] - 10 * pace.run_speed, player.pos[0]);
    try testing.expectEqual(EngineSheetStrip.Dir.left, player.dir);

    player = Player.init(overworld.spawn);
    player.dir = .up;
    run_ticks(&player, .{ .x = 1, .y = -1 }, 4);
    try testing.expectEqual(EngineSheetStrip.Dir.up, player.dir);
    const diagonal = engine_fixed.sub(std.math.sqrt1_2);
    try testing.expectEqual(overworld.spawn[1] - 4 * diagonal, player.pos[1]);
}

test "roll runs its full animation, then idles" {
    const testing = std.testing;
    var player = Player.init(overworld.spawn);
    player.update(.{ .press = .roll }, &overworld.solid);
    try testing.expectEqual(Player.Mode.roll, player.mode);
    run_ticks(&player, .{ .x = -1 }, Player.roll_ticks - 2);
    try testing.expectEqual(Player.Mode.roll, player.mode);
    try testing.expectEqual(@as(u32, art_player.roll.get(.down).frames - 1), look.frame(&player));
    player.update(.{}, &overworld.solid);
    try testing.expectEqual(Player.Mode.idle, player.mode);
    const rolled = Player.roll_ticks * pace.roll_speed;
    try testing.expectEqual(overworld.spawn[1] + rolled, player.pos[1]);
}

test "a heavy class rolls shorter and slower through the whole strip" {
    const testing = std.testing;
    const heavy = fight_combat.heavy_roll;
    try testing.expect(heavy.ticks > Player.roll_ticks and heavy.speed < pace.roll_speed);
    try testing.expect(heavy.ticks * heavy.speed < Player.roll_ticks * pace.roll_speed);

    var player = Player.init(overworld.spawn);
    player.weapon = .bridgebreaker;
    player.update(.{ .press = .roll }, &overworld.solid);
    run_ticks(&player, .{}, heavy.ticks - 2);
    try testing.expectEqual(Player.Mode.roll, player.mode);
    try testing.expectEqual(@as(u32, art_player.roll.get(.down).frames - 1), look.frame(&player));
    player.update(.{}, &overworld.solid);
    try testing.expectEqual(Player.Mode.idle, player.mode);
    try testing.expectEqual(overworld.spawn[1] + heavy.ticks * heavy.speed, player.pos[1]);

    player = Player.init(overworld.spawn);
    player.weapon = .bridgebreaker;
    player.form = .vampire;
    player.update(.{ .press = .roll }, &overworld.solid);
    try testing.expectEqual(Form.forms.get(.vampire).dash, player.rolling.speed);
}

test "a roll out of a run, or soon after one, goes further and faster" {
    const testing = std.testing;
    const plain: fight_combat.Roll = .{
        .ticks = Player.roll_ticks,
        .speed = pace.roll_speed,
        .stamina = 0,
    };
    const sprint = fight_combat.sprinted(plain);
    try testing.expect(sprint.ticks > Player.roll_ticks and sprint.speed > pace.roll_speed);

    var player = Player.init(overworld.spawn);
    run_ticks(&player, .{ .y = 1, .run = true }, 5);
    player.update(.{ .y = 1, .run = true, .press = .roll }, &overworld.solid);
    try testing.expectEqual(sprint.speed, player.rolling.speed);
    run_ticks(&player, .{}, sprint.ticks - 2);
    try testing.expectEqual(Player.Mode.roll, player.mode);
    player.update(.{}, &overworld.solid);
    try testing.expectEqual(Player.Mode.idle, player.mode);

    for ([_]u16{ fight_combat.sprint_roll_grace - 1, fight_combat.sprint_roll_grace }) |idle| {
        player = Player.init(overworld.spawn);
        run_ticks(&player, .{ .y = 1, .run = true }, 5);
        run_ticks(&player, .{}, idle);
        player.update(.{ .press = .roll }, &overworld.solid);
        const sprinted = idle < fight_combat.sprint_roll_grace;
        try testing.expectEqual(sprinted, player.rolling.ticks == sprint.ticks);
    }
}

test "the roll shows each pose of its strip in order and signals its start once" {
    const testing = std.testing;
    var player = Player.init(overworld.spawn);
    player.update(.{ .press = .roll }, &overworld.solid);
    try testing.expect(player.events.rolled);
    var last: u32 = 0;
    var seen: u32 = 1;
    while (player.mode == .roll) : (player.update(.{}, &overworld.solid)) {
        const frame = look.frame(&player);
        try testing.expect(frame == last or frame == last + 1);
        if (frame != last) seen += 1;
        last = frame;
        if (player.mode_ticks > 1) try testing.expect(!player.events.rolled);
    }
    try testing.expectEqual(@as(u32, art_player.roll.get(.down).frames), seen);
}

test "collision stops at the forest edge" {
    const testing = std.testing;
    var player = Player.init(overworld.spawn);
    run_ticks(&player, .{ .y = -1, .run = true }, 2000);
    const feet_top = engine_fixed.px(player.pos)[1] + Player.box_y;
    try testing.expect(feet_top >= 4 * engine_shader_layout.tile_px);
    try testing.expect(player.pos[1] < overworld.spawn[1]);
}

fn until_free(player: *Player, input: Player.Input, limit: usize) usize {
    var n: usize = 0;
    while (n < limit and player.mode == .attack) : (n += 1) player.update(input, &overworld.solid);
    return n;
}

test "light chain: a press late in a swing starts the next hit, the third starts over" {
    const testing = std.testing;
    var player = Player.init(overworld.spawn);
    player.update(.{ .press = .light }, &overworld.solid);
    try testing.expectEqual(fight_combat.Move.light1, player.move);
    try testing.expectEqual(@as(?fight_combat.Move, .light1), player.events.started);
    const light1_spec = fight_class.spec(.hedgecutter, .light1);
    run_ticks(&player, .{}, light1_spec.windup + 1);
    player.update(.{ .press = .light }, &overworld.solid);
    var n: usize = 0;
    while (player.events.started == null) : (n += 1) player.update(.{}, &overworld.solid);
    try testing.expectEqual(fight_combat.Move.light2, player.move);
    try testing.expect(player.mode_ticks == 0 and n < fight_combat.buffer_ticks);
    for ([_]fight_combat.Move{ .light3, .light1 }) |want| {
        const move_spec = player.spec();
        while (player.mode_ticks < move_spec.chain_from) player.update(.{}, &overworld.solid);
        player.update(.{ .press = .light }, &overworld.solid);
        try testing.expectEqual(want, player.move);
    }
}

test "a press once the blade is out waits for the chain, one in the wind up ages out" {
    const testing = std.testing;
    const heavy = fight_class.spec(.reach, .heavy);
    try testing.expect(heavy.chain_from - heavy.windup > fight_combat.buffer_ticks);
    for ([_]u16{ heavy.windup, 1 }) |at| {
        var player = Player.init(overworld.spawn);
        player.weapon = .reach;
        player.update(.{ .press = .heavy }, &overworld.solid);
        while (player.mode_ticks < at) player.update(.{}, &overworld.solid);
        player.update(.{ .press = .heavy }, &overworld.solid);
        while (player.move == .heavy and player.mode == .attack) {
            player.update(.{}, &overworld.solid);
        }
        const waited = at >= heavy.windup;
        try testing.expectEqual(waited, player.move == .heavy2 and player.mode == .attack);
    }
}

fn chain_press(player: *Player, press: fight_combat.Press) fight_combat.Move {
    while (player.mode_ticks < player.spec().chain_from) player.update(.{}, &overworld.solid);
    player.update(.{ .press = press }, &overworld.solid);
    return player.move;
}

test "each class chains its own number of lights, then starts over; heavy into heavy" {
    const testing = std.testing;
    for (std.enums.values(fight_combat.Weapon)[0..fight_class.blades]) |w| {
        var player = Player.init(overworld.spawn);
        player.weapon = w;
        player.update(.{ .press = .light }, &overworld.solid);
        var n: u8 = 1;
        while (player.move != fight_class.last_light(w)) : (n += 1) {
            try testing.expectEqual(fight_combat.lights[n], chain_press(&player, .light));
        }
        try testing.expectEqual(fight_class.by_weapon.get(w).lights, n);
        try testing.expectEqual(fight_combat.Move.light1, chain_press(&player, .light));
        try testing.expectEqual(fight_combat.Move.heavy, chain_press(&player, .heavy));
        try testing.expectEqual(fight_combat.Move.heavy2, chain_press(&player, .heavy));
        try testing.expectEqual(fight_combat.Move.heavy, chain_press(&player, .heavy));
        try testing.expectEqual(fight_combat.Move.light1, chain_press(&player, .light));
    }
}

test "a press too early is gone by the time the move could take it" {
    var player = Player.init(overworld.spawn);
    player.update(.{ .press = .light }, &overworld.solid);
    player.update(.{ .press = .light }, &overworld.solid);
    const used = until_free(&player, .{}, 200);
    try std.testing.expectEqual(fight_combat.Move.light1, player.move);
    try std.testing.expectEqual(
        @as(usize, fight_class.spec(.hedgecutter, .light1).total() - 1),
        used,
    );
}

test "a roll cuts a swing only late in its recovery, a parry recovers in full" {
    const testing = std.testing;
    const light1_spec = fight_class.spec(.hedgecutter, .light1);
    var player = Player.init(overworld.spawn);
    player.update(.{ .press = .light }, &overworld.solid);
    run_ticks(&player, .{}, light1_spec.windup + light1_spec.active);
    player.update(.{ .press = .roll }, &overworld.solid);
    while (player.mode == .attack) player.update(.{}, &overworld.solid);
    try testing.expectEqual(Player.Mode.roll, player.mode);
    player = Player.init(overworld.spawn);
    player.update(.{ .press = .light }, &overworld.solid);
    player.update(.{ .press = .roll }, &overworld.solid);
    _ = until_free(&player, .{}, 200);
    try testing.expect(player.mode != .roll);
    player = Player.init(overworld.spawn);
    player.update(.{ .press = .parry }, &overworld.solid);
    try testing.expect(player.parrying() or player.mode_ticks == 0);
    player.update(.{ .press = .roll }, &overworld.solid);
    const used = until_free(&player, .{}, 200);
    try testing.expectEqual(@as(usize, fight_class.spec(.hedgecutter, .parry).total() - 1), used);
}

test "a parry stands: the guard never steps the player on, whatever the class" {
    for (std.enums.values(fight_combat.Weapon)) |w| {
        var player = Player.init(overworld.spawn);
        player.weapon = w;
        const before = player.pos;
        player.update(.{ .press = .parry }, &overworld.solid);
        _ = until_free(&player, .{}, 200);
        try std.testing.expectEqual(before, player.pos);
    }
}

test "holding heavy: held past the wind up still the heavy, long a charged swing" {
    const testing = std.testing;
    const cases = [_]struct { hold: u32, want: fight_combat.Move }{
        .{ .hold = fight_class.spec(.hedgecutter, .heavy).windup + 4, .want = .heavy },
        .{ .hold = fight_combat.charge_full + 4, .want = .charged },
    };
    for (cases) |c| {
        var player = Player.init(overworld.spawn);
        player.update(.{ .press = .heavy, .heavy_held = true }, &overworld.solid);
        var k: u32 = 1;
        while (k < c.hold) : (k += 1) player.update(.{ .heavy_held = true }, &overworld.solid);
        try testing.expectEqual(fight_combat.Move.charge, player.move);
        player.update(.{}, &overworld.solid);
        try testing.expectEqual(c.want, player.move);
        const windup = fight_class.spec(.hedgecutter, c.want).windup;
        try testing.expectEqual(@as(u32, windup), player.mode_ticks);
        const paid = fight_class.spec(.hedgecutter, .heavy).stamina;
        const extra = fight_class.spec(.hedgecutter, c.want).stamina - paid;
        try testing.expectEqual(if (c.want == .heavy) @as(f32, 0) else extra, player.events.spend);
    }
}

test "a charge walks slowly with its facing kept and steps up; a heavy class stays rooted" {
    const testing = std.testing;
    const walk = fight_combat.charge_full;
    for ([_]fight_combat.Weapon{ .hedgecutter, .bridgebreaker }) |w| {
        var player = Player.init(overworld.spawn);
        player.weapon = w;
        player.dir = .up;
        player.update(.{ .press = .heavy, .heavy_held = true }, &overworld.solid);
        run_ticks(&player, .{ .heavy_held = true }, fight_class.spec(w, .heavy).windup);
        try testing.expectEqual(fight_combat.Move.charge, player.move);
        const from = player.pos;
        var lifted = false;
        var steps: [2]u32 = .{ 0, 0 };
        for (0..walk) |_| {
            player.update(.{ .heavy_held = true, .x = 1 }, &overworld.solid);
            lifted = lifted or player.hop_lift() > 0;
            if (player.charge_footfall()) |foot| steps[foot] += 1;
        }
        const feet: u32 = if (w == .hedgecutter) walk / Player.walk_frame_ticks else 0;
        try testing.expectEqual(feet, steps[0] + steps[1]);
        try testing.expect(steps[1] -% steps[0] <= 1);
        try testing.expectEqual(fight_combat.Move.charge, player.move);
        try testing.expectEqual(EngineSheetStrip.Dir.up, player.dir);
        const charge_pace: i32 =
            if (w == .hedgecutter) @divTrunc(pace.run_speed * Player.charge_walk_tenths, 10) else 0;
        try testing.expectEqual(from[0] + walk * charge_pace, player.pos[0]);
        try testing.expectEqual(w == .hedgecutter, lifted);
        player.update(.{ .x = 1 }, &overworld.solid);
        try testing.expectEqual(fight_combat.Move.charged, player.move);
        try testing.expectEqual(@as(f32, 0), player.hop_lift());
    }
}

test "a held light only swings: it never charges (the heavy key does)" {
    var player = Player.init(overworld.spawn);
    player.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    for (0..fight_combat.charge_full + 4) |_| {
        try std.testing.expect(player.move != .charge and player.move != .charged);
        player.update(.{ .attack_held = true }, &overworld.solid);
    }
    _ = until_free(&player, .{}, 200);
    try std.testing.expectEqual(fight_combat.Move.light1, player.move);
}

test "a charge let go on an empty bar comes out as the heavy it started from, for free" {
    var player = Player.init(overworld.spawn);
    player.update(.{ .press = .heavy, .heavy_held = true }, &overworld.solid);
    run_ticks(&player, .{ .heavy_held = true }, fight_combat.charge_full + 4);
    try std.testing.expectEqual(fight_combat.Move.charge, player.move);
    player.update(.{ .tired = true }, &overworld.solid);
    try std.testing.expectEqual(fight_combat.Move.heavy, player.move);
    try std.testing.expectEqual(@as(f32, 0), player.events.spend);
    try std.testing.expectEqual(@as(?fight_combat.Move, null), player.events.started);
}

test "the heavy key swings at once, the charged swing goes off by itself" {
    var player = Player.init(overworld.spawn);
    player.update(.{ .press = .heavy }, &overworld.solid);
    try std.testing.expectEqual(fight_combat.Move.heavy, player.move);
    player = Player.init(overworld.spawn);
    player.update(.{ .press = .heavy, .heavy_held = true }, &overworld.solid);
    run_ticks(&player, .{ .heavy_held = true }, fight_combat.charge_max + 2);
    try std.testing.expectEqual(fight_combat.Move.charged, player.move);
}

test "a light attack right after a roll is a roll attack, after a sprint a sprint attack" {
    const testing = std.testing;
    var player = Player.init(overworld.spawn);
    player.update(.{ .press = .roll }, &overworld.solid);
    run_ticks(&player, .{}, Player.roll_ticks - 4);
    player.update(.{ .press = .light }, &overworld.solid);
    while (player.mode == .roll) player.update(.{}, &overworld.solid);
    try testing.expectEqual(fight_combat.Move.roll_attack, player.move);
    player = Player.init(overworld.spawn);
    run_ticks(&player, .{ .x = 1, .run = true }, fight_combat.sprint_min + 1);
    player.update(.{ .x = 1, .run = true, .press = .light }, &overworld.solid);
    try testing.expectEqual(fight_combat.Move.sprint_attack, player.move);
    player = Player.init(overworld.spawn);
    run_ticks(&player, .{ .x = 1 }, fight_combat.sprint_min + 1);
    player.update(.{ .x = 1, .press = .light }, &overworld.solid);
    try testing.expectEqual(fight_combat.Move.light1, player.move);
}

// the subpixels of each tick from the press to the end of the wind up
fn carried(player: *Player, press: Player.Input) [16]i32 {
    var px: [16]i32 = @splat(0);
    player.update(press, &overworld.solid);
    const windup = player.spec().windup;
    for (px[0 .. windup + 1], 0..) |*one, k| {
        if (k > 0) player.update(.{ .x = press.x, .run = press.run }, &overworld.solid);
        one.* = @intCast(@reduce(.Add, @abs(player.pos - player.prev_pos)));
    }
    return px;
}

test "sprint and roll attacks carry the speed through the wind up into their step" {
    const testing = std.testing;
    for ([_]fight_combat.Weapon{ .hedgecutter, .bridgebreaker, .dreck }) |w| {
        var player = Player.init(overworld.spawn);
        player.weapon = w;
        run_ticks(&player, .{ .x = 1, .run = true }, fight_combat.sprint_min + 1);
        const run: i32 = @intCast(@reduce(.Add, @abs(player.pos - player.prev_pos)));
        const sprint = carried(&player, .{ .x = 1, .run = true, .press = .light });
        try testing.expectEqual(fight_combat.Move.sprint_attack, player.move);
        try testing.expectEqual(run, sprint[0]);
        const move_spec = player.spec();
        const own = engine_fixed.from_float(move_spec.step);
        for (sprint[0..move_spec.windup], sprint[1 .. move_spec.windup + 1]) |a, b| {
            try testing.expect(b > 0 and (b - a) * (own - run) >= 0);
        }

        player = Player.init(overworld.spawn);
        player.weapon = w;
        player.dir = .right;
        player.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
        run_ticks(&player, .{ .x = 1 }, Player.roll_ticks - 2);
        const dash: i32 = @intCast(@reduce(.Add, @abs(player.pos - player.prev_pos)));
        const roll = carried(&player, .{ .x = 1, .press = .light });
        try testing.expectEqual(fight_combat.Move.roll_attack, player.move);
        try testing.expectEqual(dash, roll[0]);
        for (roll[1 .. player.spec().windup + 1]) |b| try testing.expect(b > 0);
    }
}

test "Dreck's rip held on goes into the flurry with an opened mob in reach; a press ripostes" {
    const testing = std.testing;
    for ([_]bool{ true, false }) |held| {
        var player = Player.init(overworld.spawn);
        player.weapon = .dreck;
        player.update(.{ .press = .light }, &overworld.solid);
        while (player.move != .light3) _ = chain_press(&player, .light);
        while (player.mode_ticks < player.spec().chain_from) player.update(.{}, &overworld.solid);
        player.update(.{ .press = .light, .attack_held = held }, &overworld.solid);
        try testing.expectEqual(fight_combat.Move.light4, player.move);
        const open: Player.Input = .{ .attack_held = held, .riposte_ok = true };
        while (player.mode_ticks < player.spec().chain_from) player.update(open, &overworld.solid);
        if (!held) player.update(.{ .press = .light, .riposte_ok = true }, &overworld.solid);
        player.update(open, &overworld.solid);
        try testing.expectEqual(
            if (held) fight_combat.Move.flurry else fight_combat.Move.riposte,
            player.move,
        );
    }
}

test "a riposte goes on an empty bar and cannot be hurt; other moves need stamina" {
    const testing = std.testing;
    var player = Player.init(overworld.spawn);
    player.update(.{ .press = .light, .tired = true }, &overworld.solid);
    try testing.expect(player.mode != .attack and player.buffered == .none);
    player.update(.{ .press = .light, .tired = true, .riposte_ok = true }, &overworld.solid);
    try testing.expectEqual(fight_combat.Move.riposte, player.move);
    try testing.expect(player.invulnerable() and player.events.spend == 0);
}

test "the right hand swaps only while free, round its filled slots" {
    const testing = std.testing;
    var player = Player.init(overworld.spawn);
    player.update(.{ .cycle_right = true }, &overworld.solid);
    try testing.expect(player.events.swapped and player.weapon == .moon);
    player.update(.{ .press = .light }, &overworld.solid);
    player.update(.{ .cycle_right = true }, &overworld.solid);
    try testing.expect(!player.events.swapped and player.weapon == .moon);
    _ = until_free(&player, .{}, 200);
    player.update(.{ .cycle_right = true }, &overworld.solid);
    try testing.expectEqual(fight_combat.Weapon.hedgecutter, player.weapon);
    const cycle: fight_combat.Cycle = .{ .slots = .{ .thunder, null, .shears } };
    for ([_]fight_combat.Weapon{ .thunder, .shears, .thunder }) |want| {
        player.update(.{ .cycle_right = true, .cycle = cycle }, &overworld.solid);
        try testing.expectEqual(want, player.weapon);
    }
}

test "thunder in hand: attack forks, forks, the big fork; heavy calls the strike; no parry" {
    const testing = std.testing;
    const full: Player.Input = .{ .mana = Skilltree.start_vessel, .attack_held = true };
    var player = Player.init(overworld.spawn);
    player.weapon = .thunder;
    var light = full;
    light.press = .light;
    for ([_]fight_combat.Cast{ .fork, .fork, .fork_big }, 0..) |want, k| {
        if (k > 0) while (player.mode_ticks < player.spec().chain_from) {
            player.update(full, &overworld.solid);
        };
        player.update(light, &overworld.solid);
        try testing.expectEqual(want, player.spec().cast);
    }
    _ = until_free(&player, .{}, 200);
    player.update(.{ .press = .heavy, .mana = Skilltree.start_vessel }, &overworld.solid);
    try testing.expectEqual(fight_combat.Cast.strike, player.spec().cast);
    _ = until_free(&player, .{}, 200);
    player.update(.{ .press = .parry }, &overworld.solid);
    try testing.expect(player.mode != .attack);
    const riposte: Player.Input = .{
        .press = .light,
        .riposte_ok = true,
        .mana = Skilltree.start_vessel,
    };
    player.update(riposte, &overworld.solid);
    try testing.expectEqual(fight_combat.Move.light1, player.move);
}

test "a spell without the mana for it is turned down; the cast comes as the wind up ends" {
    const testing = std.testing;
    var player = Player.init(overworld.spawn);
    player.weapon = .thunder;
    const price = fight_class.spec(.thunder, .light1).mana;
    player.update(.{ .press = .light, .mana = price - 1 }, &overworld.solid);
    try testing.expect(player.events.no_mana and !player.events.denied and player.mode != .attack);
    player.update(.{ .press = .light, .mana = price }, &overworld.solid);
    var casts: u32 = 0;
    var at: u32 = 0;
    while (player.mode == .attack) {
        player.update(.{}, &overworld.solid);
        if (player.cast_now() != .none) {
            casts += 1;
            at = player.mode_ticks;
        }
    }
    try testing.expectEqual(@as(u32, 1), casts);
    try testing.expectEqual(@as(u32, fight_class.spec(.thunder, .light1).windup), at);
}

test "a blade has no spell: the spell press alone does nothing" {
    var player = Player.init(overworld.spawn);
    player.update(.{ .press = .spell, .mana = Skilltree.start_vessel }, &overworld.solid);
    try std.testing.expect(player.mode != .attack and player.mode != .roll);
}

test "Bridgebreaker is armored while its blade comes, not in its recovery" {
    var player = Player.init(overworld.spawn);
    player.weapon = .bridgebreaker;
    player.update(.{ .press = .light }, &overworld.solid);
    try std.testing.expect(player.armored());
    const move_spec = player.spec();
    while (player.mode_ticks < move_spec.windup + move_spec.active) {
        player.update(.{}, &overworld.solid);
    }
    try std.testing.expect(!player.armored());
    player.weapon = .hedgecutter;
    player.mode_ticks = 0;
    try std.testing.expect(!player.armored());
}

test "morph: the change plays out untouchable, then the wolf fights with its own moves" {
    const testing = std.testing;
    var player = Player.init(overworld.spawn);
    player.update(.{ .morph = true, .ring = .wolf }, &overworld.solid);
    try testing.expect(player.events.morphing and player.mode == .morph and player.invulnerable());
    var n: u32 = 1;
    while (player.mode == .morph) : (n += 1) player.update(.{ .press = .light }, &overworld.solid);
    try testing.expectEqual(@as(u32, Player.morph_in_ticks), n);
    try testing.expect(player.form == .wolf and player.events.morphed);
    try testing.expect(player.fighter() == .claws);
    player.update(.{ .press = .light }, &overworld.solid);
    try testing.expectEqual(fight_combat.Move.light1, player.move);
    try testing.expectEqual(fight_class.spec(.claws, .light1).windup, player.spec().windup);
    const size: engine_shader_layout.Size = @bitCast(look.sprite(&player).size);
    try testing.expectEqual(@as(u8, 2), size.w);
}

test "the wolf: no parry, heavy howls standing and pounces in a run, no swap, quicker" {
    const testing = std.testing;
    var player = Player.init(overworld.spawn);
    player.form = .wolf;
    player.update(.{ .cycle_right = true }, &overworld.solid);
    try testing.expect(!player.events.swapped and player.weapon == .hedgecutter);
    player.update(.{ .press = .parry }, &overworld.solid);
    try testing.expect(player.mode != .attack);
    player.update(.{ .press = .heavy }, &overworld.solid);
    try testing.expectEqual(fight_combat.Move.howl, player.move);
    var r = Player.init(overworld.spawn);
    r.form = .wolf;
    run_ticks(&r, .{ .x = 1, .run = true }, 30);
    r.update(.{ .x = 1, .run = true, .press = .heavy }, &overworld.solid);
    try testing.expect(r.move != .howl);
    try testing.expectEqual(fight_combat.Motion.pounce, r.spec().motion);
    var w = Player.init(overworld.spawn);
    w.form = .wolf;
    var h = Player.init(overworld.spawn);
    run_ticks(&w, .{ .x = 1 }, 10);
    run_ticks(&h, .{ .x = 1 }, 10);
    try testing.expect(w.pos[0] - overworld.spawn[0] > h.pos[0] - overworld.spawn[0]);
}

test "a press held into the charge never shows its blade, its hit box or its slash frame" {
    const testing = std.testing;
    const light: Player.Input = .{ .attack_held = true, .mana = Skilltree.start_vessel };
    const heavy: Player.Input = .{ .heavy_held = true, .mana = Skilltree.start_vessel };
    const presses = [_]struct {
        press: fight_combat.Press,
        move: fight_combat.Move,
        held: Player.Input,
    }{
        .{ .press = .light, .move = .light1, .held = light },
        .{ .press = .heavy, .move = .heavy, .held = heavy },
    };
    for (std.enums.values(fight_combat.Weapon)) |w| for (presses) |c| {
        if (!fight_class.spec(w, c.move).charges) continue;
        var player = Player.init(overworld.spawn);
        player.weapon = w;
        var press = c.held;
        press.press = c.press;
        player.update(press, &overworld.solid);
        try testing.expectEqual(c.move, player.move);
        for (0..fight_class.spec(w, c.move).windup + 3) |_| {
            try testing.expect(player.sword_box() == null and player.swing_phase() == 0);
            player.update(c.held, &overworld.solid);
        }
        try testing.expect(player.sword_box() == null and player.swing_phase() == 0);
        try testing.expect(player.move != c.move);
    };
}

fn into_recover(player: *Player, input: Player.Input, move: fight_combat.Move) void {
    player.update(.{ .press = .light }, &overworld.solid);
    while (player.move != move or player.mode_ticks < player.spec().chain_from) {
        player.update(input, &overworld.solid);
    }
}

test "back, side and forward sticks with a press at the chain window start a branch" {
    const t = std.testing;
    const cases = [_]struct { x: i2, y: i2, press: fight_combat.Press, to: fight_combat.Move }{
        .{ .x = 0, .y = -1, .press = .light, .to = .back_cut },
        .{ .x = 1, .y = 0, .press = .light, .to = .side_cut },
        .{ .x = 0, .y = 1, .press = .heavy, .to = .lunge },
        .{ .x = 0, .y = 0, .press = .light, .to = .light2 },
    };
    for (cases) |c| {
        var player = Player.init(overworld.spawn);
        into_recover(&player, .{}, .light1);
        player.update(.{ .x = c.x, .y = c.y, .press = c.press }, &overworld.solid);
        try t.expectEqual(c.to, player.move);
        try t.expectEqual(@as(?fight_combat.Move, c.to), player.events.started);
    }
}

test "a light held into the chain with the stick back flurries on, no branch without a press" {
    const t = std.testing;
    var player = Player.init(overworld.spawn);
    player.weapon = .dreck;
    player.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    const back = player.dir.opposite().ahead();
    const held: Player.Input = .{
        .x = @intFromFloat(back[0]),
        .y = @intFromFloat(back[1]),
        .attack_held = true,
    };
    try t.expectEqual(fight_branch.Stick.back, player.stick(held));
    while (player.move == .light1) player.update(held, &overworld.solid);
    try t.expectEqual(fight_combat.Move.flurry, player.move);
}

test "a side cut turns the body to the stick, a back cut steps away from the facing" {
    const t = std.testing;
    var player = Player.init(overworld.spawn);
    into_recover(&player, .{}, .light1);
    player.update(.{ .x = 1, .press = .light }, &overworld.solid);
    try t.expectEqual(EngineSheetStrip.Dir.right, player.dir);
    player = Player.init(overworld.spawn);
    into_recover(&player, .{}, .light1);
    player.update(.{ .y = -1, .press = .light }, &overworld.solid);
    try t.expectEqual(EngineSheetStrip.Dir.down, player.dir);
    const y = player.pos[1];
    while (player.mode == .attack and !player.spec().out(player.mode_ticks)) {
        player.update(.{}, &overworld.solid);
    }
    player.update(.{}, &overworld.solid);
    try t.expect(player.pos[1] < y);
}

test "a finisher branch waits for a landed blow, a landed blow opens the roll cancel early" {
    const t = std.testing;
    var player = Player.init(overworld.spawn);
    player.update(.{ .press = .heavy }, &overworld.solid);
    const move_spec = player.spec();
    while (player.mode_ticks < move_spec.chain_from) player.update(.{}, &overworld.solid);
    player.update(.{ .press = .light }, &overworld.solid);
    try t.expectEqual(fight_combat.Move.light1, player.move);
    player = Player.init(overworld.spawn);
    player.update(.{ .press = .heavy }, &overworld.solid);
    player.update(.{ .landed = true }, &overworld.solid);
    while (player.mode_ticks < move_spec.chain_from) player.update(.{}, &overworld.solid);
    player.update(.{ .press = .light }, &overworld.solid);
    try t.expectEqual(fight_combat.Move.finisher, player.move);

    const light1_spec = fight_class.spec(.hedgecutter, .light1);
    try t.expect(light1_spec.cancel_hit < light1_spec.cancel_from);
    for ([_]bool{ false, true }) |landed| {
        player = Player.init(overworld.spawn);
        player.update(.{ .press = .light }, &overworld.solid);
        if (landed) player.update(.{ .landed = true }, &overworld.solid);
        while (player.mode_ticks < light1_spec.cancel_hit) player.update(.{}, &overworld.solid);
        player.update(.{ .press = .roll }, &overworld.solid);
        try t.expectEqual(landed, player.mode == .roll);
    }
}
