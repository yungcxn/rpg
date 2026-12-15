//! loud: how loud a raw s16le recording is, per stretch of time

const std = @import("std");
const EngineDevMeter = @import("engine:dev/Meter.zig");

const usage =
    \\usage: zig build loud -- <file.raw> <rate> <channels> [secs per line]
    \\  rms, peak, how much is silence, integrated loudness (lufs, bs.1770 k weighting and
    \\  gating) and clicks (the engine's meter, src/engine/dev/Meter.zig) per stretch
    \\
;

const Report = struct { stretch: EngineDevMeter.Stretch, lufs: f32 };

fn measure(samples: []const i16, rate: u32, channels: u32) Report {
    var loudness: EngineDevMeter.Loudness = .init(rate, channels);
    loudness.add(samples);
    return .{
        .stretch = EngineDevMeter.measure(samples, rate, channels),
        .lufs = loudness.integrated() orelse -std.math.inf(f32),
    };
}

// the tool's one exit (shell.zig end, out of this module's reach)
pub fn main(init: std.process.Init) !void {
    run(init) catch |err| switch (err) {
        error.Help => std.debug.print("{s}", .{usage}),
        error.Usage => {
            std.debug.print("{s}", .{usage});
            std.process.exit(2);
        },
        else => return err,
    };
}

fn run(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    for (args) |arg| if (std.mem.eql(u8, arg, "--help")) return error.Help;
    if (args.len < 4) return error.Usage;
    const rate = try std.fmt.parseInt(u32, args[2], 10);
    const channels = try std.fmt.parseInt(u32, args[3], 10);
    const secs = if (args.len > 4) try std.fmt.parseFloat(f32, args[4]) else 1;
    const io = init.io;
    const bytes = try std.Io.Dir.cwd().readFileAlloc(io, args[1], arena, .unlimited);
    const whole = bytes[0 .. bytes.len / 2 * 2];
    const samples: []const i16 = @alignCast(std.mem.bytesAsSlice(i16, whole));
    const step: usize = @intFromFloat(secs * @as(f32, @floatFromInt(rate * channels)));
    var at: usize = 0;
    var line: u32 = 0;
    const row = "rms {d:>6.1} db peak {d:>6.1} db silent {d:>3.0}% lufs {d:>6.1} clicks {d}";
    while (at < samples.len) : (at += step) {
        const result = measure(samples[at..@min(samples.len, at + step)], rate, channels);
        const stretch = result.stretch;
        std.debug.print("{d:>6.1}s " ++ row ++ "\n", .{
            @as(f32, @floatFromInt(line)) * secs,
            stretch.rms_db,
            stretch.peak_db,
            stretch.silent * 100,
            result.lufs,
            stretch.clicks,
        });
        line += 1;
    }
    const result = measure(samples, rate, channels);
    const all = result.stretch;
    std.debug.print("all    " ++ row ++ " clipped {d}\n", .{
        all.rms_db, all.peak_db, all.silent * 100, result.lufs, all.clicks, all.clipped,
    });
}

test "half the time quiet reads as half silent" {
    var x: [6400]i16 = @splat(0);
    for (x[0..3200]) |*sample| sample.* = 8000;
    try std.testing.expectApproxEqAbs(@as(f32, 0.5), measure(&x, 32000, 1).stretch.silent, 0.01);
}

// ebu tech 3341 case 1 is stereo: the -23 dbfs sine on both channels reads -23 lufs (one
// channel alone would read -26). at 32 khz the k weighting lifts 1 khz by 0.712 db, the
// bs.1770 -0.691 offsets its 997 hz lift at 48 khz, so the reading is -22.98
test "a -23 dbfs 1 khz stereo sine reads -23 lufs, no clicks" {
    const rate = 32000;
    var wave: [2 * 5 * rate]i16 = undefined;
    const amp = std.math.pow(f64, 10, -23.0 / 20.0) * 32768;
    for (0..wave.len / 2) |i| {
        const x = std.math.tau * 1000 * @as(f64, @floatFromInt(i)) / rate;
        wave[2 * i] = @intFromFloat(@round(@sin(x) * amp));
        wave[2 * i + 1] = wave[2 * i];
    }
    const result = measure(&wave, rate, 2);
    try std.testing.expectApproxEqAbs(@as(f32, -23), result.lufs, 0.1);
    try std.testing.expectEqual(@as(u64, 0), result.stretch.clicks);
}
