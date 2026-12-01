// loud: how loud a raw s16le recording is, per stretch of time, and how much of it is
// silence (the engine's meter: src/engine/audio/meter.zig).
// usage: zig build loud -- <file.raw> <rate> <channels> [secs]
const std = @import("std");
const Meter = @import("meter");

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (args.len < 4) {
        std.debug.print("usage: loud <file.raw> <rate> <channels> [secs per line]\n", .{});
        std.process.exit(2);
    }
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
    while (at < samples.len) : (at += step) {
        const s = Meter.measure(samples[at..@min(samples.len, at + step)], rate, channels);
        std.debug.print("{d:>6.1}s rms {d:>6.1} db peak {d:>6.1} db silent {d:>3.0}%\n", .{
            @as(f32, @floatFromInt(line)) * secs, s.rms_db, s.peak_db, s.silent * 100,
        });
        line += 1;
    }
    const all = Meter.measure(samples, rate, channels);
    std.debug.print("all    rms {d:>6.1} db peak {d:>6.1} db silent {d:>3.0}% clipped {d}\n", .{
        all.rms_db, all.peak_db, all.silent * 100, all.clipped,
    });
}

test "half the time quiet reads as half silent" {
    var x: [6400]i16 = @splat(0);
    for (x[0..3200]) |*s| s.* = 8000;
    try std.testing.expectApproxEqAbs(@as(f32, 0.5), Meter.measure(&x, 32000, 1).silent, 0.01);
}
