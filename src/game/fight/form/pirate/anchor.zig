//! the pirate's anchor: its keys, its moves by level, how it swings, what its blows take

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const ease = @import("engine:ease.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const pirate_pack = @import("../../../art/form/pirate/pack.zig");
const fight_form_pirate_gun = @import("gun.zig");

pub const class: combat.Class = .{
    .kind = .form,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        // its system ends the whirl as it points ahead, held or not
        .light = .{
            .tap = .light1,
            .hold = whirls,
            .hold_from = .light1,
            .hold_least = combat.never,
            .let_go = ends,
        },
        .heavy = .{ .hold = drives, .hold_least = Sink.ticks, .let_go = springs },
    },
};
/// light held: it goes round him, then digs in or flies out
pub const whirls: combat.Move = .arm_light1;
pub const ends: combat.Move = .arm_light2;
/// heavy: down through the grass, there the stick drives it as long as it is held; up it leaps
pub const drives: combat.Move = .arm_heavy1;
pub const springs: combat.Move = .arm_heavy2;
/// a blow took him off the hold, no key starts it
pub const torn: combat.Move = .arm_heavy3;

const Deed = enum { none, swing, haul, over, whirl, end, drive, spring, torn };
pub const deeds = std.enums.EnumArray(combat.Move, Deed).initDefault(.none, .{
    .light1 = .swing,
    .light2 = .haul,
    .light3 = .over,
    .arm_light1 = .whirl,
    .arm_light2 = .end,
    .arm_heavy1 = .drive,
    .arm_heavy2 = .spring,
    .arm_heavy3 = .torn,
});

pub const levels = 3;
/// px of its shank
pub const long = [levels]f32{ 20, 25, 31 };
/// at rest it stands on its crown so far behind him, turned and leaning
pub const rest_px = [levels]f32{ 22, 28, 28 };
pub const rest_yaw = [levels]f32{ -24, -18, -26 };
pub const lean = [levels]f32{ 22, 14, 6 };
/// px of chain it drags on
pub const tow_px = [levels]f32{ 17, 20, 23 };
/// the last pose of a light is kept so long at most
pub const lingers = 30;
/// the first's: no opener is as long as the last light of its chain (fight/class.zig). lying out
/// there so long it comes home as soon as he can take it
pub const rests_for = 25;

pub const Swing = struct {
    /// the ticks its crown meets who stands there on, from and past the last
    pub const from = 28;
    pub const to = 40;
    /// held on it is the whirl from here on
    pub const goes_round = 18;
    pub const flies = 24;
    pub const ticks = 46;
    pub const reaches = 32;
};
pub const Haul = struct {
    pub const from = 18;
    pub const ticks = 30;
    /// px ahead of him the ring comes to rest
    pub const to_px = 17;
};
pub const Over = struct {
    pub const lands = 30;
    pub const falls = 24;
    pub const ticks = 42;
};
pub const End = struct {
    pub const digs = 16;
    pub const flies = 24;
    pub const digs_px = 6;
    pub const flies_px = 20;
    /// he skids after it, never farther behind its ring
    pub const drags_px = 32;
    /// the wave of the third level: its first break, ticks and px to the next
    pub const wave_from = 10;
    pub const wave_apart = 6;
    pub const breaks = 4;

    pub fn ticks(gain: usize) u16 {
        return if (gain == 0) digs else flies;
    }

    /// px break `nth` is ahead of the crown as the wave leaves it
    pub fn wave_px(nth: usize) f32 {
        const n: f32 = @floatFromInt(nth);
        return 13 * (n + 1) + n * (n + 1) * 0.5;
    }
};
pub const Home = struct {
    pub const ticks = 26;
    /// it is down behind him, who stands there is struck
    pub const lands = 18;
    /// he may walk, it comes alone
    pub const free_from = 8;
    /// out of the tow it only stands up
    pub const stands = 24;
};
pub const Sink = struct {
    pub const ticks = 20;
    pub const lifted = 12;
    pub const breaks = 16;
    /// lying out there it is half way lifted
    pub const lifted_from = 6;
    pub const ahead_px = 23;
    /// px over its own length it is lifted
    pub const over_px = 15;
};
pub const Spring = struct {
    pub const at = 8;
    pub const ticks = 24;
    pub const radius = [levels]f32{ 18, 24, 34 };
    pub const stops = [levels]u8{ 4, 6, 8 };
};
pub const torn_ticks = 16;

/// under the grass, by level; plane px: a px down the screen is 1 / .55 of them
pub const Drive = struct {
    pub const reach = [levels]f32{ 66, 76, 86 };
    pub const nearest = 22;
    /// px a tick
    pub const pace = [levels]f32{ 1.35, 1.4, 1.45 };
    pub const down_share = 0.72;
    /// how much of the way to the speed it is steered to it takes a tick, by stage
    pub const turns = [levels]f32{ 0.2, 0.146, 0.111 };
    /// ticks held from which each stage is open
    pub const opens = [levels]u32{ 0, 48, 92 };
    pub const holds_big = 90;
    pub const flat_ticks = 16;

    pub fn stage_at(held: u32, gain: usize) u2 {
        var out: u2 = 0;
        for (opens[0 .. gain + 1]) |from| out += @intFromBool(held >= from);
        return out;
    }

    /// px round the hump's middle a small one is lifted
    pub fn rides(gain: usize) f32 {
        return 15 + 2 * @as(f32, @floatFromInt(gain));
    }
};

pub const harm = struct {
    pub const swing = [levels]u16{ 14, 17, 22 };
    pub const haul = [levels]u16{ 9, 11, 15 };
    pub const over = [levels]u16{ 22, 26, 34 };
    pub const whirl = [levels]u16{ 12, 13, 14 };
    pub const fling = [levels]u16{ 0, 14, 16 };
    pub const wave: u16 = 24;
    pub const home = [levels]u16{ 12, 14, 16 };
    /// by its stage: the deeper the more it pays a tick, past the taps he could have made
    pub const spring = [levels]u16{ 22, 52, 80 };
};

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

const Move = struct {
    windup: u16,
    active: u16,
    recover: u16,
    motion: combat.Motion = .shoot,
    cast: combat.Cast = .own,
    damage: u16 = 0,
    poise: u8 = 0,
    stamina: u16 = 0,
    step: i32 = 0,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = drives,
    chain_from: u16 = combat.never,
    cancel_from: u16 = combat.never,
    charges: bool = false,
    niche: combat.Niche = .{ .quits = true },

    // the blow is out from `out[0]` to `out[1]`, `ticks` all of it, then its last pose is kept
    fn light(ticks: u16, out: [2]u16, chain: combat.Move) Move {
        return .{
            .windup = out[0],
            .active = out[1] - out[0],
            .recover = ticks - out[1] + lingers,
            .chain = chain,
            .chain_from = ticks - 1,
            .cancel_from = out[1],
        };
    }
};
const Moves = struct {
    light1: Move,
    light2: Move,
    light3: Move,
    arm_light1: Move,
    arm_light2: Move,
    arm_heavy1: Move,
    arm_heavy2: Move,
    arm_heavy3: Move,
};

fn table(comptime gain: usize) Moves {
    const end = End.ticks(gain);
    var out: Moves = .{
        .light1 = .light(Swing.ticks, .{ Swing.from, Swing.to }, .light2),
        .light2 = .light(Haul.ticks, .{ Haul.from, Haul.ticks - 1 }, .light3),
        .light3 = .light(Over.ticks, .{ Over.lands, Over.lands + 1 }, .light1),
        .arm_light1 = .{ .windup = 0, .active = 1, .recover = 1, .niche = .{} },
        .arm_light2 = .light(end, .{ 0, if (gain == 0) 1 else end - 1 }, .light1),
        // the first ticks of it are its wind up: a dash still cuts them (`quits`)
        .arm_heavy1 = .{ .windup = Sink.ticks, .active = 1, .recover = 1 },
        .arm_heavy2 = .{
            .windup = 0,
            .active = Spring.at + 1,
            .recover = Spring.ticks - Spring.at - 1,
            .chain = .light1,
            .chain_from = Spring.ticks - 1,
            .cancel_from = Spring.at + 1,
        },
        .arm_heavy3 = .{ .windup = 0, .active = torn_ticks, .recover = 1, .niche = .{} },
    };
    out.light1.stamina = 5;
    out.light1.recover -= lingers - rests_for;
    out.light2.stamina = 5;
    out.light3.stamina = 6;
    out.arm_heavy1.stamina = 10;
    return out;
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// shortcut: borrowed sounds, until the anchor's own are picked (pirate-sounds)
pub const sounds: Sounds = .{ .swing = .swing, .hit = .clank };
pub const hit_sprays = Spray.none;

/// how it hangs on his fist: where it points, 0 ahead of him and 90 to the view as he looks to
/// the right, and px of chain between
pub const Held = struct { yaw: f32, pitch: f32, chain: f32 };

const drawn_back: Held = .{ .yaw = 172, .pitch = -6, .chain = 3 };

/// `from`: how it stood or lay as the swing began
pub fn swung(from: Held, ticks: u32) Held {
    if (ticks < Swing.goes_round) {
        const share = ease.smoothstep(done(ticks, 0, Swing.goes_round));
        // off its crown it tips over backwards, off the ground it goes round
        const stood = from.pitch < -80;
        const to: Held = if (stood)
            .{ .yaw = -8, .pitch = -174, .chain = 3 }
        else
            .{ .yaw = 172, .pitch = -8, .chain = 3 };
        return between(from, to, share);
    }
    if (ticks < Swing.flies) return drawn_back;
    const out: Held = .{ .yaw = -8, .pitch = -4, .chain = 15 };
    if (ticks < Swing.reaches) return between(
        drawn_back,
        out,
        done(ticks, Swing.flies, Swing.reaches),
    );
    const rest: Held = .{ .yaw = 0, .pitch = -4, .chain = 22 };
    return between(out, rest, ease.out(.cubic, done(ticks, Swing.reaches, Swing.ticks)));
}

/// under him, up behind him, over his hat and down
pub fn over(from: Held, ticks: u32) Held {
    const behind: Held = .{ .yaw = 0, .pitch = -185, .chain = 3 };
    const above: Held = .{ .yaw = 0, .pitch = -262, .chain = 4 };
    const down: Held = .{ .yaw = 0, .pitch = -408, .chain = 5 };
    if (ticks < 12) return between(from, behind, ease.smoothstep(done(ticks, 0, 12)));
    if (ticks < Over.falls) return between(
        behind,
        above,
        ease.out(.cubic, done(ticks, 12, Over.falls)),
    );
    const fallen = done(ticks, Over.falls, Over.lands);
    return between(above, down, fallen * fallen * fallen);
}

/// 0 to 1: how far tick `ticks` is from tick `from` to the end of the one before `to`
pub fn done(ticks: u32, from: u32, to: u32) f32 {
    const gone: f32 = @floatFromInt(ticks + 1 -| from);
    return @min(1, gone / @as(f32, @floatFromInt(to - from)));
}

fn between(from: Held, to: Held, share: f32) Held {
    return .{
        .yaw = ease.lerp(from.yaw, to.yaw, share),
        .pitch = ease.lerp(from.pitch, to.pitch, share),
        .chain = ease.lerp(from.chain, to.chain, share),
    };
}

/// the held light: round him, faster and wider, until it points ahead after a turn a level
pub const Whirl = struct {
    const most = 80;
    const begins = 172;
    const ahead = 14;
    const Way = struct { ticks: u32, held: [most]Held };

    const ways = ways: {
        @setEvalBranchQuota(20_000);
        var out: [levels]Way = undefined;
        for (&out, 1..) |*turn, level| {
            const end: f32 = ahead - 360 * @as(f32, level);
            var yaw: f32 = begins;
            var speed: f32 = 8;
            turn.ticks = 0;
            turn.held = @splat(.{ .yaw = end, .pitch = 3, .chain = 21 });
            while (yaw > end) {
                const share = (begins - yaw) / (begins - end);
                speed = @min(speed + 3.2, 26 + 9 * share + 4 * @as(f32, level));
                const was = yaw;
                yaw = @max(end, yaw - speed);
                for ([_]f32{ (was + yaw) / 2, yaw }) |now| {
                    turn.held[turn.ticks] = .{
                        .yaw = now,
                        .pitch = -6 + 9 * share,
                        .chain = 4 + 17 * share,
                    };
                    turn.ticks += 1;
                }
            }
        }
        break :ways out;
    };

    pub fn held(gain: usize, ticks: u32) Held {
        return ways[gain].held[@min(ticks, most - 1)];
    }

    /// the tick its turns are over
    pub fn turned(gain: usize) u32 {
        return ways[gain].ticks;
    }

    /// it comes to point ahead of him on this tick: here it may end
    pub fn points_ahead(gain: usize, ticks: u32) bool {
        if (ticks == 0) return false;
        if (ticks + 1 >= turned(gain)) return true;
        const turns_before = @floor((held(gain, ticks - 1).yaw - ahead) / 360);
        return @floor((held(gain, ticks).yaw - ahead) / 360) < turns_before;
    }

    /// which of the strip's six bodies faces it, the other half of the round turned about
    const Faced = struct { frame: u8, about: bool };

    fn body(yaw: f32) Faced {
        const round = yaw - 360 * @floor((yaw + 90) / 360);
        const about = round > 90;
        const turned_to = if (about) round - 180 else round;
        const seen = [_]f32{ 84, 57, 26, -7, -43, -79 };
        var best: u8 = 0;
        for (seen, 0..) |angle, i| {
            if (@abs(angle - turned_to) < @abs(seen[best] - turned_to)) best = @intCast(i);
        }
        return .{ .frame = best, .about = about };
    }
};

/// px he is ahead of where the move began, along his look
pub fn way(move: combat.Move, gain: usize, ticks: u32) f32 {
    return switch (deeds.get(move)) {
        .swing => -2 * done(ticks, 0, Swing.goes_round) +
            6 * past(ticks, Swing.flies, Swing.reaches) +
            4 * ease.out(.cubic, past(ticks, Swing.reaches, Swing.ticks)),
        .haul => -past(ticks, 12, Haul.from) - 6 * past(ticks, Haul.from, Haul.ticks),
        .over => over: {
            const fallen = past(ticks, Over.falls, Over.lands);
            break :over 7 * fallen * fallen * fallen;
        },
        .whirl => leans(gain, ticks),
        .none, .end, .drive, .spring, .torn => 0,
    };
}

fn past(ticks: u32, from: u32, to: u32) f32 {
    return if (ticks < from) 0 else done(ticks, from, to);
}

// he hangs against its pull and is drawn on a little
fn leans(gain: usize, ticks: u32) f32 {
    return leaned[gain][@min(ticks, Whirl.most - 1)];
}
const leaned = leaned: {
    @setEvalBranchQuota(40_000);
    var out: [levels][Whirl.most]f32 = undefined;
    for (&out, 0..) |*row, gain| {
        var gone: f32 = 0;
        for (row, 0..) |*px, tick| {
            px.* = gone;
            if (tick >= Whirl.turned(gain)) continue;
            const yaw = std.math.degreesToRadians(Whirl.held(gain, tick).yaw);
            gone += 0.1 - 0.25 * @as(f32, gain + 1) * @cos(yaw);
        }
    }
    break :leaned out;
};

/// what his body shows that no move says
pub const Shows = struct {
    /// ticks into its way home while he stands
    home: ?u8 = null,
    /// the tick of the steering's strip: stands, runs, chain out, jerked, dug in
    steer: u8 = 0,

    pub const stands = 0;
    pub const runs = 10;
    pub const strides = 8;
    pub const taut = 26;
    pub const jerked = 36;
    pub const dug_in = 44;
    pub const jerk_ticks = 8;
    pub const dug_ticks = 14;
};

pub const Pose = fight_form_pirate_gun.Pose;

pub fn pose(move: combat.Move, gain: usize, ticks: u32, dir: SheetStrip.Dir) Pose {
    const strip: pirate_pack.Move = switch (deeds.get(move)) {
        .none => .idle,
        .swing => .light1,
        .haul => .light2,
        .over => .light3,
        .whirl => {
            const body = Whirl.body(Whirl.held(gain, ticks).yaw);
            return .{
                .move = .whirl,
                .tick = @as(u32, body.frame) * 2,
                .dir = if (body.about) turned_about(dir) else dir,
            };
        },
        .end => if (gain == 0) .digin else .fling,
        .drive => if (ticks < Sink.ticks) .sink else .steer,
        .spring => .spring,
        .torn => .torn,
    };
    return .{ .move = strip, .tick = if (strip == .steer) 0 else ticks, .dir = dir };
}

fn turned_about(dir: SheetStrip.Dir) SheetStrip.Dir {
    return switch (dir) {
        .down => .up,
        .up => .down,
        .left => .right,
        .right => .left,
    };
}

const t = std.testing;

test "anchor: its crown lands on the strips' tick, at every level and side" {
    const lands = @backingInt(pirate_pack.Flag.hit);
    const Lands = struct { move: pirate_pack.Move, from: u32, to: u32 };
    const all = [_]Lands{
        .{ .move = .light1, .from = Swing.from, .to = Swing.to },
        .{ .move = .light3, .from = Over.lands, .to = Over.lands + 1 },
        .{ .move = .spring, .from = Spring.at, .to = Spring.at + 1 },
        .{ .move = .sink, .from = Sink.breaks, .to = Sink.breaks + 1 },
    };
    for (1..levels + 1) |level| for (std.enums.values(pirate_pack.Facing)) |facing| {
        for (all) |one| {
            const strip = pirate_pack.table.strip(.navy, @intCast(level), one.move, facing);
            var met = false;
            var at: u32 = 0;
            for (strip.first..strip.first + strip.count) |frame| {
                const next = at + pirate_pack.table.ticks[frame];
                if (pirate_pack.table.flags[frame] & lands != 0) {
                    // light 3 comes down in the two ticks its strip shows it land on
                    met = met or (next + 1 > one.from and at < one.to);
                }
                at = next;
            }
            try t.expect(met);
        }
    };
}

test "anchor: a whirl is a turn a level, let go sooner it ends as it points ahead" {
    for (0..levels, [_]u32{ 36, 52, 66 }) |gain, ticks| {
        try t.expect(@abs(@as(f32, @floatFromInt(Whirl.turned(gain))) -
            @as(f32, @floatFromInt(ticks))) <= 4);
        var ahead: usize = 0;
        for (1..Whirl.turned(gain)) |tick| {
            const now = Whirl.held(gain, @intCast(tick)).yaw;
            try t.expect(now <= Whirl.held(gain, @intCast(tick - 1)).yaw);
            ahead += @intFromBool(Whirl.points_ahead(gain, @intCast(tick)));
        }
        // the half turn it begins with, then its turns
        try t.expectEqual(gain + 2, ahead);
    }
}

test "anchor: held to a stage it takes more a tick than taps in that time, the last the most" {
    var last: f32 = 0;
    for (harm.spring, Drive.opens) |hp, held| {
        const slack: u32 = if (held == 0) 0 else 10;
        const ticks: f32 = @floatFromInt(Sink.ticks + held + slack + Spring.ticks);
        const pays = @as(f32, @floatFromInt(hp)) / ticks;
        try t.expect(pays > last);
        last = pays;
    }
}

test "anchor: every pose is a strip of his at every level and side, a light's is as long as it" {
    for (0..levels) |gain| for (std.enums.values(SheetStrip.Dir)) |dir| {
        const all = [_]struct { combat.Move, u32 }{
            .{ .light1, Swing.ticks },  .{ .light2, Haul.ticks },
            .{ .light3, Over.ticks },   .{ whirls, 12 },
            .{ ends, End.ticks(gain) }, .{ drives, Sink.ticks },
            .{ springs, Spring.ticks }, .{ torn, torn_ticks },
        };
        for (all) |one| {
            const move, const ticks = one;
            const shown = pose(move, gain, 0, dir);
            const facing: pirate_pack.Facing = switch (shown.dir) {
                .down => .down,
                .up => .up,
                .left, .right => .right,
            };
            const strip = pirate_pack.table.strip(.navy, @intCast(gain + 1), shown.move, facing);
            var sum: u32 = 0;
            for (pirate_pack.table.ticks[strip.first..][0..strip.count]) |each| sum += each;
            try t.expectEqual(ticks, sum);
        }
    };
}
