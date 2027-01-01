//! the Lure as he stands, walks, runs, leaps and strikes: which strip of his sheet is shown

const std = @import("std");
const Player = @import("../../../Player.zig");
const fight_form_alien_lure = @import("../../../fight/form/alien/lure.zig");
const player_form_alien = @import("../alien.zig");

const Strips = fight_form_alien_lure.Strips;
const Shown = player_form_alien.Shown;

pub fn shown(player: *const Player) Shown {
    if (player.grip != null) return posed(player, .hurt, 0);
    if (player.flinching()) return posed(player, .hurt, player.reeled -| 1);
    return switch (player.mode) {
        .idle => rests(player),
        .walk => looped(player, .walk),
        .run => runs(player),
        .roll => posed(player, .dash, player.mode_ticks),
        .attack => {
            const gain = player.gain;
            const carried = player.alien.lure;
            const own = fight_form_alien_lure.pose(player.move, player.mode_ticks, gain, carried);
            return posed(player, own.move, own.tick);
        },
        .swap => posed(player, .idle, 0),
        .morph => posed(player, .idle, player_form_alien.stood(player, ticks_of(player, .idle))),
    };
}

// a leap and a run come to rest in frames of their own as long as he then stands
fn rests(player: *const Player) Shown {
    const landed = @as(u32, player.since_roll) + fight_form_alien_lure.leap_ticks;
    if (landed < ticks_of(player, .dash)) return posed(player, .dash, landed);
    const halts = player.since_run <= ticks_of(player, .halt);
    if (halts) return posed(player, .halt, player.since_run -| 1);
    return looped(player, if (player.tired) .tired else .idle);
}

// he bends into it first
fn runs(player: *const Player) Shown {
    const bends = ticks_of(player, .run_in);
    if (player.mode_ticks < bends) return posed(player, .run_in, player.mode_ticks);
    return looped(player, .run);
}

fn ticks_of(player: *const Player, move: Strips.Move) u16 {
    const facing = player_form_alien.facing(player);
    return Strips.ticks(move, player_form_alien.level(player), facing);
}

fn posed(player: *const Player, move: Strips.Move, tick: u32) Shown {
    return player_form_alien.posed(player, Strips, move, tick);
}

fn looped(player: *const Player, move: Strips.Move) Shown {
    return player_form_alien.looped(player, Strips, move);
}

test "lure: at rest, walking, running and leaping he shows a body all the while" {
    const t = std.testing;
    const alien_pack = @import("../../../art/form/alien/pack.zig");
    const Dir = @FieldType(Player, "dir");
    for (1..alien_pack.levels + 1) |worn| for (std.enums.values(Dir)) |dir| {
        var player: Player = .{ .pos = .{ 0, 0 }, .prev_pos = .{ 0, 0 } };
        player.form = .alien;
        player.alien.held.set = .lure;
        player.alien.held.levels.set(.lure, @intCast(worn));
        player.gain = @intCast(worn - 1);
        player.dir = dir;
        for ([_]Player.Mode{ .idle, .walk, .run, .roll }) |mode| {
            player.mode = mode;
            player.since_roll = 0;
            var seen: std.StaticBitSet(256) = .empty;
            const ticks: u32 = if (mode == .roll) fight_form_alien_lure.leap_ticks else 260;
            for (0..ticks) |tick| {
                player.mode_ticks = @intCast(tick);
                const now = shown(&player);
                try t.expect(player_form_alien.body_of(now) != null);
                seen.set(now.at);
                player.since_roll +|= 1;
            }
            try t.expect(seen.count() > 5);
        }
    };
}
