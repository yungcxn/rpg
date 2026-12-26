//! how the blade stands in his fist each tick of a move, as in the strips: 0 ahead, -90 up

const std = @import("std");
const combat = @import("../../../../fight/combat.zig");
const Player = @import("../../../../Player.zig");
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

const at_rest: f64 = -120;

const Way = struct { first: f64, deep: f64, out: f64, eases: f64 };
const chops: Way = .{ .first = -27, .deep = -8, .out = 12, .eases = -5 };
const backs: Way = .{ .first = 8, .deep = -28, .out = -96, .eases = 5 };
/// the share of a whole swing done in the frame before it bites
const half_way = 0.55;

pub fn of(saber: *const Saber, player: *const Player) Stand {
    const gain = player.gain;
    const ticks = float(player.mode_ticks);
    const nth: usize = saber.nth;
    const move = player.move;
    if (move == .light1) return light(chops, bite_ticks.chop[gain], nth, ticks, -140);
    if (move == .light2) return light(backs, bite_ticks.chop[gain], nth, ticks, 166);
    if (move == .light3 or move == .riposte) return lance(bite_ticks.lance[gain], nth, ticks);
    if (move == fight_form_cyborg_saber.saws) return .{
        .deg = -36 + 18 * @min(1, float(nth -| 1) / 3) - @as(f64, if (ticks < 4) 0 else 5),
    };
    if (move == fight_form_cyborg_saber.tears) {
        if (nth == 0) return .{ .deg = -18, .load = ticks / bite_ticks.tear };
        return .{ .deg = ramp(ticks, bite_ticks.tear + 8, 12, chops.out, -100) };
    }
    const held = Saber.notch_now(player);
    if (move == fight_form_cyborg_saber.sinks) return .{
        .deg = ramp(ticks, 0, 22, -204, -196),
        .grown = grown(gain, 1.1, held),
    };
    if (move == fight_form_cyborg_saber.crouches) return .{
        .deg = -188,
        .grown = grown(gain, 1.05, held),
    };
    if (move == fight_form_cyborg_saber.cleaves) return cleave(saber, gain, nth, ticks);
    if (move == fight_form_cyborg_saber.rises) return rise(saber, gain, nth, ticks);
    if (move == fight_form_cyborg_saber.falls) return fall(ticks);
    if (move == fight_form_cyborg_saber.hammers) {
        return hammer(grown(gain, 1.1, saber.notch), ticks);
    }
    if (move == fight_form_cyborg_saber.winds) return .{ .deg = ramp(ticks, 0, 10, -172, -62) };
    if (move == fight_form_cyborg_saber.coils) return .{
        .deg = ramp(ticks, 0, 22, -172, -166),
        .grown = 1 + 0.1 * float(held),
    };
    if (move == fight_form_cyborg_saber.splits) return split(gain, saber.notch, ticks);
    if (move == fight_form_cyborg_saber.twists) return .{
        .deg = ramp(ticks, 0, 22, -186, -192),
        .grown = grown(gain, 1.1, held),
    };
    if (move == fight_form_cyborg_saber.hews) return hew(saber, gain, nth, ticks);
    if (move == fight_form_cyborg_saber.turns) return .{
        .deg = ramp(ticks, 26, 10, ramp(ticks, 12, 4, 0, 12), at_rest),
        .grown = ramp(ticks, 14, 14, grown(gain, 1.35, saber.notch), 1),
    };
    return .{ .deg = at_rest };
}

fn split(gain: usize, notch: u2, ticks: f64) Stand {
    const long = bite_ticks.chop_grown(gain, notch);
    return .{
        .deg = if (ticks < 4) buried else ramp(ticks, 24, 10, rested, -100),
        .grown = ramp(ticks, 18, 10, long, 1),
    };
}

/// degrees the blade stands in the foe by its bites
const through = [4]f64{ 3, 2, 0, -1 };

fn hew(saber: *const Saber, gain: usize, nth: usize, ticks: f64) Stand {
    const own = bite_ticks.hew.of(gain, saber.notch);
    const long = grown(gain, 1.35, saber.notch);
    if (nth == 0) {
        if (!saber.waits and ticks >= float(own[0]) - bite_ticks.swings) {
            return .{ .deg = 24, .grown = long };
        }
        return .{
            .deg = ramp(ticks, 0, 12, -186, -190),
            .grown = if (saber.notch == 0) 1.1 else long,
        };
    }
    const since = ticks - bite_ticks.hew.slot;
    if (nth < own.len) return .{
        .deg = through[@min(3, nth - 1)],
        .grown = long,
    };
    // through nobody it goes on round, off the boot it is torn back over his shoulder
    if (saber.fed == 0) return .{
        .deg = ramp(since, 24, 12, -10, -100),
        .grown = ramp(since, 22, 10, long, 1),
    };
    return .{
        .deg = if (since < 5) -140 else ramp(since, 18, 12, -112, -100),
        .grown = ramp(since, 14, 12, long, 1),
    };
}

fn hammer(long: f64, ticks: f64) Stand {
    if (ticks >= bite_ticks.slam) return .{ .deg = 10, .grown = long };
    return .{ .deg = bite_ticks.heave[@intFromFloat(ticks)], .grown = long };
}

fn light(way: Way, own: []const u16, nth: usize, ticks: f64, back: f64) Stand {
    const last = float(own[own.len - 1]);
    if (nth == 0) {
        const first = float(own[0]);
        if (ticks >= first - bite_ticks.swings) return .{
            .deg = back + (way.first - back) * half_way,
        };
        const drawn = if (back < 0) at_rest else 100;
        if (ticks < 4) return .{ .deg = drawn };
        return .{ .deg = ramp(ticks, 4, first - bite_ticks.swings - 4, drawn, back) };
    }
    if (nth >= own.len) return .{ .deg = ramp(ticks, last + 14, 10, way.out, if (back < 0)
        at_rest
    else
        way.out - 24) };
    const small = own.len - 1;
    const deep = if (small > 1) float(nth - 1) / float(small - 1) else 0;
    const angle = way.first + (way.deep - way.first) * deep;
    const since = ticks - float(own[nth - 1]);
    return .{
        .deg = angle + @as(f64, if (since > 1) way.eases else 0),
        .load = if (nth == small) load(ticks, last, last - float(own[nth - 1])) else null,
    };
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
    if (ticks < first - bite_ticks.dash) return .{
        .deg = ramp(ticks, 0, first - bite_ticks.dash, at_rest, 0),
    };
    if (nth >= own.len and ticks > last + 14) return .{
        .deg = ramp(ticks, last + 14, 8, 0, at_rest),
    };
    const dashed: usize = @intFromFloat((ticks - first + bite_ticks.dash) / 2);
    const small = own.len - 1;
    return .{
        .deg = 0,
        .ahead = ([5]f64{ 1, 0.7, 0.4, 0.2, 0 })[@min(4, dashed)],
        .load = if (nth == small) load(ticks, last, last - float(own[nth - 1])) else null,
    };
}

const entry: f64 = -40;
const buried: f64 = 24;
const rested: f64 = 7;

fn cleave(saber: *const Saber, gain: usize, nth: usize, ticks: f64) Stand {
    const own = bite_ticks.cleave.of(gain, saber.notch);
    const long = grown(gain, 1.25, saber.notch);
    const first = float(own[0]);
    if (nth == 0) {
        if (!saber.waits and ticks >= first - bite_ticks.swings) {
            return .{ .deg = -116, .grown = long };
        }
        const share = if (saber.notch == 0) 1 else long;
        return .{ .deg = ramp(ticks, 6, 8, -196, -206), .grown = share };
    }
    const teeth = own.len - 1;
    if (nth <= teeth) return .{
        .deg = entry + (buried - 14 - entry) * float(nth - 1) / float(teeth),
        .grown = long,
    };
    const since = ticks - bite_ticks.cleave.slot;
    if (since < 18) return .{ .deg = if (since < 4) buried else rested, .grown = long };
    return .{
        .deg = ramp(since, 26, 10, rested - 4, -100),
        .grown = ramp(since, 18, 10, long, 1),
    };
}

fn rise(saber: *const Saber, gain: usize, nth: usize, ticks: f64) Stand {
    const long = grown(gain, 1.1, saber.notch);
    const own = bite_ticks.rise.of(gain, saber.notch);
    if (nth == 0) return .{
        .deg = if (!saber.waits and ticks >= float(own[0]) - bite_ticks.swings) 100 else -188,
        .grown = if (saber.notch == 0) 1.05 else long,
    };
    if (nth < own.len) return .{
        .deg = bite_ticks.rise_turns[@min(1, gain)][@min(3, nth - 1)],
        .grown = long,
    };
    const since = ticks - bite_ticks.rise.slot;
    return .{
        .deg = ramp(since, 16, 12, bite_ticks.rise_out, at_rest),
        .grown = ramp(since, 10, 10, long, 1),
    };
}

// torn out of the ground: nail.zig has it before
fn fall(ticks: f64) Stand {
    return .{ .deg = ramp(ticks, bite_ticks.Fall.torn, 10, 4, at_rest) };
}

fn grown(gain: usize, tap: f32, notch: u2) f64 {
    return bite_ticks.grown(gain, tap, notch);
}

// from one to the other over so many ticks
fn ramp(ticks: f64, from: f64, over: f64, a: f64, b: f64) f64 {
    return a + (b - a) * std.math.clamp((ticks - from) / over, 0, 1);
}

fn float(n: anytype) f64 {
    return @floatFromInt(n);
}
