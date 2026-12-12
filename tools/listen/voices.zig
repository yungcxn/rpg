//! the voices as clips for zig build listen, with typing timings for review pages

const std = @import("std");
const engine = @import("engine");
const sim = @import("sim");
const wav = @import("wav.zig");

const read_ticks = engine.layout.ticks_per_second / 2;
const max_pages = 8;

const Demo = struct { name: []const u8, said: []const *const sim.dialogue.Speech };

fn person(comptime pages: []const []const u8, row: *const sim.speakers.Row) sim.dialogue.Speech {
    return .{ .who = "Person", .voice = .person, .speaker = row, .pages = pages };
}

const low: sim.speakers.Row = blk: {
    var r = sim.speakers.person;
    r.semis = -7;
    break :blk r;
};
const princess = person(
    sim.dialogue.princess.pages ++ sim.dialogue.signs.values[1].pages,
    &sim.speakers.person,
);
const other = person(
    sim.dialogue.signs.values[2].pages ++ sim.dialogue.signs.values[3].pages,
    &low,
);
const demos = [_]Demo{
    .{ .name = "people", .said = &.{ &princess, &other } },
    .{ .name = "sign", .said = &.{&sim.dialogue.signs.values[0]} },
    .{ .name = "dish", .said = &.{&sim.dialogue.signs.values[3]} },
    .{ .name = "mob", .said = &.{&sim.dialogue.vending_empty} },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    for (&demos) |*demo| {
        var samples = try wav.begin(gpa);
        defer samples.deinit();
        var typing: std.Io.Writer.Allocating = .init(gpa);
        defer typing.deinit();
        const r = try play(demo.said, &samples.writer, &typing.writer);
        const all = wav.finish(&samples);
        var name_buf: [64]u8 = undefined;
        const wav_name = try std.fmt.bufPrint(&name_buf, "voice_{s}.wav", .{demo.name});
        try out.writeFile(io, .{ .sub_path = wav_name, .data = all });
        var json_buf: [64]u8 = undefined;
        const json_name = try std.fmt.bufPrint(&json_buf, "voice_{s}.typing.json", .{demo.name});
        try out.writeFile(io, .{ .sub_path = json_name, .data = typing.written() });
        const at = lines.end;
        try lines.print("{s} lufs={d:.1} voice_lufs={d:.1} peak_db={d:.1} clicks={d}\n", .{
            wav_name, r.lufs, r.voice_lufs, r.sound.peak_db, r.sound.clicks,
        });
        std.debug.print("{s}", .{lines.buffered()[at..]});
    }
}

const Result = struct { lufs: f32, voice_lufs: f32, sound: engine.Meter.Stretch };

const Page = struct { from: u64 = 0, to: u64 = 0, at: [256]u64 = @splat(0) };

fn play(
    said: []const *const sim.dialogue.Speech,
    pcm_out: *std.Io.Writer,
    typing: *std.Io.Writer,
) !Result {
    var all_pages: usize = 0;
    for (said) |sp| all_pages += sp.pages.len;
    std.debug.assert(all_pages <= max_pages);
    var g = sim.Game.init(&sim.overworld.baked);
    g.set_hour(12);
    g.weather_forced = .{ .kind = .clear, .strength = 1 };
    const pr = g.overworld.princess;
    g.player.pos = .{ pr[0] - 13, pr[1] };
    g.player.dir = .right;
    var mixer: engine.Mixer = .{};
    mixer.set_beds(&sim.beds.beds.values);
    var alone: engine.Mixer = .{};
    var meter: engine.Meter = .init(engine.synth.rate, engine.Mixer.channels);
    var loud: engine.Meter.Loudness = .init(engine.synth.rate, engine.Mixer.channels);
    var voice_loud: engine.Meter.Loudness = .init(engine.synth.rate, engine.Mixer.channels);
    var pages: [max_pages]Page = @splat(.{});
    var pcm: [engine.Mixer.tick_frames_most * engine.Mixer.channels]i16 = undefined;
    var solo: [engine.Mixer.tick_frames_most * engine.Mixer.channels]i16 = undefined;
    var tick: u64 = 0;
    var idle: u32 = 0;
    var gap: u32 = 0;
    var next: usize = 0;
    var base: usize = 0;
    while (true) : (tick += 1) {
        var act: sim.controls.Actions = .empty;
        if (g.talk) |t| {
            gap = 0;
            idle = if (t.done()) idle + 1 else 0;
            if (idle == read_ticks) act = .initOne(.interact);
        } else {
            gap += 1;
            const wait: u32 = if (next == 0) engine.layout.ticks_per_second else read_ticks;
            if (next < said.len and gap >= wait) act = .initOne(.interact);
            if (next == said.len and gap >= engine.layout.ticks_per_second) break;
        }
        const page_was: ?u8 = if (g.talk) |t| t.page else null;
        const shown_was = if (g.talk) |t| t.text().len else 0;
        g.step(act);
        if (page_was == null and g.talk != null) {
            g.talk.?.speech = said[next];
            if (next > 0) base += said[next - 1].pages.len;
            next += 1;
            pages[base].from = tick;
        }
        if (g.talk) |t| {
            if (page_was != null and page_was.? != t.page) {
                pages[base + page_was.?].to = tick;
                pages[base + t.page].from = tick;
            }
            const now = t.text().len;
            if (now > shown_was and page_was == t.page) {
                for (shown_was..now) |i| pages[base + t.page].at[i] = tick;
            }
        } else if (page_was) |p| pages[base + p].to = tick;
        g.hear(&mixer);
        var it = g.sounds.as_set().intersectWith(sim.speakers.sounds).iterator();
        while (it.next()) |s| {
            const fired = &g.sounds;
            const clip = sim.sfx.clip(s);
            alone.play(clip, fired.of(s).?.gain, fired.of(s).?.pan, fired.of(s).?.pitch);
        }
        const frames = engine.Mixer.tick_frames(g.tick);
        const out = pcm[0 .. frames * engine.Mixer.channels];
        mixer.mix(out);
        meter.add(out);
        loud.add(out);
        const just_voice = solo[0 .. frames * engine.Mixer.channels];
        alone.mix(just_voice);
        voice_loud.add(just_voice);
        try pcm_out.writeAll(std.mem.sliceAsBytes(out));
    }
    try json(typing, said, &pages);
    return .{
        .lufs = loud.integrated() orelse -std.math.inf(f32),
        .voice_lufs = voice_loud.integrated() orelse -std.math.inf(f32),
        .sound = meter.result(),
    };
}

fn json(
    w: *std.Io.Writer,
    said: []const *const sim.dialogue.Speech,
    pages: *const [max_pages]Page,
) !void {
    try w.print("{{\"tps\":{d},\"pages\":[", .{engine.layout.ticks_per_second});
    var k: usize = 0;
    for (said) |sp| for (sp.pages) |page| {
        const p = pages[k];
        if (k > 0) try w.writeByte(',');
        k += 1;
        try w.print("{{\"from\":{d},\"to\":{d},\"text\":\"", .{ p.from, p.to });
        for (page) |ch| switch (ch) {
            '*', '_' => {},
            '\n' => try w.writeAll("\\n"),
            '"', '\\' => try w.print("\\{c}", .{ch}),
            else => try w.writeByte(ch),
        };
        try w.writeAll("\",\"style\":\"");
        var s: sim.text.Style = .plain;
        for (page) |ch| {
            if (sim.text.marker(ch)) |m| {
                s = sim.text.layout.toggle(s, m);
                continue;
            }
            try w.writeByte(switch (s) {
                .plain => 'p',
                .bold => 'b',
                .cursive => 'c',
            });
        }
        try w.writeAll("\",\"at\":[");
        var first = true;
        for (page, 0..) |ch, i| {
            if (sim.text.marker(ch) != null) continue;
            if (!first) try w.writeByte(',');
            first = false;
            try w.print("{d}", .{p.at[i]});
        }
        try w.writeAll("]}");
    };
    try w.writeAll("]}\n");
}
