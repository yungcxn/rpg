//! the voices as clips for zig build listen, with typing timings for review pages

const std = @import("std");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineDevMeter = @import("engine:dev/Meter.zig");
const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const sim = @import("sim");
const wav = @import("wav.zig");

const read_ticks = engine_shaders_layout.ticks_per_second / 2;
const max_pages = 8;

const Demo = struct { name: []const u8, said: []const *const sim.ui_dialogue.Speech };

fn person(
    comptime pages: []const []const u8,
    row: *const sim.ui_speakers.Row,
) sim.ui_dialogue.Speech {
    return .{ .who = "Person", .voice = .person, .speaker = row, .pages = pages };
}

const low: sim.ui_speakers.Row = blk: {
    var r = sim.ui_speakers.person;
    r.semis = -7;
    break :blk r;
};
const princess = person(
    sim.ui_dialogue.princess.pages ++ sim.ui_dialogue.signs.values[1].pages,
    &sim.ui_speakers.person,
);
const other = person(
    sim.ui_dialogue.signs.values[2].pages ++ sim.ui_dialogue.signs.values[3].pages,
    &low,
);
const demos = [_]Demo{
    .{ .name = "people", .said = &.{ &princess, &other } },
    .{ .name = "sign", .said = &.{&sim.ui_dialogue.signs.values[0]} },
    .{ .name = "dish", .said = &.{&sim.ui_dialogue.signs.values[3]} },
    .{ .name = "mob", .said = &.{&sim.ui_dialogue.vending_empty} },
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

const Result = struct { lufs: f32, voice_lufs: f32, sound: EngineDevMeter.Stretch };

const Page = struct { from: u64 = 0, to: u64 = 0, at: [256]u64 = @splat(0) };

fn play(
    said: []const *const sim.ui_dialogue.Speech,
    pcm_out: *std.Io.Writer,
    typing: *std.Io.Writer,
) !Result {
    var all_pages: usize = 0;
    for (said) |speech| all_pages += speech.pages.len;
    std.debug.assert(all_pages <= max_pages);
    var game = sim.Game.init();
    game.set_hour(12);
    game.weather_forced = .{ .kind = .clear, .strength = 1 };
    const pr = sim.overworld.baked.princess;
    game.player.pos = .{ pr[0] - 13, pr[1] };
    game.player.dir = .right;
    var mixer: EngineAudioMixer = .init(sim.world_ambience_tables.all);
    var alone: EngineAudioMixer = .init(sim.world_ambience_tables.no_beds);
    var meter: EngineDevMeter = .init(engine_audio_synth.rate, EngineAudioMixer.channels);
    var loud: EngineDevMeter.Loudness = .init(engine_audio_synth.rate, EngineAudioMixer.channels);
    var voice_loud: EngineDevMeter.Loudness =
        .init(engine_audio_synth.rate, EngineAudioMixer.channels);
    var pages: [max_pages]Page = @splat(.{});
    var pcm: [EngineAudioMixer.tick_frames_most * EngineAudioMixer.channels]i16 = undefined;
    var solo: [EngineAudioMixer.tick_frames_most * EngineAudioMixer.channels]i16 = undefined;
    var talk: ?sim.UiDialogueTalk = null;
    var tick: u64 = 0;
    var idle: u32 = 0;
    var gap: u32 = 0;
    var next: usize = 0;
    var base: usize = 0;
    while (true) : (tick += 1) {
        game.step(.empty);
        if (talk) |*talking| {
            const speech = said[next - 1];
            idle = if (talking.done(speech)) idle + 1 else 0;
            const page_was = talking.page;
            const shown_was = talking.text(speech).len;
            if (!game.talk_tick(talking, speech, idle == read_ticks)) {
                pages[base + page_was].to = tick;
                talk = null;
            } else if (page_was != talking.page) {
                pages[base + page_was].to = tick;
                pages[base + talking.page].from = tick;
            } else {
                const page = &pages[base + talking.page];
                for (shown_was..talking.text(speech).len) |i| page.at[i] = tick;
            }
        } else {
            gap += 1;
            const wait: u32 = if (next == 0) engine_shaders_layout.ticks_per_second else read_ticks;
            if (next == said.len and gap >= engine_shaders_layout.ticks_per_second) break;
            if (next < said.len and gap >= wait) {
                talk = .{ .said = .{ .sign = .east_road } };
                game.sounds.insert(.page);
                if (next > 0) base += said[next - 1].pages.len;
                next += 1;
                pages[base].from = tick;
                gap = 0;
                idle = 0;
            }
        }
        game.hear(&mixer);
        var it = game.sounds.as_set().intersectWith(sim.ui_speakers.sounds).iterator();
        while (it.next()) |s| {
            const fired = &game.sounds;
            alone.play(@backingInt(s), fired.of(s).?.gain, fired.of(s).?.pan, fired.of(s).?.pitch);
        }
        const frames = EngineAudioMixer.tick_frames(game.tick);
        const out = pcm[0 .. frames * EngineAudioMixer.channels];
        mixer.mix(out);
        meter.add(out);
        loud.add(out);
        const just_voice = solo[0 .. frames * EngineAudioMixer.channels];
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
    writer: *std.Io.Writer,
    said: []const *const sim.ui_dialogue.Speech,
    pages: *const [max_pages]Page,
) !void {
    try writer.print("{{\"tps\":{d},\"pages\":[", .{engine_shaders_layout.ticks_per_second});
    var k: usize = 0;
    for (said) |sp| for (sp.pages) |page| {
        const p = pages[k];
        if (k > 0) try writer.writeByte(',');
        k += 1;
        try writer.print("{{\"from\":{d},\"to\":{d},\"text\":\"", .{ p.from, p.to });
        for (page) |char| switch (char) {
            '*', '_' => {},
            '\n' => try writer.writeAll("\\n"),
            '"', '\\' => try writer.print("\\{c}", .{char}),
            else => try writer.writeByte(char),
        };
        try writer.writeAll("\",\"style\":\"");
        var s: sim.ui_text.Style = .plain;
        for (page) |char| {
            if (sim.ui_text.marker(char)) |mark| {
                s = sim.ui_text.layout.toggle(s, mark);
                continue;
            }
            try writer.writeByte(switch (s) {
                .plain => 'p',
                .bold => 'b',
                .cursive => 'c',
            });
        }
        try writer.writeAll("\",\"at\":[");
        var first = true;
        for (page, 0..) |char, i| {
            if (sim.ui_text.marker(char) != null) continue;
            if (!first) try writer.writeByte(',');
            first = false;
            try writer.print("{d}", .{p.at[i]});
        }
        try writer.writeAll("]}");
    };
    try writer.writeAll("]}\n");
}
