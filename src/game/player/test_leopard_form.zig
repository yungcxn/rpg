//! tests: the leopard form: its strike chain, the two bound roll and the turn, its strips

const std = @import("std");
const combat = @import("../fight/combat.zig");
const Player = @import("../Player.zig");
const player_bound = @import("bound.zig");
const art_leopard = @import("../art/forms/leopard.zig");
const engine = @import("engine");
const Form = @import("Form.zig");
const look = @import("look.zig");

const overworld = &@import("../world/overworld.zig").baked;

fn leopard() Player {
    var p = Player.init(overworld.spawn);
    p.update(.{ .morph = true, .ring = .leopard }, &overworld.solid);
    while (p.mode == .morph) p.update(.{}, &overworld.solid);
    return p;
}

fn run(p: *Player, input: Player.Input, n: usize) void {
    for (0..n) |_| p.update(input, &overworld.solid);
}

test "the animal ring's tap changes into the leopard, who fights with strikes and no blade" {
    const p = leopard();
    try std.testing.expectEqual(Form.FormId.leopard, p.form);
    try std.testing.expectEqual(combat.Weapon.strikes, p.fighter());
    try std.testing.expect(!p.shape().can_parry and p.shape().bounds);
}

test "the strike chain: jab, jab, kick, then a jab again, each its own body" {
    var p = leopard();
    const want = [_]struct { combat.Move, engine.Strip.Strips }{
        .{ .light1, art_leopard.jab },
        .{ .light2, art_leopard.jab },
        .{ .light3, art_leopard.kick },
        .{ .light1, art_leopard.jab },
    };
    for (want) |w| {
        p.update(.{ .press = .light }, &overworld.solid);
        while (p.mode == .attack and p.move != w[0]) p.update(.{}, &overworld.solid);
        try std.testing.expect(p.mode == .attack and p.move == w[0]);
        try std.testing.expectEqual(w[1].get(p.dir).tx, look.strip(&p).tx);
        while (p.mode == .attack and p.mode_ticks < p.spec().chain_from) {
            p.update(.{}, &overworld.solid);
        }
    }
}

test "every strike frame stays inside its strip and the kick ends on the stance frame" {
    var p = leopard();
    p.update(.{ .press = .light }, &overworld.solid);
    while (p.mode == .attack) {
        try std.testing.expect(look.frame(&p) < look.strip(&p).frames);
        p.update(.{}, &overworld.solid);
    }
}

test "the roll: gather, two bounds, the stance; the strip walks its frames in order" {
    var p = leopard();
    p.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
    try std.testing.expectEqual(Player.Mode.roll, p.mode);
    var last: u32 = 0;
    while (p.mode == .roll) {
        const f = look.frame(&p);
        try std.testing.expect(f >= last and f < art_leopard.frames_of(.roll));
        try std.testing.expectEqual(art_leopard.look.roll.get(p.dir).tx, look.strip(&p).tx);
        last = f;
        p.update(.{ .x = 1 }, &overworld.solid);
    }
    try std.testing.expectEqual(@as(u32, art_leopard.frames_of(.roll) - 1), last);
}

test "the second bound turns toward the stick, at most 45 degrees, and nowhere else" {
    var p = leopard();
    p.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
    const first = p.roll_vel;
    while (p.mode_ticks < player_bound.turn_tick) {
        p.update(.{ .y = -1 }, &overworld.solid);
        if (p.mode_ticks < player_bound.turn_tick) try std.testing.expectEqual(first, p.roll_vel);
    }
    p.update(.{ .y = -1 }, &overworld.solid);
    try std.testing.expect(p.roll_vel[1] < 0 and p.roll_vel[0] > 0);
    try std.testing.expectApproxEqAbs(-p.roll_vel[0], p.roll_vel[1], 0.001);
    const turned = p.roll_vel;
    run(&p, .{ .y = 1 }, 3);
    try std.testing.expectEqual(turned, p.roll_vel);
}

test "the human's roll never turns" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
    const first = p.roll_vel;
    while (p.mode_ticks + 1 < Player.roll_ticks) p.update(.{ .y = 1 }, &overworld.solid);
    try std.testing.expectEqual(first, p.roll_vel);
}
