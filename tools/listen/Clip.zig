//! one scripted moment of the player as a clip: its wav, its sounds, its loudness

const std = @import("std");
const engine = @import("engine");
const sim = @import("sim");
const wav = @import("wav.zig");
const Clip = @This();

const view = [2]f32{ 320, 180 };

pub const Ground = enum { grass, path, sand, wood, wet, shallow };
// mob: a still mob that many px ahead of the player (hits land, nothing answers); princess:
// out of her reach to her right, facing her
pub const Place = union(enum) {
    ground: Ground,
    thing: sim.objects.Object,
    dummy,
    hazard,
    mob: f32,
    princess,
};

name: []const u8,
form: sim.Form.FormId = .wolf,
at: Place = .{ .ground = .grass },
hour: f32 = 12,
script: []const u8,
gauge: f32 = sim.Game.wolf_max,
stamina: ?f32 = null,
health: ?u16 = null,
human: bool = false,
answered: bool = false,
// a/b pages: sounds left out, and sounds heard as others in their place
mute: std.EnumSet(sim.recipes.Id) = .empty,
swap: []const [2]sim.recipes.Id = &.{},

pub fn times(comptime s: []const u8, comptime n: usize) []const u8 {
    var out: []const u8 = "";
    for (0..n) |_| out = out ++ s;
    return out;
}

const ambient: std.EnumSet(sim.recipes.Id) = .initMany(&.{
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
        const r = try play(clip, &samples.writer, &events.writer);
        const all = wav.finish(&samples);
        var name_buf: [64]u8 = undefined;
        const name = try std.fmt.bufPrint(&name_buf, "{s}_{s}.wav", .{ prefix, clip.name });
        try out.writeFile(io, .{ .sub_path = name, .data = all });
        var ev_buf: [64]u8 = undefined;
        const ev_name = try std.fmt.bufPrint(&ev_buf, "{s}_{s}.sounds.txt", .{ prefix, clip.name });
        try out.writeFile(io, .{ .sub_path = ev_name, .data = events.written() });
        const at = lines.end;
        try lines.print("{s} lufs={d:.1} peak_db={d:.1} clicks={d}\n", .{
            name, r.lufs, r.sound.peak_db, r.sound.clicks,
        });
        std.debug.print("{s}", .{lines.buffered()[at..]});
    }
}

pub const Result = struct { lufs: f32, sound: engine.Meter.Stretch };

const Dry = struct {
    mixer: *engine.Mixer,

    pub fn play(d: Dry, sound: u16, gain: u8, pan: i8, pitch: i8) void {
        d.mixer.play(sound, gain, pan, pitch);
    }
    pub fn set_levels(_: Dry, _: anytype) void {}
    pub fn set_room(_: Dry, _: anytype) void {}
    pub fn play_call(d: Dry, c: anytype) void {
        if (std.mem.eql(u8, sim.ambience.call_name(c.call), "fox")) d.mixer.play_call(c);
    }
};

pub fn play(clip: Clip, pcm_out: *std.Io.Writer, events: *std.Io.Writer) !Result {
    var game = sim.Game.init();
    game.set_hour(clip.hour);
    if (!clip.human) game.player.form = clip.form;
    if (clip.answered) while (sim.ambience.fox_answer(game.tick + howl_in) == null) {
        game.tick += 1;
    };
    game.mobs.n = 0;
    game.vitals.wolf_time = clip.gauge;
    if (clip.stamina) |s| game.vitals.stamina = s;
    if (clip.health) |h| game.vitals.health = h;
    if (clip.at == .ground and clip.at.ground == .wet) game.vitals.wetness = 1;
    place(&game, clip.at);
    var ctl: sim.Control = .{};
    var buf: [512]u8 = undefined;
    var mixer: engine.Mixer = .init(sim.audio_tables.no_beds);
    var meter: engine.Meter = .init(engine.synth.rate, engine.Mixer.channels);
    var loud: engine.Meter.Loudness = .init(engine.synth.rate, engine.Mixer.channels);
    var pcm: [engine.Mixer.tick_frames_most * engine.Mixer.channels]i16 = undefined;
    for ([_][]const u8{ clip.script, "release\nstep " ++ tail }) |part| {
        var lines = std.mem.splitScalar(u8, part, '\n');
        while (lines.next()) |raw| {
            const line = sim.Control.script_command(raw) orelse continue;
            const v: sim.Control.View = .{
                .cam = sim.overworld.camera(sim.scene.focus(&game, .{}), view),
                .size = view,
            };
            if (ctl.command(line, &game, v, &buf)) |reply| {
                if (std.mem.startsWith(u8, reply, "err")) return error.BadScript;
                continue;
            }
            while (true) {
                game.step(ctl.actions());
                game.sounds = game.sounds.without(ambient.unionWith(clip.mute));
                for (clip.swap) |pair| for (game.sounds.entries[0..game.sounds.len]) |*e| {
                    if (e.sound == pair[0]) e.sound = pair[1];
                };
                try log(&game, events);
                game.hear(Dry{ .mixer = &mixer });
                const frames = engine.Mixer.tick_frames(game.tick);
                const o = pcm[0 .. frames * engine.Mixer.channels];
                mixer.mix(o);
                meter.add(o);
                loud.add(o);
                try pcm_out.writeAll(std.mem.sliceAsBytes(o));
                if (ctl.ticked()) break;
            }
        }
    }
    return .{ .lufs = loud.integrated() orelse -std.math.inf(f32), .sound = meter.result() };
}

fn log(game: *const sim.Game, w: *std.Io.Writer) !void {
    var it = game.sounds.iterator();
    while (it.next()) |e| try w.print("{d} {t} gain={d} pitch={d} pan={d}\n", .{
        game.tick, e.sound, e.gain, e.pitch, e.pan,
    });
    for (game.calls.slice()) |c| if (std.mem.eql(u8, sim.ambience.call_name(c.call), "fox"))
        try w.print("{d} fox far={d}\n", .{ game.tick, c.far });
}

const howl_in = 10;
const tail = std.fmt.comptimePrint("{d}", .{engine.layout.ticks_per_second});

fn stand(game: *sim.Game, tx: usize, ty: usize) void {
    const x: f32 = @floatFromInt(tx * engine.layout.tile_px);
    const y: f32 = @floatFromInt(ty * engine.layout.tile_px);
    game.player.place(.{ x, y - 2 * engine.layout.tile_px + 8 });
    game.player.dir = .right;
}

fn place(game: *sim.Game, at: Place) void {
    const wd = &sim.overworld.baked;
    switch (at) {
        .ground => |g| {
            const s = stretch(game, g);
            stand(game, s[0], s[1]);
        },
        .thing => |kind| for (wd.obj_pos, wd.obj_kind) |p, k| {
            if (k != kind) continue;
            const tx: usize = @intFromFloat(p[0] / engine.layout.tile_px);
            const ty: usize = @intFromFloat(p[1] / engine.layout.tile_px);
            if (tx == 0 or game.solid[ty * sim.grid.w + tx - 1]) continue;
            return stand(game, tx - 1, ty);
        },
        .dummy => {
            const tx: usize = @intFromFloat(wd.dummy[0] / engine.layout.tile_px);
            const ty: usize = @intFromFloat(wd.dummy[1] / engine.layout.tile_px);
            stand(game, tx - 1, ty + 1);
        },
        .mob => |dx| {
            const s = stretch(game, .grass);
            stand(game, s[0], s[1]);
            const r = &game.mobs;
            r.n = 1;
            r.state[0] = .recover;
            r.timer[0] = 60_000;
            r.hp[0] = 250;
            const f = game.player.feet_middle();
            const m = r.middle(0);
            const move = [2]f32{ f[0] + dx - m[0], f[1] - 8 - m[1] };
            r.pos[0] = .{ r.pos[0][0] + move[0], r.pos[0][1] + move[1] };
            r.home[0] = r.pos[0];
        },
        .princess => {
            const tx: usize = @intFromFloat(wd.princess[0] / engine.layout.tile_px);
            const ty: usize = @intFromFloat(wd.princess[1] / engine.layout.tile_px);
            stand(game, tx + 4, ty + 1);
            game.player.dir = .left;
        },
        .hazard => for (wd.hazards) |r| {
            const tx: usize = @intFromFloat((r[0] + r[2] / 2) / engine.layout.tile_px);
            const ty: usize = @intFromFloat((r[1] + r[3] / 2) / engine.layout.tile_px);
            if (tx == 0 or game.solid[ty * sim.grid.w + tx - 1]) continue;
            return stand(game, tx - 1, ty);
        },
    }
}

fn stretch(game: *const sim.Game, g: Ground) [2]usize {
    const wd = &sim.overworld.baked;
    var best = [3]usize{ 0, 0, 0 };
    for (0..sim.grid.h) |ty| {
        var run: usize = 0;
        for (0..sim.grid.w) |tx| {
            const i = ty * sim.grid.w + tx;
            const shallow = wd.shallow[i];
            const ok = !game.solid[i] and switch (g) {
                .shallow => shallow,
                .wet => !shallow and wd.surface[i] == .grass,
                inline else => |s| !shallow and
                    wd.surface[i] == @field(sim.overworld_types.Surface, @tagName(s)),
            };
            run = if (ok) run + 1 else 0;
            if (run > best[2]) best = .{ tx + 1 - run, ty, run };
        }
    }
    return .{ best[0], best[1] };
}
