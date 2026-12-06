//! the sfx adpcm and int mixer trial: blind a/b clips for the review page, sizes and mix times

const std = @import("std");
const engine = @import("engine");
const sounds = @import("sounds");
const Mixer = engine.Mixer;
const adpcm = Mixer.adpcm;
const rate = engine.synth.rate;
const channels = Mixer.channels;
const tick_frames = rate / 60;
const tail_frames = rate * 3 / 10;

const pcm_all align(@alignOf(i16)) = @embedFile("sfx_pcm").*;

fn sound_of(i: usize) []const i16 {
    const all: []const i16 = std.mem.bytesAsSlice(i16, &pcm_all);
    return all[sounds.offsets[i]..sounds.offsets[i + 1]];
}

fn wav(gpa: std.mem.Allocator, pcm: []const i16) ![]u8 {
    const data = std.mem.sliceAsBytes(pcm);
    const out = try gpa.alloc(u8, 44 + data.len);
    const h = out[0..44];
    h.* = @splat(0);
    @memcpy(h[0..4], "RIFF");
    std.mem.writeInt(u32, h[4..8], @intCast(36 + data.len), .little);
    @memcpy(h[8..16], "WAVEfmt ");
    std.mem.writeInt(u32, h[16..20], 16, .little);
    std.mem.writeInt(u16, h[20..22], 1, .little);
    std.mem.writeInt(u16, h[22..24], channels, .little);
    std.mem.writeInt(u32, h[24..28], rate, .little);
    std.mem.writeInt(u32, h[28..32], rate * channels * 2, .little);
    std.mem.writeInt(u16, h[32..34], channels * 2, .little);
    std.mem.writeInt(u16, h[34..36], 16, .little);
    @memcpy(h[36..40], "data");
    std.mem.writeInt(u32, h[40..44], @intCast(data.len), .little);
    @memcpy(out[44..], data);
    return out;
}

// a voice through a fresh mixer, tick by tick, its echo tail after; returns ns spent mixing
fn render(io: std.Io, m: *Mixer, out: []i16) u64 {
    var ns: u64 = 0;
    var at: usize = 0;
    while (at < out.len) {
        const n = @min(tick_frames * channels, out.len - at);
        const start = std.Io.Clock.awake.now(io);
        m.mix(out[at..][0..n]);
        ns += @intCast(start.untilNow(io, .awake).nanoseconds);
        at += n;
    }
    return ns;
}

const Note = struct { lufs: f32, peak_db: f32, clicks: u64 };

fn note_of(pcm: []const i16) Note {
    var loud: engine.Meter.Loudness = .init(rate, channels);
    loud.add(pcm);
    var meter: engine.Meter = .init(rate, channels);
    meter.add(pcm);
    var peak: i32 = 1;
    for (pcm) |s| peak = @max(peak, @as(i32, @intCast(@abs(@as(i32, s)))));
    return .{
        .lufs = loud.integrated() orelse -99,
        .peak_db = 20 * @log10(@as(f32, @floatFromInt(peak)) / 32767),
        .clicks = meter.result().clicks,
    };
}

const Step = struct { name: []const u8, snr: f64, a: []const u8, b: []const u8, key: []const u8 };

// scenes for the mixer: a few sounds at once, panned, pitched, in a room
const Scene = struct { name: []const u8, room: Mixer.Room, plays: []const [4]i32, ticks: u32 };
const scenes = [_]Scene{
    .{ .name = "open_field", .room = .{}, .ticks = 240, .plays = &.{
        .{ 0, 0, 255, 0 },   .{ 20, 5, 200, -60 },  .{ 40, 9, 255, 60 },
        .{ 60, 14, 180, 0 }, .{ 90, 20, 255, -30 }, .{ 120, 30, 230, 30 },
    } },
    .{ .name = "cave_long_echo", .room = .{
        .delay_ms = 220,
        .feedback = 0.6,
        .wet = 0.5,
        .damp = 0.4,
    }, .ticks = 300, .plays = &.{
        .{ 0, 3, 255, 0 }, .{ 50, 11, 220, 40 }, .{ 110, 25, 255, -40 },
    } },
    .{ .name = "loud_stack_limiter", .room = .{}, .ticks = 180, .plays = &.{
        .{ 0, 1, 255, 0 }, .{ 0, 2, 255, 0 }, .{ 0, 4, 255, 0 },
        .{ 0, 6, 255, 0 }, .{ 2, 7, 255, 0 }, .{ 2, 8, 255, 0 },
    } },
};

fn play_scene(io: std.Io, m: *Mixer, s: Scene, out: []i16) u64 {
    m.set_room(s.room);
    m.room_now = s.room;
    var ns: u64 = 0;
    for (0..s.ticks) |t| {
        for (s.plays) |p| if (p[0] == t) {
            const i: usize = @intCast(@mod(p[1], @as(i32, @intCast(sounds.offsets.len - 1))));
            m.play(sound_of(i), @intCast(p[2]), @intCast(p[3]), 0);
        };
        ns += render(io, m, out[t * tick_frames * channels ..][0 .. tick_frames * channels]);
    }
    return ns;
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.arena.allocator();
    const args = try init.minimal.args.toSlice(gpa);
    if (args.len != 2) return error.Usage;
    const cwd = std.Io.Dir.cwd();
    try cwd.createDirPath(io, args[1]);
    var dir = try cwd.openDir(io, args[1], .{});
    defer dir.close(io);
    try dir.createDirPath(io, "clips");
    var rng: std.Random.DefaultPrng = .init(20261206);
    const random = rng.random();
    var steps: std.ArrayList(Step) = .empty;
    var pcm_bytes: usize = 0;
    var adpcm_bytes: usize = 0;
    var ns = [2]u64{ 0, 0 };
    var frames_mixed: u64 = 0;
    const names = std.meta.fieldNames(sounds.Sfx);
    for (names, 0..) |name, i| {
        const pcm = sound_of(i);
        const data = try gpa.alloc(u8, adpcm.bytes_of(pcm.len));
        adpcm.encode(pcm, data);
        pcm_bytes += pcm.len * 2;
        adpcm_bytes += data.len;
        var outs: [2][]i16 = undefined;
        for (&outs, 0..) |*o, codec| {
            o.* = try gpa.alloc(i16, (pcm.len + tail_frames) * channels);
            var m: Mixer = .{};
            if (codec == 0) m.play(pcm, Mixer.full, 0, 0) else {
                m.play_adpcm(data, @intCast(pcm.len), Mixer.full, 0, 0);
            }
            ns[codec] += render(io, &m, o.*);
        }
        frames_mixed += pcm.len + tail_frames;
        var signal: f64 = 1;
        var noise: f64 = 1e-9;
        for (outs[0], outs[1]) |x, y| {
            const fx: f64 = @floatFromInt(x);
            const d = fx - @as(f64, @floatFromInt(y));
            signal += fx * fx;
            noise += d * d;
        }
        const swap = random.boolean();
        const sides: [2][]const u8 = if (swap) .{ "adpcm", "pcm" } else .{ "pcm", "adpcm" };
        const files = [2][]const u8{
            try std.fmt.allocPrint(gpa, "clips/{s}_a.wav", .{name}),
            try std.fmt.allocPrint(gpa, "clips/{s}_b.wav", .{name}),
        };
        const order: [2]usize = if (swap) .{ 1, 0 } else .{ 0, 1 };
        for (files, order) |f, which| {
            try dir.writeFile(io, .{ .sub_path = f, .data = try wav(gpa, outs[which]) });
        }
        try steps.append(gpa, .{
            .name = name,
            .snr = 10 * @log10(signal / noise),
            .a = try text_of(gpa, outs[order[0]]),
            .b = try text_of(gpa, outs[order[1]]),
            .key = try std.fmt.allocPrint(gpa, "a={s} b={s}", .{ sides[0], sides[1] }),
        });
    }
    std.mem.sort(Step, steps.items, {}, worse);

    var mix_lines: std.Io.Writer.Allocating = .init(gpa);
    var scene_steps: std.ArrayList(Step) = .empty;
    var scene_ns = [2]u64{ 0, 0 };
    for (scenes) |s| {
        var outs: [2][]i16 = undefined;
        for (&outs, 0..) |*o, math| {
            o.* = try gpa.alloc(i16, s.ticks * tick_frames * channels);
            var m: Mixer = .{};
            m.set_math(if (math == 0) .float else .int);
            scene_ns[math] += play_scene(io, &m, s, o.*);
        }
        var worst: i32 = 0;
        for (outs[0], outs[1]) |x, y| {
            worst = @max(worst, @as(i32, @intCast(@abs(@as(i32, x) - y))));
        }
        const swap = random.boolean();
        const order: [2]usize = if (swap) .{ 1, 0 } else .{ 0, 1 };
        for ([_][]const u8{ "a", "b" }, order) |side, which| {
            const f = try std.fmt.allocPrint(gpa, "clips/mix_{s}_{s}.wav", .{ s.name, side });
            try dir.writeFile(io, .{ .sub_path = f, .data = try wav(gpa, outs[which]) });
        }
        try mix_lines.writer.print("{s} worst_diff={d}\n", .{ s.name, worst });
        try scene_steps.append(gpa, .{
            .name = s.name,
            .snr = @floatFromInt(worst),
            .a = try text_of(gpa, outs[order[0]]),
            .b = try text_of(gpa, outs[order[1]]),
            .key = if (swap) "a=int b=float" else "a=float b=int",
        });
    }

    var key: std.Io.Writer.Allocating = .init(gpa);
    var page: std.Io.Writer.Allocating = .init(gpa);
    const w = &page.writer;
    try w.writeAll("<!doctype html>\n<html><head><meta charset=\"utf-8\">" ++
        "<link rel=\"stylesheet\" href=\"review.css\"></head>\n<body><main></main>\n<script>\n" ++
        "const title = 'sfx adpcm and the int mixer: blind a | b';\nconst questions = [\n");
    for (scene_steps.items, 0..) |s, n| {
        try key.writer.print("{d} mix {s} {s} worst_diff={d}\n", .{ n + 1, s.name, s.key, s.snr });
        try question(w, "mix", s, "mixer float | int (blind): the same scene through " ++
            "both buses. " ++
            "Hear a difference in the echo tail or the loud stack? answer a, b or same");
    }
    for (steps.items, scene_steps.items.len + 1..) |s, n| {
        try key.writer.print("{d} {s} {s} snr_db={d:.1}\n", .{ n, s.name, s.key, s.snr });
        try question(w, "", s, "pcm | adpcm (blind), worst codec error first: hiss in quiet " ++
            "tails, buzz on pulse edges? answer a, b or same; " ++
            "same on the first ones covers the rest");
    }
    try w.writeAll("];\n</script>\n<script src=\"review.js\"></script>\n</body></html>\n");
    try dir.writeFile(io, .{ .sub_path = "index.html", .data = page.written() });
    try dir.writeFile(io, .{ .sub_path = "key.txt", .data = key.written() });

    const per_tick = struct {
        fn f(n: u64, frames: u64) f64 {
            const ticks = @as(f64, @floatFromInt(frames)) / tick_frames;
            return @as(f64, @floatFromInt(n)) / 1000 / ticks;
        }
    }.f;
    var scene_frames: u64 = 0;
    for (scenes) |s| scene_frames += s.ticks * tick_frames;
    std.debug.print(
        \\sfx pcm_bytes={d} adpcm_bytes={d} ({d:.1}%)
        \\voice us_a_tick pcm={d:.2} adpcm={d:.2} (one voice, float bus)
        \\bus us_a_tick float={d:.2} int={d:.2} (scenes)
        \\mixer_bytes={d} echo_float={d} echo_int={d}
        \\{s}
    , .{
        pcm_bytes,
        adpcm_bytes,
        @as(f64, @floatFromInt(adpcm_bytes)) * 100 / @as(f64, @floatFromInt(pcm_bytes)),
        per_tick(ns[0], frames_mixed),
        per_tick(ns[1], frames_mixed),
        per_tick(scene_ns[0], scene_frames),
        per_tick(scene_ns[1], scene_frames),
        @sizeOf(Mixer),
        4 * (rate / 4),
        2 * (rate / 4),
        mix_lines.written(),
    });
}

fn worse(_: void, a: Step, b: Step) bool {
    return a.snr < b.snr;
}

fn text_of(gpa: std.mem.Allocator, pcm: []const i16) ![]const u8 {
    const n = note_of(pcm);
    return std.fmt.allocPrint(gpa, "lufs {d:.1} peak {d:.1} db clicks {d}", .{
        n.lufs, n.peak_db, n.clicks,
    });
}

fn question(w: *std.Io.Writer, prefix: []const u8, s: Step, look: []const u8) !void {
    const sep = if (prefix.len > 0) "_" else "";
    const why = "kb/perf.txt: sfx pcm to adpcm, the mixer bus to integers; your ear decides";
    const pane = "{{ \"label\": \"{s}\", \"audio\": \"clips/{s}{s}{s}_{s}.wav\", " ++
        "\"text\": \"{s}\" }}";
    try w.print("{{ \"id\": \"{s}{s}{s}\", \"title\": \"{s}\", \"look\": \"{s}\", " ++
        "\"why\": \"{s}\", \"cell\": [1, 1], \"frames\": 1, \"ms\": 170, \"hold\": 0, " ++
        "\"tabs\": [{{ \"name\": \"listen\", \"panes\": [", .{
        prefix, sep, s.name, s.name, look, why,
    });
    try w.print(pane ++ ", " ++ pane ++ "] }}] }},\n", .{
        "a", prefix, sep, s.name, "a", s.a, "b", prefix, sep, s.name, "b", s.b,
    });
}
