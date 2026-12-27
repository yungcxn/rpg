//! a weapon's words as sounds of the game: "wolf_<weapon>_<label>_<level>", a second take "_b"

const layered = @import("engine:audio/layered.zig");
const machine = @import("engine:audio/made/machine.zig");
const signal = @import("engine:audio/made/signal.zig");
const Cue = @import("Cue.zig");
const Track = @import("Track.zig");

const levels = 3;
/// room to say a word in, seconds: what is over `Row.seconds` is cut
const room = 2.4;

pub const Row = struct {
    label: []const u8,
    say: *const fn (*Track, Cue) Track.Error!void,
    number: usize = 1,
    // of each level, then of a second take; 0: he never says it there
    seconds: []const f32,
};

pub fn sounds(comptime weapon: []const u8, comptime rows: []const Row) []const machine.Sound {
    return comptime named("wolf_" ++ weapon ++ "_", rows);
}

/// the same under a set's own name
pub fn named(comptime set: []const u8, comptime rows: []const Row) []const machine.Sound {
    comptime {
        @setEvalBranchQuota(100_000);
        var out: []const machine.Sound = &.{};
        for (rows) |row| for (row.seconds, 0..) |seconds, i| {
            if (seconds == 0) continue;
            const cue = cue_of(row, i);
            const digit: [1]u8 = .{'0' + cue.level};
            const name = set ++ row.label ++ "_" ++ digit ++
                ([_][]const u8{ "", "_b" })[cue.before];
            out = out ++ .{machine.Sound{
                .name = name,
                .made = layered.Made.of(seconds, render, .{ row, cue, seconds }),
            }};
        };
        return out;
    }
}

fn render(gpa: Track.Gpa, row: Row, cue: Cue, seconds: f32) Track.Error!Track.Samples {
    var track: Track = try .init(gpa, room);
    try row.say(&track, cue);
    const out = track.done()[0..signal.samples_in(seconds)];
    // what no one hears any more is cut off
    signal.ends(out, 0, 0.008);
    return out;
}

// the levels of the first take, then those of the second
fn cue_of(row: Row, i: usize) Cue {
    const before = i / levels;
    return .{
        .level = 1 + i % levels,
        .number = row.number,
        .before = before,
        .seed = 1 + 31 * before,
    };
}
