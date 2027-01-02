//! Plumb as he stands, walks and leaps: which strip of his sheet is shown

const std = @import("std");
const Player = @import("../../../Player.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const plumb_frames = @import("../../../art/form/alien/plumb_frames.zig");
const fight_form_alien_plumb = @import("../../../fight/form/alien/plumb.zig");
const player_form_alien = @import("../alien.zig");

const Strips = fight_form_alien_plumb.Strips;
const Shown = player_form_alien.Shown;

pub fn shown(player: *const Player) Shown {
    const now = showing(player);
    return player_form_alien.posed(player, Strips, now.move, now.tick);
}

/// where his stone and his splinters are as he is shown
pub fn places(player: *const Player) plumb_frames.Frame {
    const now = showing(player);
    const at = player_form_alien.posed(player, Strips, now.move, now.tick).at;
    const facing = player_form_alien.facing(player);
    return plumb_frames.frame(now.move, player_form_alien.level(player), facing, at);
}

fn showing(player: *const Player) fight_form_alien_plumb.Pose {
    if (player.grip != null) return .{ .move = .hurt, .tick = 0 };
    if (player.flinching()) return .{ .move = .hurt, .tick = player.reeled -| 1 };
    return switch (player.mode) {
        .idle => rests(player),
        .walk => looped(player, .walk),
        .run => looped(player, .run),
        .roll => .{ .move = .dash, .tick = player.mode_ticks },
        .attack => fight_form_alien_plumb.pose(
            player.move,
            player.mode_ticks,
            player.gain,
            @reduce(.Or, player.pos != player.prev_pos),
        ),
        .swap => .{ .move = .idle, .tick = 0 },
        .morph => .{
            .move = .idle,
            .tick = player_form_alien.stood(player, ticks_of(player, .idle)),
        },
    };
}

// a dash and a run come to rest in frames of their own as long as he then stands
fn rests(player: *const Player) fight_form_alien_plumb.Pose {
    const landed = @as(u32, player.since_roll) + fight_form_alien_plumb.dash_ticks;
    if (landed < ticks_of(player, .dash)) return .{ .move = .dash, .tick = landed };
    if (player.since_run <= ticks_of(player, .halt)) {
        return .{ .move = .halt, .tick = player.since_run -| 1 };
    }
    return looped(player, .idle);
}

fn looped(player: *const Player, move: Strips.Move) fight_form_alien_plumb.Pose {
    return .{
        .move = move,
        .tick = player_form_alien.round_of(player.mode_ticks, ticks_of(player, move)),
    };
}

fn ticks_of(player: *const Player, move: Strips.Move) u16 {
    const facing = player_form_alien.facing(player);
    return Strips.ticks(move, player_form_alien.level(player), facing);
}

test "plumb: whatever he does he shows himself whole, and his stone" {
    const t = std.testing;
    const Dir = @FieldType(Player, "dir");
    for (1..alien_pack.levels + 1) |worn| for (std.enums.values(Dir)) |dir| {
        var player: Player = .{ .pos = .{ 0, 0 }, .prev_pos = .{ 0, 0 } };
        player.form = .alien;
        player.alien.held.set = .plumb;
        player.alien.held.levels.set(.plumb, @intCast(worn));
        player.gain = @intCast(worn - 1);
        player.dir = dir;
        for ([_]Player.Mode{ .idle, .walk, .run, .roll }) |mode| {
            player.mode = mode;
            player.since_roll = 0;
            var seen: std.StaticBitSet(256) = .empty;
            const long: u32 = if (mode == .roll) fight_form_alien_plumb.dash_ticks else 260;
            for (0..long) |tick| {
                player.mode_ticks = @intCast(tick);
                const now = shown(&player);
                try t.expect(player_form_alien.body_of(now) != null);
                try t.expect(places(&player).stone().up >= 0);
                seen.set(now.at);
                player.since_roll +|= 1;
            }
            try t.expect(seen.count() > 5);
        }
    };
}
