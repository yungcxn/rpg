// the wreck crab's moves as clips for zig build listen (tests/listen.zig): a lone crab at the
// first robot home against a player standing still (never hurt: the robots alone, no game),
// each move twice: crab_<move>_today.wav with the stand ins it had (the robots' shared
// sounds, the rock's clink, the scrap) and crab_<move>_new.wav with its own (the game's
// scene.crab_sound and hit_robot picks), the open field's echo, no ambience under it. a line
// each in lufs.txt (the clip's lufs, peak, clicks).
const std = @import("std");
const engine = @import("engine");
const sim = @import("sim");
const listen = @import("listen.zig");

const rate = engine.synth.rate;
const channels = engine.Mixer.channels;
const tps = sim.Game.ticks_per_second;
const robots = sim.robots;
const Sfx = sim.sfx.Sfx;
// ticks mixed after the crab stops, so the last sound rings out
const tail_ticks = tps;

// a hit at `tick` from the player: hp and poise it takes
const Blow = struct { tick: u32, damage: u8, poise: u8 };

const Move = struct {
    name: []const u8,
    // the player's middle this far right of the crab's
    dx: f32,
    state: robots.State,
    ticks: u32,
    blows: []const Blow = &.{},
};

const moves = [_]Move{
    // it spots the player 64 px off, skitters near and jabs from range
    .{ .name = "approach", .dx = 64, .state = .patrol, .ticks = 150 },
    // up close: the double clamp
    .{ .name = "clamp", .dx = 12, .state = .chase, .ticks = 80 },
    // two lights chip it while alert, the second tucks it, a third clinks off the shell, the
    // guard ends in the spin
    .{ .name = "guard", .dx = 22, .state = .alert, .ticks = 110, .blows = &.{
        .{ .tick = 0, .damage = 1, .poise = 1 },
        .{ .tick = 12, .damage = 1, .poise = 1 },
        .{ .tick = 30, .damage = 1, .poise = 1 },
    } },
    // one blow takes its last hp
    .{ .name = "death", .dx = 22, .state = .alert, .ticks = 30, .blows = &.{
        .{ .tick = 0, .damage = robots.creatures.get(.crab).hp, .poise = 9 },
    } },
};

const Side = enum { today, new };

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    for (moves) |move| for ([_]Side{ .today, .new }) |side| {
        var wav: std.Io.Writer.Allocating = .init(gpa);
        defer wav.deinit();
        try wav.writer.splatByteAll(0, @sizeOf(listen.Wav));
        const r = try play(move, side, &wav.writer);
        const all = wav.written();
        all[0..@sizeOf(listen.Wav)].* = listen.Wav.header(all.len - @sizeOf(listen.Wav));
        var name_buf: [64]u8 = undefined;
        const name = try std.fmt.bufPrint(&name_buf, "crab_{s}_{t}.wav", .{ move.name, side });
        try out.writeFile(io, .{ .sub_path = name, .data = all });
        const at = lines.end;
        try lines.print("{s} lufs={d:.1} peak_db={d:.1} clicks={d}\n", .{
            name, r.lufs, r.sound.peak_db, r.sound.clicks,
        });
        std.debug.print("{s}", .{lines.buffered()[at..]});
    };
}

const Result = struct { lufs: f32, sound: engine.Meter.Stretch };

fn play(move: Move, side: Side, pcm_out: *std.Io.Writer) !Result {
    const world = &sim.world.overworld;
    var r: robots.Robots = .init(world.robot_homes[0..1], &.{.crab});
    r.state[0] = move.state;
    if (move.state == .alert) r.timer[0] = 22;
    const m = r.middle(0);
    const at = [2]f32{ m[0] + move.dx, m[1] };
    var mixer: engine.Mixer = .{};
    var meter: engine.Meter = .init(rate, channels);
    var loud: engine.Meter.Loudness = .init(rate, channels);
    var pcm: [(rate / tps + 1) * channels]i16 = undefined;
    var tick: u32 = 0;
    while (tick < move.ticks + tail_ticks) : (tick += 1) {
        var heard: std.EnumSet(Sfx) = .empty;
        if (tick < move.ticks) {
            for (move.blows) |b| if (b.tick == tick) {
                switch (r.hit(0, at, b.damage, b.poise)) {
                    .clink => heard.insert(if (side == .new) .crab_clink else .clink),
                    .down => {
                        heard.insert(.robot_down);
                        heard.insert(if (side == .new) .crab_ring else .scrap);
                    },
                    .chip, .broke => heard.insert(.clank),
                    .none => {},
                }
            };
            const e = r.update(0, at, tick, &world.solid);
            const s = switch (side) {
                .new => sim.scene.crab_sound(&r, 0, e, tick + 1),
                .today => if (e) |ev| sim.Game.robot_sounds.get(ev) else null,
            };
            if (s) |x| heard.insert(x);
        }
        const pan = sim.sfx.pan_of(r.middle(0)[0] - at[0]);
        var it = heard.iterator();
        while (it.next()) |s| mixer.play(sim.sfx.samples.get(s), sim.sfx.full, pan, 0);
        const frames: usize = @intCast((tick + 1) * rate / tps - tick * rate / tps);
        const o = pcm[0 .. frames * channels];
        mixer.mix(o);
        meter.add(o);
        loud.add(o);
        try pcm_out.writeAll(std.mem.sliceAsBytes(o));
    }
    return .{ .lufs = loud.integrated() orelse -std.math.inf(f32), .sound = meter.result() };
}
