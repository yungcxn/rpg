//! perf: builds both modes, runs the tests/perf scenes offscreen, checks the per system ms

// perf: for each mode (fast = ReleaseFast, debug) zig build install, then each scene of
// tests/perf/*.txt through ctl --launch --offscreen (the scene's `perf <frames>` prints one
// line, avg/max ms per part, src/game/dev/perf.zig), the median of --runs runs, against
// tests/perf/baseline.txt: lines `<mode> <scene> part=ms ...` (the averages). A part fails
// above its limit: base * factor + floor, factors from run to run noise (kb/perf.txt).
// usage: zig run agent/tools/perf.zig -- check|bless|show [--mode fast|debug] [--runs N]
//   check: exit 1 on a regression, bless: rewrites the lines of the modes run, show: numbers
const std = @import("std");
const Io = std.Io;

const scene_dir = "tests/perf";
const baseline_path = "tests/perf/baseline.txt";
const default_runs = 3;

// FIXME: the part names are src/game/dev/perf.zig Part again by hand (a renamed part makes every
// line "no perf line"), and limit_of picks by string compare: the Part enum plus gpu and cpu, a
// limit per entry in one table
pub const metrics = [_][]const u8{
    "player", "robots", "particles", "ambience", "world", "scene", "overlay", "submit",
    "audio",  "gpu",    "cpu",
};
pub const Numbers = [metrics.len]f32;

const Mode = struct { name: []const u8, build: []const u8 };
const modes = [_]Mode{
    .{ .name = "fast", .build = "zig build install -Doptimize=ReleaseFast" },
    .{ .name = "debug", .build = "zig build install" },
};

pub const Limit = struct { factor: f32, floor_ms: f32 };

// the cpu sum is the steadiest number, a single part jitters more, the gpu clock most
pub fn limit_of(metric: []const u8) Limit {
    if (std.mem.eql(u8, metric, "cpu")) return .{ .factor = 1.3, .floor_ms = 0.05 };
    if (std.mem.eql(u8, metric, "gpu")) return .{ .factor = 2.0, .floor_ms = 0.1 };
    return .{ .factor = 1.6, .floor_ms = 0.03 };
}

/// The averages of a `perf part=avg/max ... gpu=x cpu=y` reply line; null for any other line.
pub fn parse_line(line: []const u8) ?Numbers {
    if (!std.mem.startsWith(u8, line, "perf ")) return null;
    var out: Numbers = @splat(0);
    var found: usize = 0;
    var it = std.mem.tokenizeScalar(u8, line["perf ".len..], ' ');
    while (it.next()) |pair| {
        const eq = std.mem.indexOfScalar(u8, pair, '=') orelse continue;
        const slash = std.mem.indexOfScalar(u8, pair, '/') orelse pair.len;
        const value = std.fmt.parseFloat(f32, pair[eq + 1 .. slash]) catch continue;
        for (metrics, 0..) |m, i| if (std.mem.eql(u8, m, pair[0..eq])) {
            out[i] = value;
            found += 1;
        };
    }
    return if (found == metrics.len) out else null;
}

pub fn median(runs: []const Numbers) Numbers {
    var out: Numbers = @splat(0);
    for (&out, 0..) |*o, i| {
        var col: [16]f32 = undefined;
        for (runs, 0..) |r, k| col[k] = r[i];
        std.mem.sort(f32, col[0..runs.len], {}, std.sort.asc(f32));
        o.* = col[runs.len / 2];
    }
    return out;
}

/// The metrics of `got` over their limit against `base`, as a bit mask over `metrics`.
pub fn regressions(base: Numbers, got: Numbers) u32 {
    var mask: u32 = 0;
    for (metrics, base, got, 0..) |m, b, g, i| {
        const l = limit_of(m);
        if (g > b * l.factor + l.floor_ms) mask |= @as(u32, 1) << @intCast(i);
    }
    return mask;
}

pub fn format_numbers(w: *Io.Writer, n: Numbers) !void {
    for (metrics, n) |m, v| try w.print(" {s}={d:.3}", .{ m, v });
}

const BaseLine = struct { mode: []const u8, scene: []const u8, n: Numbers };

// FIXME: prints "perf " + rest into a 256 byte buffer to reuse parse_line (a long line silently
// fails): parse_line takes the pairs text, both callers pass it
pub fn parse_baseline_line(line: []const u8) ?BaseLine {
    var it = std.mem.tokenizeScalar(u8, line, ' ');
    const mode = it.next() orelse return null;
    const scene = it.next() orelse return null;
    var fake: [256]u8 = undefined;
    const body = std.fmt.bufPrint(&fake, "perf {s}", .{it.rest()}) catch return null;
    return .{ .mode = mode, .scene = scene, .n = parse_line(body) orelse return null };
}

const Ran = struct { ok: bool, text: []const u8 };

// FIXME: split a command string on spaces, run, join stdout and stderr: gate.zig run, decls.zig
// and same_frame.zig run_ctl do it again: one runner the tools share
fn run_text(io: Io, gpa: std.mem.Allocator, cmd: []const u8) !Ran {
    var argv: std.ArrayList([]const u8) = .empty;
    var it = std.mem.tokenizeScalar(u8, cmd, ' ');
    while (it.next()) |a| try argv.append(gpa, a);
    const r = try std.process.run(gpa, io, .{
        .argv = argv.items,
        .stdout_limit = .limited(1 << 22),
    });
    const ok = r.term == .exited and r.term.exited == 0;
    return .{ .ok = ok, .text = try std.mem.concat(gpa, u8, &.{ r.stdout, r.stderr }) };
}

fn scenes(io: Io, gpa: std.mem.Allocator) ![]const []const u8 {
    var dir = try Io.Dir.cwd().openDir(io, scene_dir, .{ .iterate = true });
    defer dir.close(io);
    var names: std.ArrayList([]const u8) = .empty;
    var it = dir.iterate();
    while (try it.next(io)) |e| {
        if (e.kind == .file and std.mem.endsWith(u8, e.name, ".txt") and
            !std.mem.eql(u8, e.name, "baseline.txt"))
            try names.append(gpa, try gpa.dupe(u8, e.name[0 .. e.name.len - ".txt".len]));
    }
    std.mem.sort([]const u8, names.items, {}, struct {
        fn less(_: void, a: []const u8, b: []const u8) bool {
            return std.mem.lessThan(u8, a, b);
        }
    }.less);
    return names.items;
}

// FIXME: main is 100 lines holding the arg loop, the runs, check and bless inline: a function per
// verb reads as the usage line does
pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.arena.allocator();
    const args = try init.minimal.args.toSlice(gpa);
    if (args.len < 2) {
        std.log.err("usage: perf check|bless|show [--mode fast|debug] [--runs N]", .{});
        std.process.exit(2);
    }
    const verb = args[1];
    var only: ?[]const u8 = null;
    var runs: usize = default_runs;
    var i: usize = 2;
    while (i + 1 < args.len) : (i += 2) {
        if (std.mem.eql(u8, args[i], "--mode")) only = args[i + 1];
        if (std.mem.eql(u8, args[i], "--runs")) runs = try std.fmt.parseInt(usize, args[i + 1], 10);
    }
    runs = std.math.clamp(runs, 1, 15);

    var buf: [4096]u8 = undefined;
    var fw = Io.File.stdout().writer(io, &buf);
    const out = &fw.interface;
    defer out.flush() catch {};

    const base_text = Io.Dir.cwd().readFileAlloc(io, baseline_path, gpa, .unlimited) catch "";
    var fresh: std.ArrayList(u8) = .empty;
    var failed = false;
    const names = try scenes(io, gpa);
    for (modes) |mode| {
        if (only) |o| if (!std.mem.eql(u8, o, mode.name)) continue;
        const built = try run_text(io, gpa, mode.build);
        if (!built.ok) {
            try out.print("FAIL build {s}\n{s}\n", .{ mode.name, built.text });
            std.process.exit(1);
        }
        for (names) |scene| {
            var got_runs: [16]Numbers = undefined;
            for (0..runs) |k| {
                const cmd = try std.fmt.allocPrint(
                    gpa,
                    "zig run agent/tools/ctl.zig -- --launch --offscreen @{s}/{s}.txt",
                    .{ scene_dir, scene },
                );
                const r = try run_text(io, gpa, cmd);
                var lines = std.mem.splitScalar(u8, r.text, '\n');
                got_runs[k] = while (lines.next()) |l| {
                    if (parse_line(l)) |n| break n;
                } else {
                    try out.print("FAIL {s} {s}: no perf line\n{s}\n", .{
                        mode.name, scene, r.text,
                    });
                    std.process.exit(1);
                };
            }
            const got = median(got_runs[0..runs]);
            var line: Io.Writer.Allocating = .init(gpa);
            try line.writer.print("{s} {s}", .{ mode.name, scene });
            try format_numbers(&line.writer, got);
            try out.print("{s}\n", .{line.written()});
            try fresh.appendSlice(gpa, line.written());
            try fresh.append(gpa, '\n');
            if (!std.mem.eql(u8, verb, "check")) continue;
            var base: ?Numbers = null;
            var lines = std.mem.splitScalar(u8, base_text, '\n');
            while (lines.next()) |l| if (parse_baseline_line(l)) |b| {
                const same = std.mem.eql(u8, b.mode, mode.name) and
                    std.mem.eql(u8, b.scene, scene);
                if (same) base = b.n;
            };
            const b = base orelse {
                try out.print("FAIL {s} {s}: no baseline line (perf bless)\n", .{
                    mode.name, scene,
                });
                failed = true;
                continue;
            };
            const mask = regressions(b, got);
            for (metrics, b, got, 0..) |m, bv, gv, k| if (mask >> @intCast(k) & 1 != 0) {
                try out.print("FAIL {s} {s} {s}: {d:.3} ms over baseline {d:.3}\n", .{
                    mode.name, scene, m, gv, bv,
                });
                failed = true;
            };
        }
    }
    if (std.mem.eql(u8, verb, "bless")) {
        var keep: Io.Writer.Allocating = .init(gpa);
        var lines = std.mem.splitScalar(u8, base_text, '\n');
        while (lines.next()) |l| {
            const b = parse_baseline_line(l) orelse continue;
            const replaced = for (modes) |m| {
                const ran = only == null or std.mem.eql(u8, only.?, m.name);
                if (ran and std.mem.eql(u8, m.name, b.mode)) break true;
            } else false;
            if (!replaced) try keep.writer.print("{s}\n", .{l});
        }
        try keep.writer.writeAll(fresh.items);
        try Io.Dir.cwd().writeFile(io, .{ .sub_path = baseline_path, .data = keep.written() });
        try out.print("perf: baseline written\n", .{});
    }
    try out.print("perf: {s}\n", .{if (failed) "red" else "ok"});
    if (failed) {
        try out.flush();
        std.process.exit(1);
    }
}

test "a perf reply line parses to the averages, any other line is null" {
    const line = "perf player=0.009/0.012 robots=0.016/0.020 particles=0.021/0.034 " ++
        "ambience=0.009/0.012 world=0.007/0.009 scene=0.080/0.117 overlay=0.000/0.000 " ++
        "submit=0.275/0.391 audio=0.091/0.192 wait=16.245/16.373 gpu=0.120 cpu=0.415 frames=300";
    const n = parse_line(line).?;
    try std.testing.expectEqual(@as(f32, 0.009), n[0]);
    try std.testing.expectEqual(@as(f32, 0.120), n[9]);
    try std.testing.expectEqual(@as(f32, 0.415), n[10]);
    try std.testing.expect(parse_line("tick=3 hour=12") == null);
    try std.testing.expect(parse_line("perf player=0.1/0.2") == null);
}

test "the median of runs drops the outlier, a regression needs factor and floor" {
    var a: Numbers = @splat(0.1);
    var b: Numbers = @splat(0.1);
    var c: Numbers = @splat(9.0);
    a[10] = 0.40;
    b[10] = 0.42;
    c[10] = 7.0;
    const m = median(&.{ a, c, b });
    try std.testing.expectEqual(@as(f32, 0.42), m[10]);
    var base: Numbers = @splat(0.02);
    base[10] = 0.42;
    var got = base;
    try std.testing.expectEqual(@as(u32, 0), regressions(base, got));
    got[10] = 0.42 * 1.3 + 0.06;
    try std.testing.expectEqual(@as(u32, 1 << 10), regressions(base, got));
    got = base;
    got[0] = 0.02 * 1.6 + 0.02;
    try std.testing.expectEqual(@as(u32, 0), regressions(base, got));
    got[0] = 0.02 * 1.6 + 0.04;
    try std.testing.expectEqual(@as(u32, 1), regressions(base, got));
}

test "a baseline line parses back from its own format" {
    var n: Numbers = @splat(0.5);
    n[3] = 0.25;
    var buf: [512]u8 = undefined;
    var w: Io.Writer = .fixed(&buf);
    try w.writeAll("fast field_noon");
    try format_numbers(&w, n);
    const got = parse_baseline_line(w.buffered()).?;
    try std.testing.expectEqualStrings("fast", got.mode);
    try std.testing.expectEqualStrings("field_noon", got.scene);
    try std.testing.expectEqual(@as(f32, 0.25), got.n[3]);
}
