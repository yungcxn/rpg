//! the werewolf's bone: sharpened by what it hits or by his teeth, sharp he lunges, or buries it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const WolfStand = @import("Stand.zig");
const acts = @import("acts.zig");

pub const sheet: wolf_pack.Sheet = .bone;
const Strips = wolf_pack.Of(sheet);

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 2,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = gnaws, .let_go = rests },
        .heavy = .{ .tap = buries, .hold = pulls, .let_go = heaves },
    },
};

/// sharp he runs it through all in his line; a stump he turns round, blunt again
pub const lunges: combat.Move = .light3;
pub const mends: combat.Move = .arm_light3;
/// light held: he gnaws it sharp
pub const gnaws: combat.Move = .arm_light1;
const rests: combat.Move = .arm_light2;
/// heavy: into the ground with it, blunt, chipped or sharp: a part more answers; held he pulls at
/// what has it, let go he heaves it out
pub const buries: combat.Move = .heavy;
const buries_chipped: combat.Move = .heavy2;
const buries_sharp: combat.Move = .arm_heavy3;
pub const pulls: combat.Move = .arm_heavy1;
pub const heaves: combat.Move = .arm_heavy2;

pub const Act = enum { swing1, swing2, lunges, mends, gnaws, rests, buries, pulls, heaves };
pub fn act_of(move: combat.Move) ?Act {
    return if (parts_of(move) != null) .buries else single.act(move);
}
const single = acts.Of(Act, .init(.{
    .swing1 = .light1,
    .swing2 = .light2,
    .lunges = lunges,
    .mends = mends,
    .gnaws = gnaws,
    .rests = rests,
    .buries = buries,
    .pulls = pulls,
    .heaves = heaves,
}));

/// what `Stand.count` says of the bone
pub const blunt = 0;
pub const chipped = 1;
pub const sharp = 2;
pub const stump = 3;

pub fn pressed(move: combat.Move, how: WolfStand) combat.Move {
    if (move == buries) return switch (how.count) {
        // a stump goes in as a blunt one does
        blunt, stump => buries,
        chipped => buries_chipped,
        sharp => buries_sharp,
    };
    if (move != .light1) return move;
    return switch (how.count) {
        blunt, chipped => if (how.turn == 1) .light2 else .light1,
        sharp => lunges,
        stump => mends,
    };
}

/// after the first swing the second, anything else starts them over
pub fn next_turn(move: combat.Move) u2 {
    return if (move == .light1) 1 else 0;
}

/// a sharp one needs no teeth, a stump is past them
pub fn holds(held: combat.Move, how: WolfStand) bool {
    return held != gnaws or how.count < sharp;
}

/// ticks of gnawing until it is one sharper
const gnawed_after = 20;
/// ticks a blow may meet from the one it lands on; the lunge is out until it ends
const out_ticks = 4;

/// the bone from tick `ticks` of a move on, null: as before it
pub fn stands(move: combat.Move, how: WolfStand, landed: bool, ticks: u32, gain: usize) ?u2 {
    return switch (act_of(move) orelse return null) {
        .swing1, .swing2 => if (landed and ticks == lands_at(strip_of(move).?, gain) + out_ticks)
            @min(how.count + 1, sharp)
        else
            null,
        // it met nobody: the point breaks off
        .lunges => if (!landed and ticks == ticks_of(.lunge, gain) + snaps_at) stump else null,
        .mends => if (ticks == mended_at(gain)) blunt else null,
        .gnaws => blk: {
            const into = ticks -| ticks_of(.gnaw_in, gain);
            if (into != gnawed_after and into != 2 * gnawed_after) break :blk null;
            break :blk @min(how.count +| 1, sharp);
        },
        .buries => if (ticks == out_at(move, gain)) blunt else null,
        .heaves => if (ticks == ticks_of(.heave, gain)) blunt else null,
        .rests, .pulls => null,
    };
}
const snaps_at = 4;
/// the tick it is round
pub fn mended_at(gain: usize) u16 {
    return ([wolf_pack.levels]u16{ 16, 16, 10 })[gain];
}

/// what lies there answers with so many parts, the hand, the ribs, the brow; null: no bury
pub fn parts_of(move: combat.Move) ?u2 {
    return switch (move) {
        buries => 1,
        buries_chipped => 2,
        buries_sharp => 3,
        else => null,
    };
}

/// how many of them his level has: it is that deep a grave
pub fn parts_at(move: combat.Move, gain: usize) u2 {
    return @intCast(@min(parts_of(move) orelse 1, gain + 1));
}

/// ticks from the bone in the ground until the first part comes, of each part until the next,
/// and from the last on until they shut
pub const waits_below = 26;
pub const comes_ticks = [wolf_pack.levels]u16{ 10, 10, 24 };
pub const shuts_after = 10;
/// ticks after they shut until he goes back for it, and his walk
const holds_after = 6;
const walks_up = 8;
/// ticks the slam is still seen with it, and until he has it by the end again
const slams = 2;
const takes_up = 10;

/// ticks from the bone in the ground until they shut
pub fn shut_at(parts: usize) u16 {
    var at: u16 = waits_below + shuts_after;
    for (comes_ticks[0..parts]) |ticks| at += ticks;
    return at;
}

/// the ticks of the bury: in the ground, off it, back at it, the bone out again
pub fn buried_at(gain: usize) u16 {
    return lands_at(.bury, gain);
}
fn springs_at(gain: usize) u16 {
    return ticks_of(.bury, gain);
}
fn waits_at(gain: usize) u16 {
    return springs_at(gain) + ticks_of(.off, gain);
}
// he stands off until it is over
fn walks_at(move: combat.Move, gain: usize) u16 {
    return buried_at(gain) + shut_at(parts_at(move, gain)) + holds_after;
}
fn back_at(move: combat.Move, gain: usize) u16 {
    return walks_at(move, gain) + walks_up;
}

pub fn out_at(move: combat.Move, gain: usize) u16 {
    return back_at(move, gain) + takes_up;
}

/// px he walks up to it again on tick `ticks` of the bury, in all what he sprang back
pub fn walks(move: combat.Move, ticks: u32, gain: usize) i32 {
    if (act_of(move) != .buries) return 0;
    if (ticks < walks_at(move, gain) or ticks >= back_at(move, gain)) return 0;
    return sprang / walks_up;
}
const sprang = fixed.sub(10);

/// the bone is in the ground, not in his mouth
pub fn in_ground(move: combat.Move, ticks: u32, gain: usize) bool {
    return switch (act_of(move) orelse return false) {
        .buries => ticks >= buried_at(gain) + slams and ticks < out_at(move, gain),
        .pulls => ticks >= pulled_from(gain) + slams,
        .swing1, .swing2, .lunges, .mends, .gnaws, .rests, .heaves => false,
    };
}

/// the hold starts where the tap's wind up ended: he goes on with the same bury
const holds_at = 14;
pub const tug_ticks = 12;
/// tugs he has in him by level
pub const most = [wolf_pack.levels]u2{ 1, 2, 3 };

/// the tick of the hold the bone is in the ground
pub fn pulled_from(gain: usize) u16 {
    return buried_at(gain) - holds_at;
}

/// the tick of the hold he starts to tug
pub fn tugs_from(gain: usize) u16 {
    return ticks_of(.bury, gain) - holds_at + ticks_of(.grip, gain);
}

/// the tugs done after so many ticks of pulling
pub fn tugs(ticks: u32, gain: usize) u2 {
    const full = most[gain];
    for (1..@as(usize, full) + 1) |nth| {
        if (ticks < tugs_from(gain) + nth * tug_ticks) return @intCast(nth - 1);
    }
    return full;
}

/// he lets go of it only once it gave way
pub fn round_over(ticks: u32, gain: usize) bool {
    return tugs(ticks, gain) > 0;
}

/// a strip of his sheet and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

pub fn pose(move: combat.Move, _: WolfStand, landed: bool, ticks: u32, gain: usize) Pose {
    return switch (act_of(move) orelse return .{ .move = .idle, .tick = ticks }) {
        .swing1 => after(.swing1, .swing1_end, ticks, gain),
        .swing2 => after(.swing2, .swing2_end, ticks, gain),
        .lunges => after(.lunge, if (landed) .lunge_end else .snap, ticks, gain),
        .mends => .{ .move = .mend, .tick = ticks },
        .gnaws => blk: {
            const in = ticks_of(.gnaw_in, gain);
            if (ticks < in) break :blk .{ .move = .gnaw_in, .tick = ticks };
            var tick = ticks - in;
            const round = ticks_of(.gnaw, gain);
            // a hold goes on for a few dozen at most: cheaper than a divide
            while (tick >= round) tick -= round;
            break :blk .{ .move = .gnaw, .tick = tick };
        },
        .rests => .{ .move = .gnaw_end, .tick = ticks },
        .buries => blk: {
            const off = waits_at(gain);
            if (ticks < off) break :blk after(.bury, .off, ticks, gain);
            const from = walks_at(move, gain);
            if (ticks < from) break :blk .{ .move = .idle, .tick = ticks - off };
            const back = back_at(move, gain);
            if (ticks < back) break :blk .{ .move = .walk, .tick = ticks - from };
            break :blk after(.out, .out_end, ticks - back, gain);
        },
        .pulls => blk: {
            const down = ticks_of(.bury, gain) - holds_at;
            if (ticks < down) break :blk .{ .move = .bury, .tick = ticks + holds_at };
            const from = tugs_from(gain);
            if (ticks < from) break :blk .{ .move = .grip, .tick = ticks - down };
            const nth = @min(tugs(ticks, gain), most[gain] - 1);
            const strips = [_]Strips.Move{ .tug1, .tug2, .tug3 };
            const tick = @min(ticks - from - @as(u32, nth) * tug_ticks, tug_ticks - 1);
            break :blk .{ .move = strips[nth], .tick = tick };
        },
        .heaves => after(.heave, .heave_end, ticks, gain),
    };
}

// a strip, then the one that ends it
fn after(first: Strips.Move, end: Strips.Move, ticks: u32, gain: usize) Pose {
    const whole = ticks_of(first, gain);
    if (ticks < whole) return .{ .move = first, .tick = ticks };
    return .{ .move = end, .tick = ticks - whole };
}

fn strip_of(move: combat.Move) ?Strips.Move {
    return switch (act_of(move) orelse return null) {
        .swing1 => .swing1,
        .swing2 => .swing2,
        .lunges => .lunge,
        .buries => .bury,
        .heaves => .heave,
        .mends, .gnaws, .rests, .pulls => null,
    };
}

/// what he shows out of a move
pub fn stance(gait: wolf_pack.Gait, _: WolfStand) Strips.Move {
    return switch (gait) {
        inline else => |tag| @field(Strips.Move, @tagName(tag)),
    };
}

/// px from his feet to its tip and to each side of the way he looks
pub const Blow = struct { at: u16, reach: i32, side: i32 };

/// px from his feet to his mouth, and from there on by level
const mouth_ahead = 14;
pub const reach = [wolf_pack.levels]i32{ 18, 27, 50 };
const swing_side = 13;
const lunge_side = 9;

/// the blow whose ticks these are, null: none is out
pub fn blow_at(move: combat.Move, ticks: u32, gain: usize) ?Blow {
    const side: i32 = switch (act_of(move) orelse return null) {
        .swing1, .swing2 => swing_side,
        .lunges => lunge_side,
        .mends, .gnaws, .rests, .buries, .pulls, .heaves => return null,
    };
    const strip = strip_of(move).?;
    const at = lands_at(strip, gain);
    const until = if (move == lunges) ticks_of(strip, gain) else at + out_ticks;
    if (ticks < at or ticks >= until) return null;
    return .{ .at = at, .reach = mouth_ahead + reach[gain], .side = side };
}

/// what a swing takes by how sharp the bone is: cut it takes twice as much
pub fn harm(base: u16, count: u2) u16 {
    return if (count == chipped) 2 * base else base;
}

/// what the grave takes as it shuts by how sharp the bone went in, small ones do not outlive a
/// chipped one; and what its arm takes by the tugs before it
pub fn shut_harm(fed: usize, gain: usize) u16 {
    return @intCast(22 + 10 * fed + 4 * gain);
}
pub const shut_kills_from = 2;
pub fn arm_harm(pulled: usize, gain: usize) u16 {
    return @intCast(30 + 10 * pulled + 4 * gain);
}
/// px the arm lies long from the hole by level, to each side of its line, and what is under it at
/// the first level flies, from the second on it is drawn down into the hole
pub const arm_long = [wolf_pack.levels]i32{ 49, 59, 66 };
pub const arm_side = 14;
pub const arm_drags_from = 1;
/// px before his feet the bone goes in
pub const hole_ahead = 25;

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

fn table(comptime gain: usize) Moves {
    return .{
        .light1 = swing(.swing1, .swing1_end, 0, gain),
        .light2 = blk: {
            var out = swing(.swing2, .swing2_end, 1, gain);
            out.recover += last_rests;
            break :blk out;
        },
        .light3 = .{
            .windup = lands_at(.lunge, gain),
            .active = ticks_of(.lunge, gain) - lands_at(.lunge, gain),
            .recover = ticks_of(.lunge_end, 0),
            .cast = .none,
            .damage = 40 + 6 * gain,
            .poise = 3,
            .stamina = 7,
            .chain = .light1,
            .chain_from = ticks_of(.lunge, gain) + 10,
            .cancel_from = ticks_of(.lunge, gain) + 8,
        },
        .arm_light3 = .{
            .windup = mended_at(gain),
            .active = 1,
            .recover = ticks_of(.mend, gain) - mended_at(gain) - 1,
            .chain = .light1,
            .chain_from = mended_at(gain) + 4,
            .cancel_from = mended_at(gain) + 2,
        },
        .arm_light1 = .{ .windup = 0, .active = 1, .recover = 1, .cancel_from = 1 },
        .arm_light2 = .{
            .windup = 1,
            .active = 1,
            .recover = ticks_of(.gnaw_end, gain) - 2,
            .chain = .light1,
            .chain_from = 4,
            .cancel_from = 2,
        },
        .heavy = bury(buries, gain),
        .heavy2 = bury(buries_chipped, gain),
        .arm_heavy3 = bury(buries_sharp, gain),
        .arm_heavy1 = .{
            .windup = 0,
            .active = 1,
            .recover = 1,
            .cancel_from = combat.never,
            .niche = .{ .turns = true },
        },
        .arm_heavy2 = .{
            .windup = lands_at(.heave, gain),
            .active = 1,
            .recover = ticks_of(.heave, gain) + ticks_of(.heave_end, gain) -
                lands_at(.heave, gain) - 1,
            .stamina = 10,
            .chain = .light1,
            .chain_from = ticks_of(.heave, gain),
            .cancel_from = lands_at(.heave, gain) + 6,
        },
    };
}

// the last of the two swings stands a moment longer
const last_rests = 4;

const Swing = struct {
    windup: u16,
    active: u16,
    recover: u16,
    // his body is the pack's: no pose of the sheet
    motion: combat.Motion = .shoot,
    cast: combat.Cast = .own,
    damage: u16 = 0,
    poise: u8 = 0,
    knock: i32 = 0,
    stamina: u16 = 0,
    // his strips say themselves how far he goes in them
    step: i32 = 0,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = .heavy,
    chain_from: u16 = combat.never,
    cancel_from: u16,
    niche: combat.Niche = .{},
};
const Moves = struct {
    light1: Swing,
    light2: Swing,
    light3: Swing,
    arm_light1: Swing,
    arm_light2: Swing,
    arm_light3: Swing,
    heavy: Swing,
    heavy2: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
    arm_heavy3: Swing,
};

// done by what lies there, not by a blade
fn bury(move: combat.Move, gain: usize) Swing {
    const back = back_at(move, gain);
    const active = buried_at(gain) + out_ticks;
    return .{
        .windup = holds_at,
        .active = active - holds_at,
        .recover = back + ticks_of(.out, gain) + ticks_of(.out_end, gain) - active,
        // the harm of the ribs as they shut on nobody fed yet
        .damage = shut_harm(0, gain),
        .stamina = 9,
        .chain = .light1,
        .chain_from = back + ticks_of(.out, gain),
        // he may leave it there: what comes up shuts without him
        .cancel_from = waits_at(gain),
    };
}

fn swing(strip: Strips.Move, end: Strips.Move, more: u16, gain: usize) Swing {
    const at = lands_at(strip, gain);
    const whole = ticks_of(strip, gain);
    const damage: u16 = @intCast(10 + 2 * gain);
    return .{
        // a light still held then gnaws
        .windup = holds_at,
        .active = at + out_ticks - holds_at,
        .recover = whole + ticks_of(end, gain) - at - out_ticks,
        .cast = .none,
        .damage = damage + more,
        .poise = 1,
        .stamina = 4,
        .knock = fixed.sub(1.6),
        .chain = .light1,
        .chain_from = whole,
        .cancel_from = at + out_ticks + 2,
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{
    .swing = .wolf_bone_swing_1,
    .hit = .wolf_bone_knocks1_1,
    .clink = .wolf_scrape,
};
pub const hit_sprays = Spray.none;

/// the strips run alike to every side
pub fn ticks_of(strip: Strips.Move, gain: usize) u16 {
    return Strips.ticks(strip, @intCast(gain + 1), .right);
}
pub fn lands_at(strip: Strips.Move, gain: usize) u16 {
    return Strips.lands(strip, @intCast(gain + 1), .right).?;
}

test "two swings that hit sharpen it, sharp he lunges, a miss breaks it, then he turns it round" {
    const t = std.testing;
    for (0..wolf_pack.levels) |gain| {
        var how: WolfStand = .{};
        for ([_]combat.Move{ .light1, .light2 }) |wants| {
            const move = pressed(.light1, how);
            try t.expectEqual(wants, move);
            const at = lands_at(strip_of(move).?, gain) + out_ticks;
            try t.expectEqual(null, stands(move, how, false, at, gain));
            how.count = stands(move, how, true, at, gain).?;
            how.turn = next_turn(move);
        }
        try t.expectEqual(lunges, pressed(.light1, how));
        const over = ticks_of(.lunge, gain) + snaps_at;
        try t.expectEqual(null, stands(lunges, how, true, over, gain));
        how.count = stands(lunges, how, false, over, gain).?;
        try t.expectEqual(mends, pressed(.light1, how));
        try t.expectEqual(blunt, stands(mends, how, false, mended_at(gain), gain).?);
    }
}

test "forty ticks of gnawing make a blunt one sharp, then there is nothing to gnaw" {
    const t = std.testing;
    var how: WolfStand = .{};
    try t.expect(holds(gnaws, how));
    for (0..200) |tick| how.count = stands(gnaws, how, false, @intCast(tick), 0) orelse how.count;
    try t.expectEqual(sharp, how.count);
    try t.expect(!holds(gnaws, how));
    try t.expect(holds(pulls, how));
}

test "he pulls as often as his level has it in him, and lets go only once it gave way" {
    const t = std.testing;
    for (most, 0..) |full, gain| {
        try t.expect(!round_over(tugs_from(gain), gain));
        try t.expect(round_over(tugs_from(gain) + tug_ticks, gain));
        try t.expectEqual(full, tugs(1000, gain));
        // each tick of the hold has a frame of its own strip
        for (0..160) |tick| {
            const at = pose(pulls, .{}, false, @intCast(tick), gain);
            try t.expect(at.tick < ticks_of(at.move, gain));
        }
    }
}

test "each picture of him shows the bone as it is, none only while the ground has it" {
    const t = std.testing;
    @setEvalBranchQuota(20_000);
    const layers = comptime blk: {
        var out: [4]u8 = undefined;
        for (&out, 0..) |*layer, count| {
            layer.* = wolf_pack.layer_named(sheet, "bone" ++ [1]u8{'0' + count}).?;
        }
        break :blk out;
    };
    for (0..wolf_pack.levels) |gain| for (std.enums.values(Act)) |act| {
        const move = first_of(act);
        for ([_]bool{ false, true }) |landed| for (0..4) |count| {
            const fits = switch (act) {
                .swing1, .swing2 => count <= chipped,
                .lunges => count == sharp,
                .mends => count == stump,
                .gnaws, .buries, .pulls => count != stump,
                .rests => true,
                .heaves => count == blunt,
            };
            if (!fits or (act == .rests and count == stump)) continue;
            var how: WolfStand = .{ .count = @intCast(count) };
            for (0..120) |tick| {
                const now: u32 = @intCast(tick);
                how.count = stands(move, how, landed, now, gain) orelse how.count;
                const at = pose(move, how, landed, now, gain);
                const strip = Strips.strip(at.move, @intCast(gain + 1), .right);
                const frame = &wolf_pack.frames[strip.first + wolf_pack.frame_at(strip, at.tick)];
                const seen = for (wolf_pack.pieces(frame)) |piece| {
                    if (piece.layer == layers[how.count]) break true;
                } else false;
                try t.expect(seen or in_ground(move, now, gain));
            }
        };
    };
}

fn first_of(act: Act) combat.Move {
    return for (std.enums.values(combat.Move)) |move| {
        if (act_of(move) == act) break move;
    } else unreachable;
}

test "after the bury he is where he was, and only once what came up has shut" {
    const t = std.testing;
    for (0..wolf_pack.levels) |gain| for ([_]u2{ blunt, chipped, sharp, stump }) |count| {
        const move = pressed(buries, .{ .count = count });
        try t.expectEqual(.buries, act_of(move).?);
        const parts = parts_at(move, gain);
        try t.expectEqual(@min(gain + 1, ([_]usize{ 1, 2, 3, 1 })[count]), parts);
        var gone: i32 = 0;
        for (0..200) |tick| {
            const at = pose(move, .{}, false, @intCast(tick), gain);
            if (tick < back_at(move, gain)) try t.expect(at.tick < ticks_of(at.move, gain));
            const step = walks(move, @intCast(tick), gain);
            if (step > 0) try t.expect(tick >= buried_at(gain) + shut_at(parts));
            gone += step;
        }
        try t.expect(@abs(gone - sprang) < walks_up);
        try t.expect(!in_ground(move, buried_at(gain), gain));
        try t.expect(in_ground(move, walks_at(move, gain), gain));
        try t.expect(!in_ground(move, out_at(move, gain), gain));
    };
}
