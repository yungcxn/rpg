//! what a blow on the player meets: set each tick by the weapon in hand, read as it would land

const Guard = @This();

answer: Answer = .open,
// only blows from the side he faces
front: bool = false,
// only what flies at him: claws and blasts land
shots_only: bool = false,
// the last blow it stopped, the weapon's to take (`taken`)
stopped: ?Blow = null,

/// open: it lands; blocks: it does no harm and pushes him; catches: no harm and no push
const Answer = enum { open, blocks, catches };

pub const Kind = enum { claw, shot, blast };
pub const Blow = struct { kind: Kind, how: Answer, harm: u16, from: @Vector(2, i32) };

/// down again each tick; a stopped blow its weapon left untaken for one is forgotten
pub fn lower(self: *Guard) void {
    self.* = .{ .stopped = if (self.answer == .open) null else self.stopped };
}

/// what the blow meets, kept for the weapon when it is stopped
pub fn meet(self: *Guard, blow: Blow, middle: @Vector(2, i32), way: @Vector(2, i32)) Answer {
    if (self.answer == .open) return .open;
    const toward = @reduce(.Add, @as(@Vector(2, i64), blow.from - middle) * way);
    if (self.front and toward < 0) return .open;
    if (self.shots_only and blow.kind != .shot) return .open;
    self.stopped = blow;
    self.stopped.?.how = self.answer;
    return self.answer;
}

/// the blow stopped since the last ask
pub fn taken(self: *Guard) ?Blow {
    defer self.stopped = null;
    return self.stopped;
}

test "a front guard stops what comes from the side faced, keeps it once, lets the back through" {
    const t = @import("std").testing;
    var guard: Guard = .{};
    const claw: Blow = .{ .kind = .claw, .how = .open, .harm = 2, .from = .{ 50, 0 } };
    try t.expectEqual(Answer.open, guard.meet(claw, .{ 0, 0 }, .{ 1, 0 }));
    try t.expectEqual(@as(?Blow, null), guard.taken());
    guard = .{ .answer = .catches, .front = true };
    try t.expectEqual(Answer.open, guard.meet(claw, .{ 0, 0 }, .{ -1, 0 }));
    try t.expectEqual(Answer.catches, guard.meet(claw, .{ 0, 0 }, .{ 1, 0 }));
    try t.expectEqual(Answer.catches, guard.taken().?.how);
    try t.expectEqual(@as(?Blow, null), guard.taken());
}

test "a guard against shots lets claws through; a stopped blow nobody takes is soon forgotten" {
    const t = @import("std").testing;
    var guard: Guard = .{ .answer = .catches, .shots_only = true };
    var blow: Blow = .{ .kind = .claw, .how = .open, .harm = 2, .from = .{ 50, 0 } };
    try t.expectEqual(Answer.open, guard.meet(blow, .{ 0, 0 }, .{ 1, 0 }));
    blow.kind = .shot;
    try t.expectEqual(Answer.catches, guard.meet(blow, .{ 0, 0 }, .{ 1, 0 }));
    guard.lower();
    try t.expect(guard.stopped != null and guard.answer == .open and !guard.shots_only);
    guard.lower();
    try t.expectEqual(@as(?Blow, null), guard.taken());
}
