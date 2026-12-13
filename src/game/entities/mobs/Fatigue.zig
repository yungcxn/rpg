//! metal fatigue on a mob: per face a reversal cracks, the same way hardens, a heavy snaps

const std = @import("std");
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

    pub fn crazed(p: Plate) bool {
        return p.cracks == crazed_at;
    }

    pub fn hit(p: *Plate, b: Blow) Mark {
        if (b.way == .none) return .none;
        if (p.snapped) return .bare;
        if (p.crazed()) {
            if (!b.heavy) return .none;
            p.* = gone;
            return .snapped;
        }
        if (reverses(p.last, b.way)) {
            p.last = .none;
            if (p.hard) {
                p.hard = false;
                return .softened;
            }
            p.cracks += 1;
            return if (p.crazed()) .crazed else .cracked;
        }
        if (b.way == p.last) {
            p.hard = true;
            return .hardened;
        }
        p.last = b.way;
        return .loaded;
    }
};

fn reverses(last: Way, way: Way) bool {
    return way == .cross or (last == .left and way == .right) or (last == .right and way == .left);
}

plates: std.EnumArray(Face, Plate) = .initFill(.{}),
last_face: Face = .front,
news: Mark = .none,
/// ticks since the last blow, held at its top: the pips' pop and the snap's split plate
ago: u8 = std.math.maxInt(u8),

/// the hp a blow takes: `snap_damage` more on a face whose plate is already gone
pub fn land(f: *Fatigue, face: Face, b: Blow, damage: u16) u16 {
    if (b.way == .none) return damage;
    const p = f.plates.getPtr(face);
    const taken = if (p.snapped) damage +| snap_damage else damage;
    f.news = p.hit(b);
    f.last_face = face;
    f.ago = 0;
    return taken;
}

pub fn tick(f: *Fatigue) void {
    f.ago +|= 1;
}

/// any blow left a trace: the pips show from the first one
pub fn marked(f: Fatigue) bool {
    for (f.plates.values) |p| if (!std.meta.eql(p, Plate{})) return true;
    return false;
}

/// the plated face with the most cracks, the last struck one among equals; null once all are gone
pub fn shown(f: Fatigue) ?Face {
    var best: ?Face = null;
    for (std.enums.values(Face)) |face| {
        const p = f.plates.get(face);
        if (p.snapped) continue;
        const b = best orelse {
            best = face;
            continue;
        };
        const most = f.plates.get(b).cracks;
        if (p.cracks > most or (p.cracks == most and face == f.last_face)) best = face;
    }
    return best;
}

/// the face a blow lands on, from the way it travels (`away`, attacker to mob) and the
/// mob's facing; screen y points down, so a mob facing east has its left to the north
pub fn face_of(away: @Vector(2, f32), facing: @Vector(2, f32)) Face {
    const along = @reduce(.Add, away * facing);
    const across = facing[0] * away[1] - facing[1] * away[0];
    if (@abs(along) >= @abs(across)) return if (along > 0) .back else .front;
    return if (across > 0) .left else .right;
}

/// the blow a player's move strikes: its body motion sets the way, chains of one motion swap
/// sides on their even steps (paw, paw), the heavy key's moves and the riposte are heavy
// every motion names its way: a new one fails the build until it is listed
pub fn blow_of(motion: combat.Motion, move: combat.Move) Blow {
    const base: Way = switch (motion) {
        .swing, .sweep, .boulderhead_swing, .wellchain_lash, .claw => .left,
        .back, .back_cut, .boulderhead_back, .wellchain_back, .turn => .right,
        .shears_cross, .shears_back, .shears_snap, .shears_shear => .cross,
        .wellchain_whirl, .boulderhead_spin, .reach_rake => .cross,
        .chop,
        .thrust,
        .stab,
        .glowy_throw,
        .glowy_catch,
        .guard,
        .fallow_guard,
        .boulderhead_guard,
        .read_fire,
        .read_thunder,
        .read_fire_hold,
        .read_thunder_hold,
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
        .shoot,
        .punch,
        => .in,
    };
    const alternates = switch (motion) {
        .claw, .wellchain_lash => true,
        else => false,
    };
    const even = move == .light2 or move == .light4;
    const way: Way = if (alternates and even) switch (base) {
        .left => .right,
        else => base,
    } else base;
    return .{ .way = way, .heavy = combat.is_heavy(move) or move == .riposte };
}

const ways = std.enums.values(Way);

fn all_blows() [ways.len * 2]Blow {
    var out: [ways.len * 2]Blow = undefined;
    for (ways, 0..) |w, k| {
        out[k * 2] = .{ .way = w };
        out[k * 2 + 1] = .{ .way = w, .heavy = true };
    }
    return out;
}

fn check_plate(p: Plate) !void {
    const t = std.testing;
    if (p.snapped) return t.expectEqual(Plate.gone, p);
    if (p.crazed()) try t.expect(p.last == .none and !p.hard);
    try t.expect(p.last != .cross);
}

fn check_hit(before: Plate, b: Blow, after: Plate, mark: Mark) !void {
    const t = std.testing;
    if (b.way == .none) return t.expect(mark == .none and std.meta.eql(before, after));
    if (before.snapped) return t.expect(mark == .bare and std.meta.eql(before, after));
    try t.expectEqual(before.crazed() and b.heavy, after.snapped);
    try t.expectEqual(after.snapped, mark == .snapped);
    if (after.snapped) return;
    try t.expect(after.cracks >= before.cracks and after.cracks <= @as(u8, before.cracks) + 1);
    const flips = reverses(before.last, b.way) and !before.crazed();
    try t.expectEqual(flips and !before.hard, after.cracks > before.cracks);
    try t.expectEqual(flips and before.hard, mark == .softened);
    try t.expectEqual(after.cracks > before.cracks and after.crazed(), mark == .crazed);
    try t.expectEqual(after.cracks > before.cracks and !after.crazed(), mark == .cracked);
    const same = b.way == before.last and !before.crazed();
    try t.expectEqual(same, mark == .hardened);
    if (same) try t.expect(after.hard and after.cracks == before.cracks);
    if (before.crazed()) try t.expect(mark == .none and std.meta.eql(before, after));
}

fn plate_index(p: Plate) usize {
    var i: usize = @backingInt(p.last);
    i = i * 2 + @intFromBool(p.hard);
    i = i * (crazed_at + 1) + p.cracks;
    return i * 2 + @intFromBool(p.snapped);
}

const plate_states = ways.len * 2 * (crazed_at + 1) * 2;

const Reached = struct {
    plates: [plate_states]Plate = undefined,
    len: usize = 0,

    fn slice(r: *const Reached) []const Plate {
        return r.plates[0..r.len];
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
        const p = found.plates[k];
        try check_plate(p);
        for (all_blows()) |b| {
            var n = p;
            const mark = n.hit(b);
            try check_hit(p, b, n, mark);
            if (seen[plate_index(n)]) continue;
            seen[plate_index(n)] = true;
            found.plates[found.len] = n;
            found.len += 1;
        }
    }
    return found;
}

// the shortest blows from `p` to a snapped plate: a reversal per crack (one more to soften a
// hard face), then a heavy
fn snaps_within(p: Plate, steps: usize) bool {
    var q = p;
    for (0..steps) |_| {
        if (q.snapped) return true;
        const way: Way = if (q.last == .left) .right else .left;
        _ = q.hit(.{ .way = if (q.crazed()) .in else way, .heavy = q.crazed() });
    }
    return q.snapped;
}

test "every reachable plate steps by the rules and can still be snapped" {
    const found = try reachable_plates();
    for (found.slice()) |p| try std.testing.expect(snaps_within(p, 2 * crazed_at + 3));
    // a last way (or none, never hard) x hard x the cracks below crazed, then crazed and gone
    const lasts = 4;
    try std.testing.expectEqual((lasts * 2 - 1) * crazed_at + 2, found.len);
}

test "a blow changes only the face it lands on and adds the snap's hp only past the snap" {
    const found = try reachable_plates();
    for (found.slice()) |p| for (found.slice()) |other| for (std.enums.values(Face)) |face| {
        for (all_blows()) |b| for ([_]u16{ 0, 1, std.math.maxInt(u16) }) |damage| {
            var f: Fatigue = .{ .plates = .initFill(other) };
            f.plates.set(face, p);
            const taken = f.land(face, b, damage);
            for (std.enums.values(Face)) |o| {
                if (o != face) try std.testing.expectEqual(other, f.plates.get(o));
            }
            const more = b.way != .none and p.snapped;
            try std.testing.expectEqual(if (more) damage +| snap_damage else damage, taken);
            try std.testing.expectEqual(b.way != .none, f.ago == 0);
        };
    };
}

test "the pips show the most cracked plated face, the last struck among equals" {
    const t = std.testing;
    const summaries = crazed_at + 2;
    for (0..std.math.pow(usize, summaries, 4)) |code| for (std.enums.values(Face)) |last| {
        var f: Fatigue = .{ .last_face = last };
        var rest = code;
        var most: ?u2 = null;
        for (std.enums.values(Face)) |face| {
            const s = rest % summaries;
            rest /= summaries;
            const p: Plate = if (s == crazed_at + 1) .gone else .{ .cracks = @intCast(s) };
            f.plates.set(face, p);
            if (!p.snapped) most = @max(most orelse 0, p.cracks);
        }
        try t.expectEqual(code != 0, f.marked());
        const face = f.shown() orelse {
            try t.expect(most == null);
            continue;
        };
        const p = f.plates.get(face);
        try t.expect(!p.snapped and p.cracks == most.?);
        if (!f.plates.get(last).snapped and f.plates.get(last).cracks == most.?) {
            try t.expectEqual(last, face);
        }
    };
}

test "a blow from in front, behind or either side lands on that face" {
    const t = std.testing;
    const east = @Vector(2, f32){ 1, 0 };
    try t.expectEqual(Face.front, face_of(.{ -1, 0 }, east));
    try t.expectEqual(Face.back, face_of(.{ 1, 0 }, east));
    try t.expectEqual(Face.left, face_of(.{ 0, 1 }, east));
    try t.expectEqual(Face.right, face_of(.{ 0, -1 }, east));
    try t.expectEqual(Face.front, face_of(.{ 0, -1 }, .{ 0, 1 }));
}

test "forehand then backhand cracks, three cycles craze, a heavy snaps, the bare face takes more" {
    const t = std.testing;
    var f: Fatigue = .{};
    const fore: Blow = .{ .way = .left };
    const back: Blow = .{ .way = .right };
    for (0..crazed_at) |k| {
        try t.expectEqual(@as(u16, 20), f.land(.front, fore, 20));
        try t.expectEqual(Mark.loaded, f.news);
        _ = f.land(.front, back, 20);
        try t.expectEqual(if (k + 1 == crazed_at) Mark.crazed else Mark.cracked, f.news);
    }
    _ = f.land(.front, fore, 20);
    try t.expectEqual(Mark.none, f.news);
    _ = f.land(.front, .{ .way = .in, .heavy = true }, 30);
    try t.expectEqual(Mark.snapped, f.news);
    try t.expectEqual(@as(u16, 10 + snap_damage), f.land(.front, fore, 10));
    try t.expectEqual(Mark.bare, f.news);
    try t.expectEqual(@as(u16, 10), f.land(.back, fore, 10));
}

test "the same way twice hardens a face, and a hard face spends its next reversal softening" {
    const t = std.testing;
    var p: Plate = .{};
    try t.expectEqual(Mark.loaded, p.hit(Blow.push));
    try t.expectEqual(Mark.hardened, p.hit(Blow.push));
    try t.expectEqual(Mark.hardened, p.hit(Blow.push));
    try t.expectEqual(Mark.loaded, p.hit(.{ .way = .left }));
    try t.expectEqual(Mark.softened, p.hit(.{ .way = .right }));
    try t.expectEqual(Mark.cracked, p.hit(.{ .way = .cross }));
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
