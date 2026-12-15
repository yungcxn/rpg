//! tests: the ambience beds, crickets and levels

const std = @import("std");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineDevMeter = @import("engine:dev/Meter.zig");
const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_shaders_wind = @import("engine:shaders/wind.zig");
const world_air = @import("../../world/air.zig");
const calls = @import("calls.zig");
const call_ids = @import("call_ids.zig");
const fx_particles = @import("../../fx/particles.zig");
const overworld = @import("../../overworld.zig");
const ambience = @import("../ambience.zig");
const Where = @import("Where.zig");
const probe = @import("../probe.zig");
const beds = @import("beds.zig");
const world_ground = @import("../../world/ground.zig");
const Heard = @import("Heard.zig");
const fx_particles_kinds = @import("../../fx/particles/kinds.zig");

test "crickets: faster when warm, near ones hush for a moving player, all after a snap" {
    const t = std.testing;
    try t.expect(beds.dolbear(beds.warmth(20, 0)) > beds.dolbear(beds.warmth(3, 0)));
    try t.expect(beds.dolbear(beds.warmth(23, 1)) < beds.dolbear(beds.warmth(23, 0)));
    try t.expectEqual(@as(u8, 112), beds.dolbear(20));
    const still: Where = .{ .tick = 0, .hour = 23, .at = .{ 0, 0 } };
    var moving = still;
    moving.still = false;
    var quiet_still: u32 = 0;
    var quiet_moving: u32 = 0;
    for (0..20) |k| {
        var still_at = still;
        still_at.tick = @intCast(k * beds.cricket_epoch);
        var moving_at = moving;
        moving_at.tick = still_at.tick;
        for (beds.crickets) |bed| {
            quiet_still += @intFromBool(probe.bed_gain(ambience.sounds(still_at), bed) == 0);
            quiet_moving += @intFromBool(probe.bed_gain(ambience.sounds(moving_at), bed) == 0);
        }
    }
    try t.expectEqual(@as(u32, 0), quiet_still);
    try t.expect(quiet_moving > 10 and quiet_moving < 80);
    var woods = still;
    woods.near = probe.near_to(.forest, 1);
    var snaps: u32 = 0;
    for (0..30 * 60 * engine_shaders_layout.ticks_per_second) |i| {
        woods.tick = @intCast(i);
        const heard = ambience.sounds(woods);
        const snap = for (heard.calls.slice()) |played| {
            if (played.call == call_ids.id(&calls.twig)) break true;
        } else false;
        if (!snap) continue;
        snaps += 1;
        for (beds.crickets) |bed| try t.expectEqual(@as(u8, 0), probe.bed_gain(heard, bed));
        woods.tick += ambience.twig_hush;
        for (beds.crickets) |bed| try t.expect(probe.bed_gain(ambience.sounds(woods), bed) > 0);
    }
    try t.expect(snaps >= 4);
}

test "trunks creak only in the gusts, bubbles only close to the water" {
    const t = std.testing;
    var where: Where = .{
        .tick = 0,
        .hour = 14,
        .near = probe.near_to(.forest, 1),
        .at = .{ 300, 200 },
    };
    var creaks: u32 = 0;
    for (0..30 * 60 * engine_shaders_layout.ticks_per_second) |i| {
        where.tick = @intCast(i);
        const trunk = call_ids.id(&calls.trunk);
        for (ambience.sounds(where).calls.slice()) |played| if (played.call == trunk) {
            creaks += 1;
            const blow = engine_shaders_wind.blow(where.tick, where.at[0], where.at[1], 1);
            try t.expect(@abs(blow) > beds.calm_blow);
        };
    }
    try t.expect(creaks >= 10 and creaks <= 40);
    const ten = 10 * 60 * engine_shaders_layout.ticks_per_second;
    const shore = probe.called(
        0,
        ten,
        .{ .tick = 0, .hour = 12, .water = .{ 20, 0 }, .at = .{ 0, 0 } },
    );
    try t.expect(shore[probe.index_of(&calls.bubbles)] >= 30);
    const off = probe.called(
        0,
        ten,
        .{ .tick = 0, .hour = 12, .water = .{ 80, 0 }, .at = .{ 0, 0 } },
    );
    try t.expectEqual(@as(u32, 0), off[probe.index_of(&calls.bubbles)]);
}

test "a minute of night and day never repeats: no two 5 s windows alike, no clicks" {
    const t = std.testing;
    const Meter = EngineDevMeter;
    var woods = probe.at_hour(23, probe.near_to(.forest, 1));
    woods.forest_pan = -100;
    var shore = probe.at_hour(12, probe.near_to(.water, 0));
    shore.water = .{ 24, 0 };
    var gusty = probe.at_hour(10, probe.near_to(.forest, 1));
    gusty.weather = .{ .kind = .windy, .strength = 1 };
    gusty.crowns = .{ .around = 1, .side = -0.6 };
    const scenes = [_]Where{
        probe.at_hour(23, @splat(world_ground.far)),
        woods,
        probe.at_hour(5.5, probe.near_to(.forest, 2)),
        shore,
        gusty,
    };
    for (scenes) |where| {
        const pcm = try probe.render(t.allocator, where, 60);
        defer t.allocator.free(pcm);
        try t.expect(try Meter.likeness(t.allocator, pcm, engine_audio_synth.rate, 2, 5000) < 0.9);
        try t.expectEqual(@as(u64, 0), Meter.measure(pcm, engine_audio_synth.rate, 2).clicks);
    }
}

test "beds: air always, swelling with the gusts; the rest by place, night and rain" {
    const t = std.testing;
    var lo: u8 = 255;
    var hi: u8 = 0;
    for (0..60 * engine_shaders_layout.ticks_per_second) |i| {
        const heard = ambience.sounds(.{ .tick = @intCast(i), .hour = 12, .at = .{ 400, 300 } });
        try t.expect(probe.bed_gain(heard, .air) > 0);
        lo = @min(lo, heard.levels.get(.air).drive);
        hi = @max(hi, heard.levels.get(.air).drive);
        for ([_]beds.Bed{ .rustle, .water, .insects, .cliff, .hum, .rain }) |b|
            try t.expectEqual(@as(u8, 0), probe.bed_gain(heard, b));
    }
    try t.expect(hi > lo + 60);
    const noon: Where = .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } };
    var where = noon;
    where.crowns = .{ .around = 0.5 };
    try t.expect(probe.bed_gain(ambience.sounds(where), .rustle) > 0);
    where.near = probe.near_to(.water, 0);
    where.water = .{ -40, 0 };
    const pond = ambience.sounds(where);
    try t.expect(probe.bed_gain(pond, .water) > 200 and pond.levels.get(.water).pan < 0);
    where.near = probe.near_to(.cliff, 2);
    try t.expect(probe.bed_gain(ambience.sounds(where), .cliff) > 0);
    where.near = probe.near_to(.relic, 1);
    try t.expect(probe.bed_gain(ambience.sounds(where), .hum) > 0);
    var dark = noon;
    dark.hour = 23;
    try t.expect(probe.bed_gain(ambience.sounds(dark), .insects) > 100);
    dark.weather = .{ .kind = .rain, .strength = 1 };
    try t.expectEqual(@as(u8, 0), probe.bed_gain(ambience.sounds(dark), .insects));
    try t.expectEqual(@as(u8, 255), probe.bed_gain(ambience.sounds(dark), .rain));
}

test "the room follows the place: long by the relics, short and damped in the forest" {
    const t = std.testing;
    const open = beds.room_of(@splat(world_ground.far));
    try t.expectEqual(beds.meadow_room.delay_ms, open.delay_ms);
    const relic = beds.room_of(probe.near_to(.relic, 0));
    try t.expect(relic.delay_ms > open.delay_ms and relic.feedback > open.feedback);
    const woods = beds.room_of(probe.near_to(.forest, 0));
    try t.expect(woods.delay_ms < open.delay_ms and woods.damp > open.damp);
    const between = beds.room_of(probe.near_to(.relic, 2));
    try t.expect(between.delay_ms > open.delay_ms and between.delay_ms < relic.delay_ms);
}

test "weather: rain hushes the birds and hisses, storms thunder, fog muffles" {
    const t = std.testing;
    const minute = 60 * engine_shaders_layout.ticks_per_second;
    const noon: Where = .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } };
    var wet = noon;
    wet.weather = .{ .kind = .rain, .strength = 1 };
    const rainy = probe.heard(0, minute, wet);
    const rain_calls = probe.called(0, minute, wet);
    const hushed = rain_calls[probe.index_of(&calls.cicada)] + rain_calls[
        probe.index_of(
            &calls.cicada_abura,
        )
    ];
    try t.expectEqual(@as(u32, 0), hushed + probe.total(rain_calls, &probe.day_birds));
    try t.expect(rainy.get(.drip) >= 20);
    var stormy = noon;
    stormy.weather = .{ .kind = .storm, .strength = 1 };
    const counts = probe.heard(0, 3 * minute, stormy);
    try t.expect(counts.get(.thunder) + counts.get(.thunder_near) >= 6);
    var foggy = noon;
    foggy.weather = .{ .kind = .fog, .strength = 1 };
    for (0..minute) |i| {
        foggy.tick = @intCast(i);
        const heard = ambience.sounds(foggy);
        for (heard.shots.slice()) |x| try t.expect(x.gain < EngineAudioMixer.full);
        for (heard.calls.slice()) |played| try t.expect(played.gain < EngineAudioMixer.full);
        try t.expect(probe.bed_gain(heard, .air) <= Heard.gain_of(1 - ambience.fog_muffle));
    }
}

test "the wind's beds follow the one wind: the whistle only in strong gusts, more when windy" {
    const t = std.testing;
    var calm = probe.at_hour(12, probe.near_to(.cliff, 1));
    calm.at = .{ 736, 432 };
    var windy = calm;
    windy.weather = .{ .kind = .windy, .strength = 1 };
    var whistles = [2]u32{ 0, 0 };
    for ([_]Where{ calm, windy }, &whistles) |weather_at, *count| {
        var where = weather_at;
        for (0..10 * 60 * engine_shaders_layout.ticks_per_second) |i| {
            where.tick = @intCast(i);
            const heard = ambience.sounds(where);
            const gusts = where.weather.gusts();
            const blow =
                @abs(engine_shaders_wind.blow(where.tick, where.at[0], where.at[1], gusts));
            try t.expectEqual(beds.wind_drive(blow), heard.levels.get(.air).drive);
            try t.expectEqual(heard.levels.get(.air).drive, heard.levels.get(.cliff).drive);
            const sings = heard.levels.get(.whistle).drive > 0;
            if (blow <= beds.whistle_from) try t.expect(!sings);
            count.* += @intFromBool(sings);
        }
    }
    try t.expect(whistles[0] > 0 and whistles[1] > 4 * whistles[0]);
}

fn crown_leaves(kinds: []const fx_particles_kinds.Id) u32 {
    var count: u32 = 0;
    for (kinds) |k| count += @intFromBool(switch (k) {
        .leaf_lime, .leaf_sand, .leaf_orange, .leaf_rust => true,
        else => false,
    });
    return count;
}

test "leaves rustle only near crowns, never in still air, swelling the tick a crown sheds" {
    const t = std.testing;
    var still = probe.at_hour(12, @splat(world_ground.far));
    still.crowns = .{ .around = 1 };
    var bare = still;
    bare.crowns = .{};
    for (0..10 * 60 * engine_shaders_layout.ticks_per_second) |i| {
        still.tick = @intCast(i);
        bare.tick = still.tick;
        try t.expectEqual(@as(u8, 0), probe.bed_gain(ambience.sounds(bare), .rustle));
        const blow = @abs(engine_shaders_wind.blow(still.tick, still.at[0], still.at[1], 1));
        if (blow < beds.calm_blow) try t.expectEqual(
            @as(u8, 0),
            ambience.sounds(still).levels.get(.rustle).drive,
        );
    }
    for ([_][2]f32{ .{ 46, 27 }, .{ 6, 30 } }) |tile| for ([_]f32{ 0, 1 }) |windy| {
        var p: fx_particles.Pool = .{};
        var where = probe.at_hour(12, @splat(world_ground.far));
        where.at = .{ tile[0] * 16, tile[1] * 16 };
        where.weather = .{ .kind = .windy, .strength = windy };
        var shed: u32 = 0;
        for (0..60 * engine_shaders_layout.ticks_per_second) |i| {
            where.tick = @intCast(i);
            p.seed(where.tick);
            _ = p.step();
            const kept = p.n;
            const now: world_air.Now = .{
                .tick = where.tick,
                .at = where.at,
                .hour = 12,
                .weather = where.weather,
            };
            where.crowns = world_air.spawn(&p, overworld.baked.air_land(), now);
            if (crown_leaves(p.kind[kept..p.n]) == 0) continue;
            shed += 1;
            var wind_alone = where;
            wind_alone.crowns.tipped = 0;
            const swelled = ambience.sounds(where).levels.get(.rustle).drive;
            const steady = ambience.sounds(wind_alone).levels.get(.rustle).drive;
            try t.expect(swelled > steady or steady == EngineAudioMixer.full);
        }
        try t.expect(shed >= 2);
    };
}
