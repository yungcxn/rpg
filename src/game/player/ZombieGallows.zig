//! what of the gallows his moves and his picture go by: who hangs there, how far a run is

const combat = @import("../fight/combat.zig");
const fight_form_zombie_gallows = @import("../fight/form/zombie/gallows.zig");

const ZombieGallows = @This();
const Phase = fight_form_zombie_gallows.Phase;

/// no noose has room for one more
full: bool = false,
/// a big one hangs there by its arm
has_big: bool = false,
/// a small one stands where a noose would find it
small_ahead: bool = false,
/// the held heavy: what of it runs, for how long, which run, which pull
phase: Phase = .rounds,
phase_ticks: u16 = 0,
run: u2 = 0,
pull: u2 = 0,
/// this run is at its end
over: bool = false,
/// the runs his gallows give him, less one
last_run: u2 = 0,

pub fn begins(self: *ZombieGallows, phase: Phase) void {
    self.phase = phase;
    self.phase_ticks = 0;
}

/// the move a press starts as things hang, out of the one that `runs`
pub fn pressed(self: *const ZombieGallows, move: combat.Move, runs: ?combat.Move) combat.Move {
    if (move != .light1) return move;
    if (self.has_big and (self.full or !self.small_ahead)) return fight_form_zombie_gallows.drags;
    if (self.full) return fight_form_zombie_gallows.sways;
    const nooses = runs == .light1 or runs == fight_form_zombie_gallows.throws_again;
    return if (nooses) fight_form_zombie_gallows.throws_again else move;
}

/// the held `move` is at the end of a swing, or of a run, after `ticks`
pub fn round_over(self: *const ZombieGallows, move: combat.Move, ticks: u32) bool {
    if (move == fight_form_zombie_gallows.runs_out) return self.over;
    return move != fight_form_zombie_gallows.sways or
        fight_form_zombie_gallows.swing_over(ticks);
}

/// after its last run nothing is left to hold on for
pub fn goes_on(self: *const ZombieGallows, move: combat.Move) bool {
    return move != fight_form_zombie_gallows.runs_out or self.run < self.last_run;
}

test "gallows: a press does what is left to him, by who hangs there" {
    const t = @import("std").testing;
    const own = fight_form_zombie_gallows;
    var it: ZombieGallows = .{};
    try t.expectEqual(.light1, it.pressed(.light1, null));
    try t.expectEqual(own.throws_again, it.pressed(.light1, .light1));
    try t.expectEqual(.light1, it.pressed(.light1, .heavy));
    try t.expectEqual(.heavy, it.pressed(.heavy, .light1));
    it.has_big = true;
    try t.expectEqual(own.drags, it.pressed(.light1, null));
    it.small_ahead = true;
    try t.expectEqual(.light1, it.pressed(.light1, null));
    it.full = true;
    try t.expectEqual(own.drags, it.pressed(.light1, null));
    it.has_big = false;
    try t.expectEqual(own.sways, it.pressed(.light1, .light1));
}

test "gallows: a swing ends at its ends, a run when it is home, the last one lets go by itself" {
    const t = @import("std").testing;
    const own = fight_form_zombie_gallows;
    var it: ZombieGallows = .{ .last_run = 1 };
    var ends: usize = 0;
    for (0..12 + 3 * own.swing_ticks + 1) |ticks| {
        ends += @intFromBool(it.round_over(own.sways, @intCast(ticks)));
    }
    try t.expectEqual(3, ends);
    try t.expect(it.goes_on(own.sways));
    try t.expect(!it.round_over(own.runs_out, 500));
    it.over = true;
    try t.expect(it.round_over(own.runs_out, 500) and it.goes_on(own.runs_out));
    it.run = 1;
    try t.expect(!it.goes_on(own.runs_out));
}
