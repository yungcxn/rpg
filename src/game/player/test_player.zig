//! tests: the player's rules: speeds, roll, collision, chains, holds, casts, branches, wolf moves

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../fight/combat.zig");
const class = @import("../fight/class.zig");
const branch = @import("../fight/branch.zig");
const Player = @import("../Player.zig");
const player_pace = @import("pace.zig");
const art_player = @import("../art/player.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const player_look = @import("look.zig");
const Form = @import("Form.zig");
const game_overworld = @import("../overworld.zig");
const solid = &game_overworld.grids.solid;
const spawn_at = fixed.from_px(game_overworld.built.spawn);
const Skilltree = @import("../Skilltree.zig");

fn run_ticks(player: *Player, input: Player.Input, n: usize) void {
    for (0..n) |_| player.update(input, solid);
}

test "walk, run and diagonal speed" {
    const testing = std.testing;
    var player = Player.init(spawn_at);
    run_ticks(&player, .{ .x = 1 }, 10);
    try testing.expectEqual(spawn_at[0] + 10 * player_pace.walk_speed, player.pos[0]);
    try testing.expectEqual(Player.Mode.walk, player.mode);
    try testing.expectEqual(SheetStrip.Dir.right, player.dir);

    player = Player.init(spawn_at);
    run_ticks(&player, .{ .x = -1, .run = true }, 10);
    try testing.expectEqual(spawn_at[0] - 10 * player_pace.run_speed, player.pos[0]);
    try testing.expectEqual(SheetStrip.Dir.left, player.dir);

    player = Player.init(spawn_at);
    player.dir = .up;
    run_ticks(&player, .{ .x = 1, .y = -1 }, 4);
    try testing.expectEqual(SheetStrip.Dir.up, player.dir);
    const quarter_px_diagonal = fixed.sub(0.75);
    try testing.expectEqual(spawn_at[1] - 4 * quarter_px_diagonal, player.pos[1]);
}

test "a warp cuts the camera's trail, no glide from where it stood" {
    var player = Player.init(spawn_at);
    for (0..30) |_| {
        run_ticks(&player, .{ .x = 1, .run = true }, 1);
        player.camera_lag.follow(player.pos - player.prev_pos);
    }
    try std.testing.expect(player.camera_lag.drawn(1)[0] > 8);
    player.place(spawn_at);
    try std.testing.expectEqual(@Vector(2, f32){ 0, 0 }, player.camera_lag.drawn(0.5));
}

test "a diagonal after a straight run steps both axes on the same ticks" {
    var player = Player.init(spawn_at);
    run_ticks(&player, .{ .x = 1, .run = true }, 5);
    for (0..40) |_| {
        player.update(.{ .x = 1, .y = 1 }, solid);
        const moved = fixed.px(player.pos) - fixed.px(player.prev_pos);
        try std.testing.expectEqual(@abs(moved[0]), @abs(moved[1]));
    }
}

test "roll runs its full animation, then idles" {
    const testing = std.testing;
    var player = Player.init(spawn_at);
    player.update(.{ .press = .roll }, solid);
    try testing.expectEqual(Player.Mode.roll, player.mode);
    run_ticks(&player, .{ .x = -1 }, Player.roll_ticks - 2);
    try testing.expectEqual(Player.Mode.roll, player.mode);
    try testing.expectEqual(
        @as(u32, art_player.roll.get(.down).frames - 1),
        player_look.frame(&player),
    );
    player.update(.{}, solid);
    try testing.expectEqual(Player.Mode.idle, player.mode);
    const rolled = Player.roll_ticks * player_pace.roll_speed;
    try testing.expectEqual(spawn_at[1] + rolled, player.pos[1]);
}

test "a heavy class rolls shorter and slower through the whole strip" {
    const testing = std.testing;
    const heavy = combat.heavy_roll;
    try testing.expect(heavy.ticks > Player.roll_ticks and heavy.speed < player_pace.roll_speed);
    try testing.expect(heavy.ticks * heavy.speed < Player.roll_ticks * player_pace.roll_speed);

    var player = Player.init(spawn_at);
    player.weapon = .bridgebreaker;
    player.update(.{ .press = .roll }, solid);
    run_ticks(&player, .{}, heavy.ticks - 2);
    try testing.expectEqual(Player.Mode.roll, player.mode);
    try testing.expectEqual(
        @as(u32, art_player.roll.get(.down).frames - 1),
        player_look.frame(&player),
    );
    player.update(.{}, solid);
    try testing.expectEqual(Player.Mode.idle, player.mode);
    try testing.expectEqual(spawn_at[1] + heavy.ticks * heavy.speed, player.pos[1]);

    player = Player.init(spawn_at);
    player.weapon = .bridgebreaker;
    player.form = .vampire;
    player.update(.{ .press = .roll }, solid);
    try testing.expectEqual(Form.forms.get(.vampire).dash, player.rolling.speed);
}

test "a roll out of a run, or soon after one, goes further and faster" {
    const testing = std.testing;
    const plain: combat.Roll = .{
        .ticks = Player.roll_ticks,
        .speed = player_pace.roll_speed,
        .stamina = 0,
    };
    const sprint = combat.sprinted(plain);
    try testing.expect(sprint.ticks > Player.roll_ticks and sprint.speed > player_pace.roll_speed);

    var player = Player.init(spawn_at);
    run_ticks(&player, .{ .y = 1, .run = true }, 5);
    player.update(.{ .y = 1, .run = true, .press = .roll }, solid);
    try testing.expectEqual(sprint.speed, player.rolling.speed);
    run_ticks(&player, .{}, sprint.ticks - 2);
    try testing.expectEqual(Player.Mode.roll, player.mode);
    player.update(.{}, solid);
    try testing.expectEqual(Player.Mode.idle, player.mode);

    for ([_]u16{ combat.sprint_roll_grace - 1, combat.sprint_roll_grace }) |idle| {
        player = Player.init(spawn_at);
        run_ticks(&player, .{ .y = 1, .run = true }, 5);
        run_ticks(&player, .{}, idle);
        player.update(.{ .press = .roll }, solid);
        const sprinted = idle < combat.sprint_roll_grace;
        try testing.expectEqual(sprinted, player.rolling.ticks == sprint.ticks);
    }
}

test "the roll shows each pose of its strip in order and signals its start once" {
    const testing = std.testing;
    var player = Player.init(spawn_at);
    player.update(.{ .press = .roll }, solid);
    try testing.expect(player.events.rolled);
    var last: u32 = 0;
    var seen: u32 = 1;
    while (player.mode == .roll) : (player.update(.{}, solid)) {
        const frame = player_look.frame(&player);
        try testing.expect(frame == last or frame == last + 1);
        if (frame != last) seen += 1;
        last = frame;
        if (player.mode_ticks > 1) try testing.expect(!player.events.rolled);
    }
    try testing.expectEqual(@as(u32, art_player.roll.get(.down).frames), seen);
}

test "collision stops at the forest edge" {
    const testing = std.testing;
    var player = Player.init(spawn_at);
    run_ticks(&player, .{ .y = -1, .run = true }, 2000);
    const feet_top = fixed.px(player.pos)[1] + Player.box_y;
    try testing.expect(feet_top >= 4 * layout.tile_px);
    try testing.expect(player.pos[1] < spawn_at[1]);
}

fn until_free(player: *Player, input: Player.Input, limit: usize) usize {
    var n: usize = 0;
    while (n < limit and player.mode == .attack) : (n += 1) player.update(input, solid);
    return n;
}

test "light chain: a press late in a swing starts the next hit, the third starts over" {
    const testing = std.testing;
    var player = Player.init(spawn_at);
    player.update(.{ .press = .light }, solid);
    try testing.expectEqual(combat.Move.light1, player.move);
    try testing.expectEqual(@as(?combat.Move, .light1), player.events.started);
    const light1_spec = class.spec(.hedgecutter, .light1);
    run_ticks(&player, .{}, light1_spec.windup + 1);
    player.update(.{ .press = .light }, solid);
    var n: usize = 0;
    while (player.events.started == null) : (n += 1) player.update(.{}, solid);
    try testing.expectEqual(combat.Move.light2, player.move);
    try testing.expect(player.mode_ticks == 0 and n < combat.buffer_ticks);
    for ([_]combat.Move{ .light3, .light1 }) |want| {
        const move_spec = player.spec();
        while (player.mode_ticks < move_spec.chain_from) player.update(.{}, solid);
        player.update(.{ .press = .light }, solid);
        try testing.expectEqual(want, player.move);
    }
}

test "a press late in the wind up or later waits for the chain, one mashed early ages out" {
    const testing = std.testing;
    const heavy = class.spec(.reach, .heavy);
    try testing.expect(heavy.chain_from - heavy.windup > combat.buffer_ticks);
    const kept_from = heavy.windup - combat.buffer_ticks;
    try testing.expect(kept_from > 2);
    for ([_]u16{ heavy.windup, heavy.windup - 1, kept_from, kept_from - 2, 1 }) |at| {
        var player = Player.init(spawn_at);
        player.weapon = .reach;
        player.update(.{ .press = .heavy }, solid);
        while (player.mode_ticks < at) player.update(.{}, solid);
        player.update(.{ .press = .heavy }, solid);
        while (player.move == .heavy and player.mode == .attack) {
            player.update(.{}, solid);
        }
        const waited = at >= kept_from;
        try testing.expectEqual(waited, player.move == .heavy2 and player.mode == .attack);
    }
}

test "a key pressed while a blow knocks him goes off as he has his body back, the last one" {
    const testing = std.testing;
    for ([_]combat.Press{ .light, .heavy, .roll }) |press| for (1..5) |at| {
        var player = Player.init(spawn_at);
        player.knock = .{ fixed.sub(3), 0 };
        var answered: usize = 0;
        for (0..30) |tick| {
            const first: combat.Press = if (tick == 0) .parry else .none;
            const pressed = if (tick == at) press else first;
            player.update(.{ .press = pressed }, solid);
            if (player.mode == .idle) continue;
            answered = tick;
            break;
        }
        try testing.expect(answered >= at and answered < 12);
        try testing.expectEqual(press == .roll, player.mode == .roll);
    };
}

fn chain_press(player: *Player, press: combat.Press) combat.Move {
    while (player.mode_ticks < player.spec().chain_from) player.update(.{}, solid);
    player.update(.{ .press = press }, solid);
    return player.move;
}

test "each class chains its own number of lights, then starts over; heavy into heavy" {
    const testing = std.testing;
    for (std.enums.values(combat.Weapon)[0..class.blades]) |w| {
        var player = Player.init(spawn_at);
        player.weapon = w;
        player.update(.{ .press = .light }, solid);
        var n: u8 = 1;
        while (player.move != class.last_light(w)) : (n += 1) {
            try testing.expectEqual(combat.lights[n], chain_press(&player, .light));
        }
        try testing.expectEqual(class.by_weapon.get(w).lights, n);
        // the Bridgebreaker is taken up into the next round, goes on end over end, is swept out
        const over = w == .bridgebreaker;
        const again: combat.Move = if (over) .late_light else .light1;
        try testing.expectEqual(again, chain_press(&player, .light));
        try testing.expectEqual(combat.Move.heavy, chain_press(&player, .heavy));
        try testing.expectEqual(combat.Move.heavy2, chain_press(&player, .heavy));
        const heavy: combat.Move = if (over) .heavy2 else .heavy;
        try testing.expectEqual(heavy, chain_press(&player, .heavy));
        const light: combat.Move = if (over) .finisher else .light1;
        try testing.expectEqual(light, chain_press(&player, .light));
    }
}

test "a quick double tap of a fast blow is two blows, no third" {
    var player = Player.init(spawn_at);
    player.update(.{ .press = .light }, solid);
    player.update(.{ .press = .light }, solid);
    while (player.move == .light1) player.update(.{}, solid);
    try std.testing.expectEqual(combat.Move.light2, player.move);
    const used = until_free(&player, .{}, 200);
    try std.testing.expectEqual(combat.Move.light2, player.move);
    const whole: usize = class.spec(.hedgecutter, .light2).total();
    try std.testing.expectEqual(whole, used);
}

test "a roll cuts a swing only late in its recovery, a parry recovers in full" {
    const testing = std.testing;
    const light1_spec = class.spec(.hedgecutter, .light1);
    var player = Player.init(spawn_at);
    player.update(.{ .press = .light }, solid);
    run_ticks(&player, .{}, light1_spec.windup + light1_spec.active);
    player.update(.{ .press = .roll }, solid);
    while (player.mode == .attack) player.update(.{}, solid);
    try testing.expectEqual(Player.Mode.roll, player.mode);
    // pressed right after the key it waits, but cuts neither any sooner
    for ([_]combat.Press{ .light, .parry }) |press| {
        player = Player.init(spawn_at);
        player.update(.{ .press = press }, solid);
        const move_spec = player.spec();
        const whole = press == .parry;
        const free_from = if (whole) move_spec.total() - 1 else move_spec.cancel_from;
        player.update(.{ .press = .roll }, solid);
        var ticks: usize = 1;
        while (player.mode == .attack) : (ticks += 1) player.update(.{}, solid);
        try testing.expectEqual(Player.Mode.roll, player.mode);
        try testing.expect(ticks >= free_from);
    }
}

test "a parry stands: the guard never steps the player on, whatever the class" {
    for (std.enums.values(combat.Weapon)) |w| {
        var player = Player.init(spawn_at);
        player.weapon = w;
        const before = player.pos;
        player.update(.{ .press = .parry }, solid);
        _ = until_free(&player, .{}, 200);
        try std.testing.expectEqual(before, player.pos);
    }
}

test "holding heavy: held past the wind up still the heavy, long a charged swing" {
    const testing = std.testing;
    const cases = [_]struct { hold: u32, want: combat.Move }{
        .{ .hold = class.spec(.hedgecutter, .heavy).windup + 4, .want = .heavy },
        .{ .hold = class.by_weapon.getPtrConst(.hedgecutter).charge.full + 4, .want = .charged },
    };
    for (cases) |c| {
        var player = Player.init(spawn_at);
        player.update(.{ .press = .heavy, .heavy_held = true }, solid);
        var k: u32 = 1;
        while (k < c.hold) : (k += 1) player.update(.{ .heavy_held = true }, solid);
        try testing.expectEqual(combat.Move.charge, player.move);
        player.update(.{}, solid);
        try testing.expectEqual(c.want, player.move);
        const windup = class.spec(.hedgecutter, c.want).windup;
        try testing.expectEqual(@as(u32, windup), player.mode_ticks);
        const paid = class.spec(.hedgecutter, .heavy).stamina;
        const extra = class.spec(.hedgecutter, c.want).stamina - paid;
        try testing.expectEqual(if (c.want == .heavy) 0 else extra, player.events.spend);
    }
}

test "a charge walks slowly with its facing kept and steps up; a heavy class stays rooted" {
    const testing = std.testing;
    for ([_]combat.Weapon{ .hedgecutter, .boulderhead }) |w| {
        const walk = class.by_weapon.getPtrConst(w).charge.full;
        var player = Player.init(spawn_at);
        player.weapon = w;
        player.dir = .up;
        player.update(.{ .press = .heavy, .heavy_held = true }, solid);
        run_ticks(&player, .{ .heavy_held = true }, class.spec(w, .heavy).windup);
        try testing.expectEqual(combat.Move.charge, player.move);
        const from = player.pos;
        var lifted = false;
        var steps: [2]u32 = .{ 0, 0 };
        for (0..walk) |_| {
            player.update(.{ .heavy_held = true, .x = 1 }, solid);
            lifted = lifted or player.hop_lift() > 0;
            if (player.charge_footfall()) |foot| steps[foot] += 1;
        }
        const feet: u32 = if (w == .hedgecutter) walk / Player.walk_frame_ticks else 0;
        try testing.expectEqual(feet, steps[0] + steps[1]);
        try testing.expect(steps[1] -% steps[0] <= 1);
        try testing.expectEqual(combat.Move.charge, player.move);
        try testing.expectEqual(SheetStrip.Dir.up, player.dir);
        const charge_pace: i32 =
            if (w == .hedgecutter) @divTrunc(
                player_pace.run_speed * Player.charge_walk_tenths,
                10,
            ) else 0;
        try testing.expectEqual(from[0] + @as(i32, @intCast(walk)) * charge_pace, player.pos[0]);
        try testing.expectEqual(w == .hedgecutter, lifted);
        player.update(.{ .x = 1 }, solid);
        try testing.expectEqual(combat.Move.charged, player.move);
        try testing.expectEqual(@as(f32, 0), player.hop_lift());
    }
}

test "a held light only swings: it never charges (the heavy key does)" {
    var player = Player.init(spawn_at);
    player.update(.{ .press = .light, .attack_held = true }, solid);
    for (0..combat.charge_full + 4) |_| {
        try std.testing.expect(player.move != .charge and player.move != .charged);
        player.update(.{ .attack_held = true }, solid);
    }
    _ = until_free(&player, .{}, 200);
    try std.testing.expectEqual(combat.Move.light1, player.move);
}

test "a charge let go on an empty bar comes out as the heavy it started from, for free" {
    var player = Player.init(spawn_at);
    player.update(.{ .press = .heavy, .heavy_held = true }, solid);
    run_ticks(&player, .{ .heavy_held = true }, combat.charge_full + 4);
    try std.testing.expectEqual(combat.Move.charge, player.move);
    player.update(.{ .tired = true }, solid);
    try std.testing.expectEqual(combat.Move.heavy, player.move);
    try std.testing.expectEqual(0, player.events.spend);
    try std.testing.expectEqual(@as(?combat.Move, null), player.events.started);
}

test "a light whetted while it was held comes out bright on an empty bar, for free" {
    const testing = std.testing;
    var player = Player.init(spawn_at);
    player.weapon = .hedgecutter;
    player.update(.{ .press = .light, .attack_held = true }, solid);
    for (0..combat.charge_full) |_| {
        if (player.move == .channel) break;
        player.update(.{ .attack_held = true }, solid);
    }
    try testing.expectEqual(combat.Move.channel, player.move);
    player.edge.whet();
    player.update(.{ .tired = true }, solid);
    try testing.expectEqual(combat.Move.arm_light1, player.move);
    try testing.expectEqual(@as(?combat.Move, .arm_light1), player.events.started);
    try testing.expectEqual(0, player.events.spend);
}

test "the heavy key swings at once, the charged swing goes off by itself" {
    var player = Player.init(spawn_at);
    player.update(.{ .press = .heavy }, solid);
    try std.testing.expectEqual(combat.Move.heavy, player.move);
    player = Player.init(spawn_at);
    player.update(.{ .press = .heavy, .heavy_held = true }, solid);
    run_ticks(&player, .{ .heavy_held = true }, combat.charge_max + 2);
    try std.testing.expectEqual(combat.Move.charged, player.move);
}

test "a light attack right after a roll is a roll attack, after a sprint a sprint attack" {
    const testing = std.testing;
    var player = Player.init(spawn_at);
    player.update(.{ .press = .roll }, solid);
    run_ticks(&player, .{}, Player.roll_ticks - 4);
    player.update(.{ .press = .light }, solid);
    while (player.mode == .roll) player.update(.{}, solid);
    try testing.expectEqual(combat.Move.roll_attack, player.move);
    player = Player.init(spawn_at);
    run_ticks(&player, .{ .x = 1, .run = true }, combat.sprint_min + 1);
    player.update(.{ .x = 1, .run = true, .press = .light }, solid);
    try testing.expectEqual(combat.Move.sprint_attack, player.move);
    player = Player.init(spawn_at);
    run_ticks(&player, .{ .x = 1 }, combat.sprint_min + 1);
    player.update(.{ .x = 1, .press = .light }, solid);
    try testing.expectEqual(combat.Move.light1, player.move);
}

// the subpixels of each tick from the press to the end of the wind up
fn carried(player: *Player, press: Player.Input) [16]i32 {
    var steps: [16]i32 = @splat(0);
    player.update(press, solid);
    const windup = player.spec().windup;
    for (steps[0 .. windup + 1], 0..) |*step, k| {
        if (k > 0) player.update(.{ .x = press.x, .run = press.run }, solid);
        step.* = @intCast(@reduce(.Add, @abs(player.pos - player.prev_pos)));
    }
    return steps;
}

test "sprint and roll attacks carry the speed through the wind up into their step" {
    const testing = std.testing;
    for ([_]combat.Weapon{ .hedgecutter, .bridgebreaker, .dreck }) |w| {
        var player = Player.init(spawn_at);
        player.weapon = w;
        run_ticks(&player, .{ .x = 1, .run = true }, combat.sprint_min + 1);
        const run: i32 = @intCast(@reduce(.Add, @abs(player.pos - player.prev_pos)));
        const sprint = carried(&player, .{ .x = 1, .run = true, .press = .light });
        try testing.expectEqual(combat.Move.sprint_attack, player.move);
        try testing.expectEqual(run, sprint[0]);
        const move_spec = player.spec();
        const own = move_spec.step;
        for (sprint[0..move_spec.windup], sprint[1 .. move_spec.windup + 1]) |a, b| {
            try testing.expect(b > 0 and (b - a) * (own - run) >= 0);
        }

        player = Player.init(spawn_at);
        player.weapon = w;
        player.dir = .right;
        player.update(.{ .press = .roll, .x = 1 }, solid);
        run_ticks(&player, .{ .x = 1 }, Player.roll_ticks - 2);
        const dash: i32 = @intCast(@reduce(.Add, @abs(player.pos - player.prev_pos)));
        const roll = carried(&player, .{ .x = 1, .press = .light });
        try testing.expectEqual(combat.Move.roll_attack, player.move);
        try testing.expectEqual(dash, roll[0]);
        for (roll[1 .. player.spec().windup + 1]) |b| try testing.expect(b > 0);
    }
}

test "Dreck's rip held on goes into the flurry with an opened mob in reach; a press ripostes" {
    const testing = std.testing;
    for ([_]bool{ true, false }) |held| {
        var player = Player.init(spawn_at);
        player.weapon = .dreck;
        player.update(.{ .press = .light }, solid);
        while (player.move != .light3) _ = chain_press(&player, .light);
        while (player.mode_ticks < player.spec().chain_from) player.update(.{}, solid);
        player.update(.{ .press = .light, .attack_held = held }, solid);
        try testing.expectEqual(combat.Move.light4, player.move);
        const open: Player.Input = .{ .attack_held = held, .riposte_ok = true };
        while (player.mode_ticks < player.spec().chain_from) player.update(open, solid);
        if (!held) player.update(.{ .press = .light, .riposte_ok = true }, solid);
        player.update(open, solid);
        try testing.expectEqual(
            if (held) combat.Move.flurry else combat.Move.riposte,
            player.move,
        );
    }
}

test "a riposte goes on an empty bar and cannot be hurt; other moves need stamina" {
    const testing = std.testing;
    var player = Player.init(spawn_at);
    player.update(.{ .press = .light, .tired = true }, solid);
    try testing.expect(player.mode != .attack and player.buffered == .none);
    player.update(.{ .press = .light, .tired = true, .riposte_ok = true }, solid);
    try testing.expectEqual(combat.Move.riposte, player.move);
    try testing.expect(player.invulnerable() and player.events.spend == 0);
}

test "the right hand swaps only while free, round its filled slots" {
    const testing = std.testing;
    var player = Player.init(spawn_at);
    player.update(.{ .cycle_right = true }, solid);
    try testing.expect(player.events.swapped and player.weapon == .moon);
    player.update(.{ .press = .light }, solid);
    player.update(.{ .cycle_right = true }, solid);
    try testing.expect(!player.events.swapped and player.weapon == .moon);
    _ = until_free(&player, .{}, 200);
    player.update(.{ .cycle_right = true }, solid);
    try testing.expectEqual(combat.Weapon.hedgecutter, player.weapon);
    const cycle: combat.Cycle = .{ .slots = .{ .thunder, null, .shears } };
    for ([_]combat.Weapon{ .thunder, .shears, .thunder }) |want| {
        player.update(.{ .cycle_right = true, .cycle = cycle }, solid);
        try testing.expectEqual(want, player.weapon);
    }
}

test "thunder in hand: attack forks, forks, the big fork; heavy calls the strike; no parry" {
    const testing = std.testing;
    const full: Player.Input = .{ .mana = Skilltree.start_vessel, .attack_held = true };
    var player = Player.init(spawn_at);
    player.weapon = .thunder;
    var light = full;
    light.press = .light;
    for ([_]combat.Cast{ .fork, .fork, .fork_big }, 0..) |want, k| {
        if (k > 0) while (player.mode_ticks < player.spec().chain_from) {
            player.update(full, solid);
        };
        player.update(light, solid);
        try testing.expectEqual(want, player.spec().cast);
    }
    _ = until_free(&player, .{}, 200);
    player.update(.{ .press = .heavy, .mana = Skilltree.start_vessel }, solid);
    try testing.expectEqual(combat.Cast.strike, player.spec().cast);
    _ = until_free(&player, .{}, 200);
    player.update(.{ .press = .parry }, solid);
    try testing.expect(player.mode != .attack);
    const riposte: Player.Input = .{
        .press = .light,
        .riposte_ok = true,
        .mana = Skilltree.start_vessel,
    };
    player.update(riposte, solid);
    try testing.expectEqual(combat.Move.light1, player.move);
}

test "a spell without the mana for it is turned down; the cast comes as the wind up ends" {
    const testing = std.testing;
    var player = Player.init(spawn_at);
    player.weapon = .thunder;
    const price = class.spec(.thunder, .light1).mana;
    player.update(.{ .press = .light, .mana = price - 1 }, solid);
    try testing.expect(player.events.no_mana and !player.events.denied and player.mode != .attack);
    player.update(.{ .press = .light, .mana = price }, solid);
    var casts: u32 = 0;
    var at: u32 = 0;
    while (player.mode == .attack) {
        player.update(.{}, solid);
        if (player.cast_now() != .none) {
            casts += 1;
            at = player.mode_ticks;
        }
    }
    try testing.expectEqual(@as(u32, 1), casts);
    try testing.expectEqual(@as(u32, class.spec(.thunder, .light1).windup), at);
}

test "a blade has no spell: the spell press alone does nothing" {
    var player = Player.init(spawn_at);
    player.update(.{ .press = .spell, .mana = Skilltree.start_vessel }, solid);
    try std.testing.expect(player.mode != .attack and player.mode != .roll);
}

test "Bridgebreaker is armored while its blade comes, not in its recovery" {
    var player = Player.init(spawn_at);
    player.weapon = .bridgebreaker;
    player.update(.{ .press = .light }, solid);
    try std.testing.expect(player.armored());
    const move_spec = player.spec();
    while (player.mode_ticks < move_spec.windup + move_spec.active) {
        player.update(.{}, solid);
    }
    try std.testing.expect(!player.armored());
    player.weapon = .hedgecutter;
    player.mode_ticks = 0;
    try std.testing.expect(!player.armored());
}

test "morph: the change plays out untouchable, then the wolf fights with its own moves" {
    const testing = std.testing;
    var player = Player.init(spawn_at);
    player.update(.{ .morph = true, .ring = .wolf }, solid);
    try testing.expect(player.events.morphing and player.mode == .morph and player.invulnerable());
    var n: u32 = 1;
    while (player.mode == .morph) : (n += 1) player.update(.{ .press = .light }, solid);
    try testing.expectEqual(170, n);
    try testing.expect(player.form == .wolf and player.events.morphed);
    try testing.expect(player.fighter() == .claws);
    player.update(.{ .press = .light }, solid);
    try testing.expectEqual(combat.Move.light1, player.move);
    try testing.expectEqual(class.spec(.claws, .light1).windup, player.spec().windup);
    const size: layout.Size = @bitCast(player_look.sprite(&player).size);
    try testing.expectEqual(@as(u8, 1), size.w);
}

test "the wolf: no parry, heavy falls on them, no swap, quicker" {
    const testing = std.testing;
    var player = Player.init(spawn_at);
    player.form = .wolf;
    player.update(.{ .cycle_right = true }, solid);
    try testing.expect(!player.events.swapped and player.weapon == .hedgecutter);
    player.update(.{ .press = .parry }, solid);
    try testing.expect(player.mode != .attack);
    player.update(.{ .press = .heavy }, solid);
    try testing.expectEqual(combat.Move.heavy, player.move);
    var w = Player.init(spawn_at);
    w.form = .wolf;
    var h = Player.init(spawn_at);
    run_ticks(&w, .{ .x = 1 }, 10);
    run_ticks(&h, .{ .x = 1 }, 10);
    try testing.expect(w.pos[0] - spawn_at[0] > h.pos[0] - spawn_at[0]);
}

test "a press held into the charge never shows its blade, its hit box or its slash frame" {
    const testing = std.testing;
    const light: Player.Input = .{ .attack_held = true, .mana = Skilltree.start_vessel };
    const heavy: Player.Input = .{ .heavy_held = true, .mana = Skilltree.start_vessel };
    const presses = [_]struct {
        press: combat.Press,
        move: combat.Move,
        held: Player.Input,
    }{
        .{ .press = .light, .move = .light1, .held = light },
        .{ .press = .heavy, .move = .heavy, .held = heavy },
    };
    for (std.enums.values(combat.Weapon)) |w| for (presses) |c| {
        if (!class.spec(w, c.move).charges) continue;
        var player = Player.init(spawn_at);
        player.weapon = w;
        var press = c.held;
        press.press = c.press;
        player.update(press, solid);
        try testing.expectEqual(c.move, player.move);
        for (0..class.spec(w, c.move).windup + 3) |_| {
            try testing.expect(player.sword_box() == null and player.swing_phase() == 0);
            player.update(c.held, solid);
        }
        try testing.expect(player.sword_box() == null and player.swing_phase() == 0);
        try testing.expect(player.move != c.move);
    };
}

fn into_recover(player: *Player, input: Player.Input, move: combat.Move) void {
    player.update(.{ .press = .light }, solid);
    while (player.move != move or player.mode_ticks < player.spec().chain_from) {
        player.update(input, solid);
    }
}

test "back, side and forward sticks with a press at the chain window start a branch" {
    const t = std.testing;
    const cases = [_]struct { x: i2, y: i2, press: combat.Press, to: combat.Move }{
        .{ .x = 0, .y = -1, .press = .light, .to = .back_cut },
        .{ .x = 1, .y = 0, .press = .light, .to = .side_cut },
        .{ .x = 0, .y = 1, .press = .heavy, .to = .lunge },
        .{ .x = 0, .y = 0, .press = .light, .to = .light2 },
    };
    for (cases) |c| {
        var player = Player.init(spawn_at);
        into_recover(&player, .{}, .light1);
        player.update(.{ .x = c.x, .y = c.y, .press = c.press }, solid);
        try t.expectEqual(c.to, player.move);
        try t.expectEqual(@as(?combat.Move, c.to), player.events.started);
    }
}

test "a light held into the chain with the stick back flurries on, no branch without a press" {
    const t = std.testing;
    var player = Player.init(spawn_at);
    player.weapon = .dreck;
    player.update(.{ .press = .light, .attack_held = true }, solid);
    const back = player.dir.opposite().way();
    const held: Player.Input = .{
        .x = @intCast(back[0]),
        .y = @intCast(back[1]),
        .attack_held = true,
    };
    try t.expectEqual(branch.Stick.back, player.stick(held));
    while (player.move == .light1) player.update(held, solid);
    try t.expectEqual(combat.Move.flurry, player.move);
}

test "a side cut turns the body to the stick, a back cut steps away from the facing" {
    const t = std.testing;
    var player = Player.init(spawn_at);
    into_recover(&player, .{}, .light1);
    player.update(.{ .x = 1, .press = .light }, solid);
    try t.expectEqual(SheetStrip.Dir.right, player.dir);
    player = Player.init(spawn_at);
    into_recover(&player, .{}, .light1);
    player.update(.{ .y = -1, .press = .light }, solid);
    try t.expectEqual(SheetStrip.Dir.down, player.dir);
    const y = player.pos[1];
    while (player.mode == .attack and !player.spec().out(player.mode_ticks)) {
        player.update(.{}, solid);
    }
    player.update(.{}, solid);
    try t.expect(player.pos[1] < y);
}

test "a finisher branch waits for a landed blow, a landed blow opens the roll cancel early" {
    const t = std.testing;
    var player = Player.init(spawn_at);
    player.update(.{ .press = .heavy }, solid);
    const move_spec = player.spec();
    while (player.mode_ticks < move_spec.chain_from) player.update(.{}, solid);
    player.update(.{ .press = .light }, solid);
    try t.expectEqual(combat.Move.light1, player.move);
    player = Player.init(spawn_at);
    player.update(.{ .press = .heavy }, solid);
    player.update(.{ .landed = true }, solid);
    while (player.mode_ticks < move_spec.chain_from) player.update(.{}, solid);
    player.update(.{ .press = .light }, solid);
    try t.expectEqual(combat.Move.finisher, player.move);

    const light1_spec = class.spec(.hedgecutter, .light1);
    try t.expect(light1_spec.cancel_hit < light1_spec.cancel_from);
    for ([_]bool{ false, true }) |landed| {
        player = Player.init(spawn_at);
        player.update(.{ .press = .light }, solid);
        if (landed) player.update(.{ .landed = true }, solid);
        while (player.mode_ticks < light1_spec.cancel_hit) player.update(.{}, solid);
        player.update(.{ .press = .roll }, solid);
        try t.expectEqual(landed, player.mode == .roll);
    }
}
