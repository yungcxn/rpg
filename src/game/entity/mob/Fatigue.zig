//! metal fatigue on a mob: per face a reversal cracks, the same way hardens, a heavy snaps

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");

const Fatigue = @This();

pub const Face = enum(u2) { front, back, left, right };

/// the way a blow runs across the face it lands on: in from the face's left or right, straight
/// in, or both at once (two blades crossing); none leaves the metal alone (a mob's own slam)
pub const Way = enum(u3) { none, left, right, in, cross };

pub const Blow = struct {
    way: Way,
    heavy: bool = false,

    pub const none: Blow = .{ .way = .none };
    pub const push: Blow = .{ .way = .in };
};

pub const Mark = enum { none, loaded, hardened, softened, cracked, crazed, snapped, bare };

pub const crazed_at = 3;
pub const snap_damage = 10;

pub const Plate = struct {
    last: Way = .none,
    hard: bool = false,
    cracks: u2 = 0,
    snapped: bool = false,

    pub const gone: Plate = .{ .snapped = true };

    pub fn crazed(self: Plate) bool {
        return self.cracks == crazed_at;
    }

    pub fn hit(self: *Plate, blow: Blow) Mark {
        if (blow.way == .none) return .none;
        if (self.snapped) return .bare;
        if (self.crazed()) {
            if (!blow.heavy) return .none;
            self.* = gone;
            return .snapped;
        }
        if (reverses(self.last, blow.way)) {
            self.last = .none;
            if (self.hard) {
                self.hard = false;
                return .softened;
            }
            self.cracks += 1;
            return if (self.crazed()) .crazed else .cracked;
        }
        if (blow.way == self.last) {
            self.hard = true;
            return .hardened;
        }
        self.last = blow.way;
        return .loaded;
    }
};

fn reverses(last: Way, way: Way) bool {
    if (way == .cross) return true;
    return (last == .left and way == .right) or (last == .right and way == .left);
}

plates: std.EnumArray(Face, Plate) = .initFill(.{}),
last_face: Face = .front,
news: Mark = .none,
/// ticks since the last blow, held at its top: the pips' pop and the snap's split plate
ago: u8 = std.math.maxInt(u8),

/// the hp a blow takes: `snap_damage` more on a face whose plate is already gone
pub fn land(self: *Fatigue, face: Face, blow: Blow, damage: u16) u16 {
    if (blow.way == .none) return damage;
    const plate = self.plates.getPtr(face);
    const taken = if (plate.snapped) damage +| snap_damage else damage;
    self.news = plate.hit(blow);
    self.last_face = face;
    self.ago = 0;
    return taken;
}

pub fn tick(self: *Fatigue) void {
    self.ago +|= 1;
}

/// any blow left a trace: the pips show from the first one
pub fn marked(self: Fatigue) bool {
    for (self.plates.values) |plate| if (!std.meta.eql(plate, Plate{})) return true;
    return false;
}

/// the plated face with the most cracks, the last struck one among equals; null once all are gone
pub fn shown(self: Fatigue) ?Face {
    var best: ?Face = null;
    for (std.enums.values(Face)) |face| {
        const plate = self.plates.get(face);
        if (plate.snapped) continue;
        const current = best orelse {
            best = face;
            continue;
        };
        const most = self.plates.get(current).cracks;
        if (plate.cracks > most or (plate.cracks == most and face == self.last_face)) best = face;
    }
    return best;
}

/// the face a blow lands on, from the way it travels (`away`, attacker to mob) and the
/// mob's facing; screen y points down, so a mob facing east has its left to the north
pub fn face_of(away: @Vector(2, i32), facing: @Vector(2, i32)) Face {
    const along = fixed.dot(away, facing);
    const across = @as(i64, facing[0]) * away[1] - @as(i64, facing[1]) * away[0];
    if (@abs(along) >= @abs(across)) return if (along > 0) .back else .front;
    return if (across > 0) .left else .right;
}

/// the blow a player's move strikes: its body motion sets the way, chains of one motion swap
/// sides on their even steps (paw, paw), the heavy key's moves and the riposte are heavy
pub fn blow_of(motion: combat.Motion, move: combat.Move) Blow {
    const base: Way = switch (motion) {
        .swing, .sweep, .boulderhead_swing, .wellchain_lash, .claw, .talon_right => .left,
        .back, .back_cut, .boulderhead_back, .wellchain_back, .turn, .hamstring => .right,
        .talon_left => .right,
        .shears_cross, .shears_back, .shears_snap, .shears_shear => .cross,
        .wellchain_whirl, .boulderhead_spin, .reach_rake => .cross,
        .chop,
        .thrust,
        .stab,
        .glowy_throw,
        .glowy_catch,
        .kitty_burst,
        .kitty_blast,
        .kitty_release,
        .ebur_loose,
        .ebur_release,
        .ebur_draw,
        .guard,
        .fallow_guard,
        .boulderhead_guard,
        .read_fire,
        .read_thunder,
        .read_fire_hold,
        .read_thunder_hold,
        .read_glove,
        .read_glove_hold,
        .pounce,
        .howl,
        .long_lunge,
        .held,
        .brace,
        .reach_jab,
        .reach_thrust,
        .reach_level,
        .reach_hook,
        .shears_run,
        .boulderhead_slam,
        .boulderhead_drop,
        .boulderhead_brace,
        .wellchain_cast,
        .wellchain_reel,
        .wellchain_slam,
        .wellchain_leap,
        .cleave,
        .broad_sweep,
        .reap,
        .back_reap,
        .hook,
        .dash,
        .spin,
        .shiv,
        .shiv_low,
        .rip_back,
        .twist,
        .drag,
        .plunge,
        .clinch,
        .shiv_rise,
        .shiv_run,
        .shove_stab,
        .shoot,
        .punch,
        .talon_both,
        .bite,
        .drain,
        .grip,
        .flick,
        .gather,
        .cloud,
        .ward,
        .ward_hold,
        .rush,
        .lash,
        .lash_across,
        .haul,
        .tear,
        .reel_hold,
        .reel,
        .jaws,
        .jaws_hold,
        .jaws_end,
        .wings,
        .stroke,
        .abyss,
        .blood_sword,
        .blood_sword_back,
        .blood_thrust,
        .blood_storm,
        .blood_last,
        .forge,
        .forge_throw,
        .whirl_blades,
        .whirl_hold,
        .whirl_shot,
        => .in,
    };
    const alternates = switch (motion) {
        .claw, .wellchain_lash => true,
        else => false,
    };
    const even = move == .light2 or move == .light4;
    const way: Way = if (alternates and even) switch (base) {
        .left => .right,
        .none, .right, .in, .cross => base,
    } else base;
    return .{ .way = way, .heavy = combat.is_heavy(move) or move == .riposte };
}

const ways = std.enums.values(Way);

fn all_blows() [ways.len * 2]Blow {
    var out: [ways.len * 2]Blow = undefined;
    for (ways, 0..) |way, k| {
        out[k * 2] = .{ .way = way };
        out[k * 2 + 1] = .{ .way = way, .heavy = true };
    }
    return out;
}

fn check_plate(plate: Plate) !void {
    const t = std.testing;
    if (plate.snapped) return t.expectEqual(Plate.gone, plate);
    if (plate.crazed()) try t.expect(plate.last == .none and !plate.hard);
    try t.expect(plate.last != .cross);
}

fn check_hit(before: Plate, blow: Blow, after: Plate, mark: Mark) !void {
    const t = std.testing;
    if (blow.way == .none) return t.expect(mark == .none and std.meta.eql(before, after));
    if (before.snapped) return t.expect(mark == .bare and std.meta.eql(before, after));
    try t.expectEqual(before.crazed() and blow.heavy, after.snapped);
    try t.expectEqual(after.snapped, mark == .snapped);
    if (after.snapped) return;
    try t.expect(after.cracks >= before.cracks and after.cracks <= @as(u8, before.cracks) + 1);
    const flips = reverses(before.last, blow.way) and !before.crazed();
    try t.expectEqual(flips and !before.hard, after.cracks > before.cracks);
    try t.expectEqual(flips and before.hard, mark == .softened);
    try t.expectEqual(after.cracks > before.cracks and after.crazed(), mark == .crazed);
    try t.expectEqual(after.cracks > before.cracks and !after.crazed(), mark == .cracked);
    const same = blow.way == before.last and !before.crazed();
    try t.expectEqual(same, mark == .hardened);
    if (same) try t.expect(after.hard and after.cracks == before.cracks);
    if (before.crazed()) try t.expect(mark == .none and std.meta.eql(before, after));
}

fn plate_index(plate: Plate) usize {
    var i: usize = @backingInt(plate.last);
    i = i * 2 + @intFromBool(plate.hard);
    i = i * (crazed_at + 1) + plate.cracks;
    return i * 2 + @intFromBool(plate.snapped);
}

const plate_states = ways.len * 2 * (crazed_at + 1) * 2;

const Reached = struct {
    plates: [plate_states]Plate = undefined,
    len: usize = 0,

    fn slice(self: *const Reached) []const Plate {
        return self.plates[0..self.len];
    }
};

fn reachable_plates() !Reached {
    var seen: [plate_states]bool = @splat(false);
    var found: Reached = .{};
    found.plates[0] = .{};
    found.len = 1;
    seen[plate_index(.{})] = true;
    var k: usize = 0;
    while (k < found.len) : (k += 1) {
        const plate = found.plates[k];
        try check_plate(plate);
        for (all_blows()) |blow| {
            var after = plate;
            const mark = after.hit(blow);
            try check_hit(plate, blow, after, mark);
            if (seen[plate_index(after)]) continue;
            seen[plate_index(after)] = true;
            found.plates[found.len] = after;
            found.len += 1;
        }
    }
    return found;
}

// the shortest blows from `start` to a snapped plate: a reversal per crack (one more to soften a
// hard face), then a heavy
fn snaps_within(start: Plate, steps: usize) bool {
    var plate = start;
    for (0..steps) |_| {
        if (plate.snapped) return true;
        const way: Way = if (plate.last == .left) .right else .left;
        _ = plate.hit(.{ .way = if (plate.crazed()) .in else way, .heavy = plate.crazed() });
    }
    return plate.snapped;
}

test "every reachable plate steps by the rules and can still be snapped" {
    const found = try reachable_plates();
    for (found.slice()) |plate| try std.testing.expect(snaps_within(plate, 2 * crazed_at + 3));
    // a last way (or none, never hard) x hard x the cracks below crazed, then crazed and gone
    const lasts = 4;
    try std.testing.expectEqual((lasts * 2 - 1) * crazed_at + 2, found.len);
}

test "a blow changes only the face it lands on and adds the snap's hp only past the snap" {
    const found = try reachable_plates();
    for (found.slice()) |plate| for (found.slice()) |other| for (std.enums.values(Face)) |face| {
        for (all_blows()) |blow| for ([_]u16{ 0, 1, std.math.maxInt(u16) }) |damage| {
            var fatigue: Fatigue = .{ .plates = .initFill(other) };
            fatigue.plates.set(face, plate);
            const taken = fatigue.land(face, blow, damage);
            for (std.enums.values(Face)) |untouched| {
                if (untouched == face) continue;
                try std.testing.expectEqual(other, fatigue.plates.get(untouched));
            }
            const more = blow.way != .none and plate.snapped;
            try std.testing.expectEqual(if (more) damage +| snap_damage else damage, taken);
            try std.testing.expectEqual(blow.way != .none, fatigue.ago == 0);
        };
    };
}

test "the pips show the most cracked plated face, the last struck among equals" {
    const t = std.testing;
    const summaries = crazed_at + 2;
    for (0..std.math.pow(usize, summaries, 4)) |code| for (std.enums.values(Face)) |last| {
        var fatigue: Fatigue = .{ .last_face = last };
        var rest = code;
        var most: ?u2 = null;
        for (std.enums.values(Face)) |face| {
            const summary = rest % summaries;
            rest /= summaries;
            const gone = summary == crazed_at + 1;
            const plate: Plate = if (gone) .gone else .{ .cracks = @intCast(summary) };
            fatigue.plates.set(face, plate);
            if (!plate.snapped) most = @max(most orelse 0, plate.cracks);
        }
        try t.expectEqual(code != 0, fatigue.marked());
        const face = fatigue.shown() orelse {
            try t.expect(most == null);
            continue;
        };
        const plate = fatigue.plates.get(face);
        try t.expect(!plate.snapped and plate.cracks == most.?);
        const last_plate = fatigue.plates.get(last);
        if (!last_plate.snapped and last_plate.cracks == most.?) {
            try t.expectEqual(last, face);
        }
    };
}

test "a blow from in front, behind or either side lands on that face" {
    const t = std.testing;
    const one = fixed.one;
    const east = @Vector(2, i32){ one, 0 };
    try t.expectEqual(Face.front, face_of(.{ -one, 0 }, east));
    try t.expectEqual(Face.back, face_of(.{ one, 0 }, east));
    try t.expectEqual(Face.left, face_of(.{ 0, one }, east));
    try t.expectEqual(Face.right, face_of(.{ 0, -one }, east));
    try t.expectEqual(Face.front, face_of(.{ 0, -one }, .{ 0, one }));
}

test "forehand then backhand cracks, three cycles craze, a heavy snaps, the bare face takes more" {
    const t = std.testing;
    var fatigue: Fatigue = .{};
    const fore: Blow = .{ .way = .left };
    const back: Blow = .{ .way = .right };
    for (0..crazed_at) |k| {
        try t.expectEqual(@as(u16, 20), fatigue.land(.front, fore, 20));
        try t.expectEqual(Mark.loaded, fatigue.news);
        _ = fatigue.land(.front, back, 20);
        try t.expectEqual(if (k + 1 == crazed_at) Mark.crazed else Mark.cracked, fatigue.news);
    }
    _ = fatigue.land(.front, fore, 20);
    try t.expectEqual(Mark.none, fatigue.news);
    _ = fatigue.land(.front, .{ .way = .in, .heavy = true }, 30);
    try t.expectEqual(Mark.snapped, fatigue.news);
    try t.expectEqual(@as(u16, 10 + snap_damage), fatigue.land(.front, fore, 10));
    try t.expectEqual(Mark.bare, fatigue.news);
    try t.expectEqual(@as(u16, 10), fatigue.land(.back, fore, 10));
}

test "the same way twice hardens a face, and a hard face spends its next reversal softening" {
    const t = std.testing;
    var plate: Plate = .{};
    try t.expectEqual(Mark.loaded, plate.hit(Blow.push));
    try t.expectEqual(Mark.hardened, plate.hit(Blow.push));
    try t.expectEqual(Mark.hardened, plate.hit(Blow.push));
    try t.expectEqual(Mark.loaded, plate.hit(.{ .way = .left }));
    try t.expectEqual(Mark.softened, plate.hit(.{ .way = .right }));
    try t.expectEqual(Mark.cracked, plate.hit(.{ .way = .cross }));
}

test "blows by motion: the Hedgecutter chain swaps sides, the wolf's paws alternate, heavies snap" {
    const t = std.testing;
    try t.expectEqual(Way.left, blow_of(.swing, .light1).way);
    try t.expectEqual(Way.right, blow_of(.back, .light2).way);
    try t.expectEqual(Way.left, blow_of(.claw, .light1).way);
    try t.expectEqual(Way.right, blow_of(.claw, .light2).way);
    try t.expectEqual(Way.cross, blow_of(.shears_cross, .light1).way);
    try t.expect(blow_of(.chop, .heavy).heavy and blow_of(.pounce, .riposte).heavy);
    try t.expect(!blow_of(.thrust, .light3).heavy);
}
