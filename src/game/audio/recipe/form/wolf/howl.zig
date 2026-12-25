//! the werewolf's howl as those it strikes hear it: one slam, then deaf ears, a ring, their heart

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Gorge = @import("engine:audio/made/Gorge.zig");
const Cue = @import("Cue.zig");
const Track = @import("Track.zig");
const grist = @import("grist.zig");
const words = @import("words.zig");

const Gpa = Track.Gpa;
const Samples = Track.Samples;

const rows = [_]words.Row{
    .{ .label = "swing", .say = set(swing), .number = 1, .seconds = &.{ 0.12, 0.12, 0.12 } },
    .{ .label = "snaps", .say = set(snaps), .number = 1, .seconds = &.{ 0.11, 0.11, 0.11 } },
    .{ .label = "rakes", .say = set(rakes), .number = 1, .seconds = &.{ 0.21, 0.21, 0.22 } },
    .{ .label = "tosses", .say = set(tosses), .number = 1, .seconds = &.{ 0.39, 0.38, 0.39 } },
    .{ .label = "breathes1", .say = set(breathes), .number = 1, .seconds = &.{ 0.41, 0.41, 0.41 } },
    .{ .label = "breathes2", .say = set(breathes), .number = 2, .seconds = &.{ 0.46, 0.46, 0.46 } },
    .{ .label = "breathes3", .say = set(breathes), .number = 3, .seconds = &.{ 0.51, 0.51, 0.51 } },
    .{ .label = "growls1", .say = set(growls), .number = 1, .seconds = &.{ 0.51, 0.51, 0.51 } },
    .{ .label = "growls2", .say = set(growls), .number = 2, .seconds = &.{ 0.51, 0.51, 0.51 } },
    .{ .label = "growls3", .say = set(growls), .number = 3, .seconds = &.{ 0.50, 0.47, 0.46 } },
    .{ .label = "hushes", .say = set(hushes), .number = 1, .seconds = &.{ 0.17, 0.17, 0.17 } },
    .{ .label = "rears", .say = set(rears), .number = 1, .seconds = &.{ 0.30, 0.30, 0.30 } },
    .{ .label = "howls1", .say = set(howls), .number = 1, .seconds = &.{ 1.18, 1.15, 1.13 } },
    .{ .label = "howls2", .say = set(howls), .number = 2, .seconds = &.{ 1.57, 1.42, 1.40 } },
    .{ .label = "howls3", .say = set(howls), .number = 3, .seconds = &.{ 1.80, 1.65, 1.71 } },
    .{ .label = "leaps", .say = set(leaps), .number = 1, .seconds = &.{ 0.86, 0.71, 0.71 } },
    .{ .label = "wails1", .say = set(wails), .number = 1, .seconds = &.{ 0.78, 0.77, 0.83 } },
    .{ .label = "wails2", .say = set(wails), .number = 2, .seconds = &.{ 0.79, 0.80, 0.83 } },
    .{ .label = "wails3", .say = set(wails), .number = 3, .seconds = &.{ 0.79, 0.78, 0.83 } },
    .{ .label = "barks", .say = set(barks), .number = 1, .seconds = &.{ 0.43, 0.43, 0.43 } },
};
pub const sounds = words.sounds("howl", &rows);

// the slams fill all there is: as loud as his other weapons they stand 3 dB under it
fn set(comptime say: @FieldType(words.Row, "say")) @FieldType(words.Row, "say") {
    return struct {
        fn run(track: *Track, now: Cue) Track.Error!void {
            try say(track, now);
            for (track.out) |*sample| sample.* *= 0.7;
        }
    }.run;
}

fn num(whole: usize) f32 {
    return @floatFromInt(whole);
}

fn beast(gpa: Gpa, now: Cue, seed: usize, long: f32) !Samples {
    const hz = now.of(.{ 310, 240, 175 });
    const one: Gorge = .{
        .seconds = long,
        .length = now.of(.{ 0.28, 0.38, 0.52 }),
        .seed = seed,
        .hz = &.{ .{ 0, hz * 1.3 }, .{ long * 0.4, hz }, .{ long, hz * 0.6 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.01, 1 }, .{ long * 0.7, 0.9 }, .{ long, 0 } },
        .lungs = &.{.{ 0, 4 }},
        .chest = 0.03,
        .even = &.{.{ 0, 0.55 }},
        .wild = &.{.{ 0, 0.26 }},
        .slap = &.{.{ 0, 0.8 }},
        .slap_hz = &.{ .{ 0, 58 }, .{ long, 36 } },
        .open = &.{.{ 0, 1 }},
        .hump = &.{.{ 0, 0.3 }},
        .bright = 4800,
    };
    return one.render(gpa);
}

// the ears whistle: three lines that rub, high, thin
pub fn rings(gpa: Gpa, now: Cue, long: f32) !Samples {
    const out = try signal.silence(gpa, long);
    const hz = now.of(.{ 3650, 3100, 2650 });
    // hurt cells, no string: a narrow hiss that wavers and sinks
    var bands: [2]signal.Filter = @splat(.{});
    const noise = try matter.rush(gpa, now.seed + 3, long, &.{.{ 0, hz }}, 2, &.{.{ 0, 1 }});
    for (out, noise, 0..) |*sample, one, i| {
        const at = signal.seconds_at(i);
        const sinks = hz * (1 - 0.14 * at / long) * (1 + 0.012 * @sin(at * 31));
        sample.* = bands[0].next(one, sinks, 26).band + 0.6 * bands[1].next(
            one,
            sinks * 1.37,
            30,
        ).band;
        sample.* *= @min(1, at / 0.02) * std.math.pow(f32, 1 - at / long, 1.5);
    }
    signal.level(out, 0.9);
    return out;
}

// inside the own chest: two knocks, felt more than heard
pub fn heart(gpa: Gpa, now: Cue, hard: f32) !Samples {
    const low = now.of(.{ 98, 84, 71 });
    const one = try grist.struck(
        gpa,
        0.13,
        &.{
            .{ low, 0.7, 0.07 },
            .{ low * 2.6, 1, 0.06 },
            .{ low * 5.2, 0.8 * hard, 0.035 },
            .{ low * 8.7, 0.35 * hard, 0.015 },
        },
        0.0028,
    );
    return matter.sum(gpa, &.{ .{ one, 0, 1 }, .{ one, 0.115, 0.55 } });
}

// in the own skull: teeth and bone, nothing of the air
pub fn skull(gpa: Gpa, now: Cue, blow: f32) !Samples {
    const heavy = blow + now.of(.{ 0, 0.2, 0.5 });
    const crack = try grist.tear(
        gpa,
        now.seed,
        0.025 + 0.05 * heavy,
        5 + @as(usize, @intFromFloat(6 * heavy)),
        &.{
            .{ now.of(.{ 520, 410, 300 }), 1, 0.05 },
            .{ now.of(.{ 1150, 900, 690 }), 0.8, 0.022 },
            .{ 1900, 0.4, 0.008 },
        },
    );
    matter.muffle(crack, &.{.{ 0, 2400 }});
    return matter.sum(
        gpa,
        &.{ .{ crack, 0, 1 }, .{ try matter.weight(gpa, 150, 62, 0.14), 0, 0.4 } },
    );
}

pub fn beats(track: *Track, now: Cue, from: f32, until: f32, share: f32) !void {
    const gaps = switch (now.level) {
        1 => [_]f32{ 0.27, 0.25, 0.24, 0.24, 0.23, 0.23 },
        2 => [_]f32{ 0.3, 0.52, 0.2, 0.44, 0.62, 0.22 },
        else => [_]f32{ 0.36, 0.78, 0.3, 0.9, 0.4, 0.7 },
    };
    var at = from;
    for (gaps, 0..) |gap, k| {
        if (at > until - 0.1) return;
        try track.play(
            try heart(track.gpa, now, if (k % 2 == 0) 1 else 0.5),
            at,
            share * (if (k % 2 == 0) @as(f32, 1) else 0.75),
            0,
        );
        at += gap;
    }
}

pub fn slams(track: *Track, now: Cue, long: f32, share: f32) !void {
    const roar = try beast(track.gpa, now, now.seed, long);
    const open = signal.samples_in(0.11 + 0.03 * num(now.level));
    const front = try track.gpa.dupe(f32, roar[0..@min(open, roar.len)]);
    signal.ends(front, 0.001, 0.012);
    const wall = try matter.sum(
        track.gpa,
        &.{
            .{
                try grist.tear(
                    track.gpa,
                    now.seed,
                    0.05,
                    16,
                    &.{ .{ 480, 1, 0.04 }, .{ 1300, 0.9, 0.02 }, .{ 2700, 0.6, 0.01 } },
                ),
                0,
                0.8,
            },
            .{ try matter.weight(track.gpa, 132, 46, 0.26), 0, 0.45 },
            .{ front, 0, 1 },
        },
    );
    try track.speak(grist.press(wall, 3), 0, share, 0);
    // the rest of it through dead ears
    const dead = try track.gpa.dupe(f32, roar);
    matter.muffle(dead, &.{ .{ 0, 420 }, .{ long * 0.5, 560 }, .{ long, 1300 } });
    signal.level(dead, 0.9);
    try track.speak(dead, 0.12, share * 0.42, 0);
}

fn swing(track: *Track, now: Cue) Track.Error!void {
    const air = try matter.rush(
        track.gpa,
        now.seed,
        0.12,
        &.{ .{ 0, 300 }, .{ 0.12, now.of(.{ 900, 640, 430 }) } },
        1.6,
        &.{ .{ 0, 0 }, .{ 0.1, 1 }, .{ 0.12, 0 } },
    );
    try track.speak(air, 0, 0.12, 0);
}

fn snaps(track: *Track, now: Cue) Track.Error!void {
    try track.play(try skull(track.gpa, now, 0.1), 0, 0.5, 1);
}

fn rakes(track: *Track, now: Cue) Track.Error!void {
    try track.play(try skull(track.gpa, now, 0.6), 0, 0.56, 0);
    try track.speak(try rings(track.gpa, now, 0.22), 0.03, 0.07, 0);
}

fn tosses(track: *Track, now: Cue) Track.Error!void {
    try track.play(try skull(track.gpa, now, 1.3), 0, 0.62, -2);
    try track.speak(try rings(track.gpa, now, 0.4), 0.04, 0.1, 0);
}

// the world is drawn off: a push that runs backwards, then the heart, once a breath
fn breathes(track: *Track, now: Cue) Track.Error!void {
    const n = now.nth();
    const long = 0.16 + 0.05 * n;
    const in = grist.backwards(
        try matter.sum(
            track.gpa,
            &.{
                .{ try matter.weight(track.gpa, now.of(.{ 330, 240, 170 }), 90, long), 0, 0.5 },
                .{
                    try matter.rush(
                        track.gpa,
                        now.seed,
                        long,
                        &.{
                            .{ 0, now.of(.{ 2300, 1500, 900 }) },
                            .{ long, now.of(.{ 700, 420, 260 }) },
                        },
                        2,
                        &.{ .{ 0, 1 }, .{ long, 0 } },
                    ),
                    0,
                    0.7,
                },
            },
        ),
    );
    try track.speak(in, 0, 0.3 + 0.05 * n, 0);
    try track.play(try heart(track.gpa, now, 1), long + 0.03, 0.2 + 0.09 * n, 0);
}

// it goes through the ribs: one growl in three pieces, heard as long as he holds it
const piece_seconds = 0.5;
const growl_seconds = 3 * piece_seconds;

fn growls(track: *Track, now: Cue) Track.Error!void {
    const hz = now.of(.{ 215, 165, 128 });
    const one: Gorge = .{
        .seconds = growl_seconds,
        .length = now.of(.{ 0.3, 0.4, 0.55 }),
        .seed = now.seed,
        .hz = &.{ .{ 0, hz }, .{ growl_seconds * 0.7, hz * 1.4 }, .{ growl_seconds, hz } },
        .vol = &.{
            .{ 0, 0 },
            .{ growl_seconds * 0.2, 0.7 },
            .{ growl_seconds * 0.75, 1 },
            .{ growl_seconds, 0 },
        },
        .lungs = &.{.{ 0, 2 }},
        .even = &.{.{ 0, 0.5 }},
        .wild = &.{.{ 0, 0.3 }},
        .slap = &.{.{ 0, 0.8 }},
        .slap_hz = &.{ .{ 0, 24 }, .{ growl_seconds * 0.7, 40 }, .{ growl_seconds, 26 } },
        .open = &.{.{ 0, 0.3 }},
        .hump = &.{.{ 0, 0.3 }},
        .bright = 1500,
        .chest = 0.05,
    };
    var whole: Track = try .init(track.gpa, growl_seconds);
    try whole.speak(try one.render(track.gpa), 0, 0.36, 0);
    try beats(&whole, now, 0.12, growl_seconds, 0.28);
    // one piece goes over into the next: they are said end to end
    const over = 0.008;
    const from = signal.samples_in(piece_seconds * num(now.number - 1));
    const until = @min(from + signal.samples_in(piece_seconds + over), whole.out.len);
    signal.ends(whole.out[from..until], if (now.number == 1) 0 else over, over);
    @memcpy(track.out[0 .. until - from], whole.out[from..until]);
}

fn hushes(track: *Track, now: Cue) Track.Error!void {
    try track.play(try heart(track.gpa, now, 0.5), 0, 0.2, 0);
}

fn rears(track: *Track, now: Cue) Track.Error!void {
    const in = grist.backwards(
        try matter.sum(
            track.gpa,
            &.{
                .{ try beast(track.gpa, now, now.seed, 0.3), 0, 0.8 },
                .{ try matter.weight(track.gpa, 260, 60, 0.3), 0, 0.5 },
            },
        ),
    );
    matter.muffle(in, &.{ .{ 0, 200 }, .{ 0.3, 2200 } });
    try track.speak(in, 0, 0.4, 0);
}

fn howls(track: *Track, now: Cue) Track.Error!void {
    const n = now.nth();
    const long = 0.5 + 0.25 * n;
    try slams(track, now, long, 0.84 + 0.05 * n);
    try track.speak(try rings(track.gpa, now, long + 0.5), 0.1, 0.07 + 0.03 * n, 0);
    try beats(track, now, 0.4, long + 0.5, 0.5);
}

fn leaps(track: *Track, now: Cue) Track.Error!void {
    try slams(track, now, 0.6, 0.9);
    try track.speak(try rings(track.gpa, now, 0.6), 0.1, 0.1, 0);
    try beats(track, now, 0.42, 0.8, 0.44);
}

// one a breath of the long howl: each time the ears come back the next slam is there
fn wails(track: *Track, now: Cue) Track.Error!void {
    var again = now;
    again.seed += 13 * now.number;
    try slams(track, again, breath_seconds + 0.06, 0.92 - 0.05 * num((now.number - 1) % 2));
    try track.speak(try rings(track.gpa, again, breath_seconds + 0.3), 0.1, 0.13, 0);
    try beats(track, now, 0.3, breath_seconds + 0.3, 0.4);
}

// a breath of the long howl
const breath_seconds = 28.0 / 60.0;

fn barks(track: *Track, now: Cue) Track.Error!void {
    try slams(track, now, 0.2, 0.5);
    try track.play(try heart(track.gpa, now, 1), 0.26, 0.3, 0);
}
