//! where the blade is: out of the last move, through this one and home, never under his soles

const std = @import("std");
const trig = @import("engine:trig.zig");
const Saber = @import("../../../../system/weapon/Saber.zig");
const fight_form_cyborg_saber = @import("../../../../fight/form/cyborg/saber.zig");
const beam_blade = @import("../../../../art/form/cyborg/saber/beam_blade.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const at_rest = @import("../at_rest.zig");
const SaberFist = @import("Fist.zig");
const swings = @import("swings.zig");

/// as the pen of his facing draws it
pub const Blade = struct {
    hand: [2]f64,
    deg: f64,
    // px from his fist to where the light bites
    reach: f64,
    grown: f64,
    load: ?f64 = null,
    ahead: f64 = 0,
    // px its point is before him on the grass as it sweeps past his legs, 0: it lies along his way
    nearer: f64 = 0,
};

/// ticks it takes over from the move before, and to his shoulder at the end
const joins = 8;
const homes = 8;
/// what the blade in his hand at rest is long by the measure of a bite's
const rest_reach = 18.5;

pub fn of(fist: SaberFist, hand: [2]f64) Blade {
    const now = fist.saber.moment(&fist.game.player);
    const plan = swings.of(now);
    const turn = turned(fist.saber.before, now);
    return grounded(.{
        .hand = hand,
        .deg = turn.deg,
        .reach = turn.reach,
        .grown = @max(1, turn.reach / SaberFist.reaches[now.gain]),
        .load = plan.load,
        .ahead = plan.ahead,
    }, now.gain, SaberFist.floor(now.dir, fist.feet[1]));
}

const Turn = struct { deg: f64, reach: f64 };

// `share` of the way from one to the other as both move on; the short way round is the one that
// was short at `between`, from there to there
fn mixed(from: Turn, to: Turn, between: [2]f64, share: f64) Turn {
    const whole = between[1] - between[0];
    const short = whole - 360 * @round(whole / 360);
    const off = short + (to.deg - between[1]) - (from.deg - between[0]);
    return .{
        // on the round of what it goes to
        .deg = to.deg - off * (1 - share),
        .reach = from.reach + (to.reach - from.reach) * share,
    };
}

/// the blade on the screen in a moment of a cut, `before`: as the move before it ended
fn turned(before: ?Saber.Moment, now: Saber.Moment) Turn {
    const plan = planned(now);
    if (now.ticks >= joins or strikes_at_once(now)) return plan;
    const last = if (before) |one| if (one.dir == now.dir) one else null else null;
    const from = if (last) |one| planned(one) else rest_of(now);
    var joined = now;
    joined.ticks = joins;
    const share = swings.smooth(@as(f64, @floatFromInt(now.ticks + 1)) / (joins + 1));
    return mixed(from, plan, .{ from.deg, wanted(joined).deg }, share);
}

fn rest_of(now: Saber.Moment) Turn {
    return .{ .deg = at_rest.saber_deg(now.dir), .reach = rest_reach };
}

fn wanted(now: Saber.Moment) Turn {
    const plan = swings.of(now);
    return .{
        .deg = SaberFist.turned(now.dir, plan.deg),
        .reach = SaberFist.reaches[now.gain] * plan.grown,
    };
}

fn planned(now: Saber.Moment) Turn {
    const own = wanted(now);
    if (is_held(now) or now.ticks + homes < now.total) return own;
    var leaves = now;
    leaves.ticks = now.total - homes;
    const since: f64 = @floatFromInt(now.ticks - leaves.ticks);
    const rest = rest_of(now);
    return mixed(own, rest, .{ wanted(leaves).deg, rest.deg }, swings.smooth((since + 1) / homes));
}

fn is_held(now: Saber.Moment) bool {
    return switch (now.move) {
        fight_form_cyborg_saber.saws,
        fight_form_cyborg_saber.sinks,
        fight_form_cyborg_saber.crouches,
        fight_form_cyborg_saber.coils,
        fight_form_cyborg_saber.twists,
        fight_form_cyborg_saber.rolls,
        => true,
        else => false,
    };
}

// it goes on out of a cut that is not over: down with him, round after the boot
fn strikes_at_once(now: Saber.Moment) bool {
    return now.move == fight_form_cyborg_saber.splits or
        now.move == fight_form_cyborg_saber.turns or
        now.move == fight_form_cyborg_saber.hammers;
}

/// px it takes under the middle of the point as it lies
const tip_under = 2;
/// from there on it points at the viewer: over the grass before him, so much of its length
const lies = 0.9;
const nearer_share = 0.3;

/// where it would go into the ground it runs along it: the point slides over the grass
pub fn grounded(blade: Blade, level: usize, floor: f64) Blade {
    var out = blade;
    const way = cyborg_ink.polar(.{ 0, 0 }, blade.deg, 1);
    const under = beam_blade.half_of(level, blade.grown) + 1;
    out.hand[1] = @min(blade.hand[1], @floor(floor - under));
    const nearer = nearer_of(way[0], blade.reach);
    const room = floor - tip_under + nearer - out.hand[1];
    const down = way[1] * blade.reach;
    if (down <= room) return out;
    // the more it points at the viewer the shorter it is seen
    const across = way[0] * blade.reach;
    out.deg = near(blade.deg, std.math.radiansToDegrees(trig.atan2(room, across)));
    out.reach = trig.hypot(across, room);
    out.nearer = nearer;
    return out;
}

// `across`: the cosine of its way
fn nearer_of(across: f64, reach: f64) f64 {
    return nearer_share * reach * swings.smooth(1 - @abs(across) / lies);
}

// the same angle, the round of it that is next to `to`
fn near(to: f64, deg: f64) f64 {
    return deg + 360 * @round((to - deg) / 360);
}
