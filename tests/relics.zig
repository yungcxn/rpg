//! the relics' ping and creak as clips for zig build listen, the old baked against the live

const std = @import("std");
const engine = @import("engine");
const sim = @import("sim");
const listen = @import("listen.zig");

const rate = engine.synth.rate;
const channels = engine.Mixer.channels;
const tps = sim.Game.ticks_per_second;
const ambience = sim.ambience;
const calls = ambience.calls;
const RelicSound = ambience.RelicSound;

// three takes in a row by the relic and three tiles off, each wav the takes of one side
const Spot = struct { name: []const u8, tiles: u8 };
const spots = [_]Spot{ .{ .name = "near", .tiles = 0 }, .{ .name = "far", .tiles = 3 } };
const takes = 3;
const take_seconds = std.enums.EnumArray(RelicSound, u32).init(.{ .ping = 2, .creak = 3 });
const Side = enum { baked, live };

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    const mixer = try gpa.create(engine.Mixer);
    defer gpa.destroy(mixer);
    for ([_]RelicSound{ .ping, .creak }) |s| for (spots) |spot| {
        const where = by_relic(spot.tiles);
        var ticks: [takes]u32 = undefined;
        var from: u32 = 0;
        for (&ticks) |*tick| {
            tick.* = next_event(s, where, from);
            from = tick.* + 1;
        }
        for ([_]Side{ .baked, .live }) |side| {
            var wav: std.Io.Writer.Allocating = .init(gpa);
            defer wav.deinit();
            try wav.writer.splatByteAll(0, @sizeOf(listen.Wav));
            var meter: engine.Meter = .init(rate, channels);
            var loud: engine.Meter.Loudness = .init(rate, channels);
            for (ticks) |tick| try play(mixer, s, side, where, tick, .{
                .pcm = &wav.writer,
                .meter = &meter,
                .loud = &loud,
            });
            const all = wav.written();
            all[0..@sizeOf(listen.Wav)].* = listen.Wav.header(all.len - @sizeOf(listen.Wav));
            var name_buf: [64]u8 = undefined;
            const name = try std.fmt.bufPrint(&name_buf, "relic_{t}_{s}_{t}.wav", .{
                s, spot.name, side,
            });
            try out.writeFile(io, .{ .sub_path = name, .data = all });
            const at = lines.end;
            const sound = meter.result();
            try lines.print("{s} lufs={d:.1} peak_db={d:.1} clicks={d} tiles={d}\n", .{
                name,
                loud.integrated() orelse -std.math.inf(f32),
                sound.peak_db,
                sound.clicks,
                spot.tiles,
            });
            std.debug.print("{s}", .{lines.buffered()[at..]});
        }
    };
}

fn by_relic(tiles: u8) ambience.Where {
    var near: sim.overworld.Near = @splat(ambience.far);
    near[@backingInt(sim.overworld.Place.relic)] = tiles;
    return .{ .tick = 0, .hour = 12, .near = near, .at = .{ 0, 0 } };
}

fn live_call(s: RelicSound) *const engine.call.Call {
    return switch (s) {
        .ping => &calls.relic_ping,
        .creak => &calls.relic_creak,
    };
}

// the first tick from `from` on that the game plays `s` at `where`
fn next_event(s: RelicSound, where: ambience.Where, from: u32) u32 {
    var w = where;
    var tick = from;
    while (true) : (tick += 1) {
        w.tick = tick;
        for (ambience.sounds(w).calls.slice()) |c| if (c.call == live_call(s)) return tick;
    }
}

const Out = struct {
    pcm: *std.Io.Writer,
    meter: *engine.Meter,
    loud: *engine.Meter.Loudness,
};

// the event the game plays on `tick` alone in the place's room: live as the game has it now,
// baked as it was (the old clip at the old falloff, the same pan, add's own jitter)
fn play(
    mixer: *engine.Mixer,
    s: RelicSound,
    side: Side,
    where: ambience.Where,
    tick: u32,
    out: Out,
) !void {
    var w = where;
    w.tick = tick;
    const heard = ambience.sounds(w);
    var event: engine.call.Event = undefined;
    for (heard.calls.slice()) |c| if (c.call == live_call(s)) {
        event = c;
    };
    mixer.* = .{};
    mixer.set_room(heard.room);
    switch (side) {
        .live => mixer.play_call(event),
        .baked => {
            var old: ambience.Heard = .{ .tick = tick };
            const tiles = where.near[@backingInt(sim.overworld.Place.relic)];
            const gain = ambience.Heard.falloff(@floatFromInt(tiles), ambience.relic_heard);
            const sound: sim.sfx.Sfx = switch (s) {
                .ping => .ping,
                .creak => .creak,
            };
            old.add(sound, gain, event.pan);
            const shot = old.shots.items[0];
            mixer.play(sim.sfx.clip(shot.sound), shot.gain, shot.pan, shot.pitch);
        },
    }
    var pcm: [(rate / tps + 1) * channels]i16 = undefined;
    for (0..take_seconds.get(s) * tps) |i| {
        const t: u32 = @intCast(i);
        const frames: usize = @intCast((t + 1) * rate / tps - t * rate / tps);
        const o = pcm[0 .. frames * channels];
        mixer.mix(o);
        out.meter.add(o);
        out.loud.add(o);
        try out.pcm.writeAll(std.mem.sliceAsBytes(o));
    }
}
