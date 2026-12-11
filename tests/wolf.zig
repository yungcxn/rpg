//! the werewolf's moments as clips for zig build listen

const std = @import("std");
const engine = @import("engine");
const sim = @import("sim");
const listen = @import("listen.zig");

const rate = engine.synth.rate;
const channels = engine.Mixer.channels;
const tps = sim.Game.ticks_per_second;
const Game = sim.Game;
const overworld = sim.overworld;
const Sfx = sim.sfx.Sfx;
const tile = sim.art.tile_px;
const tail_ticks = tps;
const view = [2]f32{ 320, 180 };

const Ground = enum { grass, path, sand, wood, wet, shallow };
// mob: a still mob that many px ahead of the player (hits land, nothing answers)
const Place = union(enum) { ground: Ground, thing: overworld.Object, dummy, hazard, mob: f32 };

// FIXME: the shared clip type and write_clips (below) live in the wolf's clip file, and the 13
// other clip files import wolf.zig for them: into listen.zig (tests/FIXME.txt)
pub const Clip = struct {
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
};

fn walk(comptime leg: u32) []const u8 {
    const way = std.fmt.comptimePrint("step {d}\nrelease\n", .{leg});
    return times("hold right\n" ++ way ++ "hold left\n" ++ way, 150 / leg);
}
const walk_legs = walk(50);
const clips = [_]Clip{
    .{ .name = "walk_grass", .script = walk_legs },
    .{ .name = "walk_path", .at = .{ .ground = .path }, .script = walk_legs },
    .{ .name = "walk_sand", .at = .{ .ground = .sand }, .script = walk_legs },
    .{ .name = "walk_wood", .at = .{ .ground = .wood }, .script = walk(25) },
    .{ .name = "walk_wet", .at = .{ .ground = .wet }, .script = walk_legs },
    .{ .name = "wade", .at = .{ .ground = .shallow }, .script = walk_legs },
    .{ .name = "turns", .script = times("hold right\nstep 30\nrelease\nhold up\nstep 30\n" ++
        "release\nhold left\nstep 30\nrelease\nhold down\nstep 30\nrelease\n", 2) ++ "step 60" },
    .{ .name = "run_stop", .script = "hold right run\nstep 200\nrelease\nstep 240" },
    .{ .name = "dash", .at = .{ .ground = .path }, .script = "hold right\n" ++
        times("tap roll\nstep 45\n", 3) ++ "release\nstep 30" },
    .{ .name = "claws", .script = "tap up\nstep 1\ntap attack\nstep 10\ntap attack\nstep 10\n" ++
        "tap attack\nstep 50\nhold right run\nstep 40\ntap attack\nstep 40\nrelease\n" ++
        "hold left\ntap roll\nstep 24\ntap attack\nstep 40\nrelease\nstep 20" },
    .{ .name = "pounce", .script = "tap heavy\nstep 60\ntap heavy\nstep 70" },
    .{ .name = "charge", .script = "hold attack\nstep 100\nrelease\nstep 70" },
    .{ .name = "hit_rock", .at = .{ .thing = .rock }, .script = three_swipes },
    .{ .name = "hit_dummy", .at = .dummy, .script = three_swipes },
    .{ .name = "hit_bush", .at = .{ .thing = .bush }, .script = "tap attack\nstep 50" },
    .{ .name = "hurt", .at = .hazard, .health = 4, .script = into_thorns },
    .{ .name = "tired", .stamina = 0, .script = three_swipes },
    .{ .name = "idle", .script = "step 600" },
    .{ .name = "howl_night", .hour = 23, .answered = true, .script = "tap heavy\nstep 280" },
    .{ .name = "forced_back", .gauge = 20, .script = "step 90" },
    .{ .name = "cyborg_dash", .form = .cyborg, .at = .{ .ground = .path }, .script = dashes },
    .{ .name = "human_dash", .human = true, .at = .{ .ground = .path }, .script = dashes },
    .{ .name = "human_walk_grass", .human = true, .script = walk_legs },
    .{ .name = "human_walk_path", .human = true, .at = .{ .ground = .path }, .script = walk_legs },
    .{ .name = "human_swings", .human = true, .script = three_swipes },
    .{ .name = "human_hurt", .human = true, .at = .hazard, .health = 4, .script = into_thorns },
};

const into_thorns = "hold right\nstep 150";
const dashes = "hold right\n" ++ times("tap roll\nstep 45\n", 3) ++ "release\nstep 30";
const three_swipes = times("tap attack\nstep 30\n", 3);

pub fn times(comptime s: []const u8, comptime n: usize) []const u8 {
    var out: []const u8 = "";
    for (0..n) |_| out = out ++ s;
    return out;
}

const ambient: std.EnumSet(Sfx) = .initMany(&.{
    .spark, .water, .creak, .ping, .drip, .thunder, .thunder_near, .buzz,
});

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try write_clips(gpa, io, out, lines, "wolf", &clips);
    try write_solos(gpa, io, out);
}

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
        try wav.writer.splatByteAll(0, @sizeOf(listen.Wav));
        var events: std.Io.Writer.Allocating = .init(gpa);
        defer events.deinit();
        const r = try play(clip, &wav.writer, &events.writer);
        const all = wav.written();
        all[0..@sizeOf(listen.Wav)].* = listen.Wav.header(all.len - @sizeOf(listen.Wav));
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

const solos = [_]Sfx{
    .wolf_roar,       .wolf_growl,      .swing_wren,      .bolt,            .thwack,
    .cyborg_charge,   .cyborg_cannon_1, .cyborg_cannon_2, .cyborg_cannon_3, .cyborg_cannon_4,
    .cyborg_cannon_5, .cyborg_punch_1,  .cyborg_punch_2,  .cyborg_punch_3,  .cyborg_punch_4,
    .cyborg_punch_5,  .cyborg_saber_1,  .cyborg_saber_2,  .cyborg_saber_3,
};

fn write_solos(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir) !void {
    for (solos) |s| {
        const mono = sim.sfx.decoded(s);
        const data = try gpa.alloc(i16, mono.len * channels);
        defer gpa.free(data);
        for (mono, 0..) |v, i| @memset(data[i * channels ..][0..channels], v);
        const bytes = std.mem.sliceAsBytes(data);
        var name_buf: [64]u8 = undefined;
        const name = try std.fmt.bufPrint(&name_buf, "solo_{t}.wav", .{s});
        var file = try out.createFile(io, name, .{});
        defer file.close(io);
        var buf: [4096]u8 = undefined;
        var w = file.writer(io, &buf);
        try w.interface.writeAll(&listen.Wav.header(bytes.len));
        try w.interface.writeAll(bytes);
        try w.interface.flush();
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
    game.wolf_time = clip.gauge;
    if (clip.stamina) |s| game.stamina = s;
    if (clip.health) |h| game.health = h;
    if (clip.at == .ground and clip.at.ground == .wet) game.wetness = 1;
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
    const wd = game.world;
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
    const wd = game.world;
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
