// the machines' moves as clips for zig build listen (tests/listen.zig): a lone machine (crab,
// collie, banger) at the first robot home against a player standing still (never hurt: the
// robots alone, no game), each move twice: <kind>_<move>_today.wav with the stand ins it had
// (the robots' shared beep, whine and lunge, the dish's hiss, thunder, the nova, the rock's
// clink, the scrap) and <kind>_<move>_new.wav with its own (Game.machine_sound and the hit's
// picks), the open field's echo, no ambience under it, every sound at full gain. a line each
// in lufs.txt (the clip's lufs, peak, clicks).
const std = @import("std");
const engine = @import("engine");
const sim = @import("sim");
const listen = @import("listen.zig");

const rate = engine.synth.rate;
const channels = engine.Mixer.channels;
const tps = sim.Game.ticks_per_second;
const robots = sim.robots;
const Sfx = sim.sfx.Sfx;
// ticks mixed after the machine stops, so the last sound rings out
const tail_ticks = tps;

// a hit at `tick` from the player: hp and poise it takes
const Blow = struct { tick: u32, damage: u8, poise: u8 };

const Move = struct {
    kind: robots.Kind,
    name: []const u8,
    // the player's middle this far right of the machine's
    dx: f32,
    state: robots.State,
    // ticks left in that state
    timer: u16 = 0,
    ticks: u32,
    blows: []const Blow = &.{},
};

const crab_hp = robots.creatures.get(.crab).hp;
const banger_hp = robots.creatures.get(.banger).hp;
const moves = [_]Move{
    // it spots the player 64 px off, skitters near and jabs from range
    .{ .kind = .crab, .name = "approach", .dx = 64, .state = .patrol, .ticks = 150 },
    // up close: the double clamp
    .{ .kind = .crab, .name = "clamp", .dx = 12, .state = .chase, .ticks = 80 },
    // two lights chip it while alert, the second tucks it, a third clinks off the shell, the
    // guard ends in the spin
    .{
        .kind = .crab,
        .name = "guard",
        .dx = 22,
        .state = .alert,
        .timer = 22,
        .ticks = 110,
        .blows = &.{
            .{ .tick = 0, .damage = 1, .poise = 1 },
            .{ .tick = 12, .damage = 1, .poise = 1 },
            .{ .tick = 30, .damage = 1, .poise = 1 },
        },
    },
    // one blow takes its last hp
    .{
        .kind = .crab,
        .name = "death",
        .dx = 22,
        .state = .alert,
        .timer = 22,
        .ticks = 30,
        .blows = &.{
            .{ .tick = 0, .damage = crab_hp, .poise = 9 },
        },
    },
    // it spots the player 80 px off (the whistle), trots near on its chase, nips and drives
    .{ .kind = .collie, .name = "hunt", .dx = 80, .state = .patrol, .ticks = 300 },
    // close: the nip's tell and snap
    .{ .kind = .collie, .name = "nip", .dx = 30, .state = .chase, .ticks = 90 },
    // at the drive's reach: the gather and the gallop
    .{ .kind = .collie, .name = "drive", .dx = 60, .state = .chase, .ticks = 100 },
    // braced with its clock run out, the player off its kick: the hiss, the bang, the vent
    .{ .kind = .banger, .name = "blast", .dx = 60, .state = .brace, .timer = 1, .ticks = 140 },
    // the player up close: the kick's pawls and the shoe
    .{ .kind = .banger, .name = "kick", .dx = 16, .state = .brace, .timer = 200, .ticks = 70 },
    // one blow takes its last hp: the scrap, then the death's ring
    .{
        .kind = .banger,
        .name = "death",
        .dx = 30,
        .state = .brace,
        .timer = 200,
        .ticks = 90,
        .blows = &.{
            .{ .tick = 0, .damage = banger_hp, .poise = 9 },
        },
    },
};

// what played before each kind had its own: the robots' shared three, the banger's borrowed
// hiss, thunder and nova, no vent
fn stand_in(e: robots.Event) ?Sfx {
    return switch (e) {
        .alert => .robot_beep,
        .windup => .robot_whine,
        .lunge => .robot_lunge,
        .hiss => .dish_hiss,
        .bang => .thunder_near,
        .ring => .nova,
        .vent, .plant, .burst, .lost, .cool, .fold, .wake => null,
        .brake, .blind, .slam, .bump, .fetch => null,
    };
}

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
        const name = try std.fmt.bufPrint(&name_buf, "{t}_{s}_{t}.wav", .{
            move.kind, move.name, side,
        });
        try out.writeFile(io, .{ .sub_path = name, .data = all });
        const at = lines.end;
        try lines.print("{s} lufs={d:.1} peak_db={d:.1} clicks={d} plays:", .{
            name, r.lufs, r.sound.peak_db, r.sound.clicks,
        });
        var it = r.played.iterator();
        while (it.next()) |s| try lines.print(" {t}", .{s});
        try lines.writeByte('\n');
        std.debug.print("{s}", .{lines.buffered()[at..]});
    };
}

const Result = struct { lufs: f32, sound: engine.Meter.Stretch, played: std.EnumSet(Sfx) };

fn play(move: Move, side: Side, pcm_out: *std.Io.Writer) !Result {
    const world = &sim.world.overworld;
    var r: robots.Robots = .init(world.robot_homes[0..1], &.{move.kind});
    r.state[0] = move.state;
    r.timer[0] = move.timer;
    const m = r.middle(0);
    const at = [2]f32{ m[0] + move.dx, m[1] };
    var mixer: engine.Mixer = .{};
    var meter: engine.Meter = .init(rate, channels);
    var loud: engine.Meter.Loudness = .init(rate, channels);
    var pcm: [(rate / tps + 1) * channels]i16 = undefined;
    var played: std.EnumSet(Sfx) = .empty;
    var tick: u32 = 0;
    while (tick < move.ticks + tail_ticks) : (tick += 1) {
        var heard: std.EnumSet(Sfx) = .empty;
        if (tick < move.ticks) {
            for (move.blows) |b| if (b.tick == tick) {
                switch (r.hit(0, at, b.damage, b.poise)) {
                    .clink => heard.insert(if (side == .new and move.kind == .crab)
                        .crab_clink
                    else
                        .clink),
                    .down => {
                        heard.insert(.robot_down);
                        heard.insert(if (side == .new) sim.Game.wreck_sound(move.kind) else .scrap);
                    },
                    .chip, .broke => heard.insert(.clank),
                    .turned, .rolled, .slipped, .toppled, .none => {},
                }
            };
            const e = r.update(0, at, tick, &world.solid);
            const s = switch (side) {
                .new => if (sim.Game.machine_sound(&r, 0, e, tick + 1)) |h| h.s else null,
                .today => if (e) |ev| stand_in(ev) else null,
            };
            if (s) |x| heard.insert(x);
        }
        const pan = sim.sfx.pan_of(r.middle(0)[0] - at[0]);
        played.setUnion(heard);
        var it = heard.iterator();
        while (it.next()) |s| mixer.play(sim.sfx.samples.get(s), sim.sfx.full, pan, 0);
        const frames: usize = @intCast((tick + 1) * rate / tps - tick * rate / tps);
        const o = pcm[0 .. frames * channels];
        mixer.mix(o);
        meter.add(o);
        loud.add(o);
        try pcm_out.writeAll(std.mem.sliceAsBytes(o));
    }
    return .{
        .lufs = loud.integrated() orelse -std.math.inf(f32),
        .sound = meter.result(),
        .played = played,
    };
}
