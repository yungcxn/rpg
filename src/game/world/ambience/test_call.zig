//! tests: live calls by day and night, water, crickets and the relics' ping and creak

const std = @import("std");
const Mixer = @import("engine:audio/Mixer.zig");
const Meter = @import("engine:dev/Meter.zig");
const Rng = @import("engine:Rng.zig");
const maker_call = @import("engine:audio/maker/call.zig");
const audio_synth = @import("engine:audio/synth.zig");
const layout = @import("engine:shader/layout.zig");
const ambience_call = @import("call.zig");
const call_id = @import("call_id.zig");
const table = @import("table.zig");
const ambience = @import("../ambience.zig");
const Where = @import("Where.zig");
const probe = @import("probe.zig");
const recipe = @import("recipe");
const ambience_bed = @import("bed.zig");
const Heard = @import("Heard.zig");

test "birds by day, the night's callers and crickets at night, water only near water" {
    const t = std.testing;
    const ten = 10 * 60 * layout.ticks_per_second;
    const noon = probe.called(0, ten, .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } });
    try t.expect(probe.total(noon, &probe.day_birds) >= 5);
    try t.expectEqual(@as(u32, 0), probe.total(noon, &probe.night_calls));
    try t.expectEqual(@as(u32, 0), probe.heard(0, ten, .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } })
        .get(.water));
    const dark: Where = .{ .tick = 0, .hour = 23, .water = .{ 0, 0 }, .at = .{ 0, 0 } };
    const night = probe.called(0, ten, dark);
    try t.expectEqual(@as(u32, 0), probe.total(night, &probe.day_birds));
    try t.expect(probe.heard(
        0,
        60 * layout.ticks_per_second,
        dark,
    ).get(.water) >= 10);
    for (ambience_bed.crickets) |c| try t.expect(probe.bed_gain(ambience.sounds(dark), c) > 0);
    var day = dark;
    day.hour = 12;
    for (ambience_bed.crickets) |c| try t.expectEqual(
        @as(u8, 0),
        probe.bed_gain(ambience.sounds(day), c),
    );
}

test "species by place: lark over the field, wren in the forest, reed bird at the pond" {
    const t = std.testing;
    const ten = 10 * 60 * layout.ticks_per_second;
    const field = probe.called(0, ten, .{ .tick = 0, .hour = 9, .at = .{ 0, 0 } });
    try t.expect(
        probe.count(field, &ambience_call.lark) >= 3 and
            probe.count(field, &ambience_call.yellowhammer) >= 2,
    );
    try t.expectEqual(
        @as(u32, 0),
        probe.count(field, &ambience_call.wren) + probe.count(field, &ambience_call.coot),
    );
    const woods = probe.called(0, ten, probe.at_hour(9, probe.near_to(.forest, 0)));
    const forest_birds = [_]*const maker_call.Spec{
        &ambience_call.wren,      &ambience_call.chaffinch, &ambience_call.great_tit,
        &ambience_call.blackbird, &ambience_call.pigeon,
    };
    for (forest_birds) |b| try t.expect(probe.count(woods, b) >= 2);
    const strays = probe.count(woods, &ambience_call.lark) +
        probe.count(woods, &ambience_call.reed_warbler);
    try t.expectEqual(@as(u32, 0), strays);
    const pond = probe.called(0, ten, probe.at_hour(9, probe.near_to(.water, 0)));
    try t.expect(
        probe.count(pond, &ambience_call.reed_warbler) >= 4 and
            probe.count(pond, &ambience_call.coot) >= 2,
    );
    try t.expectEqual(@as(u32, 0), probe.count(pond, &ambience_call.lark));
    for ([_]probe.Counts{ field, woods, pond }) |n| try t.expect(
        probe.count(n, &ambience_call.crow) >= 1,
    );
}

test "a dawn chorus, a midday lull" {
    const t = std.testing;
    const ten = 10 * 60 * layout.ticks_per_second;
    const at = struct {
        fn birds(hour: f32) u32 {
            const where = probe.at_hour(hour, probe.near_to(.forest, 3));
            return probe.total(probe.called(0, ten, where), &probe.day_birds);
        }
    }.birds;
    const dawn = at(6);
    const morning = at(9);
    const noon = at(13);
    try t.expect(dawn > 2 * morning and morning > noon + noon / 3);
    try t.expectEqual(@as(u32, 0), at(3));
}

test "callers start at random ticks: gaps short and long (poisson), some answered" {
    const t = std.testing;
    const where: Where = .{
        .tick = 0,
        .hour = 9,
        .near = probe.near_to(.forest, 0),
        .at = .{ 0, 0 },
    };
    var last: ?u32 = null;
    var shortest: u32 = std.math.maxInt(u32);
    var longest: u32 = 0;
    var spans: u32 = 0;
    var gaps: u32 = 0;
    var answered: u32 = 0;
    var moment = where;
    for (0..60 * 60 * layout.ticks_per_second) |i| {
        moment.tick = @intCast(i);
        for (ambience.sounds(moment).calls.slice()) |played| {
            if (played.call != call_id.id(&ambience_call.wren)) continue;
            answered += @intFromBool(played.answers > 0);
            if (last) |previous| {
                shortest = @min(shortest, moment.tick - previous);
                longest = @max(longest, moment.tick - previous);
                spans += moment.tick - previous;
                gaps += 1;
            }
            last = moment.tick;
        }
    }
    const mean = spans / gaps;
    try t.expect(gaps >= 30);
    try t.expect(shortest < mean / 4);
    try t.expect(longest > 2 * mean);
    try t.expect(answered > gaps / 5 and answered < gaps * 3 / 4);
}

test "the night: owl pairs and steps by the forest, a nightjar over the field, a far fox" {
    const t = std.testing;
    const half_hour = 30 * 60 * layout.ticks_per_second;
    const woods = probe.called(0, half_hour, .{
        .tick = 0,
        .hour = 23,
        .near = probe.near_to(.forest, 1),
        .at = .{ 0, 0 },
    });
    try t.expect(
        probe.count(woods, &ambience_call.owl) >= 4 and
            probe.count(woods, &ambience_call.ke_wick) >= 4,
    );
    try t.expect(
        probe.count(woods, &ambience_call.steps) >= 4 and
            probe.count(woods, &ambience_call.twig) >= 4,
    );
    const field = probe.called(0, half_hour, .{ .tick = 0, .hour = 23, .at = .{ 0, 0 } });
    const nightjar = probe.index_of(&ambience_call.nightjar);
    try t.expect(field[nightjar] >= 4 and woods[nightjar] * 3 < field[nightjar]);
    try t.expectEqual(
        @as(u32, 0),
        probe.total(field, &.{ &ambience_call.owl, &ambience_call.ke_wick, &ambience_call.steps }),
    );
    const fox = probe.count(woods, &ambience_call.fox) + probe.count(field, &ambience_call.fox);
    try t.expect(fox >= 2 and fox <= 30);
    var x: Where = .{ .tick = 0, .hour = 1, .at = .{ 0, 0 } };
    for (0..half_hour) |i| {
        x.tick = @intCast(i);
        const fox_id = call_id.id(&ambience_call.fox);
        for (ambience.sounds(x).calls.slice()) |played| if (played.call == fox_id) try t.expect(
            played.far >= 170,
        );
    }
}

test "far calls are quieter: the gain falls with how far" {
    var heard: Heard = .{};
    heard.call_from(&ambience_call.crow, 1, 0, 0, 0);
    heard.call_from(&ambience_call.crow, 1, 0, 255, 0);
    try std.testing.expectEqual(@as(u8, Heard.near_loud), heard.calls.items[0].gain);
    try std.testing.expectEqual(
        @as(u8, Heard.near_loud - Heard.far_quiet),
        heard.calls.items[1].gain,
    );
}

test "one shots wander a little in pitch and loudness" {
    const t = std.testing;
    var pitches = std.AutoHashMapUnmanaged(i8, void).empty;
    defer pitches.deinit(t.allocator);
    var gains = std.AutoHashMapUnmanaged(u8, void).empty;
    defer gains.deinit(t.allocator);
    for (0..5 * 60 * layout.ticks_per_second) |i| {
        const heard = ambience.sounds(
            .{ .tick = @intCast(i), .hour = 23, .water = .{ 0, 0 }, .at = .{ 0, 0 } },
        );
        const water = heard.shots.of(.water) orelse continue;
        const pitch = water.pitch;
        try t.expect(@abs(pitch) <= Heard.pitch_jitter);
        try pitches.put(t.allocator, pitch, {});
        try gains.put(t.allocator, water.gain, {});
    }
    try t.expect(pitches.count() >= 8 and gains.count() >= 8);
}

test "cicadas sing in choruses by day, never as a drone, the higurashi at dusk" {
    const t = std.testing;
    var noon_calls: u32 = 0;
    var longest_quiet: u32 = 0;
    var last: u32 = 0;
    for (0..ten_minutes) |i| {
        const tick: u32 = @intCast(i);
        const animal_call = ambience.cicada(tick, 12) orelse continue;
        try t.expect(
            animal_call == &ambience_call.cicada or animal_call == &ambience_call.cicada_abura,
        );
        noon_calls += 1;
        longest_quiet = @max(longest_quiet, tick - last);
        last = tick;
    }
    try t.expect(noon_calls >= 20 and noon_calls <= 10 * 20 * ambience.chorus_calls_most);
    try t.expect(longest_quiet >= ambience.chorus_ticks);
    var dusk: u32 = 0;
    for (0..ten_minutes) |i| {
        const animal_call = ambience.cicada(@intCast(i), 18) orelse continue;
        try t.expectEqual(&ambience_call.higurashi, animal_call);
        dusk += 1;
    }
    try t.expect(dusk > 0);
    for (0..ten_minutes) |i| try t.expect(ambience.cicada(@intCast(i), 23) == null);
}

test "cicada calls never overlap each other" {
    var last: ?u32 = null;
    for (0..20 * 60 * layout.ticks_per_second) |i| {
        const tick: u32 = @intCast(i);
        if (ambience.cicada(tick, 12) == null) continue;
        if (last) |l| try std.testing.expect(tick - l >= ambience.call_gap_ticks);
        last = tick;
    }
}

test "a cicada call ends before the next one of its chorus starts" {
    for ([_]*const maker_call.Spec{
        &ambience_call.cicada,
        &ambience_call.cicada_abura,
        &ambience_call.higurashi,
    }) |c| {
        var most: u64 = 0;
        for (1..20) |seed| {
            var voice: maker_call.Voice = .{};
            voice.start(&call_id.table, .{
                .call = call_id.id(c),
                .seed = @intCast(seed * 7919),
                .gain = 255,
                .pan = 0,
            });
            var frames: u64 = 0;
            var dry: [2 * 256]i32 = undefined;
            var send: [256]i32 = undefined;
            while (voice.on) : (frames += 256) {
                @memset(&dry, 0);
                voice.add(&call_id.table, &dry, &send);
            }
            most = @max(most, frames);
        }
        try std.testing.expect(
            most * layout.ticks_per_second < ambience.call_gap_ticks *
                audio_synth.rate,
        );
    }
}

test "places: frogs and water louder nearer the pond, woodpecker by day" {
    const t = std.testing;
    const minutes = 5 * 60 * layout.ticks_per_second;
    const pond: Where = .{ .tick = 0, .hour = 22, .water = .{ 16, 0 }, .at = .{ 0, 0 } };
    const frogs = probe.called(0, minutes, pond);
    try t.expect(
        probe.count(frogs, &ambience_call.frog) +
            probe.count(frogs, &ambience_call.frog_trill) >= 30,
    );
    var pond_day = pond;
    pond_day.hour = 12;
    const pond_noon = probe.called(0, minutes, pond_day);
    try t.expectEqual(@as(u32, 0), probe.count(pond_noon, &ambience_call.frog) +
        probe.count(pond_noon, &ambience_call.frog_trill));
    const dry_where: Where = .{ .tick = 0, .hour = 22, .at = .{ 0, 0 } };
    const dry = probe.called(0, minutes, dry_where);
    try t.expectEqual(
        @as(u32, 0),
        probe.count(dry, &ambience_call.frog) + probe.count(dry, &ambience_call.frog_trill),
    );
    try t.expectEqual(@as(u32, 0), probe.heard(0, minutes, dry_where).get(.water));
    const woods: Where = .{
        .tick = 0,
        .hour = 10,
        .near = probe.near_to(.forest, 2),
        .at = .{ 0, 0 },
    };
    const woods_day = probe.called(0, minutes, woods);
    try t.expect(probe.count(woods_day, &ambience_call.woodpecker) >= 5);
    var woods_late = woods;
    woods_late.hour = 23;
    try t.expectEqual(
        @as(u32, 0),
        probe.count(probe.called(0, minutes, woods_late), &ambience_call.woodpecker),
    );
}

test "frogs take turns: no two start within a third of a second, in the rain either" {
    const t = std.testing;
    const minutes = 5 * 60 * layout.ticks_per_second;
    var where: Where = .{ .tick = 0, .hour = 22, .water = .{ 16, 0 }, .at = .{ 0, 0 } };
    for ([_]f32{ 0, 1 }) |rain| {
        where.weather = .{ .kind = .rain, .strength = rain };
        var last: ?u32 = null;
        for (0..minutes) |tick| {
            where.tick = @intCast(tick);
            for (ambience.sounds(where).calls.slice()) |played| {
                const is_frog = played.call == probe.index_of(&ambience_call.frog) or
                    played.call == probe.index_of(&ambience_call.frog_trill);
                if (!is_frog) continue;
                if (last) |before| try t.expect(where.tick - before >= 18);
                last = where.tick;
            }
        }
        try t.expect(last != null);
    }
}

test "sounds from a place come from its side, louder nearer" {
    const t = std.testing;
    var left: ?Heard = null;
    var right: ?Heard = null;
    for (0..10 * 60 * layout.ticks_per_second) |i| {
        const tick: u32 = @intCast(i);
        const far_left: [2]f32 = .{ -60, 0 };
        const from_left = ambience.sounds(
            .{ .tick = tick, .hour = 22, .water = far_left, .at = .{ 0, 0 } },
        );
        if (from_left.shots.of(.water) != null) left = from_left;
        const near_right: [2]f32 = .{ 20, 10 };
        const from_right = ambience.sounds(
            .{ .tick = tick, .hour = 22, .water = near_right, .at = .{ 0, 0 } },
        );
        if (from_right.shots.of(.water) != null) right = from_right;
    }
    try t.expect(left.?.shots.of(.water).?.pan < 0);
    try t.expect(right.?.shots.of(.water).?.pan > 0);
    try t.expect(left.?.shots.of(.water).?.gain < right.?.shots.of(.water).?.gain);
}

test "a bang near: the day's birds keep quiet, the other sounds go on" {
    const t = std.testing;
    const ten = 10 * 60 * layout.ticks_per_second;
    const noon: Where = .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } };
    var scared = noon;
    scared.scared = true;
    try t.expect(probe.total(probe.called(0, ten, noon), &probe.day_birds) >= 5);
    try t.expectEqual(@as(u32, 0), probe.total(probe.called(0, ten, scared), &probe.day_birds));
    const cicadas = probe.called(0, ten, scared);
    try t.expect(
        probe.count(cicadas, &ambience_call.cicada) +
            probe.count(cicadas, &ambience_call.cicada_abura) > 0,
    );
}

const ten_minutes = 10 * 60 * layout.ticks_per_second;

fn live(s: ambience.RelicSound) *const maker_call.Spec {
    return switch (s) {
        .ping => &ambience_call.relic_ping,
        .creak => &ambience_call.relic_creak,
    };
}

fn baked(s: ambience.RelicSound) recipe.Id {
    return switch (s) {
        .ping => .ping,
        .creak => .creak,
    };
}

test "relics: pings and creaks only near them, never a baked shot, creaks twice as often in wind" {
    const t = std.testing;
    const by: Where = .{
        .tick = 0,
        .hour = 12,
        .near = probe.near_to(.relic, 1),
        .at = .{ 0, 0 },
    };
    const still = probe.called(0, ten_minutes, by);
    const pings = probe.count(still, &ambience_call.relic_ping);
    const creaks = probe.count(still, &ambience_call.relic_creak);
    try t.expect(pings >= 70 and pings <= 130);
    try t.expect(creaks >= 25 and creaks <= 60);
    var windy = by;
    windy.weather = .{ .kind = .windy, .strength = 1 };
    const gusts = probe.count(probe.called(0, ten_minutes, windy), &ambience_call.relic_creak);
    try t.expect(gusts >= creaks * 3 / 2 and gusts <= creaks * 3);

    var away = by;
    away.near = probe.near_to(.relic, ambience.relic_heard);
    const gone = probe.called(0, ten_minutes, away);
    try t.expectEqual(
        0,
        probe.count(gone, &ambience_call.relic_ping) +
            probe.count(gone, &ambience_call.relic_creak),
    );

    const shots = probe.heard(0, ten_minutes, by);
    try t.expectEqual(0, shots.get(.ping) + shots.get(.creak));
}

test "relics: each tile away duller, wetter and quieter, every call its own singer" {
    const t = std.testing;
    for ([_]ambience.RelicSound{ .ping, .creak }) |s| {
        for (1..ambience.relic_heard) |tiles| {
            try t.expect(
                ambience.relic_away(s, @intCast(tiles)) > ambience.relic_away(
                    s,
                    @intCast(tiles - 1),
                ),
            );
        }
        for (ambience.relic_heard..256) |tiles| {
            try t.expectEqual(
                ambience.relic_away(s, ambience.relic_heard - 1),
                ambience.relic_away(s, @intCast(tiles)),
            );
        }
    }
    var seeds: [2]?u32 = .{ null, null };
    var same_seed: u32 = 0;
    const by: Where = .{
        .tick = 0,
        .hour = 12,
        .near = probe.near_to(.relic, 0),
        .at = .{ 0, 0 },
    };
    var where = by;
    for (0..ten_minutes) |i| {
        where.tick = @intCast(i);
        const heard = ambience.sounds(where);
        for (heard.calls.slice()) |c| {
            const slot: usize = slot: {
                if (c.call == call_id.id(&ambience_call.relic_ping)) break :slot 0;
                if (c.call == call_id.id(&ambience_call.relic_creak)) break :slot 1;
                continue;
            };
            if (seeds[slot] == c.seed) same_seed += 1;
            seeds[slot] = c.seed;
        }
    }
    try t.expectEqual(0, same_seed);
}

const take_seeds = 32;
const seed_stride = 7919;
const take_seconds = std.enums.EnumArray(ambience.RelicSound, u32).init(.{ .ping = 2, .creak = 3 });

// lufs of `take_seeds` takes as the game plays them `tiles` from a relic, each alone through
// the mixer in the place's room, panned as the game scatters them: the old baked clip with its
// gain and pitch jitter, or the live call
fn takes_lufs(s: ambience.RelicSound, tiles: u8, is_live: bool) !f32 {
    const rate = audio_synth.rate;
    const channels = Mixer.channels;
    const frames = take_seconds.get(s) * rate;
    const out = try std.testing.allocator.alloc(i16, frames * channels);
    defer std.testing.allocator.free(out);
    const mixer = try std.testing.allocator.create(Mixer);
    defer std.testing.allocator.destroy(mixer);
    var loudness: Meter.Loudness = .init(rate, channels);
    const by: Where = .{
        .tick = 0,
        .hour = 12,
        .near = probe.near_to(.relic, tiles),
        .at = .{ 0, 0 },
    };
    const room = ambience.sounds(by).room;
    for (1..take_seeds + 1) |k| {
        const tick: u32 = @intCast(k * seed_stride);
        mixer.* = .init(table.no_beds);
        mixer.set_room(room);
        var heard: Heard = .{ .tick = tick };
        const pan = Heard.scatter(Rng.mix(tick, 2));
        if (is_live) {
            const away = ambience.relic_away(s, tiles);
            heard.call_from(live(s), Rng.hash(tick, 1), pan, away, 0);
            mixer.play_call(heard.calls.items[0]);
        } else {
            heard.add(
                baked(s),
                Mixer.falloff(@floatFromInt(tiles), ambience.relic_heard),
                pan,
            );
            const shot = heard.shots.slice()[0];
            mixer.play(@backingInt(shot.sound), shot.gain, shot.pan, shot.pitch);
        }
        mixer.mix(out);
        loudness.add(out);
    }
    return loudness.integrated() orelse -std.math.inf(f32);
}

const near_within_lu = 1.0;
const farthest_under_lu = 3.0;

test "exhaustive: relics: within 1 lu of the baked sounds near, quieter every tile away" {
    try @import("engine:dev/exhaustive.zig").optimized_only();
    const t = std.testing;
    for ([_]ambience.RelicSound{ .ping, .creak }) |s| {
        const old = try takes_lufs(s, 0, false);
        const near = try takes_lufs(s, 0, true);
        try t.expect(@abs(near - old) <= near_within_lu);
        var last = near;
        for (1..ambience.relic_heard) |tiles| {
            const now = try takes_lufs(s, @intCast(tiles), true);
            try t.expect(now < last);
            last = now;
        }
        try t.expect(last <= near - farthest_under_lu);
    }
}
