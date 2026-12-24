//! what holds for a machine sound as a whole: drive, glue, room, how loud the ear hears it

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Line = @import("engine:audio/made/machine/Line.zig");
const Shaper = @import("engine:audio/made/machine/Shaper.zig");

const rate = signal.rate;
const Gpa = std.mem.Allocator;

/// seconds the room and the echo go on after the last layer
pub fn tail(line: Line) f32 {
    var longest: f32 = 0;
    if (line.room) |room| longest = room.seconds * 0.8;
    if (line.echo) |echo| {
        const rounds = @min(12, @log(@as(f32, 0.03)) / @log(echo.again));
        longest = @max(longest, echo.ms / 1000 * rounds);
    }
    return longest;
}

pub fn shape(gpa: Gpa, line: Line, out: signal.Samples) !void {
    signal.no_offset(out);
    signal.level(out, 1);
    if (line.drive > 0) for (out) |*sample| {
        sample.* = std.math.tanh(sample.* * (1 + 2 * line.drive));
    };
    var crush: Shaper.Crush = .{};
    if (line.crush_hz > 0) for (out) |*sample| {
        sample.* = crush.next(sample.*, line.crush_hz);
    };
    if (line.glue > 0 and line.loop_ms == 0) {
        try draw_together(gpa, out, line.glue);
        signal.level(out, 1);
    }

    var low: signal.Filter = .{};
    var high: signal.Filter = .{};
    if (line.low_pass > 0) for (out) |*sample| {
        sample.* = low.next(sample.*, line.low_pass, 0.7).low;
    };
    for (out) |*sample| sample.* = high.next(sample.*, line.high_pass, 0.7).high;
    if (line.echo) |echo| try add_echo(gpa, out, echo);
    if (line.room) |room| try add_room(gpa, out, room);
}

// the envelope to the power of -glue; it follows the loudness from behind too, else it clicks
fn draw_together(gpa: Gpa, out: signal.Samples, glue: f32) !void {
    const after = try gpa.alloc(f32, out.len);
    const fall = @exp(-1 / (0.025 * @as(f32, rate)));
    const rise = @exp(-1 / (0.002 * @as(f32, rate)));
    var follow: f32 = 0;
    for (out, after) |sample, *now| {
        follow = @max(@abs(sample), follow * fall);
        now.* = follow;
    }
    var i = out.len;
    while (i > 0) {
        i -= 1;
        follow = @max(after[i], follow * rise);
        out[i] *= std.math.pow(f32, @max(follow, 0.05), -glue);
    }
}

fn add_echo(gpa: Gpa, out: signal.Samples, echo: Line.Echo) !void {
    const back = signal.samples_in(echo.ms / 1000);
    const again = try gpa.dupe(f32, out);
    for (out, 0..) |*sample, i| {
        if (i < back) continue;
        again[i] += again[i - back] * echo.again;
        sample.* += again[i - back] * echo.share;
    }
}

// four lines that feed each other, no length a multiple of another
fn add_room(gpa: Gpa, out: signal.Samples, room: Line.Room) !void {
    const lengths = [_]f32{ 887, 1153, 1447, 1811 };
    const lines = try gpa.create([lengths.len]signal.Delay(2048));
    lines.* = @splat(.{});
    var dull: [lengths.len]f32 = @splat(0);
    const soft = 1 - @exp(-std.math.tau * room.hz / rate);
    for (out) |*sample| {
        var heard: [lengths.len]f32 = undefined;
        var sum: f32 = 0;
        for (&heard, lines, lengths, &dull) |*one, *line, length, *state| {
            state.* += (line.read(length - 1) - state.*) * soft;
            one.* = state.* * @exp(-6.9078 * length / (room.seconds * rate));
            sum += one.*;
        }
        for (heard, lines) |one, *line| line.write(sample.* + one - sum / 2);
        sample.* += sum * room.share;
    }
}

/// a loop of the second half of `out` (twice as long): the seconds before its start are laid
/// under its end, so it runs into itself
pub fn looped(out: signal.Samples) signal.Samples {
    const cross = comptime signal.samples_in(@as(f32, Line.seam_ms) / 1000);
    const len = out.len / 2;
    const cut = out[len - cross ..][0 .. len + cross];
    for (cut[len..], cut[0..cross], 0..) |*end, before, i| {
        const share = @as(f32, @floatFromInt(i)) / cross;
        end.* = end.* * @sqrt(1 - share) + before * @sqrt(share);
    }
    return cut[cross..];
}

/// what no one hears any more goes, both ends fade
pub fn trimmed(out: signal.Samples) signal.Samples {
    var len = out.len;
    while (len > 64 and @abs(out[len - 1]) < 0.0012) len -= 1;
    signal.ends(out[0..len], 0.0002, 0.008);
    return out[0..len];
}

/// the loudest 60 ms as the ear weighs them come to `target`, what passes full scale is rounded
/// off; twice, as the rounding takes loudness away
pub fn stand_at(out: signal.Samples, target: f32) void {
    for (0..2) |_| {
        var bass: signal.Filter = .{};
        var shelf: signal.Filter = .{};
        var mean: f32 = 0;
        var most: f32 = 1e-9;
        for (out) |sample| {
            const high = bass.next(sample, 90, 0.7).high;
            const heard = high + shelf.next(high, 1700, 0.7).high * 0.6;
            mean += (heard * heard - mean) / (0.06 * @as(f32, rate));
            most = @max(most, mean);
        }
        const gain = target / @sqrt(most);
        for (out) |*sample| sample.* = rounded_off(sample.* * gain);
    }
}

fn rounded_off(value: f32) f32 {
    const size = @abs(value);
    if (size <= 0.6) return value;
    return std.math.sign(value) * (0.6 + 0.38 * std.math.tanh((size - 0.6) / 0.38));
}

fn tone(comptime count: usize, hz: f32, loud: f32) [count]f32 {
    var out: [count]f32 = undefined;
    var phase: f32 = 0;
    for (&out) |*sample| sample.* = loud * signal.sine(signal.turn(&phase, hz));
    return out;
}

test "a loop runs into itself: the step over its seam is one of its own" {
    var wander: signal.Filter = .{};
    var rng: @import("engine:Rng.zig") = .init(5);
    var out: [rate]f32 = undefined;
    for (&out) |*sample| sample.* = wander.next(signal.white(&rng), 300, 0.7).low;
    var widest: f32 = 0;
    for (out[0 .. out.len - 1], out[1..]) |one, after| widest = @max(widest, @abs(after - one));
    const loop = looped(&out);
    try std.testing.expectEqual(out.len / 2, loop.len);
    try std.testing.expect(@abs(loop[0] - loop[loop.len - 1]) <= widest);
}

test "loud and quiet come to the same loudness, none past full scale" {
    var loud = tone(rate / 5, 400, 0.9);
    var quiet = tone(rate / 5, 400, 0.01);
    stand_at(&loud, 0.24);
    stand_at(&quiet, 0.24);
    try std.testing.expectApproxEqAbs(loud[1000], quiet[1000], 1e-3);
    stand_at(&loud, 4);
    for (loud) |sample| try std.testing.expect(@abs(sample) < 1);
}

test "silence at the end goes, a room and an echo last longer than what they follow" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    var sound: [rate / 4]f32 = @splat(0);
    sound[0 .. rate / 20].* = tone(rate / 20, 400, 0.5);
    var dry = sound;
    try t.expect(trimmed(&dry).len <= rate / 20);

    for ([_][]const u8{ "hit1 room .6 .5 4000 = sine 9", "hit1 echo 60 .5 .5 = sine 9" }) |text| {
        const line: Line = try .parse(text);
        try t.expect(tail(line) > 0.2);
        var wet = sound;
        try shape(arena.allocator(), line, &wet);
        try t.expect(trimmed(&wet).len > rate / 10);
    }
}
