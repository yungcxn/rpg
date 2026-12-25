//! what the umbrella in his hand looks like this tick: how open, how taut, which way it points

look: cloth.Look,
/// frames since the cloth snapped taut, null: it is not
taut: ?usize = null,
/// a needle of light leaves it
needle: ?Needle = null,
/// frames since the drops began to melt into its tip
melts: ?usize = null,

const InHand = @This();

const std = @import("std");
const Player = @import("../../../../Player.zig");
const Umbrella = @import("../../../../system/weapon/Umbrella.zig");
const fight_form_cyborg_umbrella = @import("../../../../fight/form/cyborg/umbrella.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const cloth = @import("../../../../art/form/cyborg/umbrella/cloth.zig");
const great = @import("../../../../art/form/cyborg/umbrella/great.zig");
const leavings = @import("leavings.zig");
const float = cyborg_ink.float;

const Volley = fight_form_cyborg_umbrella.Volley;
const Needle = struct { age: usize, size: f64 };

// ticks a frame of the drawings lasts
const frame_ticks = 2;
// how big each stab's needle is, by level
const needles = [3][4]f64{ .{ 1, 1, 1, 1.15 }, .{ 1, 1.3, 1, 1.4 }, .{ 1, 1.4, 1, 1.6 } };
// the angles of the strips: at rest, drawn back, held out open, raised after the last blow
const rests = 14;
const drawn_back = -6;
const raised = -50;
const swing = 12.5;
// a slow turn while it stands open, two whole panels more in a twirl
const idle_frames = 210;
const twirl_turn = 4 * std.math.pi / 5.0;
const twirl_frames = 11;
// the frames of a twirl its rim burns
const saw_frames = [2]f64{ 2, 8 };

pub fn of(state: *const Umbrella, player: *const Player, tick: u32) InHand {
    const ticks = player.mode_ticks;
    const move = player.move;
    var held: InHand = .{ .look = .{
        .at = undefined,
        .aim = 0,
        .level = @as(usize, player.gain) + 1,
        .drops = state.drops,
    } };
    if (Umbrella.stab_of(move)) |which| {
        held.stabs(player, which);
    } else if (move == fight_form_cyborg_umbrella.opens or
        (move == fight_form_cyborg_umbrella.shoots and !state.shut))
    {
        held.stands_open(state, tick);
    } else {
        const shuts = @min(1, float(ticks / frame_ticks + 1) / 3);
        held.look.open = 1 - shuts;
        held.look.turn = idles(tick);
        held.look.aim = drawn_back * (1 - shuts);
        if (move == fight_form_cyborg_umbrella.great) {
            const out = fight_form_cyborg_umbrella.great_out;
            const melting = great.melts_frames * frame_ticks;
            held.melts = frames_since(ticks, out - @min(out, melting - frame_ticks));
            if (frames_since(ticks, out)) |age| {
                held.melts = null;
                held.needle = .{ .age = age, .size = 1 };
            }
        }
        const done: u32 = if (move == fight_form_cyborg_umbrella.great) 44 else Volley.done + 8;
        held.look.aim = lifted(held.look.aim, ticks, done);
    }
    return held;
}

fn frames_since(ticks: u32, from: u32) ?usize {
    return if (ticks < from) null else (ticks - from) / frame_ticks;
}

// from `from` on it goes up to his shoulder
fn lifted(aim: f64, ticks: u32, from: u32) f64 {
    return @max(raised, aim - swing * float(ticks -| from));
}

fn stabs(held: *InHand, player: *const Player, which: usize) void {
    const ticks = player.mode_ticks;
    const windup = player.spec().windup;
    if (ticks < windup) {
        const from: f64 = if (which == 0) rests else 0;
        held.look.aim = @max(drawn_back, from - 5 * float(ticks));
        return;
    }
    const age = (ticks - windup) / frame_ticks;
    held.needle = .{ .age = age, .size = needles[player.gain][which] };
    if (which == 3) held.look.aim = lifted(0, ticks, windup + 18);
}

fn stands_open(held: *InHand, state: *const Umbrella, tick: u32) void {
    const age = float((tick -| state.snapped) / frame_ticks);
    const look = &held.look;
    look.aim = drawn_back;
    look.open = 1;
    if (!state.twirled) {
        // out in two frames, a little too far, back
        look.open = @min(1, (age + 1) / 2) + if (age == 3) @as(f64, 0.14) else 0;
    } else {
        look.saw = age >= saw_frames[0] and age < saw_frames[1];
    }
    const twirled = if (state.twirled) turned(@min(1, (age + 1) / twirl_frames)) else 0;
    look.turn = idles(tick) + twirled * twirl_turn;
    if (state.taut > 0) {
        look.mood = .taut;
        look.full = 0.5;
        held.taut = @intFromFloat(age);
    } else look.mood = .slack;
    look.dent = leavings.dent(state, tick);
}

// a whole round in `idle_frames`, then the same again
fn idles(tick: u32) f64 {
    return float(tick / frame_ticks % idle_frames) * std.math.tau / idle_frames;
}

// slow, fast, slow
fn turned(u: f64) f64 {
    return u * u * (3 - 2 * u);
}

test "umbrella: a twirl ends where the slow turn goes on, its panels as they lay" {
    const panel = 2 * std.math.pi / 5.0;
    try std.testing.expectApproxEqAbs(0, cyborg_ink.wrap(twirl_turn / panel + 0.5, 1) - 0.5, 1e-9);
    try std.testing.expectEqual(1, turned(1));
}
