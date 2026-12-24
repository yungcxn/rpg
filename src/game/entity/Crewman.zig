//! a dead man of the pirate's crew on the field: what he is at, where he stands, what meets him

phase: Phase = .none,
kind: Kind = .sabre,
// ticks into the phase, into the deed
age: u16 = 0,
deed: Deed = .stand,
deed_age: u16 = 0,
// the ground he stands on and where the deed began, subpixels
at: @Vector(2, i32) = .{ 0, 0 },
from: @Vector(2, i32) = .{ 0, 0 },
left: bool = false,
// subpixels walked, less when he goes backwards: the pose of his feet
walked: i32 = 0,
// ticks since his last blow; below 0 he gathers himself
rested: i16 = 0,

const Crewman = @This();

const fixed = @import("engine:fixed.zig");

pub const most = 3;
pub const Kind = enum { sabre, pike, axe };
pub const Phase = enum { none, waits, climbs, fights, leaves, scatters };
/// what he does while he fights, a strip each (art/form/pirate/crew_pack.zig) but for the feint
pub const Deed = enum {
    stand,
    walk,
    guard,
    upright,
    aside,
    back,
    feint,
    cut,
    low,
    thrust,
    chop,

    /// its ticks, 0: as long as he likes
    pub fn ticks(deed: Deed) u16 {
        return switch (deed) {
            .stand, .walk, .guard, .aside => 0,
            .upright => 10,
            .back => 14,
            .feint => 24,
            .cut => 18,
            .low => 30,
            .thrust => 36,
            .chop => 54,
        };
    }

    /// the tick it lands on
    pub fn lands(deed: Deed) ?u16 {
        return switch (deed) {
            .cut => 10,
            .low => 20,
            .thrust => 14,
            .chop => 24,
            .stand, .walk, .guard, .upright, .aside, .back, .feint => null,
        };
    }
};

/// a foe with a man this near goes for him
pub const draws_px = 60;

pub fn stands(man: *const Crewman) bool {
    return man.phase == .fights;
}

/// he gives way: no strike meets him
fn dodges(man: *const Crewman) bool {
    return man.deed == .back or man.deed == .aside;
}

pub fn begin(man: *Crewman, deed: Deed) void {
    if (man.deed == deed and deed.ticks() == 0) return;
    man.deed = deed;
    man.deed_age = 0;
    man.from = man.at;
}

pub fn enter(man: *Crewman, phase: Phase) void {
    man.phase = phase;
    man.age = 0;
    man.begin(.stand);
}

pub fn faces(man: *Crewman, at: @Vector(2, i32)) void {
    if (at[0] != man.at[0]) man.left = at[0] < man.at[0];
}

pub fn ahead(man: *const Crewman) i32 {
    return if (man.left) -1 else 1;
}

/// a foe's strike meets him: true when he falls to it
pub fn struck(man: *Crewman) bool {
    if (!man.stands() or man.dodges()) return false;
    man.enter(.scatters);
    return true;
}

pub fn body(man: *const Crewman) [4]i32 {
    const px = fixed.px(man.at);
    return .{ px[0] - 5, px[1] - 16, 10, 18 };
}

test "a strike fells the man who stands, not the one who gives way" {
    const t = @import("std").testing;
    var man: Crewman = .{ .phase = .fights };
    man.begin(.back);
    try t.expect(!man.struck());
    man.begin(.cut);
    try t.expect(man.struck());
    try t.expect(man.phase == .scatters and !man.struck());
}
