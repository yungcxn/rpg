//! the way the blade wants to go in each move, as in the strips: 0 ahead, -90 up

const std = @import("std");
const trig = @import("engine:trig.zig");
const combat = @import("../../../../fight/combat.zig");
const Saber = @import("../../../../system/weapon/Saber.zig");
const fight_form_cyborg_saber = @import("../../../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../../../art/form/cyborg/saber/bite_ticks.zig");

pub const Stand = struct {
    deg: f64,
    grown: f64 = 1,
    // 0 to 1: he draws the last bite
    load: ?f64 = null,
    // the dash: the point runs ahead of the blade, a share of its most
    ahead: f64 = 0,
};

/// where a cut's light begins
pub fn starts(move: combat.Move) f64 {
    if (move == .light2) return 166;
    if (move == .light1) return -140;
    if (move == fight_form_cyborg_saber.cleaves) return -190;
    if (move == fight_form_cyborg_saber.rises) return 100;
    if (move == fight_form_cyborg_saber.hammers) return -130;
    if (move == fight_form_cyborg_saber.splits) return -170;
    return -144;
}

/// where it begins before its first bite: still behind him it is not seen
pub fn sets_out(move: combat.Move) f64 {
    if (move == .light2) return 104;
    if (move == fight_form_cyborg_saber.rises) return 150;
    return starts(move);
}

/// a cut that comes up from under him: its light lies flat on the grass before his feet
pub fn from_below(move: combat.Move) bool {
    return move == .light2 or move == fight_form_cyborg_saber.rises;
}

const Way = struct {
    // where it is drawn back to, where it bites first and deepest, where the last one lets it go
    back: f64,
    first: f64,
    deep: f64,
    out: f64,
    // it sinks or rises on so far as he comes to a stand
    settles: f64,
};
const chops: Way = .{ .back = -140, .first = -27, .deep = -8, .out = 12, .settles = -5 };
const backs: Way = .{ .back = 166, .first = 8, .deep = -28, .out = -96, .settles = -8 };
const settle_ticks = 12;

pub fn of(at: Saber.Moment) Stand {
    const move = at.move;
    const ticks = float(at.ticks);
    if (move == .light1) return light(chops, bite_ticks.chop[at.gain], at.nth, ticks);
    if (move == .light2) return light(backs, bite_ticks.chop[at.gain], at.nth, ticks);
    if (move == .light3 or move == .riposte) {
        return lance(bite_ticks.lance[at.gain], at.nth, ticks);
    }
    if (move == fight_form_cyborg_saber.saws) return saws(ticks);
    if (move == fight_form_cyborg_saber.tears) return tears(at.nth, ticks);
    if (move == fight_form_cyborg_saber.sinks) return .{
        .deg = glide(ticks, 0, 22, -204, -196),
        .grown = grown(at, 1.1),
    };
    if (move == fight_form_cyborg_saber.crouches) return .{
        .deg = -188,
        .grown = grown(at, 1.05),
    };
    if (move == fight_form_cyborg_saber.cleaves) return cleave(at, ticks);
    if (move == fight_form_cyborg_saber.rises) return rise(at, ticks);
    // torn out of the ground: nail.zig has it before
    if (move == fight_form_cyborg_saber.falls) return .{ .deg = 4 };
    if (move == fight_form_cyborg_saber.hammers) return hammer(grown(at, 1.1), ticks);
    if (move == fight_form_cyborg_saber.winds) return .{ .deg = glide(ticks, 0, 10, -172, -62) };
    if (move == fight_form_cyborg_saber.coils) return .{
        .deg = glide(ticks, 0, 22, -172, -166),
        .grown = 1 + 0.1 * float(at.notch),
    };
    if (move == fight_form_cyborg_saber.splits) return .{
        .deg = glide(ticks, 2, 8, buried, rested),
        .grown = bite_ticks.chop_grown(at.gain, at.notch),
    };
    if (move == fight_form_cyborg_saber.twists) return .{
        .deg = glide(ticks, 0, 22, -186, -192),
        .grown = grown(at, 1.1),
    };
    if (move == fight_form_cyborg_saber.hews) return hew(at, ticks);
    if (move == fight_form_cyborg_saber.turns) return .{
        .deg = glide(ticks, 8, 8, 0, 12),
        .grown = grown(at, 1.35),
    };
    return .{ .deg = -140 };
}

fn saws(ticks: f64) Stand {
    const beat = ticks / float(bite_ticks.saw_beat);
    // to and fro in the cut, a bite a beat
    const strokes = 2.5 * trig.cos(beat * 2 * std.math.pi);
    return .{ .deg = glide(ticks, 0, 3 * bite_ticks.saw_beat, -36, -20) + strokes };
}

fn tears(nth: usize, ticks: f64) Stand {
    if (nth > 0) return .{ .deg = settled(chops, ticks - bite_ticks.tear) };
    return .{
        .deg = strikes(ticks, bite_ticks.tear, -30, chops.out) orelse
            glide(ticks, 0, bite_ticks.tear - bite_ticks.swings, -18, -30),
        .load = ticks / bite_ticks.tear,
    };
}

/// degrees the blade stands in the foe by its bites
const through = [5]f64{ 3, 2, 0, -1, -1 };
const hew_back = 170;

fn hew(at: Saber.Moment, ticks: f64) Stand {
    const own = bite_ticks.hew.of(at.gain, at.notch);
    const long = grown(at, 1.35);
    if (at.nth == 0) {
        if (!at.waits) if (strikes(ticks, float(own[0]), hew_back, through[0])) |deg| {
            return .{ .deg = deg, .grown = long };
        };
        return .{
            .deg = glide(ticks, 0, 12, hew_back + 4, hew_back),
            .grown = if (at.notch == 0) 1.1 else long,
        };
    }
    const since = ticks - bite_ticks.hew.slot;
    const k: usize = @min(3, at.nth - 1);
    if (at.nth < own.len) return .{
        .deg = between(ticks, own, at.nth, through[k], through[k + 1]),
        .grown = long,
    };
    // through nobody it goes on round, off the boot it is torn back over his shoulder
    if (at.fed == 0) return .{ .deg = glide(since, 0, settle_ticks, -4, -12), .grown = long };
    return .{ .deg = glide(since, 2, settle_ticks, -140, -114), .grown = long };
}

fn hammer(long: f64, ticks: f64) Stand {
    if (ticks < bite_ticks.slam) {
        return .{ .deg = bite_ticks.heave[@intFromFloat(ticks)], .grown = long };
    }
    return .{ .deg = glide(ticks, bite_ticks.slam + 6, settle_ticks, 10, 6), .grown = long };
}

fn light(way: Way, own: []const u16, nth: usize, ticks: f64) Stand {
    const last = float(own[own.len - 1]);
    if (nth == 0) return .{
        .deg = strikes(ticks, float(own[0]), way.back, way.first) orelse way.back,
    };
    if (nth >= own.len) return .{ .deg = settled(way, ticks - last) };
    const small = own.len - 1;
    // the last one is drawn already as it lets go
    const drawn = way.deep + (way.out - way.deep) * 0.2;
    const next = if (nth == small) drawn else bitten(way, nth + 1, small);
    return .{
        .deg = between(ticks, own, nth, bitten(way, nth, small), next),
        .load = if (nth == small) load(ticks, last, last - float(own[nth - 1])) else null,
    };
}

// where bite `nth` of `small` stands in the body
fn bitten(way: Way, nth: usize, small: usize) f64 {
    if (small <= 1) return way.first;
    return way.first + (way.deep - way.first) * float(nth - 1) / float(small - 1);
}

fn settled(way: Way, since: f64) f64 {
    return glide(since, 0, settle_ticks, way.out, way.out + way.settles);
}

/// the blade on its way to its first bite, faster and faster; null: not yet
fn strikes(ticks: f64, first: f64, back: f64, to: f64) ?f64 {
    const left = first - ticks;
    if (left > bite_ticks.swings) return null;
    const share: f64 = if (left > 1) 0.28 else 0.66;
    return back + (to - back) * share;
}

// from bite `nth` of a cut to the one after it
fn between(ticks: f64, own: []const u16, nth: usize, from: f64, to: f64) f64 {
    const since = float(own[nth - 1]);
    return glide(ticks, since, float(own[nth]) - since, from, to);
}

// the last ticks before the bite that lets go
fn load(ticks: f64, last: f64, gap: f64) ?f64 {
    const drawn = @min(7, gap - 3);
    if (ticks < last - drawn) return null;
    return (ticks - last + drawn + 1) / drawn;
}

fn lance(own: []const u16, nth: usize, ticks: f64) Stand {
    const first = float(own[0]);
    const last = float(own[own.len - 1]);
    const dashes = ticks - first + bite_ticks.dash;
    const small = own.len - 1;
    return .{
        .deg = 0,
        .ahead = if (dashes < 0) 0 else 1 - smooth(dashes / 8),
        .load = if (nth == small) load(ticks, last, last - float(own[nth - 1])) else null,
    };
}

const entry: f64 = -40;
const buried: f64 = 24;
const rested: f64 = 7;

fn cleave(at: Saber.Moment, ticks: f64) Stand {
    const own = bite_ticks.cleave.of(at.gain, at.notch);
    const long = grown(at, 1.25);
    if (at.nth == 0) {
        if (!at.waits) if (strikes(ticks, float(own[0]), -206, entry)) |deg| {
            return .{ .deg = deg, .grown = long };
        };
        const share = if (at.notch == 0) 1 else long;
        return .{ .deg = glide(ticks, 6, 8, -196, -206), .grown = share };
    }
    const teeth = float(own.len - 1);
    const deeper = (buried - 14 - entry) / teeth;
    if (at.nth < own.len) {
        const now = entry + deeper * float(at.nth - 1);
        return .{ .deg = between(ticks, own, at.nth, now, now + deeper), .grown = long };
    }
    const since = ticks - bite_ticks.cleave.slot;
    return .{ .deg = glide(since, 3, 12, buried, rested), .grown = long };
}

fn rise(at: Saber.Moment, ticks: f64) Stand {
    const long = grown(at, 1.1);
    const own = bite_ticks.rise.of(at.gain, at.notch);
    const lifts = &bite_ticks.rise_turns[@min(1, at.gain)];
    if (at.nth == 0) {
        if (!at.waits) if (strikes(ticks, float(own[0]), 172, lifts[0])) |deg| {
            return .{ .deg = deg, .grown = long };
        };
        return .{ .deg = -188, .grown = if (at.notch == 0) 1.05 else long };
    }
    if (at.nth < own.len) return .{
        .deg = between(ticks, own, at.nth, lifts[at.nth - 1], if (at.nth < lifts.len)
            lifts[at.nth]
        else
            lifts[lifts.len - 1] - 4),
        .grown = long,
    };
    const since = ticks - bite_ticks.rise.slot;
    return .{
        .deg = glide(since, 0, settle_ticks, bite_ticks.rise_out, bite_ticks.rise_out - 10),
        .grown = long,
    };
}

fn grown(at: Saber.Moment, tap: f32) f64 {
    return bite_ticks.grown(at.gain, tap, at.notch);
}

/// from one to the other over so many ticks, soft at both ends
pub fn glide(ticks: f64, from: f64, over: f64, a: f64, b: f64) f64 {
    return a + (b - a) * smooth((ticks - from) / over);
}

pub fn smooth(share: f64) f64 {
    const u = std.math.clamp(share, 0, 1);
    return u * u * (3 - 2 * u);
}

fn float(n: anytype) f64 {
    return @floatFromInt(n);
}
