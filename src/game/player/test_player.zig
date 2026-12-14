//! tests: the player's rules: speeds, roll, collision, chains, holds, casts, branches, wolf moves

const std = @import("std");
const combat = @import("../fight/combat.zig");
const Player = @import("../Player.zig");
const art_player = @import("../art/player.zig");
const engine = @import("engine");
const look = @import("look.zig");
const Form = @import("Form.zig");
const player_health = @import("health.zig");
const overworld = &@import("../world/overworld.zig").baked;

fn run_ticks(p: *Player, input: Player.Input, n: usize) void {
    for (0..n) |_| p.update(input, &overworld.solid);
}

test "walk, run and diagonal speed" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = 1 }, 10);
    try testing.expectApproxEqAbs(overworld.spawn[0] + 10 * Player.walk_speed, p.pos[0], 0.001);
    try testing.expectEqual(Player.Mode.walk, p.mode);
    try testing.expectEqual(engine.Strip.Dir.right, p.dir);

    p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = -1, .run = true }, 10);
    try testing.expectApproxEqAbs(overworld.spawn[0] - 10 * Player.run_speed, p.pos[0], 0.001);
    try testing.expectEqual(engine.Strip.Dir.left, p.dir);

    p = Player.init(overworld.spawn);
    p.dir = .up;
    run_ticks(&p, .{ .x = 1, .y = -1 }, 4);
    try testing.expectEqual(engine.Strip.Dir.up, p.dir);
    try testing.expectApproxEqAbs(overworld.spawn[1] - 4 * std.math.sqrt1_2, p.pos[1], 0.001);
}

test "roll runs its full animation, then idles" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .roll }, &overworld.solid);
    try testing.expectEqual(Player.Mode.roll, p.mode);
    run_ticks(&p, .{ .x = -1 }, Player.roll_ticks - 2);
    try testing.expectEqual(Player.Mode.roll, p.mode);
    try testing.expectEqual(@as(u32, art_player.roll.get(.down).frames - 1), look.frame(&p));
    p.update(.{}, &overworld.solid);
    try testing.expectEqual(Player.Mode.idle, p.mode);
    const rolled: f32 = @as(f32, @floatFromInt(Player.roll_ticks)) * Player.roll_speed;
    try testing.expectApproxEqAbs(overworld.spawn[1] + rolled, p.pos[1], 0.001);
}

test "a heavy class rolls shorter and slower through the whole strip" {
    const testing = std.testing;
    const heavy = combat.heavy_roll;
    const ticks: f32 = @floatFromInt(heavy.ticks);
    try testing.expect(heavy.ticks > Player.roll_ticks and heavy.speed < Player.roll_speed);
    try testing.expect(ticks * heavy.speed < @as(f32, Player.roll_ticks) * Player.roll_speed);

    var p = Player.init(overworld.spawn);
    p.weapon = .bridgebreaker;
    p.update(.{ .press = .roll }, &overworld.solid);
    run_ticks(&p, .{}, heavy.ticks - 2);
    try testing.expectEqual(Player.Mode.roll, p.mode);
    try testing.expectEqual(@as(u32, art_player.roll.get(.down).frames - 1), look.frame(&p));
    p.update(.{}, &overworld.solid);
    try testing.expectEqual(Player.Mode.idle, p.mode);
    try testing.expectApproxEqAbs(overworld.spawn[1] + ticks * heavy.speed, p.pos[1], 0.001);

    p = Player.init(overworld.spawn);
    p.weapon = .bridgebreaker;
    p.form = .vampire;
    p.update(.{ .press = .roll }, &overworld.solid);
    try testing.expectEqual(Form.forms.get(.vampire).dash, p.rolling.speed);
}

test "a roll out of a run, or soon after one, goes further and faster" {
    const testing = std.testing;
    const plain: combat.Roll = .{
        .ticks = Player.roll_ticks,
        .speed = Player.roll_speed,
        .stamina = 0,
    };
    const sprint = combat.sprinted(plain);
    try testing.expect(sprint.ticks > Player.roll_ticks and sprint.speed > Player.roll_speed);

    var p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .y = 1, .run = true }, 5);
    p.update(.{ .y = 1, .run = true, .press = .roll }, &overworld.solid);
    try testing.expectEqual(sprint.speed, p.rolling.speed);
    run_ticks(&p, .{}, sprint.ticks - 2);
    try testing.expectEqual(Player.Mode.roll, p.mode);
    p.update(.{}, &overworld.solid);
    try testing.expectEqual(Player.Mode.idle, p.mode);

    for ([_]u16{ combat.sprint_roll_grace - 1, combat.sprint_roll_grace }) |idle| {
        p = Player.init(overworld.spawn);
        run_ticks(&p, .{ .y = 1, .run = true }, 5);
        run_ticks(&p, .{}, idle);
        p.update(.{ .press = .roll }, &overworld.solid);
        const sprinted = idle < combat.sprint_roll_grace;
        try testing.expectEqual(sprinted, p.rolling.ticks == sprint.ticks);
    }
}

test "the roll shows each pose of its strip in order and signals its start once" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .roll }, &overworld.solid);
    try testing.expect(p.events.rolled);
    var last: u32 = 0;
    var seen: u32 = 1;
    while (p.mode == .roll) : (p.update(.{}, &overworld.solid)) {
        const f = look.frame(&p);
        try testing.expect(f == last or f == last + 1);
        if (f != last) seen += 1;
        last = f;
        if (p.mode_ticks > 1) try testing.expect(!p.events.rolled);
    }
    try testing.expectEqual(@as(u32, art_player.roll.get(.down).frames), seen);
}

test "collision stops at the forest edge" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .y = -1, .run = true }, 2000);
    const feet_top = p.pos[1] + Player.box_y;
    try testing.expect(feet_top >= 4 * engine.layout.tile_px - 0.001);
    try testing.expect(p.pos[1] < overworld.spawn[1]);
}

fn until_free(p: *Player, input: Player.Input, limit: usize) usize {
    var n: usize = 0;
    while (n < limit and p.mode == .attack) : (n += 1) p.update(input, &overworld.solid);
    return n;
}

test "light chain: a press late in a swing starts the next hit, the third starts over" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light }, &overworld.solid);
    try testing.expectEqual(combat.Move.light1, p.move);
    try testing.expectEqual(@as(?combat.Move, .light1), p.events.started);
    const l1 = combat.spec(.hedgecutter, .light1);
    run_ticks(&p, .{}, l1.windup + 1);
    p.update(.{ .press = .light }, &overworld.solid);
    var n: usize = 0;
    while (p.events.started == null) : (n += 1) p.update(.{}, &overworld.solid);
    try testing.expectEqual(combat.Move.light2, p.move);
    try testing.expect(p.mode_ticks == 0 and n < combat.buffer_ticks);
    for ([_]combat.Move{ .light3, .light1 }) |want| {
        const s = p.spec();
        while (p.mode_ticks < s.chain_from) p.update(.{}, &overworld.solid);
        p.update(.{ .press = .light }, &overworld.solid);
        try testing.expectEqual(want, p.move);
    }
}

test "a press once the blade is out waits for the chain, one in the wind up ages out" {
    const testing = std.testing;
    const heavy = combat.spec(.reach, .heavy);
    try testing.expect(heavy.chain_from - heavy.windup > combat.buffer_ticks);
    for ([_]u16{ heavy.windup, 1 }) |at| {
        var p = Player.init(overworld.spawn);
        p.weapon = .reach;
        p.update(.{ .press = .heavy }, &overworld.solid);
        while (p.mode_ticks < at) p.update(.{}, &overworld.solid);
        p.update(.{ .press = .heavy }, &overworld.solid);
        while (p.move == .heavy and p.mode == .attack) p.update(.{}, &overworld.solid);
        const waited = at >= heavy.windup;
        try testing.expectEqual(waited, p.move == .heavy2 and p.mode == .attack);
    }
}

fn chain_press(p: *Player, press: combat.Press) combat.Move {
    while (p.mode_ticks < p.spec().chain_from) p.update(.{}, &overworld.solid);
    p.update(.{ .press = press }, &overworld.solid);
    return p.move;
}

test "each class chains its own number of lights, then starts over; heavy into heavy" {
    const testing = std.testing;
    for (std.enums.values(combat.Weapon)[0..combat.blades]) |w| {
        var p = Player.init(overworld.spawn);
        p.weapon = w;
        p.update(.{ .press = .light }, &overworld.solid);
        var n: u8 = 1;
        while (p.move != combat.last_light(w)) : (n += 1) {
            try testing.expectEqual(combat.lights[n], chain_press(&p, .light));
        }
        try testing.expectEqual(combat.classes.get(w).lights, n);
        try testing.expectEqual(combat.Move.light1, chain_press(&p, .light));
        try testing.expectEqual(combat.Move.heavy, chain_press(&p, .heavy));
        try testing.expectEqual(combat.Move.heavy2, chain_press(&p, .heavy));
        try testing.expectEqual(combat.Move.heavy, chain_press(&p, .heavy));
        try testing.expectEqual(combat.Move.light1, chain_press(&p, .light));
    }
}

test "a press too early is gone by the time the move could take it" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light }, &overworld.solid);
    p.update(.{ .press = .light }, &overworld.solid);
    const used = until_free(&p, .{}, 200);
    try std.testing.expectEqual(combat.Move.light1, p.move);
    try std.testing.expectEqual(@as(usize, combat.spec(.hedgecutter, .light1).total() - 1), used);
}

test "a roll cuts a swing only late in its recovery, a parry recovers in full" {
    const testing = std.testing;
    const l1 = combat.spec(.hedgecutter, .light1);
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light }, &overworld.solid);
    run_ticks(&p, .{}, l1.windup + l1.active);
    p.update(.{ .press = .roll }, &overworld.solid);
    while (p.mode == .attack) p.update(.{}, &overworld.solid);
    try testing.expectEqual(Player.Mode.roll, p.mode);
    p = Player.init(overworld.spawn);
    p.update(.{ .press = .light }, &overworld.solid);
    p.update(.{ .press = .roll }, &overworld.solid);
    _ = until_free(&p, .{}, 200);
    try testing.expect(p.mode != .roll);
    p = Player.init(overworld.spawn);
    p.update(.{ .press = .parry }, &overworld.solid);
    try testing.expect(p.parrying() or p.mode_ticks == 0);
    p.update(.{ .press = .roll }, &overworld.solid);
    const used = until_free(&p, .{}, 200);
    try testing.expectEqual(@as(usize, combat.spec(.hedgecutter, .parry).total() - 1), used);
}

test "a parry stands: the guard never steps the player on, whatever the class" {
    for (std.enums.values(combat.Weapon)) |w| {
        var p = Player.init(overworld.spawn);
        p.weapon = w;
        const at = p.pos;
        p.update(.{ .press = .parry }, &overworld.solid);
        _ = until_free(&p, .{}, 200);
        try std.testing.expectEqual(at, p.pos);
    }
}

test "holding heavy: held past the wind up still the heavy, long a charged swing" {
    const testing = std.testing;
    const cases = [_]struct { hold: u32, want: combat.Move }{
        .{ .hold = combat.spec(.hedgecutter, .heavy).windup + 4, .want = .heavy },
        .{ .hold = combat.charge_full + 4, .want = .charged },
    };
    for (cases) |c| {
        var p = Player.init(overworld.spawn);
        p.update(.{ .press = .heavy, .heavy_held = true }, &overworld.solid);
        var k: u32 = 1;
        while (k < c.hold) : (k += 1) p.update(.{ .heavy_held = true }, &overworld.solid);
        try testing.expectEqual(combat.Move.charge, p.move);
        p.update(.{}, &overworld.solid);
        try testing.expectEqual(c.want, p.move);
        try testing.expectEqual(@as(u32, combat.spec(.hedgecutter, c.want).windup), p.mode_ticks);
        const paid = combat.spec(.hedgecutter, .heavy).stamina;
        const extra = combat.spec(.hedgecutter, c.want).stamina - paid;
        try testing.expectEqual(if (c.want == .heavy) @as(f32, 0) else extra, p.events.spend);
    }
}

test "a charge walks slowly with its facing kept and steps up; a heavy class stays rooted" {
    const testing = std.testing;
    const walk = combat.charge_full;
    for ([_]combat.Weapon{ .hedgecutter, .bridgebreaker }) |w| {
        var p = Player.init(overworld.spawn);
        p.weapon = w;
        p.dir = .up;
        p.update(.{ .press = .heavy, .heavy_held = true }, &overworld.solid);
        run_ticks(&p, .{ .heavy_held = true }, combat.spec(w, .heavy).windup);
        try testing.expectEqual(combat.Move.charge, p.move);
        const from = p.pos;
        var lifted = false;
        var steps: [2]u32 = .{ 0, 0 };
        for (0..walk) |_| {
            p.update(.{ .heavy_held = true, .x = 1 }, &overworld.solid);
            lifted = lifted or p.hop_lift() > 0;
            if (p.charge_footfall()) |foot| steps[foot] += 1;
        }
        const feet: u32 = if (w == .hedgecutter) walk / Player.walk_frame_ticks else 0;
        try testing.expectEqual(feet, steps[0] + steps[1]);
        try testing.expect(steps[1] -% steps[0] <= 1);
        try testing.expectEqual(combat.Move.charge, p.move);
        try testing.expectEqual(engine.Strip.Dir.up, p.dir);
        const pace: f32 = if (w == .hedgecutter) Player.run_speed * Player.charge_walk_share else 0;
        try testing.expectApproxEqAbs(from[0] + walk * pace, p.pos[0], 0.01);
        try testing.expectEqual(w == .hedgecutter, lifted);
        p.update(.{ .x = 1 }, &overworld.solid);
        try testing.expectEqual(combat.Move.charged, p.move);
        try testing.expectEqual(@as(f32, 0), p.hop_lift());
    }
}

test "a held light only swings: it never charges (the heavy key does)" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    for (0..combat.charge_full + 4) |_| {
        try std.testing.expect(p.move != .charge and p.move != .charged);
        p.update(.{ .attack_held = true }, &overworld.solid);
    }
    _ = until_free(&p, .{}, 200);
    try std.testing.expectEqual(combat.Move.light1, p.move);
}

test "a charge let go on an empty bar comes out as the heavy it started from, for free" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .heavy, .heavy_held = true }, &overworld.solid);
    run_ticks(&p, .{ .heavy_held = true }, combat.charge_full + 4);
    try std.testing.expectEqual(combat.Move.charge, p.move);
    p.update(.{ .tired = true }, &overworld.solid);
    try std.testing.expectEqual(combat.Move.heavy, p.move);
    try std.testing.expectEqual(@as(f32, 0), p.events.spend);
    try std.testing.expectEqual(@as(?combat.Move, null), p.events.started);
}

test "the heavy key swings at once, the charged swing goes off by itself" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .heavy }, &overworld.solid);
    try std.testing.expectEqual(combat.Move.heavy, p.move);
    p = Player.init(overworld.spawn);
    p.update(.{ .press = .heavy, .heavy_held = true }, &overworld.solid);
    run_ticks(&p, .{ .heavy_held = true }, combat.charge_max + 2);
    try std.testing.expectEqual(combat.Move.charged, p.move);
}

test "a light attack right after a roll is a roll attack, after a sprint a sprint attack" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .roll }, &overworld.solid);
    run_ticks(&p, .{}, Player.roll_ticks - 4);
    p.update(.{ .press = .light }, &overworld.solid);
    while (p.mode == .roll) p.update(.{}, &overworld.solid);
    try testing.expectEqual(combat.Move.roll_attack, p.move);
    p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = 1, .run = true }, combat.sprint_min + 1);
    p.update(.{ .x = 1, .run = true, .press = .light }, &overworld.solid);
    try testing.expectEqual(combat.Move.sprint_attack, p.move);
    p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = 1 }, combat.sprint_min + 1);
    p.update(.{ .x = 1, .press = .light }, &overworld.solid);
    try testing.expectEqual(combat.Move.light1, p.move);
}

// the px of each tick from the press to the end of the wind up
fn carried(p: *Player, press: Player.Input) [16]f32 {
    var px: [16]f32 = @splat(0);
    p.update(press, &overworld.solid);
    const windup = p.spec().windup;
    for (px[0 .. windup + 1], 0..) |*one, k| {
        if (k > 0) p.update(.{ .x = press.x, .run = press.run }, &overworld.solid);
        one.* = @reduce(.Add, @abs(p.pos - p.prev_pos));
    }
    return px;
}

test "sprint and roll attacks carry the speed through the wind up into their step" {
    const testing = std.testing;
    for ([_]combat.Weapon{ .hedgecutter, .bridgebreaker, .dreck }) |w| {
        var p = Player.init(overworld.spawn);
        p.weapon = w;
        run_ticks(&p, .{ .x = 1, .run = true }, combat.sprint_min + 1);
        const run = @reduce(.Add, @abs(p.pos - p.prev_pos));
        const sprint = carried(&p, .{ .x = 1, .run = true, .press = .light });
        try testing.expectEqual(combat.Move.sprint_attack, p.move);
        try testing.expectApproxEqAbs(run, sprint[0], 0.01);
        const s = p.spec();
        for (sprint[0..s.windup], sprint[1 .. s.windup + 1]) |a, b| {
            try testing.expect(b > 0 and (b - a) * (s.step - run) >= -0.001);
        }

        p = Player.init(overworld.spawn);
        p.weapon = w;
        p.dir = .right;
        p.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
        run_ticks(&p, .{ .x = 1 }, Player.roll_ticks - 2);
        const dash = @reduce(.Add, @abs(p.pos - p.prev_pos));
        const roll = carried(&p, .{ .x = 1, .press = .light });
        try testing.expectEqual(combat.Move.roll_attack, p.move);
        try testing.expectApproxEqAbs(dash, roll[0], 0.01);
        for (roll[1 .. p.spec().windup + 1]) |b| try testing.expect(b > 0);
    }
}

test "Dreck's rip held on goes into the flurry with an opened mob in reach; a press ripostes" {
    const testing = std.testing;
    for ([_]bool{ true, false }) |held| {
        var p = Player.init(overworld.spawn);
        p.weapon = .dreck;
        p.update(.{ .press = .light }, &overworld.solid);
        while (p.move != .light3) _ = chain_press(&p, .light);
        while (p.mode_ticks < p.spec().chain_from) p.update(.{}, &overworld.solid);
        p.update(.{ .press = .light, .attack_held = held }, &overworld.solid);
        try testing.expectEqual(combat.Move.light4, p.move);
        const open: Player.Input = .{ .attack_held = held, .riposte_ok = true };
        while (p.mode_ticks < p.spec().chain_from) p.update(open, &overworld.solid);
        if (!held) p.update(.{ .press = .light, .riposte_ok = true }, &overworld.solid);
        p.update(open, &overworld.solid);
        try testing.expectEqual(if (held) combat.Move.flurry else combat.Move.riposte, p.move);
    }
}

test "a riposte goes on an empty bar and cannot be hurt; other moves need stamina" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light, .tired = true }, &overworld.solid);
    try testing.expect(p.mode != .attack and p.buffered == .none);
    p.update(.{ .press = .light, .tired = true, .riposte_ok = true }, &overworld.solid);
    try testing.expectEqual(combat.Move.riposte, p.move);
    try testing.expect(p.invulnerable() and p.events.spend == 0);
}

test "the right hand swaps only while free, round its filled slots" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .swap = true }, &overworld.solid);
    try testing.expect(p.events.swapped and p.weapon == .moon);
    p.update(.{ .press = .light }, &overworld.solid);
    p.update(.{ .swap = true }, &overworld.solid);
    try testing.expect(!p.events.swapped and p.weapon == .moon);
    _ = until_free(&p, .{}, 200);
    p.update(.{ .swap = true }, &overworld.solid);
    try testing.expectEqual(combat.Weapon.hedgecutter, p.weapon);
    const cycle: combat.Cycle = .{ .slots = .{ .thunder, null, .shears } };
    for ([_]combat.Weapon{ .thunder, .shears, .thunder }) |want| {
        p.update(.{ .swap = true, .cycle = cycle }, &overworld.solid);
        try testing.expectEqual(want, p.weapon);
    }
}

test "a scroll in hand: attack casts bolt, bolt, nova; heavy a nova; no parry or charge" {
    const testing = std.testing;
    const full: Player.Input = .{ .mana = player_health.start_vessel, .attack_held = true };
    var p = Player.init(overworld.spawn);
    p.weapon = .thunder;
    var light = full;
    light.press = .light;
    for ([_]combat.Cast{ .fork, .fork, .fork_big }, 0..) |want, k| {
        if (k > 0) while (p.mode_ticks < p.spec().chain_from) p.update(full, &overworld.solid);
        p.update(light, &overworld.solid);
        try testing.expectEqual(want, p.spec().cast);
    }
    _ = until_free(&p, .{}, 200);
    p.update(.{ .press = .heavy, .mana = player_health.start_vessel }, &overworld.solid);
    try testing.expectEqual(combat.Cast.strike, p.spec().cast);
    _ = until_free(&p, .{}, 200);
    p.update(.{ .press = .parry }, &overworld.solid);
    try testing.expect(p.mode != .attack);
    const riposte: Player.Input = .{
        .press = .light,
        .riposte_ok = true,
        .mana = player_health.start_vessel,
    };
    p.update(riposte, &overworld.solid);
    try testing.expectEqual(combat.Move.light1, p.move);
    try testing.expect(p.move != .charge);
}

test "a spell without the mana for it is turned down; the cast comes as the wind up ends" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.weapon = .thunder;
    const price = combat.spec(.thunder, .light1).mana;
    p.update(.{ .press = .light, .mana = price - 1 }, &overworld.solid);
    try testing.expect(p.events.no_mana and !p.events.denied and p.mode != .attack);
    p.update(.{ .press = .light, .mana = price }, &overworld.solid);
    var casts: u32 = 0;
    var at: u32 = 0;
    while (p.mode == .attack) {
        p.update(.{}, &overworld.solid);
        if (p.cast_now() != .none) {
            casts += 1;
            at = p.mode_ticks;
        }
    }
    try testing.expectEqual(@as(u32, 1), casts);
    try testing.expectEqual(@as(u32, combat.spec(.thunder, .light1).windup), at);
}

test "a blade has no spell: the spell press alone does nothing" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .spell, .mana = player_health.start_vessel }, &overworld.solid);
    try std.testing.expect(p.mode != .attack and p.mode != .roll);
}

test "Bridgebreaker is armored while its blade comes, not in its recovery" {
    var p = Player.init(overworld.spawn);
    p.weapon = .bridgebreaker;
    p.update(.{ .press = .light }, &overworld.solid);
    try std.testing.expect(p.armored());
    const s = p.spec();
    while (p.mode_ticks < s.windup + s.active) p.update(.{}, &overworld.solid);
    try std.testing.expect(!p.armored());
    p.weapon = .hedgecutter;
    p.mode_ticks = 0;
    try std.testing.expect(!p.armored());
}

test "morph: the change plays out untouchable, then the wolf fights with its own moves" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .morph = true, .ring = .wolf }, &overworld.solid);
    try testing.expect(p.events.morphing and p.mode == .morph and p.invulnerable());
    var n: u32 = 1;
    while (p.mode == .morph) : (n += 1) p.update(.{ .press = .light }, &overworld.solid);
    try testing.expectEqual(@as(u32, Player.morph_in_ticks), n);
    try testing.expect(p.form == .wolf and p.events.morphed and p.fighter() == .claws);
    p.update(.{ .press = .light }, &overworld.solid);
    try testing.expectEqual(combat.Move.light1, p.move);
    try testing.expectEqual(combat.spec(.claws, .light1).windup, p.spec().windup);
    try testing.expectEqual(@as(u8, 2), @as(engine.layout.Size, @bitCast(look.sprite(&p).size)).w);
}

test "the wolf: no parry, heavy howls standing and pounces in a run, no swap, quicker" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.form = .wolf;
    p.update(.{ .swap = true }, &overworld.solid);
    try testing.expect(!p.events.swapped and p.weapon == .hedgecutter);
    p.update(.{ .press = .parry }, &overworld.solid);
    try testing.expect(p.mode != .attack);
    p.update(.{ .press = .heavy }, &overworld.solid);
    try testing.expectEqual(combat.Move.howl, p.move);
    var r = Player.init(overworld.spawn);
    r.form = .wolf;
    run_ticks(&r, .{ .x = 1, .run = true }, 30);
    r.update(.{ .x = 1, .run = true, .press = .heavy }, &overworld.solid);
    try testing.expect(r.move != .howl);
    try testing.expectEqual(combat.Motion.pounce, r.spec().motion);
    var w = Player.init(overworld.spawn);
    w.form = .wolf;
    var h = Player.init(overworld.spawn);
    run_ticks(&w, .{ .x = 1 }, 10);
    run_ticks(&h, .{ .x = 1 }, 10);
    try testing.expect(w.pos[0] - overworld.spawn[0] > h.pos[0] - overworld.spawn[0]);
}

test "a press held into the charge never shows its blade, its hit box or its slash frame" {
    const testing = std.testing;
    const light: Player.Input = .{ .attack_held = true, .mana = player_health.start_vessel };
    const heavy: Player.Input = .{ .heavy_held = true, .mana = player_health.start_vessel };
    const presses = [_]struct { press: combat.Press, move: combat.Move, held: Player.Input }{
        .{ .press = .light, .move = .light1, .held = light },
        .{ .press = .heavy, .move = .heavy, .held = heavy },
    };
    for (std.enums.values(combat.Weapon)) |w| for (presses) |c| {
        if (!combat.spec(w, c.move).charges) continue;
        var p = Player.init(overworld.spawn);
        p.weapon = w;
        var press = c.held;
        press.press = c.press;
        p.update(press, &overworld.solid);
        try testing.expectEqual(c.move, p.move);
        for (0..combat.spec(w, c.move).windup + 3) |_| {
            try testing.expect(p.sword_box() == null and p.swing_phase() == 0);
            p.update(c.held, &overworld.solid);
        }
        try testing.expect(p.sword_box() == null and p.swing_phase() == 0);
        try testing.expect(p.move != c.move);
    };
}

fn into_recover(p: *Player, input: Player.Input, move: combat.Move) void {
    p.update(.{ .press = .light }, &overworld.solid);
    while (p.move != move or p.mode_ticks < p.spec().chain_from) p.update(input, &overworld.solid);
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
        var p = Player.init(overworld.spawn);
        into_recover(&p, .{}, .light1);
        p.update(.{ .x = c.x, .y = c.y, .press = c.press }, &overworld.solid);
        try t.expectEqual(c.to, p.move);
        try t.expectEqual(@as(?combat.Move, c.to), p.events.started);
    }
}

test "a side cut turns the body to the stick, a back cut steps away from the facing" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    into_recover(&p, .{}, .light1);
    p.update(.{ .x = 1, .press = .light }, &overworld.solid);
    try t.expectEqual(engine.Strip.Dir.right, p.dir);
    p = Player.init(overworld.spawn);
    into_recover(&p, .{}, .light1);
    p.update(.{ .y = -1, .press = .light }, &overworld.solid);
    try t.expectEqual(engine.Strip.Dir.down, p.dir);
    const y = p.pos[1];
    while (p.mode == .attack and !p.spec().out(p.mode_ticks)) p.update(.{}, &overworld.solid);
    p.update(.{}, &overworld.solid);
    try t.expect(p.pos[1] < y);
}

test "a finisher branch waits for a landed blow, a landed blow opens the roll cancel early" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .heavy }, &overworld.solid);
    const s = p.spec();
    while (p.mode_ticks < s.chain_from) p.update(.{}, &overworld.solid);
    p.update(.{ .press = .light }, &overworld.solid);
    try t.expectEqual(combat.Move.light1, p.move);
    p = Player.init(overworld.spawn);
    p.update(.{ .press = .heavy }, &overworld.solid);
    p.update(.{ .landed = true }, &overworld.solid);
    while (p.mode_ticks < s.chain_from) p.update(.{}, &overworld.solid);
    p.update(.{ .press = .light }, &overworld.solid);
    try t.expectEqual(combat.Move.finisher, p.move);

    const l = combat.spec(.hedgecutter, .light1);
    try t.expect(l.cancel_hit < l.cancel_from);
    for ([_]bool{ false, true }) |landed| {
        p = Player.init(overworld.spawn);
        p.update(.{ .press = .light }, &overworld.solid);
        if (landed) p.update(.{ .landed = true }, &overworld.solid);
        while (p.mode_ticks < l.cancel_hit) p.update(.{}, &overworld.solid);
        p.update(.{ .press = .roll }, &overworld.solid);
        try t.expectEqual(landed, p.mode == .roll);
    }
}
