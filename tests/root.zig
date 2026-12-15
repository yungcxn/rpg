//! the scenario, replay and fuzz tests of the headless game

const std = @import("std");
const sim = @import("sim");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineDevMeter = @import("engine:dev/Meter.zig");
const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_dev_test_reach = @import("engine:dev/test_reach.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const runner = @import("runner");
const listen = @import("listen");
const test_options = @import("test_options");

comptime {
    // the tools' tile size (art Grid) is the game's
    std.debug.assert(@import("art").Grid.tile_px == engine_shaders_layout.tile_px);
}

fn scenario(comptime name: []const u8) !void {
    const script = @embedFile("sim/" ++ name ++ ".txt");
    try runner.check(name, script, @embedFile("golden/" ++ name ++ ".txt"));
}

// the walks are their own root (build.zig walks), the runner and its invariants a twin
test "every tests/ file's tests are compiled" {
    try engine_dev_test_reach.check(@import("builtin").test_functions, "tests", &.{
        "walks", "runner.zig", "verify.zig",
    });
}

// every tests/sim/*.txt against its golden (the build lists the folder), each failure named
test "scenarios" {
    try std.testing.expect(test_options.scenarios.len > 0);
    var failed = false;
    inline for (test_options.scenarios) |name| scenario(name) catch |err| {
        std.debug.print("scenario {s}: {t}\n", .{ name, err });
        failed = true;
    };
    try std.testing.expect(!failed);
}

test "clear places sit within 5 lu of each other" {
    const gpa = std.testing.allocator;
    const clips = .{
        "field_noon", "forest_noon", "pond_noon", "cliff_noon",
        "relic_noon", "field_dawn",  "pond_dusk", "field_calm",
    };
    var quietest: f32 = 0;
    var loudest: f32 = -100;
    inline for (clips) |name| {
        const outcome = try runner.run(gpa, name, listen.scene(name));
        defer gpa.free(outcome.trace);
        defer gpa.free(outcome.places);
        const key = "lufs=";
        const places = outcome.places;
        const found = std.mem.indexOf(u8, places, key) orelse return error.NoLoudness;
        const start = found + key.len;
        const end = std.mem.indexOfScalarPos(u8, places, start, '\n') orelse places.len;
        const lufs = try std.fmt.parseFloat(f32, outcome.places[start..end]);
        quietest = @min(quietest, lufs);
        loudest = @max(loudest, lufs);
    }
    try std.testing.expect(loudest - quietest <= 5);
}

test "a recorded session replays headless to the same tick and place" {
    const gpa = std.testing.allocator;
    for ([_]u64{ 7, 11, 23 }) |seed| {
        var out: std.Io.Writer.Allocating = .init(gpa);
        defer out.deinit();
        var rec: sim.DevRecorder = .{ .out = &out.writer };
        try rec.start();
        var prng = std.Random.DefaultPrng.init(seed);
        const rand = prng.random();
        var game = sim.Game.init();
        var held: sim.input_controls.Actions = .empty;
        for (0..3000) |tick_index| {
            if (tick_index % 45 == 0) held = .{ .bits = .{ .mask = rand.int(u6) } };
            if (tick_index == 1000) {
                try rec.command("clock 21");
                game.set_hour(21);
            }
            try rec.tick(held);
            game.step(held);
        }
        try rec.finish(&game.player, game.tick);
        const replay = try runner.run(gpa, "recorded", out.written());
        gpa.free(replay.trace);
    }
}

test "every sim command a live session uses replays to the same state" {
    const gpa = std.testing.allocator;
    const commands = [_][]const u8{
        "dev",              "fresh",            "tp 30 24",    "clock 5",
        "weather rain 0.5", "give lantern",     "scariness 2", "cards all",
        "form wolf",        "mob 0 stagger 30", "kind 0 crab", "form human",
    };
    var out: std.Io.Writer.Allocating = .init(gpa);
    defer out.deinit();
    var rec: sim.DevRecorder = .{ .out = &out.writer };
    try rec.start();
    var game = sim.Game.init();
    var control: sim.DevControl = .{};
    var reply_buf: [512]u8 = undefined;
    const right: sim.input_controls.Actions = .initMany(&.{.right});
    _ = control.command("hold right", &game, view_of(&game), &reply_buf);
    for (commands) |line| {
        try rec.command(line);
        const reply = control.command(line, &game, view_of(&game), &reply_buf).?;
        try std.testing.expectEqualStrings("ok", reply);
        for (0..20) |_| {
            try rec.tick(right);
            game.step(right);
        }
    }
    try rec.finish(&game.player, game.tick);
    const live = sim.DevControl.state(&game, &control, view_of(&game), &reply_buf);
    const replay = try runner.run(gpa, "recorded commands", out.written());
    defer gpa.free(replay.trace);
    const last = std.mem.lastIndexOfScalar(u8, replay.trace[0 .. replay.trace.len - 1], '\n');
    const replayed = std.mem.trimEnd(u8, replay.trace[if (last) |i| i + 1 else 0..], "\n");
    try std.testing.expectEqualStrings(live, replayed);
}

fn view_of(game: *const sim.Game) sim.DevControl.View {
    const view = runner.view;
    const focus = sim.view_camera.focus(&game.player, .{});
    return .{ .cam = sim.overworld.camera(focus, view), .size = view };
}

test "random walk keeps every invariant" {
    const seeds = [_]u64{ 1, 2, 3, 42, 1337 };
    for (seeds) |seed| {
        var prng = std.Random.DefaultPrng.init(seed);
        const rand = prng.random();
        var game = sim.Game.init();
        var held: sim.input_controls.Actions = .empty;
        var hold_ticks: u32 = 0;
        for (0..20_000) |_| {
            if (hold_ticks == 0) {
                held = .{ .bits = .{ .mask = rand.int(u6) } };
                hold_ticks = rand.intRangeAtMost(u32, 1, 90);
            }
            hold_ticks -= 1;
            game.step(held);
            try runner.verify.all(&game);
        }
    }
}

test "voices: click free, under clipping, never piling up, the same every time" {
    const testing = std.testing;
    const dialogue = sim.ui_dialogue;
    const forms = std.enums.values(sim.fight_forms.Id);
    const cells = std.enums.values(sim.EntitiesOnlooker.Person).len * forms.len;
    var all: [dialogue.signs.values.len + 6 + cells]dialogue.Speech = undefined;
    const named = [_]dialogue.Speech{ dialogue.princess, dialogue.vending_empty };
    for (dialogue.signs.values ++ named, 0..) |sign, index| all[index] = sign;
    var count: usize = dialogue.signs.values.len + 2;
    for (std.enums.values(sim.EntitiesOnlooker.Person)) |who| for (forms) |form| {
        if (form == .human or sim.ui_dialogue_reactions.table.get(who).get(form) == .same) continue;
        all[count] = sim.ui_dialogue_reactions.reaction(who, form).says;
        count += 1;
    };
    var people = [2]sim.ui_speakers.Row{ sim.ui_speakers.person, sim.ui_speakers.person };
    people[0].semis = -7;
    people[1].semis = 4;
    for (&people) |*who| {
        for (dialogue.signs.values[0..2]) |sign| {
            all[count] = sign;
            all[count].speaker = who;
            count += 1;
        }
    }
    for (all[0..count]) |*speech| {
        const first = voiced(speech);
        const second = voiced(speech);
        try testing.expectEqual(first.hash, second.hash);
        try testing.expectEqual(@as(u64, 0), first.sound.clicks);
        try testing.expectEqual(@as(u64, 0), first.sound.clipped);
        try testing.expect(first.sound.peak_db < -3);
        try testing.expect(first.most <= 2);
    }
}

const Voiced = struct { hash: u64, sound: EngineDevMeter.Stretch, most: u32 };

// the speech typed out alone, as the game's talk types it, its blips mixed tick by tick
fn voiced(speech: *const sim.ui_dialogue.Speech) Voiced {
    const rate = engine_audio_synth.rate;
    const channels = EngineAudioMixer.channels;
    const tps = engine_shaders_layout.ticks_per_second;
    const unit = EngineAudioMixer.pitch_unit;
    var talk: ?sim.UiDialogueTalk = .{ .said = .{ .sign = .east_road }, .wait = 0 };
    var mixer: EngineAudioMixer = .init(sim.world_ambience_tables.no_beds);
    var meter: EngineDevMeter = .init(rate, channels);
    var hash: std.hash.Wyhash = .init(0);
    var pcm: [(rate / tps + 1) * channels]i16 = undefined;
    var ends: [8]u64 = @splat(0);
    var sample_at: u64 = 0;
    var most: u32 = 0;
    var sound_count: usize = 0;
    var idle: u32 = 0;
    var tail: u32 = 0;
    var tick: u64 = 0;
    while (tail < tps / 2) {
        tick += 1;
        var blip: ?sim.ui_speakers.Blip = null;
        if (talk) |*t| {
            idle = if (t.done(speech)) idle + 1 else 0;
            blip = t.step(speech);
            if (idle == 20 and !t.press(speech)) talk = null;
        } else tail += 1;
        if (blip) |typed| {
            const clip = sim.audio_sfx.bank.clip(typed.sound);
            mixer.play(@backingInt(typed.sound), typed.gain, 0, typed.pitch);
            var live: u32 = 1;
            for (ends) |end_at| live += @intFromBool(end_at > sample_at);
            most = @max(most, live);
            const pitched: u64 = @intCast(unit + @as(i32, typed.pitch));
            const length = @as(u64, clip.len) * unit / pitched;
            ends[sound_count % ends.len] = sample_at + length;
            sound_count += 1;
        }
        const frames: usize = @intCast(tick * rate / tps - (tick - 1) * rate / tps);
        const out = pcm[0 .. frames * channels];
        mixer.mix(out);
        meter.add(out);
        hash.update(std.mem.sliceAsBytes(out));
        sample_at += frames;
    }
    return .{ .hash = hash.final(), .sound = meter.result(), .most = most };
}

test {
    _ = runner.verify;
    _ = @import("vectors.zig");
    _ = @import("grades.zig");
}

test "fuzz: any held actions keep every invariant" {
    try std.testing.fuzz({}, struct {
        fn one(_: void, smith: *std.testing.Smith) !void {
            var game = sim.Game.init();
            const all_bits =
                std.math.maxInt(@FieldType(sim.input_controls.Actions, "bits").MaskInt);
            while (!smith.eosWeightedSimple(15, 1)) {
                const mask = smith.valueRangeAtMost(u32, 0, all_bits);
                const held: sim.input_controls.Actions = .{ .bits = .{ .mask = @intCast(mask) } };
                for (0..smith.valueRangeAtMost(u8, 1, 120)) |_| {
                    game.step(held);
                    try runner.verify.all(&game);
                }
            }
        }
    }.one, .{});
}

test "fuzz: control lines never crash" {
    try std.testing.fuzz({}, struct {
        fn one(_: void, smith: *std.testing.Smith) !void {
            var game = sim.Game.init();
            var ctl: sim.DevControl = .{};
            var line: [96]u8 = undefined;
            var reply: [512]u8 = undefined;
            const view: sim.DevControl.View = .{ .cam = .{ 0, 0 }, .size = runner.view };
            while (!smith.eosWeightedSimple(7, 1)) {
                const len = smith.slice(&line);
                _ = ctl.command(line[0..len], &game, view, &reply);
                ctl.steps_left = @min(ctl.steps_left, 5);
                while (ctl.may_tick() and ctl.steps_left > 0) {
                    game.step(ctl.actions());
                    _ = ctl.ticked();
                }
            }
        }
    }.one, .{});
}
