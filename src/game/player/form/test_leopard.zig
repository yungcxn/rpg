//! tests: the leopard form: its strike chain, the two bound roll and the turn, its strips

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const Player = @import("../../Player.zig");
const bound = @import("../bound.zig");
const art_form_leopard = @import("../../art/form/leopard.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fight_form = @import("../../fight/form.zig");
const player_look = @import("../look.zig");

const overworld = &@import("../../overworld.zig").built;

fn leopard() Player {
    var player = Player.init(fixed.from_px(overworld.spawn));
    player.update(.{ .morph = true, .ring = .leopard }, &overworld.solid);
    while (player.mode == .morph) player.update(.{}, &overworld.solid);
    return player;
}

fn run(player: *Player, input: Player.Input, n: usize) void {
    for (0..n) |_| player.update(input, &overworld.solid);
}

test "the animal ring's tap changes into the leopard, who fights with strikes and no blade" {
    const player = leopard();
    try std.testing.expectEqual(fight_form.Id.leopard, player.form);
    try std.testing.expectEqual(combat.Weapon.strikes, player.fighter());
    try std.testing.expect(!player.shape().can_parry and player.shape().bounds);
}

test "the strike chain: jab, jab, kick, then a jab again, each its own body" {
    var player = leopard();
    const want = [_]struct { combat.Move, SheetStrip.Strips }{
        .{ .light1, art_form_leopard.jab },
        .{ .light2, art_form_leopard.jab },
        .{ .light3, art_form_leopard.kick },
        .{ .light1, art_form_leopard.jab },
    };
    for (want) |w| {
        player.update(.{ .press = .light }, &overworld.solid);
        while (player.mode == .attack and player.move != w[0]) player.update(.{}, &overworld.solid);
        try std.testing.expect(player.mode == .attack and player.move == w[0]);
        try std.testing.expectEqual(w[1].get(player.dir).tx, player_look.strip(&player).tx);
        while (player.mode == .attack and player.mode_ticks < player.spec().chain_from) {
            player.update(.{}, &overworld.solid);
        }
    }
}

test "every strike frame stays inside its strip and the kick ends on the stance frame" {
    var player = leopard();
    player.update(.{ .press = .light }, &overworld.solid);
    while (player.mode == .attack) {
        try std.testing.expect(player_look.frame(&player) < player_look.strip(&player).frames);
        player.update(.{}, &overworld.solid);
    }
}

test "the roll: gather, two bounds, the stance; the strip walks its frames in order" {
    var player = leopard();
    player.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
    try std.testing.expectEqual(Player.Mode.roll, player.mode);
    var last: u32 = 0;
    while (player.mode == .roll) {
        const frame = player_look.frame(&player);
        try std.testing.expect(frame >= last and frame < art_form_leopard.frames_of(.roll));
        const roll_tx = art_form_leopard.look.roll.get(player.dir).tx;
        try std.testing.expectEqual(roll_tx, player_look.strip(&player).tx);
        last = frame;
        player.update(.{ .x = 1 }, &overworld.solid);
    }
    try std.testing.expectEqual(@as(u32, art_form_leopard.frames_of(.roll) - 1), last);
}

test "the second bound turns an eighth toward the stick, and nowhere else" {
    var player = leopard();
    player.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
    const first = player.roll_vel;
    while (player.mode_ticks < bound.turn_tick) {
        player.update(.{ .y = -1 }, &overworld.solid);
        if (player.mode_ticks < bound.turn_tick) {
            try std.testing.expectEqual(first, player.roll_vel);
        }
    }
    player.update(.{ .y = -1 }, &overworld.solid);
    try std.testing.expect(player.roll_vel[1] < 0 and player.roll_vel[0] > 0);
    try std.testing.expectEqual(-player.roll_vel[0], player.roll_vel[1]);
    const turned = player.roll_vel;
    run(&player, .{ .y = 1 }, 3);
    try std.testing.expectEqual(turned, player.roll_vel);
}

test "the human's roll never turns" {
    var player = Player.init(fixed.from_px(overworld.spawn));
    player.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
    const first = player.roll_vel;
    while (player.mode_ticks + 1 < Player.roll_ticks) player.update(.{ .y = 1 }, &overworld.solid);
    try std.testing.expectEqual(first, player.roll_vel);
}
