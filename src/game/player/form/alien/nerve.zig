//! Nerve as he stands, walks, runs, dashes and strikes: which strip of his sheet is shown

const std = @import("std");
const Player = @import("../../../Player.zig");
const fight_form_alien_nerve = @import("../../../fight/form/alien/nerve.zig");
const player_form_alien = @import("../alien.zig");

const Strips = fight_form_alien_nerve.Strips;
const Shown = player_form_alien.Shown;

pub fn shown(player: *const Player) Shown {
    if (player.grip != null) return posed(player, .hurt, 0);
    if (player.flinching()) return posed(player, .hurt, player.reeled -| 1);
    return switch (player.mode) {
        .idle => rests(player),
        .walk => looped(player, .walk),
        .run => looped(player, .run),
        .roll => posed(player, .dash, player.mode_ticks),
        .attack => {
            const own = fight_form_alien_nerve.pose(
                player.move,
                player.mode_ticks,
                player.gain,
                player.alien.nerve,
                player.dir,
                walks(player),
            );
            return posed(player, own.move, own.tick);
        },
        .swap => posed(player, .idle, 0),
        .morph => posed(player, .idle, player_form_alien.stood(player, ticks_of(player, .idle))),
    };
}

/// px to the side as he feeds it the last it can hold
pub fn trembles(player: *const Player) f32 {
    const feeds = player.mode == .attack and !player.flinching() and
        fight_form_alien_nerve.trembles(player.move, player.mode_ticks, player.gain);
    return if (feeds) 1 else 0;
}

// away from whom he holds he goes backwards
fn walks(player: *const Player) fight_form_alien_nerve.Walk {
    const stick = player.alien.nerve.stick;
    const way = player.dir.way();
    return .{
        .walked = player.niche.run_ticks,
        .back = stick[0] * way[0] + stick[1] * way[1] < 0,
    };
}

// the dash plays out and a run halts as long as he then stands
fn rests(player: *const Player) Shown {
    const dashed = @as(u32, player.since_roll) + fight_form_alien_nerve.dash_ticks;
    if (dashed < ticks_of(player, .dash)) return posed(player, .dash, dashed);
    const halts = player.since_run <= ticks_of(player, .halt);
    if (halts) return posed(player, .halt, player.since_run -| 1);
    return looped(player, .idle);
}

fn ticks_of(player: *const Player, move: Strips.Move) u16 {
    return fight_form_alien_nerve.ticks_of(move, player_form_alien.level(player) - 1);
}

fn posed(player: *const Player, move: Strips.Move, tick: u32) Shown {
    return player_form_alien.posed(player, Strips, move, tick);
}

fn looped(player: *const Player, move: Strips.Move) Shown {
    return player_form_alien.looped(player, Strips, move);
}

test "nerve: at rest, walking, running, dashing he shows a body and both places it leaves him" {
    const t = std.testing;
    const alien_pack = @import("../../../art/form/alien/pack.zig");
    const Dir = @FieldType(Player, "dir");
    for (1..alien_pack.levels + 1) |worn| for (std.enums.values(Dir)) |dir| {
        var player: Player = .{ .pos = .{ 0, 0 }, .prev_pos = .{ 0, 0 } };
        player.form = .alien;
        player.alien.held.set = .nerve;
        player.alien.held.levels.set(.nerve, @intCast(worn));
        player.gain = @intCast(worn - 1);
        player.dir = dir;
        for ([_]Player.Mode{ .idle, .walk, .run, .roll }) |mode| {
            player.mode = mode;
            var seen: std.StaticBitSet(256) = .empty;
            for (0..if (mode == .roll) 32 else 130) |tick| {
                player.mode_ticks = @intCast(tick);
                const now = shown(&player);
                try t.expect(player_form_alien.body_of(now) != null);
                for ([_]Strips.Mark{ .root0, .root1 }) |mark| {
                    try t.expect(Strips.mark(now.frame(), mark) != null);
                }
                seen.set(now.at);
            }
            try t.expect(seen.count() > 5);
        }
    };
}
