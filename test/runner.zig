//! the headless scenario runner: plays a script and checks it against golden/<name>.txt

const std = @import("std");
const sim = @import("sim");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineDevMeter = @import("engine:dev/Meter.zig");
const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const options = @import("test_options");
pub const verify = @import("verify.zig");

pub const view = [2]f32{ 320, 180 };
const trace_every = 60;
const frames_per_tick_max = engine_audio_synth.rate / engine_shader_layout.ticks_per_second + 1;
const db_slack = 1.0;
const silent_slack = 0.05;
const lufs_slack = 0.5;
const still_ticks = 3 * engine_shader_layout.ticks_per_second;
const place_tiles = 6;
const bless_hint = "intended? rewrite the golden files: zig build test -Dbless";

pub const Outcome = struct {
    trace: []u8,
    sound: EngineDevMeter.Stretch,
    places: []u8,
    hash: u64,
    mix_ns: u64 = 0,
};

pub const Sink = struct {
    pcm: *std.Io.Writer,
    io: std.Io,
    calls: ?*std.Io.Writer = null,
    split: ?*Split = null,
};

pub const Split = struct {
    ambience: Side = .{},
    foreground: Side = .{},

    pub const Side = struct {
        loudness: EngineDevMeter.Loudness =
            .init(engine_audio_synth.rate, EngineAudioMixer.channels),
        peak: i32 = 0,

        fn add(self: *Side, out: []const i16) void {
            self.loudness.add(out);
            for (out) |sample| {
                self.peak = @max(self.peak, @as(i32, @intCast(@abs(@as(i32, sample)))));
            }
        }
    };
};

const Part = struct {
    mixer: *EngineAudioMixer,
    ambient: bool,

    const ambient_sounds = [_]sim.recipe.Id{
        .water, .buzz, .spark, .ping, .creak, .drip, .thunder, .thunder_near,
    };

    fn is_ambient(sound: sim.recipe.Id) bool {
        return std.mem.indexOfScalar(sim.recipe.Id, &ambient_sounds, sound) != null;
    }

    fn hear(self: Part, game: *const sim.Game) void {
        var queued = game.sounds.iterator();
        while (queued.next()) |entry| {
            if (is_ambient(entry.sound) != self.ambient) continue;
            self.mixer.play(@backingInt(entry.sound), entry.gain, entry.pan, entry.pitch);
        }
        if (!self.ambient) return;
        self.mixer.set_levels(&game.beds.values);
        for (game.calls.slice()) |call| self.mixer.play_call(call);
    }

    fn mix(self: Part, game: *const sim.Game, side: *Split.Side, out: []i16) void {
        self.hear(game);
        self.mixer.set_room(game.room);
        self.mixer.mix(out);
        side.add(out);
    }
};

pub fn run(gpa: std.mem.Allocator, name: []const u8, script: []const u8) !Outcome {
    return run_into(gpa, name, script, null);
}

pub fn run_into(
    gpa: std.mem.Allocator,
    name: []const u8,
    script: []const u8,
    sink: ?Sink,
) !Outcome {
    var game = sim.Game.init_plain();
    var control: sim.DevControl = .{};
    var reply_buf: [512]u8 = undefined;
    var trace: std.Io.Writer.Allocating = .init(gpa);
    errdefer trace.deinit();
    var places: std.Io.Writer.Allocating = .init(gpa);
    errdefer places.deinit();
    var place: Place = .{ .loudness = .init(engine_audio_synth.rate, EngineAudioMixer.channels) };
    var mixer: EngineAudioMixer = .init(sim.world_ambience_table.all);
    var amb_mixer: EngineAudioMixer = .init(sim.world_ambience_table.all);
    var fg_mixer: EngineAudioMixer = .init(sim.world_ambience_table.no_beds);
    var split_pcm: [frames_per_tick_max * EngineAudioMixer.channels]i16 = undefined;
    var meter: EngineDevMeter = .init(engine_audio_synth.rate, EngineAudioMixer.channels);
    var hash: std.hash.Wyhash = .init(0);
    var pcm: [frames_per_tick_max * EngineAudioMixer.channels]i16 = undefined;
    var mix_ns: u64 = 0;

    var lines = std.mem.splitScalar(u8, script, '\n');
    var line_no: usize = 0;
    while (lines.next()) |raw| {
        line_no += 1;
        const line = sim.DevControl.script_command(raw) orelse continue;
        if (scene_change(line)) try place.close(&places.writer);
        if (control.command(line, &game, view_of(&game), &reply_buf)) |reply| {
            if (std.mem.startsWith(u8, reply, "fail") or std.mem.startsWith(u8, reply, "err")) {
                std.log.err("{s}:{d}: {s} -> {s}", .{ name, line_no, line, reply });
                return error.ScenarioFailed;
            }
            continue;
        }
        if (control.probe != null) {
            std.log.err("{s}:{d}: {s} needs the live game", .{ name, line_no, line });
            return error.LiveOnlyCommand;
        }
        while (true) {
            game.step(control.actions());
            verify.all(&game) catch |err| {
                std.log.err("{s}:{d}: {s} broke at tick {d}", .{ name, line_no, line, game.tick });
                return err;
            };
            game.hear(&mixer);
            const out =
                pcm[0 .. EngineAudioMixer.tick_frames(game.tick) * EngineAudioMixer.channels];
            if (sink) |out_sink| {
                const start = std.Io.Clock.awake.now(out_sink.io);
                mixer.mix(out);
                mix_ns += @intCast(start.untilNow(out_sink.io, .awake).nanoseconds);
            } else mixer.mix(out);
            if (sink) |out_sink| if (out_sink.split) |split| {
                const count = out.len;
                const amb: Part = .{ .mixer = &amb_mixer, .ambient = true };
                const fg: Part = .{ .mixer = &fg_mixer, .ambient = false };
                amb.mix(&game, &split.ambience, split_pcm[0..count]);
                fg.mix(&game, &split.foreground, split_pcm[0..count]);
            };
            meter.add(out);
            place.add(&game, out);
            hash.update(std.mem.sliceAsBytes(out));
            if (sink) |out_sink| try out_sink.pcm.writeAll(std.mem.sliceAsBytes(out));
            if (sink) |out_sink| if (out_sink.calls) |writer| for (game.calls.slice()) |call| {
                const seconds =
                    @as(f32, @floatFromInt(game.tick)) / engine_shader_layout.ticks_per_second;
                const what = sim.world_ambience.call_name(call.call);
                try writer.print("{d:.1} {s} far={d} answers={d}\n", .{
                    seconds, what, call.far, call.answers,
                });
            };
            if (game.tick % trace_every == 0) {
                try trace_line(&trace.writer, &game, &control, &reply_buf);
            }
            if (control.ticked()) break;
        }
    }
    try trace_line(&trace.writer, &game, &control, &reply_buf);
    try place.close(&places.writer);
    const trace_text = try trace.toOwnedSlice();
    errdefer gpa.free(trace_text);
    return .{
        .trace = trace_text,
        .sound = meter.result(),
        .places = try places.toOwnedSlice(),
        .hash = hash.final(),
        .mix_ns = mix_ns,
    };
}

fn scene_change(line: []const u8) bool {
    var tokens = std.mem.tokenizeScalar(u8, line, ' ');
    return sim.DevControl.changes_scene(tokens.next() orelse return false);
}

const Place = struct {
    loudness: EngineDevMeter.Loudness,
    ticks: u32 = 0,
    moved: bool = false,
    feet: [4]i32 = @splat(0),
    name: []const u8 = "",
    hour: f32 = 0,
    weather: sim.world_weather.Kind = .clear,

    fn add(self: *Place, game: *const sim.Game, out: []const i16) void {
        const feet = game.player.feet();
        if (self.ticks == 0) {
            self.feet = feet;
            self.name = place_name(game);
            self.hour = game.hour();
            self.weather = game.weather().kind;
        }
        self.ticks += 1;
        self.moved = self.moved or !std.meta.eql(feet, self.feet);
        if (!self.moved) self.loudness.add(out);
    }

    fn close(self: *Place, writer: *std.Io.Writer) !void {
        defer self.* = .{ .loudness = .init(engine_audio_synth.rate, EngineAudioMixer.channels) };
        if (self.moved or self.ticks < still_ticks) return;
        const lufs = self.loudness.integrated() orelse return;
        try writer.print("loudness place={s} hour={d:.1} weather={t} lufs={d:.1}\n", .{
            self.name, self.hour, self.weather, lufs,
        });
    }
};

fn place_name(game: *const sim.Game) []const u8 {
    const feet = game.player.feet();
    const corner: @Vector(2, f32) = @floatFromInt(@Vector(2, i32){ feet[0], feet[1] });
    const near = sim.overworld.baked.near[sim.overworld.tile_index(corner)];
    var best: ?usize = null;
    for (near, 0..) |distance, index| {
        if (distance <= place_tiles and (best == null or distance < near[best.?])) best = index;
    }
    const place_index = best orelse return "field";
    return @tagName(@as(sim.world_ground.Place, @fromBackingInt(@intCast(place_index))));
}

fn trace_line(
    writer: *std.Io.Writer,
    game: *const sim.Game,
    control: *const sim.DevControl,
    reply_buf: []u8,
) !void {
    try writer.print("{s}\n", .{sim.DevControl.state(game, control, view_of(game), reply_buf)});
}

fn view_of(game: *const sim.Game) sim.DevControl.View {
    const focus = sim.view_camera.focus(&game.player, .{});
    return .{ .cam = sim.overworld.camera(focus, view), .size = view };
}

fn golden(gpa: std.mem.Allocator, name: []const u8, outcome: Outcome) ![]u8 {
    const sound_stats = outcome.sound;
    return std.fmt.allocPrint(gpa, "# golden for test/sim/{s}.txt: the state every " ++
        "{d} ticks and at the end, then the sound (headless mix)\n# " ++ bless_hint ++
        "\n{s}sound rms_db={d:.1} peak_db={d:.1} silent={d:.2} clipped={d} clicks={d}\n{s}", .{
        name,
        trace_every,
        outcome.trace,
        sound_stats.rms_db,
        sound_stats.peak_db,
        sound_stats.silent,
        sound_stats.clipped,
        sound_stats.clicks,
        outcome.places,
    });
}

pub fn check(name: []const u8, script: []const u8, want: []const u8) !void {
    const gpa = std.testing.allocator;
    const first_run = try run(gpa, name, script);
    defer gpa.free(first_run.trace);
    defer gpa.free(first_run.places);
    const second_run = try run(gpa, name, script);
    defer gpa.free(second_run.trace);
    defer gpa.free(second_run.places);
    if (!std.mem.eql(u8, first_run.trace, second_run.trace) or first_run.hash != second_run.hash) {
        std.log.err("{s}: two runs of the same scenario differ (trace or sound)", .{name});
        return error.NotDeterministic;
    }
    const got = try golden(gpa, name, first_run);
    defer gpa.free(got);
    if (options.bless) {
        const path = try std.fmt.allocPrint(gpa, "{s}/{s}.txt", .{ options.golden_dir, name });
        defer gpa.free(path);
        try std.Io.Dir.cwd().writeFile(std.testing.io, .{ .sub_path = path, .data = got });
        return;
    }
    if (first_diff(want, got)) |diff| {
        std.log.err("{s}: golden line {d} differs\n  want {s}\n  got  {s}\n{s}", .{
            name, diff.line, diff.want, diff.got, bless_hint,
        });
        return error.GoldenMismatch;
    }
}

const Diff = struct { line: usize, want: []const u8, got: []const u8 };

fn first_diff(want: []const u8, got: []const u8) ?Diff {
    var want_lines = std.mem.splitScalar(u8, want, '\n');
    var got_lines = std.mem.splitScalar(u8, got, '\n');
    var line: usize = 0;
    while (true) {
        line += 1;
        const want_line = want_lines.next();
        const got_line = got_lines.next();
        if (want_line == null and got_line == null) return null;
        const want_text = want_line orelse "";
        const got_text = got_line orelse "";
        const want_comment = std.mem.startsWith(u8, want_text, "#");
        const got_comment = std.mem.startsWith(u8, got_text, "#");
        if (want_comment and got_comment) continue;
        const sounds = std.mem.startsWith(u8, want_text, "sound ") and
            std.mem.startsWith(u8, got_text, "sound ");
        const ok = if (sounds)
            sound_close(want_text, got_text)
        else
            lufs_close(want_text, got_text) orelse std.mem.eql(u8, want_text, got_text);
        if (!ok) return .{ .line = line, .want = want_text, .got = got_text };
    }
}

fn sound_close(want: []const u8, got: []const u8) bool {
    const fields = [_]struct { []const u8, f64 }{
        .{ "rms_db", db_slack },     .{ "peak_db", db_slack },
        .{ "silent", silent_slack }, .{ "clipped", 0 },
        .{ "clicks", 0 },
    };
    for (fields) |field| {
        const want_value = number(want, field[0]) orelse return false;
        const got_value = number(got, field[0]) orelse return false;
        if (@abs(want_value - got_value) > field[1]) return false;
    }
    return true;
}

fn lufs_close(want: []const u8, got: []const u8) ?bool {
    const key = " lufs=";
    if (!std.mem.startsWith(u8, want, "loudness ")) return null;
    if (!std.mem.startsWith(u8, got, "loudness ")) return null;
    const want_at = std.mem.lastIndexOf(u8, want, key) orelse return false;
    const got_at = std.mem.lastIndexOf(u8, got, key) orelse return false;
    if (!std.mem.eql(u8, want[0..want_at], got[0..got_at])) return false;
    const want_value = number(want, "lufs") orelse return false;
    const got_value = number(got, "lufs") orelse return false;
    return @abs(want_value - got_value) <= lufs_slack;
}

fn number(line: []const u8, key: []const u8) ?f64 {
    var tokens = std.mem.tokenizeScalar(u8, line, ' ');
    while (tokens.next()) |pair| {
        if (pair.len > key.len and pair[key.len] == '=' and std.mem.startsWith(u8, pair, key))
            return std.fmt.parseFloat(f64, pair[key.len + 1 ..]) catch null;
    }
    return null;
}

test "golden sound lines match within the slack, state lines exactly" {
    const want = "tick=60 x=1\nsound rms_db=-20.0 peak_db=-3.0 silent=0.40 clipped=0 clicks=0\n";
    const testing = std.testing;
    const close = "tick=60 x=1\nsound rms_db=-20.6 peak_db=-2.5 silent=0.43 clipped=0 clicks=0\n";
    try testing.expect(first_diff(want, close) == null);
    const moved = "tick=60 x=2\nsound rms_db=-20.0 peak_db=-3.0 silent=0.40 clipped=0 clicks=0\n";
    try testing.expectEqual(@as(usize, 1), first_diff(want, moved).?.line);
    const quiet = "tick=60 x=1\nsound rms_db=-22.0 peak_db=-3.0 silent=0.40 clipped=0 clicks=0\n";
    try testing.expectEqual(@as(usize, 2), first_diff(want, quiet).?.line);
    const click = "tick=60 x=1\nsound rms_db=-20.0 peak_db=-3.0 silent=0.40 clipped=0 clicks=1\n";
    try testing.expectEqual(@as(usize, 2), first_diff(want, click).?.line);
    try testing.expectEqual(@as(usize, 3), first_diff(want, close ++ "extra").?.line);
    const forest = "loudness place=forest hour=12.0 weather=clear lufs=-30.0\n";
    const near = "loudness place=forest hour=12.0 weather=clear lufs=-30.4\n";
    try testing.expect(first_diff(forest, near) == null);
    const louder = "loudness place=forest hour=12.0 weather=clear lufs=-29.4\n";
    try testing.expectEqual(@as(usize, 1), first_diff(forest, louder).?.line);
    const pond = "loudness place=water hour=12.0 weather=clear lufs=-30.0\n";
    try testing.expectEqual(@as(usize, 1), first_diff(forest, pond).?.line);
}

test {
    _ = verify;
}
