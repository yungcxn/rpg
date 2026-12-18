//! where a frame's cpu time goes: the laps the sim tick, scene build and render submit fill

const std = @import("std");
const engine_perf = @import("engine:perf.zig");

// FIXME perf: three gaps: no canary part, so a drifted machine (clock, heat, load) reads as a
//   regression (Daly 2020); submit (0.06 ms, the second biggest part) lumps recording,
//   vkQueueSubmit, acquire and present, so a renderer change has no number of its own; and no quiet
//   metric
//   fix: add `canary`: a fixed work loop (~2000 xorshift steps plus a @Vector(8, u32) sum over a 4
//   KB stack array, a few us) run once a frame only while laps.on, left out of cpu_ms like audio
//   and wait, perf.zig normalizes by it; split submit into record, queue and present laps inside
//   Renderer.render (Renderer.zig, beside perf.waited_since); instructions per part via
//   perf_event_open (instructions:u, read with rdpmc per lap, no syscall) is blocked:
//   perf_event_paranoid is 3 here, needs the user's `sysctl kernel.perf_event_paranoid=2` first;
//   the scenes are deterministic, so instruction counts would show a 1-2 % change in one run
//   gain: drift flagged instead of a false FAIL; per step renderer cost visible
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

// FIXME perf: in the player release (dev false) laps.on stays false, but every lap() still loads a
//   global and branches and carries the inlined clock body (~105 instructions of std os/linux in
//   step_tick, ~12 laps a tick, plus begin and end_frame)
//   fix: `if (!build_options.dev) return;` first in lap, begin and end_frame (comptime false)
//   gain: a few ns a tick plus i-cache; check the player release binary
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
fn cpu_ms() f32 {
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
        // FIXME perf: parts of 4-14 us print in 1 us steps (player 0.004/0.005 is 25 % a step,
        //   ambience 0.002-0.004 spans 60 % in ab.log): print {d:.4} here and in perf.zig
        //   format_metrics and baseline.txt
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
