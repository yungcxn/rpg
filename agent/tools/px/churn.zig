//! px churn command: parses strips, frames, sheet rects or --refs and prints pass or over
const std = @import("std");
const image_file = @import("image").file;
const cli = @import("art").cli;
const lib = @import("../churn.zig");
const Ctx = @import("Ctx.zig");

const Mode = enum { strip, region, blobs, refs };

fn rect_of(text: []const u8) !lib.Rect {
    var it = std.mem.tokenizeScalar(u8, text, ',');
    var v: [4]u32 = undefined;
    for (&v) |*n| n.* = try cli.number(u32, it.next() orelse return error.Usage);
    return .{ .x = v[0], .y = v[1], .w = v[2], .h = v[3] };
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    var files: std.ArrayList([]const u8) = .empty;
    var cell: ?[]const u8 = null;
    var rect: ?lib.Rect = null;
    var count: u32 = 0;
    var shift: u32 = lib.ref_shift;
    var list_blobs = false;
    var all_refs = false;
    var i: usize = 0;
    while (i < words.len) : (i += 1) {
        const w = words[i];
        if (!std.mem.startsWith(u8, w, "--")) {
            try files.append(ctx.arena, w);
            continue;
        }
        if (std.mem.eql(u8, w, "--blobs")) {
            list_blobs = true;
        } else if (std.mem.eql(u8, w, "--refs")) {
            all_refs = true;
        } else {
            i += 1;
            if (i >= words.len) return error.Usage;
            if (std.mem.eql(u8, w, "--cell")) {
                cell = words[i];
            } else if (std.mem.eql(u8, w, "--rect")) {
                rect = try rect_of(words[i]);
            } else if (std.mem.eql(u8, w, "--frames")) {
                count = try cli.number(u32, words[i]);
            } else if (std.mem.eql(u8, w, "--shift")) {
                shift = try cli.number(u32, words[i]);
            } else {
                return error.Usage;
            }
        }
    }
    const manifest_text = try std.Io.Dir.cwd().readFileAlloc(
        ctx.io,
        lib.manifest_path,
        ctx.arena,
        .unlimited,
    );
    const refs = try lib.parse_manifest(ctx.arena, manifest_text);
    const bar = lib.bar(ctx.arena, refs) catch 0;
    if (all_refs) return print_refs(ctx, out, refs, bar);
    if (files.items.len == 0) return error.Usage;
    var frames: []const lib.Frame = undefined;
    if (rect != null and cell == null) {
        const r = rect.?;
        const img = try image_file.read(ctx.io, ctx.arena, files.items[0]);
        if (list_blobs) {
            for (try lib.blobs(ctx.arena, img, r), 0..) |b, k| try out.print(
                "blob {d}: {d},{d} {d}x{d} {d} px\n",
                .{ k, b.box.x, b.box.y, b.box.w, b.box.h, b.px },
            );
            return;
        }
        if (count == 0) return error.Usage;
        frames = try lib.blob_frames(ctx.arena, img, r, count);
        shift = lib.ref_shift;
    } else if (cell) |c| {
        const x = std.mem.indexOfScalar(u8, c, 'x') orelse return error.Usage;
        const cw = try cli.number(u32, c[0..x]);
        const ch = try cli.number(u32, c[x + 1 ..]);
        var img = try image_file.read(ctx.io, ctx.arena, files.items[0]);
        if (rect) |r| img = try lib.crop(ctx.arena, img, r);
        frames = try lib.grid_frames(ctx.arena, img, cw, ch);
    } else {
        const list = try ctx.arena.alloc(lib.Frame, files.items.len);
        for (list, files.items) |*f, p| f.* = try lib.whole_frame(
            ctx.arena,
            try image_file.read(ctx.io, ctx.arena, p),
        );
        frames = list;
    }
    const s = try lib.steps(ctx.arena, try lib.distinct(ctx.arena, frames), shift);
    const st = try lib.stats(ctx.arena, s);
    try lib.print_steps(out, files.items[0], s, st);
    if (refs.len == 0) return;
    const over = st.median > bar;
    try out.print("bar {d} (median of {d} reference cycles): {s}\n", .{
        bar, refs.len, if (over) "over" else "pass",
    });
    if (over) {
        out.flush() catch {};
        std.process.exit(1);
    }
}

fn print_refs(ctx: *Ctx, out: *std.Io.Writer, refs: []const lib.Ref, bar: u32) !void {
    var stale = false;
    for (refs) |r| {
        const st = lib.measure_ref(ctx.io, ctx.arena, r) catch |err| {
            try out.print("{s}: {s}\n", .{ r.name, @errorName(err) });
            stale = true;
            continue;
        };
        const note = if (st.median == r.median) "" else " STALE";
        stale = stale or st.median != r.median;
        try out.print("{s}: median {d} (manifest {d}) min {d} max {d} mean {d}{s}\n", .{
            r.name, st.median, r.median, st.min, st.max, st.mean, note,
        });
    }
    try out.print("bar {d}\n", .{bar});
    if (stale) {
        out.flush() catch {};
        std.process.exit(1);
    }
}
