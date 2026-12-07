//! the leopard's moves as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const listen = @import("listen.zig");
const wolf = @import("wolf.zig");

const walk_legs = times("hold right\nstep 60\nrelease\nhold left\nstep 60\nrelease\n", 2);
const clips = [_]wolf.Clip{
    .{ .name = "idle", .form = .leopard, .script = "step 240" },
    .{ .name = "walk_grass", .form = .leopard, .script = walk_legs },
    .{ .name = "walk_wood", .form = .leopard, .at = .{ .ground = .wood }, .script = walk_legs },
    .{ .name = "roll", .form = .leopard, .script = "hold right\n" ++
        "tap roll\nstep 13\nhold down\nstep 40\nrelease\nhold left\n" ++
        "tap roll\nstep 50\nrelease\nstep 20" },
    .{ .name = "jab", .form = .leopard, .script = times("tap attack\nstep 30\n", 2) ++ "step 30" },
    .{ .name = "kick", .form = .leopard, .script = times("tap attack\nstep 12\n", 3) ++
        "step 40\ntap heavy\nstep 60" },
};

fn times(comptime s: []const u8, comptime n: usize) []const u8 {
    var out: []const u8 = "";
    for (0..n) |_| out = out ++ s;
    return out;
}

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    for (clips) |clip| {
        var wav: std.Io.Writer.Allocating = .init(gpa);
        defer wav.deinit();
        try wav.writer.splatByteAll(0, @sizeOf(listen.Wav));
        var events: std.Io.Writer.Allocating = .init(gpa);
        defer events.deinit();
        const r = try wolf.play(clip, &wav.writer, &events.writer);
        const all = wav.written();
        all[0..@sizeOf(listen.Wav)].* = listen.Wav.header(all.len - @sizeOf(listen.Wav));
        var name_buf: [64]u8 = undefined;
        const name = try std.fmt.bufPrint(&name_buf, "leopard_{s}.wav", .{clip.name});
        try out.writeFile(io, .{ .sub_path = name, .data = all });
        var ev_buf: [64]u8 = undefined;
        const ev_name = try std.fmt.bufPrint(&ev_buf, "leopard_{s}.sounds.txt", .{clip.name});
        try out.writeFile(io, .{ .sub_path = ev_name, .data = events.written() });
        const at = lines.end;
        try lines.print("{s} lufs={d:.1} peak_db={d:.1} clicks={d}\n", .{
            name, r.lufs, r.sound.peak_db, r.sound.clicks,
        });
        std.debug.print("{s}", .{lines.buffered()[at..]});
    }
}
