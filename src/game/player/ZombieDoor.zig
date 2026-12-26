//! the zombie's door from tick to tick: over his shoulder or between him and them, its dents

const Door = @This();

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fight_form_zombie_door = @import("../fight/form/zombie/door.zig");

/// ticks of the way from carried (0) to standing before him (`takes`)
stands: u8 = 0,
/// blows it kept
dents: u8 = 0,
/// a foe that has seen him is near: its system says so each tick
threatened: bool = false,
/// ticks since one was, or since he struck or was struck
calm: u16 = std.math.maxInt(u16),
/// the last blow it took: how deep, ticks since
deep: u2 = 0,
since_blow: u16 = std.math.maxInt(u16),
/// where it is on its way round him as he turns, sixteenths from his right on, clockwise
place: u4 = 0,
/// this lurch began with it over his shoulder
from_carried: bool = false,

/// what of him it goes by
pub const Seen = struct {
    in_hand: bool,
    dir: SheetStrip.Dir,
    doing: enum { stands, walks, runs, falls, strikes },
    /// ticks of the lurch
    ticks: u32,
};

pub fn step(self: *Door, seen: Seen) void {
    self.since_blow +|= 1;
    self.calm +|= 1;
    if (!seen.in_hand) {
        self.stands = 0;
        self.place = place_of(seen.dir);
        return;
    }
    if (self.threatened or seen.doing == .strikes) self.calm = 0;
    self.threatened = false;
    switch (seen.doing) {
        // it is quickly before him once he strikes, on his back as he falls
        .strikes => self.stands = @min(
            self.stands + fight_form_zombie_door.hurries,
            fight_form_zombie_door.takes,
        ),
        .runs => self.stands -|= 1,
        .stands, .walks => if (self.calm < fight_form_zombie_door.calm_after) {
            self.stands = @min(self.stands + 1, fight_form_zombie_door.takes);
        } else {
            self.stands -|= 1;
        },
        .falls => {
            if (seen.ticks <= 1) self.from_carried = self.stands < fight_form_zombie_door.takes;
            self.stands = fight_form_zombie_door.takes;
            self.calm = 0;
        },
    }
    self.turns_to(place_of(seen.dir), seen.doing);
}

// round him the shorter way; over his shoulder or under his fist it is there at once
fn turns_to(self: *Door, to: u4, doing: @FieldType(Seen, "doing")) void {
    const goes_round = self.is_up() and (doing == .stands or doing == .walks);
    if (!goes_round) {
        self.place = to;
        return;
    }
    const way: i4 = @bitCast(to -% self.place);
    if (way == 0) return;
    self.place = if (way > 0) self.place +% 1 else self.place -% 1;
}

pub fn place_of(dir: SheetStrip.Dir) u4 {
    return switch (dir) {
        .right => 0,
        .down => 4,
        .left => 8,
        .up => 12,
    };
}

pub fn is_up(self: *const Door) bool {
    return self.stands == fight_form_zombie_door.takes;
}

pub fn turning(self: *const Door, dir: SheetStrip.Dir) bool {
    return self.is_up() and self.place != place_of(dir);
}

/// a blow left `deep` dents in it, as far as it has room
pub fn struck(self: *Door, deep: u2, gain: usize) void {
    self.dents = @min(self.dents + deep, fight_form_zombie_door.dents_most[gain]);
    self.deep = deep;
    self.since_blow = 0;
    self.calm = 0;
}

test "it comes before him when he is threatened, goes over his shoulder when it is calm" {
    const t = std.testing;
    var door: Door = .{};
    const seen: Seen = .{ .in_hand = true, .dir = .right, .doing = .stands, .ticks = 0 };
    for (0..40) |_| door.step(seen);
    try t.expectEqual(0, door.stands);
    for (0..fight_form_zombie_door.takes) |_| {
        door.threatened = true;
        door.step(seen);
    }
    try t.expect(door.is_up());
    for (0..fight_form_zombie_door.calm_after + fight_form_zombie_door.takes) |_| door.step(seen);
    try t.expectEqual(0, door.stands);
}

test "it goes round him the shorter way, a sixteenth a tick" {
    const t = std.testing;
    var door: Door = .{ .stands = fight_form_zombie_door.takes, .calm = 0 };
    var seen: Seen = .{ .in_hand = true, .dir = .up, .doing = .stands, .ticks = 0 };
    door.step(seen);
    try t.expectEqual(15, door.place);
    try t.expect(door.turning(.up));
    for (0..3) |_| door.step(seen);
    try t.expectEqual(12, door.place);
    try t.expect(!door.turning(.up));
    // a blow does not wait for it
    seen.dir = .down;
    seen.doing = .strikes;
    door.step(seen);
    try t.expectEqual(4, door.place);
}

test "it keeps no more dents than it has room for" {
    var door: Door = .{};
    for (0..9) |_| door.struck(2, 0);
    try std.testing.expectEqual(fight_form_zombie_door.dents_most[0], door.dents);
}
