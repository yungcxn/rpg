//! where a frame's cpu time goes: the laps the sim tick, scene build and render submit fill

const std = @import("std");
const engine_perf = @import("engine:perf.zig");

pub const Part = enum {
    player,
    mobs,
    particles,
    ambience,
    world,
    scene,
    overlay,
    submit,
    audio,
    wait,
};

pub const max_line = 384;

pub var laps: engine_perf.Laps(Part) = .{};
pub var gpu_ms: f32 = 0;

pub fn lap(part: Part) void {
    laps.lap(part);
}

pub fn end_frame(gpu: f32, mixed_ns: u64) void {
    const waited = engine_perf.take_wait();
    const submit = &laps.frame[@backingInt(Part.submit)];
    const slept = @min(waited, submit.*);
    submit.* -= slept;
    laps.frame[@backingInt(Part.wait)] += slept;
    gpu_ms = if (gpu_ms == 0) gpu else gpu_ms + (gpu - gpu_ms) / 16;
    laps.end_frame(.audio, mixed_ns);
}

pub fn set_on(on: bool) void {
    if (laps.on == on) return;
    laps.reset();
    laps.on = on;
    gpu_ms = 0;
}

// the cpu parts summed (the audio mix runs on its own thread, so it is left out)
pub fn cpu_ms() f32 {
    var sum: f32 = 0;
    inline for (std.enums.values(Part)) |part| {
        if (part != .audio and part != .wait) sum += laps.row(part).avg;
    }
    return sum;
}

// one line: every part as avg/max ms, then the gpu and the cpu sum
pub fn line(buf: []u8) []const u8 {
    var writer: std.Io.Writer = .fixed(buf);
    writer.writeAll("perf") catch return "err perf line too long";
    inline for (std.enums.values(Part)) |part| {
        const times = laps.row(part);
        writer.print(" {s}={d:.3}/{d:.3}", .{ @tagName(part), times.avg, times.max }) catch {};
    }
    writer.print(" gpu={d:.3} cpu={d:.3} frames={d}", .{ gpu_ms, cpu_ms(), laps.frames }) catch {};
    return writer.buffered();
}

// the F3 block: the tick parts, then scene build, submit and the rest, each avg/max ms
pub fn rows(tick: []u8, frame: []u8, other: []u8) [3][]const u8 {
    const names = [_][]const u8{
        "plr", "bot", "prt", "amb", "wld", "scn", "ovl", "sub", "aud", "wait",
    };
    var tick_line: std.Io.Writer = .fixed(tick);
    var frame_line: std.Io.Writer = .fixed(frame);
    var other_line: std.Io.Writer = .fixed(other);
    tick_line.writeAll("tick") catch {};
    frame_line.writeAll("frame") catch {};
    other_line.writeAll("other") catch {};
    inline for (std.enums.values(Part), names) |part, name| {
        const times = laps.row(part);
        const writer = writer: {
            if (@backingInt(part) < @backingInt(Part.scene)) break :writer &tick_line;
            if (@backingInt(part) < @backingInt(Part.audio)) break :writer &frame_line;
            break :writer &other_line;
        };
        writer.print(" {s} {d:.1}:{d:.1}", .{ name, times.avg, times.max }) catch {};
    }
    other_line.print(" gpu {d:.1}", .{gpu_ms}) catch {};
    return .{ tick_line.buffered(), frame_line.buffered(), other_line.buffered() };
}

test "the line names every part" {
    set_on(true);
    defer set_on(false);
    laps.begin();
    lap(.player);
    end_frame(0.1, 0);
    var buf: [512]u8 = undefined;
    const got = line(&buf);
    inline for (std.enums.values(Part)) |part| {
        try std.testing.expect(std.mem.indexOf(u8, got, " " ++ @tagName(part) ++ "=") != null);
    }
    try std.testing.expect(std.mem.indexOf(u8, got, "frames=1") != null);
}
