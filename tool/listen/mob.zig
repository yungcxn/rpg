//! the mobs' moves as clips for zig build listen, today's and new sounds

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineDevMeter = @import("engine:dev/Meter.zig");
const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const sim = @import("sim");
const wav = @import("wav.zig");

// ticks mixed after the mob stops, so the last sound rings out

// a hit at `tick` from the player: hp and poise it takes
const Blow = struct { tick: u32, damage: u16, poise: u8 };

const Move = struct {
    kind: sim.entity_mob.Kind,
    name: []const u8,
    // the player's middle this far right of the mob's
    dx: f32,
    state: sim.entity_mob.State,
    // ticks left in that state
    timer: u16 = 0,
    ticks: u32,
    blows: []const Blow = &.{},
};

const crab_hp = sim.entity_mob_kind.table.get(.crab).hp;
const banger_hp = sim.entity_mob_kind.table.get(.banger).hp;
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
            .{ .tick = 0, .damage = 10, .poise = 1 },
            .{ .tick = 12, .damage = 10, .poise = 1 },
            .{ .tick = 30, .damage = 10, .poise = 1 },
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

// what played before each kind had its own: the mobs' shared three, the banger's borrowed
// hiss, thunder and nova, no vent
fn stand_in(event: sim.entity_mob.Event) ?sim.recipe.Id {
    return switch (event) {
        .alert => .mob_beep,
        .windup => .mob_whine,
        .lunge => .mob_lunge,
        .hiss => .dish_hiss,
        .bang => .thunder_near,
        .ring => .nova,
        .vent, .plant, .burst, .lost, .cool, .fold, .wake => null,
        .brake, .blind, .slam, .bump, .fetch, .caught, .jammed, .scent => null,
    };
}

const Side = enum { today, new };

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    for (moves) |move| for ([_]Side{ .today, .new }) |side| {
        var samples = try wav.begin(gpa);
        defer samples.deinit();
        const result = try play(move, side, &samples.writer);
        const all = wav.finish(&samples);
        var name_buf: [64]u8 = undefined;
        const name = try std.fmt.bufPrint(&name_buf, "{t}_{s}_{t}.wav", .{
            move.kind, move.name, side,
        });
        try out.writeFile(io, .{ .sub_path = name, .data = all });
        const at = lines.end;
        try lines.print("{s} lufs={d:.1} peak_db={d:.1} clicks={d} plays:", .{
            name, result.lufs, result.sound.peak_db, result.sound.clicks,
        });
        var played_sounds = result.played.iterator();
        while (played_sounds.next()) |sound| try lines.print(" {t}", .{sound});
        try lines.writeByte('\n');
        std.debug.print("{s}", .{lines.buffered()[at..]});
    };
}

const Result = struct {
    lufs: f32,
    sound: EngineDevMeter.Stretch,
    played: std.EnumSet(sim.recipe.Id),
};

// a mob heard alone sees through everything: no map cover
const no_cover: sim.world_grid.Tiles.Solid = @splat(false);

fn play(move: Move, side: Side, pcm_out: *std.Io.Writer) !Result {
    const world = &sim.overworld.baked;
    var mobs: sim.EntityMobs = .init(world.mob_homes[0..1], &.{move.kind});
    mobs.state[0] = move.state;
    mobs.timer[0] = move.timer;
    const at = mobs.middle(0) + engine_fixed.Vec{ engine_fixed.from_float(move.dx), 0 };
    var mixer: EngineAudioMixer = .init(sim.world_ambience_table.no_beds);
    var meter: EngineDevMeter = .init(engine_audio_synth.rate, EngineAudioMixer.channels);
    var loud: EngineDevMeter.Loudness = .init(engine_audio_synth.rate, EngineAudioMixer.channels);
    var pcm: [EngineAudioMixer.tick_frames_most * EngineAudioMixer.channels]i16 = undefined;
    var played: std.EnumSet(sim.recipe.Id) = .empty;
    var tick: u32 = 0;
    while (tick < move.ticks + engine_shader_layout.ticks_per_second) : (tick += 1) {
        var heard: std.EnumSet(sim.recipe.Id) = .empty;
        if (tick < move.ticks) {
            for (move.blows) |blow| if (blow.tick == tick) {
                switch (mobs.hit(0, at, blow.damage, blow.poise)) {
                    .clink => heard.insert(if (side == .new and move.kind == .crab)
                        .crab_clink
                    else
                        .clink),
                    .down => {
                        heard.insert(.mob_down);
                        heard.insert(
                            if (side ==
                                .new) sim.entity_mob_cue.wreck_sound(move.kind) else .scrap,
                        );
                    },
                    .chip, .broke => heard.insert(.clank),
                    .turned, .rolled, .slipped, .toppled, .wound, .cracked, .hauled, .none => {},
                }
            };
            const event = mobs.update(0, at, tick, &world.solid, &no_cover);
            const sound = switch (side) {
                .new => if (sim.entity_mob_cue.mob_sound(&mobs, 0, event, tick + 1)) |cue|
                    cue.sound
                else
                    null,
                .today => if (event) |happened| stand_in(happened) else null,
            };
            if (sound) |id| heard.insert(id);
        }
        const pan = sim.audio_sfx.pan_of(engine_fixed.float_of(mobs.middle(0)[0] - at[0]));
        played.setUnion(heard);
        var sounds = heard.iterator();
        while (sounds.next()) |sound| mixer.play(@backingInt(sound), EngineAudioMixer.full, pan, 0);
        const frames = EngineAudioMixer.tick_frames(tick + 1);
        const block = pcm[0 .. frames * EngineAudioMixer.channels];
        mixer.mix(block);
        meter.add(block);
        loud.add(block);
        try pcm_out.writeAll(std.mem.sliceAsBytes(block));
    }
    return .{
        .lufs = loud.integrated() orelse -std.math.inf(f32),
        .sound = meter.result(),
        .played = played,
    };
}
