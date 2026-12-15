//! one scripted moment of the player as a clip: its wav, its sounds, its loudness

const std = @import("std");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineDevMeter = @import("engine:dev/Meter.zig");
const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const sim = @import("sim");
const wav = @import("wav.zig");
const Clip = @This();

const view = [2]f32{ 320, 180 };

pub const Ground = enum { grass, path, sand, wood, wet, shallow };
// mob: a still mob that many px ahead of the player (hits land, nothing answers); princess:
// out of her reach to her right, facing her
pub const Place = union(enum) {
    ground: Ground,
    thing: sim.entity_object.Object,
    dummy,
    hazard,
    mob: f32,
    princess,
};

name: []const u8,
form: sim.fight_form.Id = .wolf,
at: Place = .{ .ground = .grass },
hour: f32 = 12,
script: []const u8,
gauge: f32 = sim.player_health.form_max,
stamina: ?f32 = null,
health: ?u16 = null,
human: bool = false,
answered: bool = false,
// a/b pages: sounds left out, and sounds heard as others in their place
mute: std.EnumSet(sim.recipe.Id) = .empty,
swap: []const [2]sim.recipe.Id = &.{},

pub fn times(comptime text: []const u8, comptime count: usize) []const u8 {
    var out: []const u8 = "";
    for (0..count) |_| out = out ++ text;
    return out;
}

const ambient: std.EnumSet(sim.recipe.Id) = .initMany(&.{
    .spark, .water, .creak, .ping, .drip, .thunder, .thunder_near, .buzz,
});

/// each clip as <prefix>_<name>.wav and its sounds.txt, a lufs line each
pub fn write_clips(
    gpa: std.mem.Allocator,
    io: std.Io,
    out: std.Io.Dir,
    lines: *std.Io.Writer,
    prefix: []const u8,
    set: []const Clip,
) !void {
    for (set) |clip| {
        var samples = try wav.begin(gpa);
        defer samples.deinit();
        var events: std.Io.Writer.Allocating = .init(gpa);
        defer events.deinit();
        const result = try play(clip, &samples.writer, &events.writer);
        const all = wav.finish(&samples);
        var name_buf: [64]u8 = undefined;
        const name = try std.fmt.bufPrint(&name_buf, "{s}_{s}.wav", .{ prefix, clip.name });
        try out.writeFile(io, .{ .sub_path = name, .data = all });
        var ev_buf: [64]u8 = undefined;
        const ev_name = try std.fmt.bufPrint(&ev_buf, "{s}_{s}.sounds.txt", .{ prefix, clip.name });
        try out.writeFile(io, .{ .sub_path = ev_name, .data = events.written() });
        const at = lines.end;
        try lines.print("{s} lufs={d:.1} peak_db={d:.1} clicks={d}\n", .{
            name, result.lufs, result.sound.peak_db, result.sound.clicks,
        });
        std.debug.print("{s}", .{lines.buffered()[at..]});
    }
}

pub const Result = struct { lufs: f32, sound: EngineDevMeter.Stretch };

const Dry = struct {
    mixer: *EngineAudioMixer,

    pub fn play(self: Dry, sound: u16, gain: u8, pan: i8, pitch: i8) void {
        self.mixer.play(sound, gain, pan, pitch);
    }
    pub fn set_levels(_: Dry, _: anytype) void {}
    pub fn set_room(_: Dry, _: anytype) void {}
    pub fn play_call(self: Dry, call: anytype) void {
        const fox = std.mem.eql(u8, sim.world_ambience.call_name(call.call), "fox");
        if (fox) self.mixer.play_call(call);
    }
};

pub fn play(clip: Clip, pcm_out: *std.Io.Writer, events: *std.Io.Writer) !Result {
    var game = sim.Game.init();
    game.set_hour(clip.hour);
    if (!clip.human) game.player.form = clip.form;
    if (clip.answered) while (sim.world_ambience.fox_answer(game.tick + howl_in) == null) {
        game.tick += 1;
    };
    game.mobs.n = 0;
    game.vitals.form_time = clip.gauge;
    if (clip.stamina) |stamina| game.vitals.stamina = stamina;
    if (clip.health) |health| game.vitals.health = health;
    if (clip.at == .ground and clip.at.ground == .wet) game.vitals.wetness = 1;
    place(&game, clip.at);
    var ctl: sim.DevControl = .{};
    var buf: [512]u8 = undefined;
    var mixer: EngineAudioMixer = .init(sim.world_ambience_table.no_beds);
    var meter: EngineDevMeter = .init(engine_audio_synth.rate, EngineAudioMixer.channels);
    var loud: EngineDevMeter.Loudness = .init(engine_audio_synth.rate, EngineAudioMixer.channels);
    var pcm: [EngineAudioMixer.tick_frames_most * EngineAudioMixer.channels]i16 = undefined;
    for ([_][]const u8{ clip.script, "release\nstep " ++ tail }) |part| {
        var lines = std.mem.splitScalar(u8, part, '\n');
        while (lines.next()) |raw| {
            const line = sim.DevControl.script_command(raw) orelse continue;
            const v: sim.DevControl.View = .{
                .cam = sim.overworld.camera(sim.view_camera.focus(&game.player, .{}), view),
                .size = view,
            };
            if (ctl.command(line, &game, v, &buf)) |reply| {
                if (std.mem.startsWith(u8, reply, "err")) return error.BadScript;
                continue;
            }
            while (true) {
                game.step(ctl.actions());
                game.sounds = game.sounds.without(ambient.unionWith(clip.mute));
                for (clip.swap) |pair| for (game.sounds.entries[0..game.sounds.len]) |*entry| {
                    if (entry.sound == pair[0]) entry.sound = pair[1];
                };
                try log(&game, events);
                game.hear(Dry{ .mixer = &mixer });
                const frames = EngineAudioMixer.tick_frames(game.tick);
                const block = pcm[0 .. frames * EngineAudioMixer.channels];
                mixer.mix(block);
                meter.add(block);
                loud.add(block);
                try pcm_out.writeAll(std.mem.sliceAsBytes(block));
                if (ctl.ticked()) break;
            }
        }
    }
    return .{ .lufs = loud.integrated() orelse -std.math.inf(f32), .sound = meter.result() };
}

fn log(game: *const sim.Game, writer: *std.Io.Writer) !void {
    var entries = game.sounds.iterator();
    while (entries.next()) |entry| try writer.print("{d} {t} gain={d} pitch={d} pan={d}\n", .{
        game.tick, entry.sound, entry.gain, entry.pitch, entry.pan,
    });
    for (game.calls.slice()) |call| {
        if (!std.mem.eql(u8, sim.world_ambience.call_name(call.call), "fox")) continue;
        try writer.print("{d} fox far={d}\n", .{ game.tick, call.far });
    }
}

const howl_in = 10;
const tail = std.fmt.comptimePrint("{d}", .{engine_shader_layout.ticks_per_second});

fn stand(game: *sim.Game, tx: usize, ty: usize) void {
    const x: f32 = @floatFromInt(tx * engine_shader_layout.tile_px);
    const y: f32 = @floatFromInt(ty * engine_shader_layout.tile_px);
    game.player.place(.{ x, y - 2 * engine_shader_layout.tile_px + 8 });
    game.player.dir = .right;
}

fn place(game: *sim.Game, at: Place) void {
    const world = &sim.overworld.baked;
    switch (at) {
        .ground => |ground| {
            const spot = stretch(game, ground);
            stand(game, spot[0], spot[1]);
        },
        .thing => |kind| for (world.obj_pos, world.obj_kind) |pos, thing_kind| {
            if (thing_kind != kind) continue;
            const tx: usize = @intFromFloat(pos[0] / engine_shader_layout.tile_px);
            const ty: usize = @intFromFloat(pos[1] / engine_shader_layout.tile_px);
            if (tx == 0 or game.solid[ty * sim.world_grid.w + tx - 1]) continue;
            return stand(game, tx - 1, ty);
        },
        .dummy => {
            const tx: usize = @intFromFloat(world.dummy[0] / engine_shader_layout.tile_px);
            const ty: usize = @intFromFloat(world.dummy[1] / engine_shader_layout.tile_px);
            stand(game, tx - 1, ty + 1);
        },
        .mob => |dx| {
            const spot = stretch(game, .grass);
            stand(game, spot[0], spot[1]);
            const mobs = &game.mobs;
            mobs.n = 1;
            mobs.state[0] = .recover;
            mobs.timer[0] = 60_000;
            mobs.hp[0] = 250;
            const feet = game.player.feet_middle();
            const middle = mobs.middle(0);
            const move = [2]f32{ feet[0] + dx - middle[0], feet[1] - 8 - middle[1] };
            mobs.pos[0] = .{ mobs.pos[0][0] + move[0], mobs.pos[0][1] + move[1] };
            mobs.home[0] = mobs.pos[0];
        },
        .princess => {
            const tx: usize = @intFromFloat(world.princess[0] / engine_shader_layout.tile_px);
            const ty: usize = @intFromFloat(world.princess[1] / engine_shader_layout.tile_px);
            stand(game, tx + 4, ty + 1);
            game.player.dir = .left;
        },
        .hazard => for (world.hazards) |box| {
            const tx: usize = @intFromFloat((box[0] + box[2] / 2) / engine_shader_layout.tile_px);
            const ty: usize = @intFromFloat((box[1] + box[3] / 2) / engine_shader_layout.tile_px);
            if (tx == 0 or game.solid[ty * sim.world_grid.w + tx - 1]) continue;
            return stand(game, tx - 1, ty);
        },
    }
}

fn stretch(game: *const sim.Game, ground: Ground) [2]usize {
    const world = &sim.overworld.baked;
    var best = [3]usize{ 0, 0, 0 };
    for (0..sim.world_grid.h) |ty| {
        var run: usize = 0;
        for (0..sim.world_grid.w) |tx| {
            const i = ty * sim.world_grid.w + tx;
            const shallow = world.shallow[i];
            const ok = !game.solid[i] and switch (ground) {
                .shallow => shallow,
                .wet => !shallow and world.surface[i] == .grass,
                inline .grass, .path, .sand, .wood => |tag| !shallow and
                    world.surface[i] == @field(sim.world_ground.Surface, @tagName(tag)),
            };
            run = if (ok) run + 1 else 0;
            if (run > best[2]) best = .{ tx + 1 - run, ty, run };
        }
    }
    return .{ best[0], best[1] };
}
