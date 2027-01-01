//! the Colony's drifter as he floats, runs, darts and stoops for a part: which strip is shown

const std = @import("std");
const Player = @import("../../../Player.zig");
const fight_form_alien_colony = @import("../../../fight/form/alien/colony.zig");
const player_form_alien = @import("../alien.zig");

const Strips = fight_form_alien_colony.Strips;
const Shown = player_form_alien.Shown;

pub fn shown(player: *const Player) Shown {
    if (player.grip != null) return posed(player, .hurt, 0);
    if (player.flinching()) return posed(player, .hurt, player.reeled -| 1);
    return switch (player.mode) {
        .idle => stoops(player) orelse rests(player),
        .walk => stoops(player) orelse looped(player, .walk),
        .run => if (player.mode_ticks < ticks_of(player, .run_in))
            posed(player, .run_in, player.mode_ticks)
        else
            looped(player, .run),
        .roll => posed(player, .dash, player.mode_ticks),
        .attack => {
            const own = fight_form_alien_colony.pose(
                player.move,
                player.mode_ticks,
                player.gain,
                player_form_alien.facing(player),
            );
            return posed(player, own.move, own.tick);
        },
        .swap => posed(player, .idle, 0),
        .morph => posed(player, .idle, player_form_alien.stood(player, ticks_of(player, .idle))),
    };
}

// he dips to the part he takes up
fn stoops(player: *const Player) ?Shown {
    const taken = player.alien.colony.taken;
    return if (taken < ticks_of(player, .take)) posed(player, .take, taken) else null;
}

// the dash and a run come to rest in frames of their own as long as he then stands
fn rests(player: *const Player) Shown {
    const landed = @as(u32, player.since_roll) + player.rolling.ticks;
    if (landed < ticks_of(player, .dash)) return posed(player, .dash, landed);
    const halts = player.since_run <= ticks_of(player, .halt);
    if (halts) return posed(player, .halt, player.since_run -| 1);
    return looped(player, .idle);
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

test "colony: at rest, walking, running, darting he shows a body all the while" {
    const t = std.testing;
    const alien_pack = @import("../../../art/form/alien/pack.zig");
    const Dir = @FieldType(Player, "dir");
    for (1..alien_pack.levels + 1) |worn| for (std.enums.values(Dir)) |dir| {
        var player: Player = .{ .pos = .{ 0, 0 }, .prev_pos = .{ 0, 0 } };
        player.form = .alien;
        player.alien.held.set = .colony;
        player.alien.held.levels.set(.colony, @intCast(worn));
        player.gain = @intCast(worn - 1);
        player.dir = dir;
        for ([_]Player.Mode{ .idle, .walk, .run, .roll }) |mode| {
            player.mode = mode;
            player.since_roll = std.math.maxInt(@TypeOf(player.since_roll));
            var seen: std.StaticBitSet(256) = .empty;
            const ticks: u32 = if (mode == .roll) player.rolling.ticks else 260;
            for (0..ticks) |tick| {
                player.mode_ticks = @intCast(tick);
                const now = shown(&player);
                try t.expect(player_form_alien.body_of(now) != null);
                seen.set(now.at);
            }
            try t.expect(seen.count() > 5);
        }
    };
}
