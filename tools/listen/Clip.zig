//! one scripted moment of the player as a clip: its wav, its sounds, its loudness

const std = @import("std");
const engine = @import("engine");
const sim = @import("sim");
const Wav = @import("wav.zig").Wav;
const Clip = @This();

const rate = engine.synth.rate;
const channels = engine.Mixer.channels;
const tps = sim.Game.ticks_per_second;
const Game = sim.Game;
const overworld = sim.overworld;
const Sfx = sim.sfx.Sfx;
const tile = sim.art.tile_px;
const tail_ticks = tps;
const view = [2]f32{ 320, 180 };

pub const Ground = enum { grass, path, sand, wood, wet, shallow };
// mob: a still mob that many px ahead of the player (hits land, nothing answers)
pub const Place = union(enum) { ground: Ground, thing: overworld.Object, dummy, hazard, mob: f32 };

name: []const u8,
form: sim.Player.FormId = .wolf,
at: Place = .{ .ground = .grass },
hour: f32 = 12,
script: []const u8,
gauge: f32 = Game.wolf_max,
stamina: ?f32 = null,
health: ?u8 = null,
human: bool = false,
answered: bool = false,

pub fn times(comptime s: []const u8, comptime n: usize) []const u8 {
    var out: []const u8 = "";
    for (0..n) |_| out = out ++ s;
    return out;
}

const ambient: std.EnumSet(Sfx) = .initMany(&.{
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
        var wav: std.Io.Writer.Allocating = .init(gpa);
        defer wav.deinit();
        try wav.writer.splatByteAll(0, @sizeOf(Wav));
        var events: std.Io.Writer.Allocating = .init(gpa);
        defer events.deinit();
        const r = try play(clip, &wav.writer, &events.writer);
        const all = wav.written();
        all[0..@sizeOf(Wav)].* = Wav.header(all.len - @sizeOf(Wav));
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

    pub fn play(d: Dry, clip: sim.sfx.Clip, gain: u8, pan: i8, pitch: i8) void {
        d.mixer.play(clip, gain, pan, pitch);
    }
    pub fn set_levels(_: Dry, _: anytype) void {}
    pub fn set_room(_: Dry, _: anytype) void {}
    pub fn play_call(d: Dry, c: anytype) void {
        if (std.mem.eql(u8, sim.ambience.call_name(c.call), "fox")) d.mixer.play_call(c);
    }
};

pub fn play(clip: Clip, pcm_out: *std.Io.Writer, events: *std.Io.Writer) !Result {
    var game = Game.init(&overworld.baked);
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
    var ctl: sim.control.Control = .{};
    var buf: [512]u8 = undefined;
    var mixer: engine.Mixer = .{};
    var meter: engine.Meter = .init(rate, channels);
    var loud: engine.Meter.Loudness = .init(rate, channels);
    var pcm: [(rate / tps + 1) * channels]i16 = undefined;
    for ([_][]const u8{ clip.script, "release\nstep " ++ tail }) |part| {
        var lines = std.mem.splitScalar(u8, part, '\n');
        while (lines.next()) |raw| {
            const line = sim.control.script_command(raw) orelse continue;
            const v: sim.control.View = .{
                .cam = sim.scene.camera(sim.scene.focus(&game, .{}), view),
                .view = view,
            };
            if (ctl.command(line, &game, v, &buf)) |reply| {
                if (std.mem.startsWith(u8, reply, "err")) return error.BadScript;
                continue;
            }
            while (true) {
                game.step(ctl.actions());
                game.sounds = game.sounds.without(ambient);
                try log(&game, events);
                game.hear(Dry{ .mixer = &mixer });
                const t: u64 = game.tick;
                const frames: usize = @intCast(t * rate / tps - (t - 1) * rate / tps);
                const o = pcm[0 .. frames * channels];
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

fn log(game: *const Game, w: *std.Io.Writer) !void {
    var it = game.sounds.iterator();
    while (it.next()) |s| try w.print("{d} {t} gain={d} pitch={d} pan={d}\n", .{
        game.tick, s, game.sounds.gain_of(s), game.sounds.pitch_of(s), game.sounds.pan_of(s),
    });
    for (game.calls.slice()) |c| if (std.mem.eql(u8, sim.ambience.call_name(c.call), "fox"))
        try w.print("{d} fox far={d}\n", .{ game.tick, c.far });
}

const howl_in = 10;
const tail = std.fmt.comptimePrint("{d}", .{tail_ticks});

fn stand(game: *Game, tx: usize, ty: usize) void {
    const x: f32 = @floatFromInt(tx * tile);
    const y: f32 = @floatFromInt(ty * tile);
    game.player.place(.{ x, y - 2 * tile + 8 });
    game.player.dir = .right;
}

fn place(game: *Game, at: Place) void {
    const wd = game.overworld;
    switch (at) {
        .ground => |g| {
            const s = stretch(game, g);
            stand(game, s[0], s[1]);
        },
        .thing => |kind| for (wd.obj_pos, wd.obj_kind) |p, k| {
            if (k != kind) continue;
            const tx: usize = @intFromFloat(p[0] / tile);
            const ty: usize = @intFromFloat(p[1] / tile);
            if (tx == 0 or game.solid[ty * overworld.w + tx - 1]) continue;
            return stand(game, tx - 1, ty);
        },
        .dummy => {
            const tx: usize = @intFromFloat(wd.dummy[0] / tile);
            const ty: usize = @intFromFloat(wd.dummy[1] / tile);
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
        .hazard => for (wd.hazards) |r| {
            const tx: usize = @intFromFloat((r[0] + r[2] / 2) / tile);
            const ty: usize = @intFromFloat((r[1] + r[3] / 2) / tile);
            if (tx == 0 or game.solid[ty * overworld.w + tx - 1]) continue;
            return stand(game, tx - 1, ty);
        },
    }
}

fn stretch(game: *const Game, g: Ground) [2]usize {
    const wd = game.overworld;
    var best = [3]usize{ 0, 0, 0 };
    for (0..overworld.h) |ty| {
        var run: usize = 0;
        for (0..overworld.w) |tx| {
            const i = ty * overworld.w + tx;
            const shallow = wd.shallow[i];
            const ok = !game.solid[i] and switch (g) {
                .shallow => shallow,
                .wet => !shallow and wd.surface[i] == .grass,
                inline else => |s| !shallow and
                    wd.surface[i] == @field(overworld.Surface, @tagName(s)),
            };
            run = if (ok) run + 1 else 0;
            if (run > best[2]) best = .{ tx + 1 - run, ty, run };
        }
    }
    return .{ best[0], best[1] };
}
