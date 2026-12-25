//! the ring, the talk of the pack: one growls, the next answers, the nearer the shorter

const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Call = @import("engine:audio/made/Call.zig");
const Cue = @import("Cue.zig");
const Track = @import("Track.zig");
const grist = @import("grist.zig");
const words = @import("words.zig");

const Gpa = Track.Gpa;
const Samples = Track.Samples;

const rows = [_]words.Row{
    .{ .label = "mutters1", .say = mutters, .number = 1, .seconds = &.{ 0.60, 0.59, 0.60 } },
    .{ .label = "mutters2", .say = mutters, .number = 2, .seconds = &.{ 0.51, 0.51, 0.51 } },
    .{ .label = "mutters3", .say = mutters, .number = 3, .seconds = &.{ 0.43, 0.43, 0.43 } },
    .{ .label = "mutters4", .say = mutters, .number = 4, .seconds = &.{ 0.34, 0.35, 0.34 } },
    .{ .label = "swing", .say = swing, .number = 1, .seconds = &.{ 0.12, 0.12, 0.12 } },
    .{ .label = "strikes1", .say = strikes, .number = 1, .seconds = &.{ 0.23, 0.23, 0.23 } },
    .{ .label = "strikes2", .say = strikes, .number = 2, .seconds = &.{ 0.28, 0.28, 0.28 } },
    .{ .label = "strikes3", .say = strikes, .number = 3, .seconds = &.{ 0.34, 0.34, 0.34 } },
    .{ .label = "springs", .say = springs, .number = 1, .seconds = &.{ 0.15, 0.15, 0.15 } },
    .{ .label = "bites", .say = bites, .number = 1, .seconds = &.{ 0.17, 0.17, 0.17 } },
    .{ .label = "closes1", .say = closes, .number = 1, .seconds = &.{ 0.32, 0.32, 0.32 } },
    .{ .label = "closes2", .say = closes, .number = 2, .seconds = &.{ 0.34, 0.34, 0.34 } },
    .{ .label = "closes3", .say = closes, .number = 3, .seconds = &.{ 0.36, 0.37, 0.36 } },
    .{ .label = "shoves", .say = shoves, .number = 1, .seconds = &.{ 0.15, 0.15, 0.15 } },
    .{ .label = "calls", .say = calls, .number = 1, .seconds = &.{ 0.28, 0.33, 0.38 } },
    .{ .label = "joins1", .say = joins, .number = 1, .seconds = &.{ 0.49, 0.48, 0.49 } },
    .{ .label = "joins2", .say = joins, .number = 2, .seconds = &.{ 0.40, 0.40, 0.41 } },
    .{ .label = "joins3", .say = joins, .number = 3, .seconds = &.{ 0.41, 0.41, 0.40 } },
    .{ .label = "joins4", .say = joins, .number = 4, .seconds = &.{ 0.33, 0.32, 0.32 } },
    .{ .label = "breaks", .say = breaks, .number = 1, .seconds = &.{ 0.48, 0.53, 0.53 } },
};
pub const sounds = words.sounds("ring", &rows);

fn num(whole: usize) f32 {
    return @floatFromInt(whole);
}

const Say = enum { mutter, snarl, snap };

pub fn voice(gpa: Gpa, now: Cue, seed: usize, say: Say, long: f32) !Samples {
    const who = num(seed % 5);
    const hz = now.of(.{ 262, 186, 138 }) * (0.84 + 0.09 * who);
    var call: Call = .{
        .seconds = long,
        .length = now.of(.{ 0.17, 0.25, 0.38 }) * (0.92 + 0.05 * who),
        .seed = seed,
        .rough = now.of(.{ 0.35, 0.5, 0.75 }),
        .hz = &.{.{ 0, hz }},
    };
    switch (say) {
        .mutter => {
            call.open = 0.12;
            call.start = long * 0.3;
            call.dull = 1500;
            call.hz = &.{ .{ 0, hz * 0.9 }, .{ long * 0.4, hz * 1.12 }, .{ long, hz * 0.8 } };
            return call.render(gpa);
        },
        .snarl => {
            call.open = 0.35;
            call.hz = &.{ .{ 0, hz * 1.1 }, .{ long * 0.3, hz * 1.35 }, .{ long, hz * 0.9 } };
            return call.render(gpa);
        },
        .snap => {
            call.hz = &.{ .{ 0, hz * 1.9 }, .{ long, hz * 1.1 } };
            return call.render(gpa);
        },
    }
}

pub fn body(gpa: Gpa, now: Cue, heavy: f32) !Samples {
    const low = now.of(.{ 219, 164, 119 });
    return matter.sum(
        gpa,
        &.{
            .{
                try grist.struck(
                    gpa,
                    0.12 + 0.07 * heavy,
                    &.{
                        .{ low, 1, 0.05 + 0.04 * heavy },
                        .{ low * 2.1, 0.8, 0.035 },
                        .{ low * 5, 0.5, 0.014 },
                    },
                    0.0022,
                ),
                0,
                1,
            },
            .{ try grist.bite(gpa, now.seed, 2800, 0.012), 0, 0.5 },
        },
    );
}

// it goes round: one of them says something
fn mutters(track: *Track, now: Cue) Track.Error!void {
    const long = 0.36 + 0.09 * num(now.number * 3 % 4);
    try track.speak(try voice(track.gpa, now, now.number, .mutter, long), 0, 0.16, 0);
}

fn swing(track: *Track, now: Cue) Track.Error!void {
    try track.play(
        try matter.rush(
            track.gpa,
            now.seed,
            0.12,
            &.{ .{ 0, 500 }, .{ 0.12, now.of(.{ 1500, 1050, 700 }) } },
            1.1,
            &.{ .{ 0, 0 }, .{ 0.09, 1 }, .{ 0.12, 0 } },
        ),
        0,
        0.12,
        0,
    );
}

fn strikes(track: *Track, now: Cue) Track.Error!void {
    const n = now.nth();
    try track.play(try body(track.gpa, now, 0.5 * n), 0, 0.46 + 0.07 * n, 1 - n);
    try track.speak(
        try voice(track.gpa, now, now.number, .snarl, 0.16 + 0.05 * n),
        0,
        0.24 + 0.04 * n,
        -2,
    );
}

fn springs(track: *Track, now: Cue) Track.Error!void {
    try track.speak(try voice(track.gpa, now, now.seed, .snarl, 0.16), 0, 0.18, 0);
}

fn bites(track: *Track, now: Cue) Track.Error!void {
    try track.speak(try voice(track.gpa, now, now.seed, .snap, 0.17), 0, 0.4, 0);
    try track.play(try body(track.gpa, now, 0.3), 0, 0.36, 0);
}

fn closes(track: *Track, now: Cue) Track.Error!void {
    const n = now.nth();
    for (0..now.number) |k| try track.speak(
        try voice(track.gpa, now, now.seed + k * 2, .snarl, 0.4 - 0.07 * n),
        0.1 * num(k),
        0.18 + 0.04 * n,
        num(k),
    );
}

fn shoves(track: *Track, now: Cue) Track.Error!void {
    try track.play(try body(track.gpa, now, 1), 0, 0.46, 0);
    try track.speak(try voice(track.gpa, now, 1, .snap, 0.13), 0, 0.2, -3);
}

// his one short order, and theirs back
fn calls(track: *Track, now: Cue) Track.Error!void {
    try track.speak(try voice(track.gpa, now, 2, .snap, 0.2), 0, 0.36, -4);
    for (0..now.level) |k| try track.speak(
        try voice(track.gpa, now, now.seed + k, .snap, 0.12),
        0.17 + 0.05 * num(k),
        0.2,
        1,
    );
}

// close by him, one after the other
fn joins(track: *Track, now: Cue) Track.Error!void {
    const long = 0.3 + 0.05 * num(now.number * 3 % 4);
    const low = -3 + num(now.number % 3);
    try track.speak(try voice(track.gpa, now, now.number * 5, .mutter, long), 0, 0.4, low);
}

// all of them at once
fn breaks(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const out = try signal.silence(gpa, 0.7);
    for (0..2 + 2 * now.level) |k| signal.add(
        out,
        try voice(gpa, now, k, if (k % 2 == 0) .snarl else .snap, 0.3 + 0.05 * num(k % 5)),
        0.014 * num(k),
        0.5,
    );
    signal.level(out, 0.9);
    try track.speak(out, 0, 0.7, 0);
    try track.play(
        grist.press(
            try matter.sum(
                gpa,
                &.{
                    .{ try body(gpa, now, 2.4), 0, 1 },
                    .{ try matter.weight(gpa, 114, 44, 0.34), 0, 0.45 },
                },
            ),
            2,
        ),
        0,
        0.98,
        0,
    );
}
