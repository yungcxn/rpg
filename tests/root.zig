//! the scenario, replay and fuzz tests of the headless game

const std = @import("std");
const sim = @import("sim");
const engine = @import("engine");
const runner = @import("runner");
const verify = runner.verify;
const listen = @import("listen");

comptime {
    // the tools' tile size (art Grid) is the game's
    std.debug.assert(@import("art").Grid.tile_px == engine.frame.tile_px);
}

fn scenario(comptime name: []const u8) !void {
    const script = @embedFile("sim/" ++ name ++ ".txt");
    try runner.check(name, script, @embedFile("golden/" ++ name ++ ".txt"));
}

// FIXME: 19 hand written three line tests, one per sim/*.txt: a new scenario file is
// silently untested until a test is added. One comptime list of names walked by inline for
// (or the build handing the folder's listing in), and a check that every file is listed
test "scenario walk_run" {
    try scenario("walk_run");
}

test "scenario roll" {
    try scenario("roll");
}

test "scenario collision" {
    try scenario("collision");
}

test "scenario daynight" {
    try scenario("daynight");
}

test "scenario night" {
    try scenario("night");
}

test "scenario talk" {
    try scenario("talk");
}

test "scenario items" {
    try scenario("items");
}

test "scenario combat" {
    try scenario("combat");
}

test "scenario weapons" {
    try scenario("weapons");
}

test "scenario chains" {
    try scenario("chains");
}

test "scenario poise" {
    try scenario("poise");
}

test "scenario wolf" {
    try scenario("wolf");
}

test "scenario stalker" {
    try scenario("stalker");
}

test "scenario grazer_lawn" {
    try scenario("grazer_lawn");
}

test "scenario crab_roll" {
    try scenario("crab_roll");
}

test "scenario banger_turn" {
    try scenario("banger_turn");
}

test "scenario collie_shed" {
    try scenario("collie_shed");
}

test "scenario ambience" {
    try scenario("ambience");
}

test "scenario tour" {
    try scenario("tour");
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
        var rec: sim.Recorder = .{ .out = &out.writer };
        try rec.start();
        var prng = std.Random.DefaultPrng.init(seed);
        const rand = prng.random();
        var game = sim.Game.init(&sim.overworld.baked);
        var held: sim.controls.Actions = .empty;
        for (0..3000) |tick_index| {
            if (tick_index % 45 == 0) held = .{ .bits = .{ .mask = rand.int(u6) } };
            if (tick_index == 1000) {
                try rec.command("clock 21");
                game.set_hour(21);
            }
            try rec.tick(held);
            game.step(held);
        }
        try rec.finish(&game);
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
    var rec: sim.Recorder = .{ .out = &out.writer };
    try rec.start();
    var game = sim.Game.init(&sim.overworld.baked);
    var control: sim.control.Control = .{};
    var reply_buf: [512]u8 = undefined;
    const right: sim.controls.Actions = .initMany(&.{.right});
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
    try rec.finish(&game);
    const live = sim.control.state(&game, &control, view_of(&game), &reply_buf);
    const replay = try runner.run(gpa, "recorded commands", out.written());
    defer gpa.free(replay.trace);
    const last = std.mem.lastIndexOfScalar(u8, replay.trace[0 .. replay.trace.len - 1], '\n');
    const replayed = std.mem.trimEnd(u8, replay.trace[if (last) |i| i + 1 else 0..], "\n");
    try std.testing.expectEqualStrings(live, replayed);
}

fn view_of(game: *const sim.Game) sim.control.View {
    const view = runner.view;
    return .{ .cam = sim.scene.camera(sim.scene.focus(game, .{}), view), .view = view };
}

test "random walk keeps every invariant" {
    const seeds = [_]u64{ 1, 2, 3, 42, 1337 };
    for (seeds) |seed| {
        var prng = std.Random.DefaultPrng.init(seed);
        const rand = prng.random();
        var game = sim.Game.init(&sim.overworld.baked);
        var held: sim.controls.Actions = .empty;
        var hold_ticks: u32 = 0;
        for (0..20_000) |_| {
            if (hold_ticks == 0) {
                held = .{ .bits = .{ .mask = rand.int(u6) } };
                hold_ticks = rand.intRangeAtMost(u32, 1, 90);
            }
            hold_ticks -= 1;
            game.step(held);
            try verify.all(&game);
        }
    }
}

test "voices: click free, under clipping, never piling up, the same every time" {
    const testing = std.testing;
    const dialogue = sim.dialogue;
    const reactions = dialogue.reactions;
    const forms = std.enums.values(sim.Player.FormId);
    const cells = std.enums.values(reactions.Person).len * forms.len;
    var all: [dialogue.signs.values.len + 6 + cells]dialogue.Speech = undefined;
    const named = [_]dialogue.Speech{ dialogue.princess, dialogue.vending_empty };
    for (dialogue.signs.values ++ named, 0..) |sign, index| all[index] = sign;
    var count: usize = dialogue.signs.values.len + 2;
    for (std.enums.values(reactions.Person)) |who| for (forms) |form| {
        if (form == .human or reactions.table.get(who).get(form) == .same) continue;
        all[count] = reactions.reaction(who, form).says;
        count += 1;
    };
    var people = [2]sim.speakers.Row{ sim.speakers.person, sim.speakers.person };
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

const Voiced = struct { hash: u64, sound: engine.Meter.Stretch, most: u32 };

fn voiced(speech: *const sim.dialogue.Speech) Voiced {
    const rate = engine.synth.rate;
    const channels = engine.Mixer.channels;
    const tps = sim.Game.ticks_per_second;
    const unit = sim.sfx.pitch_unit;
    var game = sim.Game.init(&sim.overworld.baked);
    game.talk = .{ .speech = speech, .wait = 0 };
    var mixer: engine.Mixer = .{};
    var meter: engine.Meter = .init(rate, channels);
    var hash: std.hash.Wyhash = .init(0);
    var pcm: [(rate / tps + 1) * channels]i16 = undefined;
    var ends: [8]u64 = @splat(0);
    var sample_at: u64 = 0;
    var most: u32 = 0;
    var sound_count: usize = 0;
    var idle: u32 = 0;
    var tail: u32 = 0;
    while (tail < tps / 2) {
        if (game.talk) |talk| {
            idle = if (talk.done()) idle + 1 else 0;
        } else tail += 1;
        game.step(if (idle == 20) .initOne(.interact) else .empty);
        var iterator = game.sounds.as_set().intersectWith(sim.speakers.sounds).iterator();
        while (iterator.next()) |sound| {
            const clip = sim.sfx.clip(sound);
            const pitch: i32 = game.sounds.pitch_of(sound);
            mixer.play(clip, game.sounds.gain_of(sound), 0, game.sounds.pitch_of(sound));
            var live: u32 = 1;
            for (ends) |end_at| live += @intFromBool(end_at > sample_at);
            most = @max(most, live);
            const length = @as(u64, clip.len) * unit / @as(u64, @intCast(unit + pitch));
            ends[sound_count % ends.len] = sample_at + length;
            sound_count += 1;
        }
        const frames: usize = @intCast(game.tick * rate / tps - (game.tick - 1) * rate / tps);
        const out = pcm[0 .. frames * channels];
        mixer.mix(out);
        meter.add(out);
        hash.update(std.mem.sliceAsBytes(out));
        sample_at += frames;
    }
    return .{ .hash = hash.final(), .sound = meter.result(), .most = most };
}

test {
    _ = verify;
    _ = @import("vectors.zig");
    _ = @import("grades.zig");
}

test "fuzz: any held actions keep every invariant" {
    try std.testing.fuzz({}, struct {
        fn one(_: void, smith: *std.testing.Smith) !void {
            var game = sim.Game.init(&sim.overworld.baked);
            const all_bits = std.math.maxInt(@FieldType(sim.controls.Actions, "bits").MaskInt);
            while (!smith.eosWeightedSimple(15, 1)) {
                const mask = smith.valueRangeAtMost(u32, 0, all_bits);
                const held: sim.controls.Actions = .{ .bits = .{ .mask = @intCast(mask) } };
                for (0..smith.valueRangeAtMost(u8, 1, 120)) |_| {
                    game.step(held);
                    try verify.all(&game);
                }
            }
        }
    }.one, .{});
}

test "fuzz: control lines never crash" {
    try std.testing.fuzz({}, struct {
        fn one(_: void, smith: *std.testing.Smith) !void {
            var game = sim.Game.init(&sim.overworld.baked);
            var ctl: sim.control.Control = .{};
            var line: [96]u8 = undefined;
            var reply: [512]u8 = undefined;
            const view: sim.control.View = .{ .cam = .{ 0, 0 }, .view = runner.view };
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
