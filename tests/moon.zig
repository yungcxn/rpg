//! the moon sword's sounds as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const listen = @import("listen.zig");
const wolf = @import("wolf.zig");

// the dev start holds the rusty sword; the moon sword is the fourth in the right hand's cycle
const draw = "tap swap\nstep 2\ntap swap\nstep 2\ntap swap\nstep 2\n";
const chain = "tap attack\nstep 30\ntap attack\nstep 40\ntap heavy\nstep 50\ntap heavy\nstep 80\n";
const clips = [_]wolf.Clip{
    .{ .name = "swings", .human = true, .script = draw ++ "level moon 2\n" ++ chain },
    .{ .name = "hits", .human = true, .at = .{ .machine = 24 }, .script = draw ++
        "level moon 2\ntap attack\nstep 80\ntap attack\nstep 80\ntap heavy\nstep 100\n" },
    .{ .name = "crescent", .human = true, .at = .{ .machine = 90 }, .script = draw ++
        "level moon 3\ntap heavy\nstep 140\ntap heavy\nstep 140\n" },
};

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
        const name = try std.fmt.bufPrint(&name_buf, "moon_{s}.wav", .{clip.name});
        try out.writeFile(io, .{ .sub_path = name, .data = all });
        var ev_buf: [64]u8 = undefined;
        const ev_name = try std.fmt.bufPrint(&ev_buf, "moon_{s}.sounds.txt", .{clip.name});
        try out.writeFile(io, .{ .sub_path = ev_name, .data = events.written() });
        const at = lines.end;
        try lines.print("{s} lufs={d:.1} peak_db={d:.1} clicks={d}\n", .{
            name, r.lufs, r.sound.peak_db, r.sound.clicks,
        });
        std.debug.print("{s}", .{lines.buffered()[at..]});
    }
}
