//! his move as a system follows it: each tick of it once, also when a hit stop holds it

// the move's tick acted on last
seen: ?Seen = null,

const combat = @import("../../fight/combat.zig");
const Player = @import("../../Player.zig");

const Beat = @This();
const Seen = struct { move: combat.Move, ticks: u32 };

/// the ticks of the move that runs which are new, `until` not among them
pub const Span = struct { move: combat.Move, from: u32, until: u32 };
pub const News = struct { ended: ?combat.Move = null, runs: ?Span = null };

/// `his`: the weapon that asks is the one in his hands
pub fn step(self: *Beat, player: *const Player, his: bool) News {
    const last = self.seen;
    if (!his or player.mode != .attack) {
        self.seen = null;
        return .{ .ended = if (last) |seen| seen.move else null };
    }
    const now: Seen = .{ .move = player.move, .ticks = player.mode_ticks };
    self.seen = now;
    const seen = last orelse return .{ .runs = span(now, 0) };
    if (seen.move != now.move) return .{ .ended = seen.move, .runs = span(now, 0) };
    if (seen.ticks == now.ticks) return .{};
    // some blows run two ticks in one: none of them is left out
    return .{ .runs = span(now, if (seen.ticks < now.ticks) seen.ticks + 1 else 0) };
}

fn span(now: Seen, from: u32) Span {
    return .{ .move = now.move, .from = from, .until = now.ticks + 1 };
}

test "a hit stop gives nothing new, two ticks at once both, another move its end" {
    const t = @import("std").testing;
    var player = @import("../../Game.zig").init_plain().player;
    var beat: Beat = .{};
    try t.expectEqual(News{}, beat.step(&player, true));
    player.mode = .attack;
    player.move = .light1;
    player.mode_ticks = 1;
    try t.expectEqual(
        Span{ .move = .light1, .from = 0, .until = 2 },
        beat.step(&player, true).runs,
    );
    try t.expectEqual(News{}, beat.step(&player, true));
    player.mode_ticks = 3;
    try t.expectEqual(
        Span{ .move = .light1, .from = 2, .until = 4 },
        beat.step(&player, true).runs,
    );
    player.move = .heavy;
    player.mode_ticks = 0;
    const news = beat.step(&player, true);
    try t.expectEqual(combat.Move.light1, news.ended);
    try t.expectEqual(Span{ .move = .heavy, .from = 0, .until = 1 }, news.runs);
    try t.expectEqual(combat.Move.heavy, beat.step(&player, false).ended);
}
