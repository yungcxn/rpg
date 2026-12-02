// runs a scenario file headless: same commands as the control socket, steps run instantly,
// verifiers check every tick, any `fail` or `err` reply fails the run. every run also
// renders its sound offline (the game's mixer, no device) and keeps a trace: the state
// line every `trace_every` ticks. `check` runs a scenario twice (same trace, same sound
// bit for bit) and holds both against its golden file (tests/golden/<name>.txt)
const std = @import("std");
const sim = @import("sim");
const engine = @import("engine");
const options = @import("test_options");
const verify = @import("verify.zig");

pub const view = [2]f32{ 320, 180 };
const trace_every = 60;
const rate = engine.synth.rate;
const tps = sim.Game.ticks_per_second;
const frames_per_tick_max = rate / tps + 1;
// a golden sound line still matches within these
const db_slack = 1.0;
const silent_slack = 0.05;
const bless_hint = "intended? rewrite the golden files: zig build test -Dbless";

pub const Outcome = struct {
    trace: []u8,
    sound: engine.Meter.Stretch,
    // of every sample of the mix
    hash: u64,
};

pub fn run(gpa: std.mem.Allocator, name: []const u8, script: []const u8) !Outcome {
    var game = sim.Game.init(&sim.world.overworld);
    var ctl: sim.control.Control = .{};
    var buf: [512]u8 = undefined;
    var trace: std.Io.Writer.Allocating = .init(gpa);
    errdefer trace.deinit();
    var mixer: engine.Mixer = .{};
    mixer.set_beds(&sim.ambience.beds.values);
    var meter: engine.Meter = .init(rate, engine.Mixer.channels);
    var hash: std.hash.Wyhash = .init(0);
    var pcm: [frames_per_tick_max * engine.Mixer.channels]i16 = undefined;

    var lines = std.mem.splitScalar(u8, script, '\n');
    var line_no: usize = 0;
    while (lines.next()) |raw| {
        line_no += 1;
        const line = sim.control.script_command(raw) orelse continue;
        if (ctl.command(line, &game, view_of(&game), &buf)) |reply| {
            if (std.mem.startsWith(u8, reply, "fail") or std.mem.startsWith(u8, reply, "err")) {
                std.log.err("{s}:{d}: {s} -> {s}", .{ name, line_no, line, reply });
                return error.ScenarioFailed;
            }
            continue;
        }
        if (ctl.probe_pending) {
            std.log.err("{s}:{d}: {s} needs the live game", .{ name, line_no, line });
            return error.LiveOnlyCommand;
        }
        while (true) {
            game.step(ctl.actions());
            verify.all(&game) catch |err| {
                std.log.err("{s}:{d}: {s} broke at tick {d}", .{ name, line_no, line, game.tick });
                return err;
            };
            game.hear(&mixer);
            const out = pcm[0 .. frames_in(game.tick) * engine.Mixer.channels];
            mixer.mix(out);
            meter.add(out);
            hash.update(std.mem.sliceAsBytes(out));
            if (game.tick % trace_every == 0) try trace_line(&trace.writer, &game, &ctl, &buf);
            if (ctl.ticked()) break;
        }
    }
    try trace_line(&trace.writer, &game, &ctl, &buf);
    return .{ .trace = try trace.toOwnedSlice(), .sound = meter.result(), .hash = hash.final() };
}

fn trace_line(
    w: *std.Io.Writer,
    game: *const sim.Game,
    ctl: *const sim.control.Control,
    buf: []u8,
) !void {
    try w.print("{s}\n", .{sim.control.state(game, ctl, view_of(game), buf)});
}

fn view_of(game: *const sim.Game) sim.control.View {
    return .{ .cam = sim.scene.camera(sim.scene.focus(game), view), .view = view };
}

// sample frames of tick `t` (1 based): whole seconds come out at exactly `rate`
fn frames_in(t: u64) usize {
    return @intCast(t * rate / tps - (t - 1) * rate / tps);
}

// the golden file's text for an outcome
fn golden(gpa: std.mem.Allocator, name: []const u8, o: Outcome) ![]u8 {
    const s = o.sound;
    return std.fmt.allocPrint(gpa, "# golden for tests/scenarios/{s}.txt: the state every " ++
        "{d} ticks and at the end, then the sound (headless mix)\n# " ++ bless_hint ++
        "\n{s}sound rms_db={d:.1} peak_db={d:.1} silent={d:.2} clipped={d} clicks={d}\n", .{
        name, trace_every, o.trace, s.rms_db, s.peak_db, s.silent, s.clipped, s.clicks,
    });
}

pub fn check(name: []const u8, script: []const u8, want: []const u8) !void {
    const gpa = std.testing.allocator;
    const a = try run(gpa, name, script);
    defer gpa.free(a.trace);
    const b = try run(gpa, name, script);
    defer gpa.free(b.trace);
    if (!std.mem.eql(u8, a.trace, b.trace) or a.hash != b.hash) {
        std.log.err("{s}: two runs of the same scenario differ (trace or sound)", .{name});
        return error.NotDeterministic;
    }
    const got = try golden(gpa, name, a);
    defer gpa.free(got);
    if (options.bless) {
        const path = try std.fmt.allocPrint(gpa, "{s}/{s}.txt", .{ options.golden_dir, name });
        defer gpa.free(path);
        try std.Io.Dir.cwd().writeFile(std.testing.io, .{ .sub_path = path, .data = got });
        return;
    }
    if (first_diff(want, got)) |d| {
        std.log.err("{s}: golden line {d} differs\n  want {s}\n  got  {s}\n{s}", .{
            name, d.line, d.want, d.got, bless_hint,
        });
        return error.GoldenMismatch;
    }
}

const Diff = struct { line: usize, want: []const u8, got: []const u8 };

// line by line: state lines exact, the sound line within the slack, comments skipped
fn first_diff(want: []const u8, got: []const u8) ?Diff {
    var w = std.mem.splitScalar(u8, want, '\n');
    var g = std.mem.splitScalar(u8, got, '\n');
    var line: usize = 0;
    while (true) {
        line += 1;
        const wl = w.next();
        const gl = g.next();
        if (wl == null and gl == null) return null;
        const a = wl orelse "";
        const b = gl orelse "";
        if (std.mem.startsWith(u8, a, "#") and std.mem.startsWith(u8, b, "#")) continue;
        const sounds = std.mem.startsWith(u8, a, "sound ") and std.mem.startsWith(u8, b, "sound ");
        const ok = if (sounds) sound_close(a, b) else std.mem.eql(u8, a, b);
        if (!ok) return .{ .line = line, .want = a, .got = b };
    }
}

fn sound_close(want: []const u8, got: []const u8) bool {
    const fields = [_]struct { []const u8, f64 }{
        .{ "rms_db", db_slack },     .{ "peak_db", db_slack },
        .{ "silent", silent_slack }, .{ "clipped", 0 },
        .{ "clicks", 0 },
    };
    for (fields) |f| {
        const a = number(want, f[0]) orelse return false;
        const b = number(got, f[0]) orelse return false;
        if (@abs(a - b) > f[1]) return false;
    }
    return true;
}

fn number(line: []const u8, key: []const u8) ?f64 {
    var it = std.mem.tokenizeScalar(u8, line, ' ');
    while (it.next()) |kv| {
        if (kv.len > key.len and kv[key.len] == '=' and std.mem.startsWith(u8, kv, key))
            return std.fmt.parseFloat(f64, kv[key.len + 1 ..]) catch null;
    }
    return null;
}

test "a second of ticks renders exactly a second of sound" {
    var n: usize = 0;
    for (1..tps + 1) |t| n += frames_in(t);
    try std.testing.expectEqual(@as(usize, rate), n);
}

test "golden sound lines match within the slack, state lines exactly" {
    const want = "tick=60 x=1\nsound rms_db=-20.0 peak_db=-3.0 silent=0.40 clipped=0 clicks=0\n";
    const t = std.testing;
    const close = "tick=60 x=1\nsound rms_db=-20.6 peak_db=-2.5 silent=0.43 clipped=0 clicks=0\n";
    try t.expect(first_diff(want, close) == null);
    const moved = "tick=60 x=2\nsound rms_db=-20.0 peak_db=-3.0 silent=0.40 clipped=0 clicks=0\n";
    try t.expectEqual(@as(usize, 1), first_diff(want, moved).?.line);
    const quiet = "tick=60 x=1\nsound rms_db=-22.0 peak_db=-3.0 silent=0.40 clipped=0 clicks=0\n";
    try t.expectEqual(@as(usize, 2), first_diff(want, quiet).?.line);
    const click = "tick=60 x=1\nsound rms_db=-20.0 peak_db=-3.0 silent=0.40 clipped=0 clicks=1\n";
    try t.expectEqual(@as(usize, 2), first_diff(want, click).?.line);
    try t.expectEqual(@as(usize, 3), first_diff(want, close ++ "extra").?.line);
}
