//! Mantis as he stands, darts, leaps and sneaks: which strip of his sheet is shown

const std = @import("std");
const Player = @import("../../../Player.zig");
const fight_form_alien_mantis = @import("../../../fight/form/alien/mantis.zig");
const player_form_alien = @import("../alien.zig");

const Strips = fight_form_alien_mantis.Strips;
const Shown = player_form_alien.Shown;

pub fn shown(player: *const Player) Shown {
    if (player.grip != null) return posed(player, .hurt, 0);
    if (player.flinching()) return posed(player, .hurt, player.reeled -| 1);
    const carried = &player.alien.mantis;
    return switch (player.mode) {
        .idle => rests(player),
        .walk => looped(player, if (carried.unseen) .sneak else .walk),
        .run => if (to_the_side(player) and carried.seen < ticks_of(player, .seen_run))
            posed(player, .seen_run, carried.seen)
        else
            looped(player, .run),
        .roll => posed(player, .dash, player.mode_ticks),
        .attack => {
            const own = fight_form_alien_mantis.pose(
                player.move,
                player.mode_ticks,
                player.gain,
                carried.*,
            );
            return posed(player, own.move, own.tick);
        },
        .swap => posed(player, .idle, 0),
        .morph => posed(player, .idle, player_form_alien.stood(player, ticks_of(player, .idle))),
    };
}

// the leap plays out as long as he stands; then he lurks, or his blades go home as he is seen
fn rests(player: *const Player) Shown {
    const carried = &player.alien.mantis;
    const landed = @as(u32, player.since_roll) + fight_form_alien_mantis.leap.ticks;
    const leap = ticks_of(player, .dash);
    if (landed < leap) return posed(player, .dash, landed);
    if (carried.unseen) {
        const settles = landed - leap;
        if (settles < ticks_of(player, .dash_end)) return posed(player, .dash_end, settles);
        return looped(player, .lurk);
    }
    if (to_the_side(player) and carried.seen < ticks_of(player, .seen)) {
        return posed(player, .seen, carried.seen);
    }
    return looped(player, if (player.tired) .tired else .idle);
}

fn to_the_side(player: *const Player) bool {
    return player.dir == .left or player.dir == .right;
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

test "mantis: at rest, walking, running, leaping, hidden or not, he shows a body all the while" {
    const t = std.testing;
    const alien_pack = @import("../../../art/form/alien/pack.zig");
    const Dir = @FieldType(Player, "dir");
    for (1..alien_pack.levels + 1) |worn| for (std.enums.values(Dir)) |dir| {
        for ([_]bool{ false, true }) |unseen| {
            var player: Player = .{ .pos = .{ 0, 0 }, .prev_pos = .{ 0, 0 } };
            player.form = .alien;
            player.alien.held.set = .mantis;
            player.alien.held.levels.set(.mantis, @intCast(worn));
            player.gain = @intCast(worn - 1);
            player.dir = dir;
            player.alien.mantis.unseen = unseen;
            for ([_]Player.Mode{ .idle, .walk, .run, .roll }) |mode| {
                player.mode = mode;
                player.since_roll = 0;
                player.alien.mantis.seen = 0;
                var seen: std.StaticBitSet(256) = .empty;
                const ticks: u32 = if (mode == .roll) fight_form_alien_mantis.leap.ticks else 260;
                for (0..ticks) |tick| {
                    player.mode_ticks = @intCast(tick);
                    const now = shown(&player);
                    try t.expect(player_form_alien.body_of(now) != null);
                    seen.set(now.at);
                    player.since_roll +|= 1;
                    player.alien.mantis.seen +|= 1;
                }
                try t.expect(seen.count() > 5);
            }
        }
    };
}
