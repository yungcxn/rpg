//! the Bridgebreaker's moves: round, back and up on its end, it falls, he takes it up again

// the picked clips (agent/workfiles/art/picks/weapon-bridgebreaker-*, bridgebreaker.py set d and
// the heavy of set a) frame for frame, the wind ups shorter; what has no clip is made of the same
// parts
const std = @import("std");
const quick = @import("engine:quick.zig");
const Film = @import("Film.zig");
const art_weapon_bridgebreaker = @import("../bridgebreaker.zig");
const blow = Film.blow;
const num = Film.num;
const Maker = Film.Maker;
const Pose = Film.Pose;

pub const Id = enum {
    /// off the shoulder, round; back over the same ground till it stands; down on the foe
    round,
    back,
    fall,
    /// taken up out of its trench and on into the next round
    next,
    /// stood up on its end, down like a tree; out of the trench end over end and down again
    fells,
    over,
    /// it stands already: it only has to fall
    tops,
    /// let go of the upright carry, its end slaps a second time
    charged,
    /// out of the trench, flat
    sweeps,
    ram,
    /// out of the roll, out of a run, into the open foe
    rise,
    run,
    riposte,
    parry,
};

const Films = std.enums.EnumArray(Id, Film);
const films: [3]Films = blk: {
    @setEvalBranchQuota(200_000);
    var out: [3]Films = undefined;
    for (&out, 0..) |*level, gain| for (std.enums.values(Id)) |id| level.set(id, made(id, gain));
    break :blk out;
};

pub fn of(id: Id, level: u2) *const Film {
    return films[level].getPtrConst(id);
}

/// px of the beam behind his shoulder, how it lies there: a third before him, its nose up
const behind_him = 0.62;
const leans = -18;
pub fn shouldered(level: u2) Pose {
    return .{
        .degrees = leans,
        .at = .{ 2, 12 },
        .slide = @as(f32, @floatCast(art_weapon_bridgebreaker.long[level])) * behind_him,
    };
}

// the same, named from its long end
fn long_end(level: u2) Pose {
    const length: f32 = @floatCast(art_weapon_bridgebreaker.long[level]);
    return .{
        .degrees = leans - 180,
        .at = .{ 2, 12 },
        .slide = length * (1 - behind_him),
        .turned = true,
        .upside = true,
        .way = .round,
    };
}

// the same picture, held by its other end
fn by_other_end(maker: *Maker) void {
    const pose = &maker.pose;
    pose.degrees -= 180;
    pose.slide = maker.long() - pose.slide;
    pose.turned = !pose.turned;
    pose.upside = !pose.upside;
    pose.bow = -pose.bow;
}

fn in_trench(level: u2) Pose {
    const lies: f32 = @floatCast(art_weapon_bridgebreaker.half[level] - 1);
    return .{ .degrees = 0, .at = .{ 8, lies }, .slide = 0, .turned = true };
}

const swung: f32 = 66;
const upright: f32 = -97;

fn made(comptime id: Id, comptime level: u2) Film {
    var maker: Maker = .start(level, from(id, level));
    switch (id) {
        .round => {
            off_shoulder(&maker);
            rounds(&maker);
        },
        .back => swept_up(&maker),
        .fall => {
            falls_on(&maker);
            rests(&maker, 2 + @as(usize, level));
            maker.chain = maker.tick();
            maker.cancel = maker.tick();
            taken_up(&maker);
            shrugged(&maker, 4);
            tips(&maker);
        },
        .next => {
            taken_up(&maker);
            shrugged(&maker, 3);
            by_other_end(&maker);
            off_shoulder(&maker);
            rounds(&maker);
        },
        .fells => {
            on_end(&maker);
            maker.strike();
            sways(&maker, 2);
            tree(&maker, 0);
            rings(&maker);
        },
        .over => {
            hoisted(&maker);
            maker.strike();
            sways(&maker, 2);
            tree(&maker, 0);
            rings(&maker);
        },
        .tops => {
            maker.beat(blow(.boulderhead_drop, 0), 2, .{ .degrees = -100 });
            maker.strike();
            sways(&maker, 3);
            tree(&maker, 0);
            rings(&maker);
        },
        .charged => {
            maker.beat(.{ .carries = 0 }, 1, .{});
            maker.strike();
            maker.beat(blow(.boulderhead_drop, 0), 3, .{
                .how = .out,
                .degrees = -98,
                .at = .{ 10, 0 },
            });
            tree(&maker, 6);
            slapped(&maker);
        },
        .sweeps => sweeps(&maker),
        .ram => rams(&maker),
        .rise => {
            maker.pose.way = .back;
            maker.beat(blow(.back, 0), 3, .{ .degrees = 98 });
            swings(&maker, .{ .to = -60, .arc = .back, .ahead = 8, .after = -10 });
            leans_back(&maker, 7);
        },
        .run => {
            maker.say(.drags);
            maker.beat(blow(.cleave, 0), 5, .{
                .how = .into,
                .degrees = -140,
                .slide = 0,
                .at = .{ -3, 9 },
                .ahead = 10,
            });
            maker.strike();
            comes_down(&maker, 4 + @as(usize, level), 14, blow(.chop, 1));
            rests(&maker, 3);
            maker.chain = maker.tick();
            maker.cancel = maker.tick();
            taken_up(&maker);
            shrugged(&maker, 4);
            tips(&maker);
        },
        .riposte => {
            on_end(&maker);
            maker.strike();
            comes_down(&maker, 4 + @as(usize, level), 4, blow(.thrust, 1));
            rests(&maker, 5);
            maker.chain = maker.tick();
            maker.cancel = maker.tick();
            taken_up(&maker);
            shrugged(&maker, 4);
            tips(&maker);
        },
        .parry => {
            maker.beat(blow(.shove_stab, 1), 1, .{ .degrees = upright, .at = .{ 10, 0 } });
            maker.say(.stands);
            maker.beat(blow(.shove_stab, 1), 5, .{ .degrees = -92 });
            leans_back(&maker, 6);
        },
    }
    return maker.film();
}

fn from(id: Id, level: u2) Pose {
    return switch (id) {
        .round, .fells, .run, .riposte => long_end(level),
        .back => .{
            .degrees = if (level == 1) -42 else swung,
            .at = .{ 4, 6 },
            .slide = hand_slide,
            .turned = true,
            .way = .back,
        },
        .fall, .tops => .{ .degrees = upright, .at = .{ 11, 0 }, .slide = 0, .turned = true },
        .next, .over, .sweeps => in_trench(level),
        .charged => .{ .degrees = -91, .at = .{ 2, 19 }, .slide = 0, .turned = true },
        .ram => shouldered(level),
        .rise => .{
            .degrees = 118,
            .at = .{ 0, 7 },
            .slide = hand_slide,
            .turned = true,
            .way = .back,
        },
        .parry => .{ .degrees = -130, .at = .{ 4, 4 }, .slide = 0, .turned = true },
    };
}

// px of it behind the hands that swing it
const hand_slide = 5;

// its front end drawn back into both hands, the long end ploughs behind him, then it is dragged up
fn off_shoulder(maker: *Maker) void {
    const sag = ([3]f32{ 4, 7, 8 })[maker.level];
    maker.pose.way = .round;
    maker.say(.drags);
    maker.beat(blow(.sweep, 0), 2, .{
        .degrees = -200,
        .slide = hand_slide,
        .whip = -sag / 2,
        .at = .{ -4, 9 },
        .ahead = -1,
    });
    maker.beat(blow(.sweep, 0), if (maker.level == 2) 4 else 3, .{
        .degrees = -158,
        .whip = -sag,
        .at = .{ -4, 10 },
        .shakes = true,
    });
    maker.pose.upside = false;
}

// round; the truss springs back by itself, the road's nose tears a slab up
fn rounds(maker: *Maker) void {
    const load = 0.75 + 0.12 * num(@as(u8, maker.level) + 1);
    maker.say(.swings);
    swings(maker, .{ .to = 48, .arc = .sweep, .ahead = 6, .after = 18, .thick = load, .amp = 7.5 });
    if (maker.level == 1) {
        maker.say(.springs);
        maker.struck_again = maker.tick();
        maker.pose.degrees = swung;
        swings(maker, .{ .to = -34, .arc = .back, .ahead = 3, .after = -8, .count = 2 });
        maker.pose.way = .round;
    }
    if (maker.level == 2) {
        maker.say(.slab);
        maker.beat(blow(.sweep, 3), 3, .{ .behind = false });
    }
    maker.chain = maker.tick();
    maker.cancel = maker.tick();
    shrugged(maker, 5);
    tips(maker);
}

const Swing = struct {
    to: f32,
    arc: @FieldType(@FieldType(Film.Body, "blow"), "arc"),
    ahead: f32,
    /// degrees it runs on
    after: f32,
    thick: f32 = 0.55,
    /// px its tip lags behind the hands
    amp: f32 = 5,
    count: usize = 3,
};

fn swings(maker: *Maker, blow_of: Swing) void {
    const begun = maker.pose.degrees;
    const way: f32 = if (blow_of.to > begun) 1 else -1;
    const amp = blow_of.amp * way;
    const body = blow(blow_of.arc, 1);
    const again = maker.struck_again != null;
    if (!again) maker.strike();
    maker.grab(body);
    maker.pose.slide = hand_slide;
    maker.pose.bow = 0;
    for (0..blow_of.count) |k| {
        const share = num(k + 1) / num(blow_of.count);
        maker.pose.degrees = begun + (blow_of.to - begun) * share;
        maker.pose.whip = -amp * @sin(std.math.pi * (num(k) + 0.6) / num(blow_of.count));
        // over his head it passes behind his face
        const over_him = if (way > 0) k == 0 else k == 2;
        maker.add(.{
            .body = body,
            .pose = maker.pose,
            .ahead = blow_of.ahead / num(blow_of.count),
            .behind = over_him,
            .smear = .{ .kind = .band, .from = begun, .thick = blow_of.thick },
        });
    }
    maker.struck();
    const ended = maker.pose.degrees;
    maker.pose.whip = amp * 0.6;
    const first = maker.n;
    maker.grab(blow(blow_of.arc, 2));
    maker.beat(blow(blow_of.arc, 2), 3, .{
        .how = .out,
        .degrees = blow_of.to + blow_of.after,
        .whip = 0,
        .behind = false,
    });
    for (maker.frames[first..maker.n], 1..) |*frame, age| {
        // the band stays where the blow went
        frame.smear = .{
            .kind = .band,
            .from = begun,
            .thick = blow_of.thick,
            .age = @intCast(age),
        };
    }
    maker.pose.degrees = ended + blow_of.after;
    maker.chain = maker.tick();
    maker.cancel = maker.tick();
}

// the dragged sweep back: it goes on up, its foot comes down before him and it stands
fn swept_up(maker: *Maker) void {
    maker.say(.drags);
    maker.grab(blow(.back, 0));
    maker.beat(blow(.back, 0), 5, .{ .degrees = 98, .ahead = 2, .behind = false });
    maker.say(.swings_back);
    swings(maker, .{ .to = -98, .arc = .back, .ahead = 5, .after = -10 });
    maker.beat(blow(.shove_stab, 0), 2, .{
        .how = .out,
        .degrees = -110,
        .at = .{ 11, 2 },
        .slide = 0,
        .rise = 88,
    });
    maker.pose.at[1] = 0;
    maker.pose.way = .over;
    maker.say(.stands);
    maker.beat(blow(.shove_stab, 1), 2, .{ .degrees = upright });
    maker.chain = maker.tick();
    maker.cancel = maker.tick();
    leans_back(maker, 7);
}

// nothing follows: it leans back over him onto his shoulder
fn leans_back(maker: *Maker, count: usize) void {
    maker.pose.way = .over;
    maker.beat(blow(.cleave, 3), 2, .{ .degrees = upright - 8 });
    maker.beat(.{ .carries = 0 }, count - 2, .{
        .degrees = leans - 180,
        .slide = maker.long() * (1 - behind_him),
        .at = .{ 2, 12 },
    });
    maker.say(.knocks);
}

// it leans back over him first, he shoves, it hangs, it goes
fn falls_on(maker: *Maker) void {
    const count = 5 + 2 * @as(usize, maker.level);
    maker.say(.falls);
    const begun = maker.n;
    maker.strike();
    comes_down(maker, count, 3, blow(.thrust, 1));
    for (maker.frames[begun..maker.n], 1..) |*frame, k| {
        const share = num(k) / num(count);
        const shoves: u8 = if (share < 0.25) 0 else 1;
        frame.body = if (share < 0.55) blow(.shove_stab, shoves) else blow(.thrust, 1);
        if (share >= 0.6) continue;
        frame.pose.degrees -= 6 * @sin(std.math.pi * share / 0.6);
        frame.pose.whip = 2.5 * @sin(std.math.pi * share / 0.3);
    }
}

// over by itself, slow, then all at once; the heavier it is the longer it hangs
fn comes_down(maker: *Maker, count: usize, ahead: f32, body: Film.Body) void {
    const how = ([3]Film.Ease{ .hang, .into, .drop })[maker.level];
    const begun = maker.n;
    const stood = maker.pose.degrees;
    maker.pose.way = .over;
    maker.beat(body, count, .{
        .how = how,
        .degrees = 0,
        .at = .{ 8, maker.lying() },
        .slide = 0,
        .whip = 0,
        .ahead = ahead,
    });
    var from_degrees = stood;
    for (maker.frames[begun..maker.n], 0..) |*frame, k| {
        if (k + 3 < count) {
            from_degrees = frame.pose.degrees;
        } else frame.smear = .{ .kind = .wall, .from = from_degrees };
    }
    lands(maker);
}

fn lands(maker: *Maker) void {
    maker.say(.lands);
    // it strikes from where it lies: the ticks before are its way there
    const from_tick = maker.strikes.?[0];
    maker.strikes = .{ from_tick, maker.tick() + Film.frame_ticks };
}

fn rests(maker: *Maker, count: usize) void {
    const ring = ([3]f32{ 0.8, 1.3, 1.5 })[maker.level];
    const begun = maker.n;
    maker.beat(blow(.thrust, 2), count, .{});
    for (maker.frames[begun..@min(maker.n, begun + 2)], 1..) |*frame, age| {
        frame.smear = .{ .kind = .wall, .from = -52, .age = @intCast(age) };
    }
    for (maker.frames[begun..maker.n], 0..) |*frame, k| {
        const way: f32 = if (k % 2 == 0) 1 else -1;
        frame.pose.bow = ring * way * std.math.pow(f32, 0.6, num(k));
    }
}

// out of the shoulder on its end before him
fn on_end(maker: *Maker) void {
    maker.pose.way = .over;
    maker.pose.upside = false;
    maker.say(.drags);
    maker.beat(blow(.cleave, 0), 4, .{
        .how = .into,
        .degrees = -146,
        .slide = 0,
        .at = .{ -3, 7 },
    });
    maker.beat(blow(.boulderhead_drop, 0), 3, .{
        .how = .out,
        .degrees = upright,
        .at = .{ 10, 0 },
    });
    maker.say(.stands);
}

// it stands on its end and cannot make up its mind
fn sways(maker: *Maker, count: usize) void {
    for (0..count) |k| {
        maker.pose.degrees = -93 + 4 * @sin(num(k + 1) * 0.8);
        maker.add(.{ .body = blow(.boulderhead_drop, 0), .pose = maker.pose });
    }
}

// the heavies' own fall, `on` px further from him
fn tree(maker: *Maker, on: f32) void {
    maker.say(.falls);
    const count = 5 + ([3]usize{ 0, 1, 3 })[maker.level];
    comes_down(maker, count, 0, blow(.thrust, 1));
    if (on == 0) return;
    for (maker.frames[maker.n - count .. maker.n], 1..) |*frame, k| {
        frame.pose.at[0] += on * num(k) / num(count);
    }
    maker.pose.at[0] += on;
}

// it bounces once and hums under his hand
fn rings(maker: *Maker) void {
    const lies = maker.lying();
    for (0..5) |k| {
        const at = num(k);
        maker.pose.at[1] = lies + 2.4 * @abs(@sin(at)) * std.math.pow(f32, 0.7, at);
        maker.pose.degrees = -2 * @sin(at) * std.math.pow(f32, 0.7, at);
        maker.add(.{
            .body = blow(.thrust, if (k < 4) 2 else 3),
            .pose = maker.pose,
            .smear = if (k < 2) .{ .kind = .wall, .from = -52, .age = @intCast(k + 1) } else null,
        });
    }
    maker.pose.at[1] = lies;
    maker.pose.degrees = 0;
    maker.chain = maker.tick();
    maker.cancel = maker.tick();
    taken_up(maker);
    shrugged(maker, 4);
    tips(maker);
}

// its end jumps off the ground, hangs, and slaps a second time
fn slapped(maker: *Maker) void {
    rests(maker, 2);
    for (0..11) |k| {
        const at = num(k);
        const share = @min(1, std.math.pow(f32, (at + 1) / 9, 0.8));
        maker.pose.bow = 0;
        maker.pose.degrees = -21 * @sin(std.math.pi * share);
        maker.pose.whip = if (k < 8) -2 * @cos(at * 0.5) else 0;
        if (k == 8) {
            maker.say(.slaps);
            maker.struck_again = maker.tick();
        }
        maker.add(.{ .body = blow(.thrust, if (k < 6) 1 else 2), .pose = maker.pose });
        if (k == 8) maker.struck();
    }
    maker.pose.degrees = 0;
    maker.pose.whip = 0;
    maker.chain = maker.tick();
    maker.cancel = maker.tick();
    taken_up(maker);
    shrugged(maker, 4);
    tips(maker);
}

// down to it, a first heave that fails, then up to the shoulder
fn taken_up(maker: *Maker) void {
    const lies = maker.lying();
    const bend = 2;
    const fail = ([3]usize{ 3, 3, 4 })[maker.level];
    const up = ([3]usize{ 2, 4, 4 })[maker.level];
    maker.pose.bow = 0;
    maker.pose.way = .over;
    maker.say(.under);
    const nearer = maker.pose.at[0] - 8;
    maker.beat(blow(.cleave, 1), bend, .{
        .how = .out,
        .at = .{ 8, lies },
        .ahead = nearer,
    });
    maker.say(.fails);
    const lifts = [5]f32{ 3, 5, 6, 5, 0 };
    for (0..fail) |k| {
        maker.pose.at[1] = lies + lifts[k + 5 - fail];
        maker.pose.degrees = tilted(maker);
        maker.pose.bow = if (k + 1 < fail) 1.5 else 0;
        maker.add(.{
            .body = blow(.cleave, @intCast(1 + k % 2)),
            .pose = maker.pose,
            .shakes = true,
        });
    }
    maker.say(.heaves);
    const bends = ([3]f32{ 1.6, 2.6, 3.2 })[maker.level];
    const begun = maker.pose.at;
    var gone: f32 = 0;
    for (0..up) |k| {
        const even = num(k + 1) / num(up);
        const share = even * even * even * 0.6 + even * 0.4;
        maker.pose.at = .{ begun[0] + (2 - begun[0]) * share, begun[1] + (14 - begun[1]) * share };
        maker.pose.degrees = tilted(maker);
        maker.pose.bow = bends * @sin(std.math.pi * @min(1, share * 0.8));
        maker.add(.{
            .body = if (k + 1 < up) blow(.cleave, if (k == 0) 1 else 3) else .{ .carries = 0 },
            .pose = maker.pose,
            .ahead = 3 * (share - gone),
        });
        gone = share;
    }
}

// lifted at its near end the other stays on the ground
fn tilted(maker: *const Maker) f32 {
    const high = (maker.pose.at[1] - maker.lying()) / (maker.long() * 0.96);
    return std.math.radiansToDegrees(std.math.asin(std.math.clamp(high, -0.9, 0.9)));
}

// hup, hup: it jumps back along his shoulder
fn shrugged(maker: *Maker, count: usize) void {
    const was = maker.pose;
    const long = maker.long();
    maker.pose.way = .over;
    maker.pose.rise = 0;
    for (0..count) |k| {
        const share = num(k + 1) / num(count);
        const hop = @abs(@sin(std.math.pi * 2 * share));
        const eased = share * share * (3 - 2 * share);
        maker.pose.slide = was.slide + (long * 0.56 - was.slide) * eased;
        maker.pose.at = .{
            was.at[0] + (2 - was.at[0]) * share,
            was.at[1] + (13 - was.at[1]) * share + 2 * hop,
        };
        maker.pose.degrees = was.degrees + (@min(was.degrees, 14) + 4 - was.degrees) * share;
        maker.pose.bow = was.bow + (1.5 - was.bow) * share;
        maker.pose.whip = 0;
        maker.add(.{
            .body = .{ .carries = @intCast(k % 6) },
            .pose = maker.pose,
            .ahead = 4 / num(count),
            .lift = 1.5 * hop,
        });
    }
}

// past its middle it tips over, its long end knocks on the ground behind him
fn tips(maker: *Maker) void {
    const long = maker.long();
    const begun = maker.pose.degrees;
    const shares = [3]f32{ 0.35, 1, 0.8 };
    for (shares, [3]f32{ 12, 9, 10 }, [3]f32{ 1.5, -1.5, 0.5 }, 0..) |share, up, bow, k| {
        if (k == 1) {
            maker.say(.knocks);
            maker.pose.turned = false;
        }
        maker.pose.degrees = begun + (leans - 7 - begun) * share;
        maker.pose.slide += (long * behind_him - maker.pose.slide) * 0.6;
        maker.pose.at[1] = up;
        maker.pose.bow = bow;
        maker.add(.{ .body = blow(.cleave, 3), .pose = maker.pose });
    }
}

// under its near end, up and along it hand over hand, till it stands on the far one
fn hoisted(maker: *Maker) void {
    const long = maker.long();
    maker.say(.hoists);
    maker.beat(blow(.cleave, 1), 2, .{ .how = .out, .at = .{ 9, maker.lying() }, .ahead = -1 });
    maker.beat(blow(.cleave, 2), 1, .{ .shakes = true });
    maker.pose.turned = false;
    maker.pose.upside = true;
    const from_him = maker.pose.at[0] + long;
    const count = 6 + ([3]usize{ 0, 0, 2 })[maker.level];
    var gone: f32 = 0;
    for (0..count) |k| {
        const even = num(k + 1) / num(count);
        const share = even * 0.6 + even * even * (3 - 2 * even) * 0.4;
        const way = from_him + (11 - from_him) * share;
        const high = 9 + 15 * @min(1, share * 1.5);
        maker.pose.at = .{ way, 1 };
        maker.pose.slide = 0;
        maker.pose.degrees = -180 + std.math.radiansToDegrees(std.math.atan2(high, way - 3));
        maker.add(.{
            .body = .{ .carries = @intCast(k % 6) },
            .pose = maker.pose,
            .ahead = (from_him - 11) * (share - gone),
        });
        gone = share;
    }
    maker.beat(blow(.shove_stab, 1), 2, .{
        .how = .out,
        .degrees = -96,
        .at = .{ 10, 0 },
        .ahead = 1,
    });
    maker.say(.stands);
}

// drawn back out of the trench, then flat round before him and up on his shoulder
fn sweeps(maker: *Maker) void {
    maker.say(.drags);
    maker.pose.way = .back;
    maker.beat(blow(.back, 0), 4, .{
        .degrees = 72,
        .at = .{ 5, 7 },
        .slide = hand_slide,
        .behind = false,
    });
    maker.say(.swings_back);
    swings(maker, .{ .to = -112, .arc = .back, .ahead = 5, .after = -14, .thick = 0.8 });
    maker.chain = maker.tick() + 2 * Film.frame_ticks;
    maker.cancel = maker.tick();
    leans_back(maker, 6);
}

// it lies on his shoulder: levelled, drawn back, and in with its nose first
fn rams(maker: *Maker) void {
    const long = maker.long();
    maker.say(.drags);
    maker.beat(blow(.thrust, 0), 4, .{
        .degrees = -4,
        .slide = long * 0.72,
        .at = .{ -2, 8 },
        .ahead = -2,
        .behind = false,
    });
    maker.say(.rams);
    maker.strike();
    maker.beat(blow(.thrust, 1), 3, .{
        .how = .out,
        .degrees = 2,
        .slide = long * 0.2,
        .at = .{ 4, 7 },
        .ahead = 22,
        .behind = false,
    });
    maker.struck();
    maker.beat(blow(.thrust, 2), 4, .{ .bow = 1.5, .behind = false });
    maker.chain = maker.tick();
    maker.cancel = maker.tick();
    maker.pose.turned = false;
    shrugged(maker, 4);
    tips(maker);
}

/// how he holds it up while the heavy is held: it sways after his steps
pub fn carried_upright(tick: u32) Film.Frame {
    const frame = tick / Film.frame_ticks;
    const share = @min(1, num(frame + 1) / 6);
    const at = num(frame) - 6;
    const swaying = if (frame > 6) quick.sin(at * 0.5) else 0;
    return .{
        .body = .{ .carries = 0 },
        .pose = .{
            .degrees = upright + (6 + 3.4 * swaying) * share,
            .at = .{ 10 - 8 * share, 19 * share },
            .slide = 0,
            .whip = if (frame > 6) 2.2 * quick.sin(at * 0.5 - 0.9) else 0,
            .turned = true,
        },
    };
}

test "each move comes out of the pose the one before it leaves, and he ends with it shouldered" {
    const t = std.testing;
    for (0..3) |gain| {
        const level: u2 = @intCast(gain);
        for (std.enums.values(Id)) |id| {
            const film = of(id, level);
            errdefer std.debug.print("{t} {d}: {d} ticks\n", .{ id, gain, film.ticks() });
            try t.expect(film.from + film.strikes <= film.ticks());
            try t.expect(film.chain <= film.ticks() and film.cancel <= film.ticks());
            try t.expect(film.moments.len > 0);
            // no frame leaps: a quarter turn a frame at most, but in a blow
            for (film.frames[0 .. film.frames.len - 1], film.frames[1..]) |one, next| {
                if (one.smear != null or next.smear != null) continue;
                if (one.pose.turned != next.pose.turned) continue;
                try t.expect(@abs(one.pose.degrees - next.pose.degrees) < 60);
            }
            const last = film.frames[film.frames.len - 1].pose;
            const rest = shouldered(level);
            const off = @mod(last.degrees - rest.degrees + 90, 180) - 90;
            try t.expect(@abs(off) < 12);
        }
    }
}
