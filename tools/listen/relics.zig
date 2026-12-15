//! the relics' ping and creak as clips for zig build listen, the old baked against the live

const std = @import("std");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineDevMeter = @import("engine:dev/Meter.zig");
const engine_audio_makers_call = @import("engine:audio/makers/call.zig");
const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const sim = @import("sim");
const wav = @import("wav.zig");

// three takes in a row by the relic and three tiles off, each wav the takes of one side
const Spot = struct { name: []const u8, tiles: u8 };
const spots = [_]Spot{ .{ .name = "near", .tiles = 0 }, .{ .name = "far", .tiles = 3 } };
const takes = 3;
const take_seconds = std.enums.EnumArray(
    sim.world_ambience.RelicSound,
    u32,
).init(.{ .ping = 2, .creak = 3 });
const Side = enum { baked, live };

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    const mixer = try gpa.create(EngineAudioMixer);
    defer gpa.destroy(mixer);
    for ([_]sim.world_ambience.RelicSound{ .ping, .creak }) |relic| for (spots) |spot| {
        const where = by_relic(spot.tiles);
        var ticks: [takes]u32 = undefined;
        var from: u32 = 0;
        for (&ticks) |*tick| {
            tick.* = next_event(relic, where, from);
            from = tick.* + 1;
        }
        for ([_]Side{ .baked, .live }) |side| {
            var samples = try wav.begin(gpa);
            defer samples.deinit();
            var meter: EngineDevMeter = .init(engine_audio_synth.rate, EngineAudioMixer.channels);
            var loud: EngineDevMeter.Loudness =
                .init(engine_audio_synth.rate, EngineAudioMixer.channels);
            for (ticks) |tick| try play(mixer, relic, side, where, tick, .{
                .pcm = &samples.writer,
                .meter = &meter,
                .loud = &loud,
            });
            const all = wav.finish(&samples);
            var name_buf: [64]u8 = undefined;
            const name = try std.fmt.bufPrint(&name_buf, "relic_{t}_{s}_{t}.wav", .{
                relic, spot.name, side,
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

fn by_relic(tiles: u8) sim.WorldAmbienceWhere {
    var near: sim.world_ground.Near = @splat(sim.world_ground.far);
    near[@backingInt(sim.world_ground.Place.relic)] = tiles;
    return .{ .tick = 0, .hour = 12, .near = near, .at = .{ 0, 0 } };
}

fn live_call(relic: sim.world_ambience.RelicSound) *const engine_audio_makers_call.Call {
    return switch (relic) {
        .ping => &sim.world_ambience_calls.relic_ping,
        .creak => &sim.world_ambience_calls.relic_creak,
    };
}

// the first tick from `from` on that the game plays `s` at `where`
fn next_event(relic: sim.world_ambience.RelicSound, where: sim.WorldAmbienceWhere, from: u32) u32 {
    var place = where;
    var tick = from;
    const wanted = sim.world_ambience_call_ids.id(live_call(relic));
    while (true) : (tick += 1) {
        place.tick = tick;
        for (sim.world_ambience.sounds(place).calls.slice()) |call| if (call.call ==
            wanted) return tick;
    }
}

const Out = struct {
    pcm: *std.Io.Writer,
    meter: *EngineDevMeter,
    loud: *EngineDevMeter.Loudness,
};

// the event the game plays on `tick` alone in the place's room: live as the game has it now,
// baked as it was (the old clip at the old falloff, the same pan, add's own jitter)
fn play(
    mixer: *EngineAudioMixer,
    s: sim.world_ambience.RelicSound,
    side: Side,
    where: sim.WorldAmbienceWhere,
    tick: u32,
    out: Out,
) !void {
    var place = where;
    place.tick = tick;
    const heard = sim.world_ambience.sounds(place);
    const wanted = sim.world_ambience_call_ids.id(live_call(s));
    var event: engine_audio_makers_call.Event = undefined;
    for (heard.calls.slice()) |call| if (call.call == wanted) {
        event = call;
    };
    mixer.* = .init(sim.world_ambience_tables.no_beds);
    mixer.set_room(heard.room);
    switch (side) {
        .live => mixer.play_call(event),
        .baked => {
            var old: sim.WorldAmbienceHeard = .{ .tick = tick };
            const tiles = where.near[@backingInt(sim.world_ground.Place.relic)];
            const gain = EngineAudioMixer.falloff(
                @floatFromInt(tiles),
                sim.world_ambience.relic_heard,
            );
            const sound: sim.recipes.Id = switch (s) {
                .ping => .ping,
                .creak => .creak,
            };
            old.add(sound, gain, event.pan);
            const shot = old.shots.slice()[0];
            mixer.play(@backingInt(shot.sound), shot.gain, shot.pan, shot.pitch);
        },
    }
    var pcm: [EngineAudioMixer.tick_frames_most * EngineAudioMixer.channels]i16 = undefined;
    for (0..take_seconds.get(s) * engine_shaders_layout.ticks_per_second) |i| {
        const frames = EngineAudioMixer.tick_frames(i + 1);
        const block = pcm[0 .. frames * EngineAudioMixer.channels];
        mixer.mix(block);
        out.meter.add(block);
        out.loud.add(block);
        try out.pcm.writeAll(std.mem.sliceAsBytes(block));
    }
}
