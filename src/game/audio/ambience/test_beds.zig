//! tests: the ambience beds, crickets and levels

const std = @import("std");
const engine = @import("engine");
const air = @import("../../world/air.zig");
const calls = @import("../calls.zig");
const particles = @import("../../fx/particles.zig");
const sfx = @import("../sfx.zig");
const weather = @import("../../world/weather.zig");
const overworld = @import("../../world/overworld.zig");
const ambience = @import("../ambience.zig");
const probe = @import("probe.zig");
const twig_hush = ambience.twig_hush;
const fog_muffle = ambience.fog_muffle;
const whistle_from = @import("beds.zig").whistle_from;
const crickets = @import("beds.zig").crickets;
const gain_of = Heard.gain_of;
const wind_drive = @import("beds.zig").wind_drive;
const calm_blow = @import("beds.zig").calm_blow;
const cricket_epoch = @import("beds.zig").cricket_epoch;
const wind = engine.wind;
const day_birds = probe.day_birds;
const meadow_room = @import("beds.zig").meadow_room;
const warmth = @import("beds.zig").warmth;
const call = engine.call;
const roll = @import("engine").roll;

const Heard = ambience.Heard;
const Where = ambience.Where;
const Bed = ambience.Bed;
const sounds = ambience.sounds;
const far = ambience.far;
const ticks_per_second = roll.ticks_per_second;
const at_hour = probe.at_hour;
const near_to = probe.near_to;
const bed_gain = probe.bed_gain;
const heard = probe.heard;
const called = probe.called;
const total = probe.total;
const render = probe.render;
const index_of = probe.index_of;
const room_of = @import("beds.zig").room_of;
const dolbear = @import("beds.zig").dolbear;

test "crickets: faster when warm, near ones hush for a moving player, all after a snap" {
    const t = std.testing;
    try t.expect(dolbear(warmth(20, 0)) > dolbear(warmth(3, 0)));
    try t.expect(dolbear(warmth(23, 1)) < dolbear(warmth(23, 0)));
    try t.expectEqual(@as(u8, 112), dolbear(20));
    const still: Where = .{ .tick = 0, .hour = 23, .at = .{ 0, 0 } };
    var moving = still;
    moving.still = false;
    var quiet_still: u32 = 0;
    var quiet_moving: u32 = 0;
    for (0..20) |k| {
        var a = still;
        a.tick = @intCast(k * cricket_epoch);
        var b = moving;
        b.tick = a.tick;
        for (crickets) |c| {
            quiet_still += @intFromBool(bed_gain(sounds(a), c) == 0);
            quiet_moving += @intFromBool(bed_gain(sounds(b), c) == 0);
        }
    }
    try t.expectEqual(@as(u32, 0), quiet_still);
    try t.expect(quiet_moving > 10 and quiet_moving < 80);
    var woods = still;
    woods.near = near_to(.forest, 1);
    var snaps: u32 = 0;
    for (0..30 * 60 * ticks_per_second) |i| {
        woods.tick = @intCast(i);
        const h = sounds(woods);
        const snap = for (h.calls.slice()) |e| {
            if (e.call == &calls.twig) break true;
        } else false;
        if (!snap) continue;
        snaps += 1;
        for (crickets) |c| try t.expectEqual(@as(u8, 0), bed_gain(h, c));
        woods.tick += twig_hush;
        for (crickets) |c| try t.expect(bed_gain(sounds(woods), c) > 0);
    }
    try t.expect(snaps >= 4);
}

test "trunks creak only in the gusts, bubbles only close to the water" {
    const t = std.testing;
    var w: Where = .{ .tick = 0, .hour = 14, .near = near_to(.forest, 1), .at = .{ 300, 200 } };
    var creaks: u32 = 0;
    for (0..30 * 60 * ticks_per_second) |i| {
        w.tick = @intCast(i);
        for (sounds(w).calls.slice()) |e| if (e.call == &calls.trunk) {
            creaks += 1;
            try t.expect(@abs(wind.blow(w.tick, w.at[0], w.at[1], 1)) > calm_blow);
        };
    }
    try t.expect(creaks >= 10 and creaks <= 40);
    const ten = 10 * 60 * ticks_per_second;
    const shore = called(0, ten, .{ .tick = 0, .hour = 12, .water = .{ 20, 0 }, .at = .{ 0, 0 } });
    try t.expect(shore[index_of(&calls.bubbles)] >= 30);
    const off = called(0, ten, .{ .tick = 0, .hour = 12, .water = .{ 80, 0 }, .at = .{ 0, 0 } });
    try t.expectEqual(@as(u32, 0), off[index_of(&calls.bubbles)]);
}

test "a minute of night and day never repeats: no two 5 s windows alike, no clicks" {
    const t = std.testing;
    const Meter = engine.Meter;
    var woods = at_hour(23, near_to(.forest, 1));
    woods.forest_pan = -100;
    var shore = at_hour(12, near_to(.water, 0));
    shore.water = .{ 24, 0 };
    var gusty = at_hour(10, near_to(.forest, 1));
    gusty.weather = .{ .kind = .windy, .strength = 1 };
    gusty.crowns = .{ .around = 1, .side = -0.6 };
    const scenes = [_]Where{
        at_hour(23, @splat(far)),
        woods,
        at_hour(5.5, near_to(.forest, 2)),
        shore,
        gusty,
    };
    for (scenes) |w| {
        const pcm = try render(t.allocator, w, 60);
        defer t.allocator.free(pcm);
        try t.expect(try Meter.likeness(t.allocator, pcm, engine.synth.rate, 2, 5000) < 0.9);
        try t.expectEqual(@as(u64, 0), Meter.measure(pcm, engine.synth.rate, 2).clicks);
    }
}

test "beds: air always, swelling with the gusts; the rest by place, night and rain" {
    const t = std.testing;
    var lo: u8 = 255;
    var hi: u8 = 0;
    for (0..60 * ticks_per_second) |i| {
        const h = sounds(.{ .tick = @intCast(i), .hour = 12, .at = .{ 400, 300 } });
        try t.expect(bed_gain(h, .air) > 0);
        lo = @min(lo, h.beds.get(.air).drive);
        hi = @max(hi, h.beds.get(.air).drive);
        for ([_]Bed{ .rustle, .water, .insects, .cliff, .hum, .rain }) |b|
            try t.expectEqual(@as(u8, 0), bed_gain(h, b));
    }
    try t.expect(hi > lo + 60);
    const noon: Where = .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } };
    var w = noon;
    w.crowns = .{ .around = 0.5 };
    try t.expect(bed_gain(sounds(w), .rustle) > 0);
    w.near = near_to(.water, 0);
    w.water = .{ -40, 0 };
    const pond = sounds(w);
    try t.expect(bed_gain(pond, .water) > 200 and pond.beds.get(.water).pan < 0);
    w.near = near_to(.cliff, 2);
    try t.expect(bed_gain(sounds(w), .cliff) > 0);
    w.near = near_to(.relic, 1);
    try t.expect(bed_gain(sounds(w), .hum) > 0);
    var dark = noon;
    dark.hour = 23;
    try t.expect(bed_gain(sounds(dark), .insects) > 100);
    dark.weather = .{ .kind = .rain, .strength = 1 };
    try t.expectEqual(@as(u8, 0), bed_gain(sounds(dark), .insects));
    try t.expectEqual(@as(u8, 255), bed_gain(sounds(dark), .rain));
}

test "the room follows the place: long by the relics, short and damped in the forest" {
    const t = std.testing;
    const open = room_of(@splat(far));
    try t.expectEqual(meadow_room.delay_ms, open.delay_ms);
    const relic = room_of(near_to(.relic, 0));
    try t.expect(relic.delay_ms > open.delay_ms and relic.feedback > open.feedback);
    const woods = room_of(near_to(.forest, 0));
    try t.expect(woods.delay_ms < open.delay_ms and woods.damp > open.damp);
    const between = room_of(near_to(.relic, 2));
    try t.expect(between.delay_ms > open.delay_ms and between.delay_ms < relic.delay_ms);
}

test "weather: rain hushes the birds and hisses, storms thunder, fog muffles" {
    const t = std.testing;
    const minute = 60 * ticks_per_second;
    const noon: Where = .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } };
    var wet = noon;
    wet.weather = .{ .kind = .rain, .strength = 1 };
    const rainy = heard(0, minute, wet);
    const rain_calls = called(0, minute, wet);
    const hushed = rain_calls[index_of(&calls.cicada)] + rain_calls[index_of(&calls.cicada_abura)];
    try t.expectEqual(@as(u32, 0), hushed + total(rain_calls, &day_birds));
    try t.expect(rainy.get(.drip) >= 20);
    var stormy = noon;
    stormy.weather = .{ .kind = .storm, .strength = 1 };
    const s = heard(0, 3 * minute, stormy);
    try t.expect(s.get(.thunder) + s.get(.thunder_near) >= 6);
    var foggy = noon;
    foggy.weather = .{ .kind = .fog, .strength = 1 };
    for (0..minute) |i| {
        foggy.tick = @intCast(i);
        const h = sounds(foggy);
        for (h.shots.slice()) |x| try t.expect(x.gain < sfx.full);
        for (h.calls.slice()) |e| try t.expect(e.gain < sfx.full);
        try t.expect(bed_gain(h, .air) <= gain_of(1 - fog_muffle));
    }
}

test "the wind's beds follow the one wind: the whistle only in strong gusts, more when windy" {
    const t = std.testing;
    var calm = at_hour(12, near_to(.cliff, 1));
    calm.at = .{ 736, 432 };
    var windy = calm;
    windy.weather = .{ .kind = .windy, .strength = 1 };
    var whistles = [2]u32{ 0, 0 };
    for ([_]Where{ calm, windy }, &whistles) |w0, *n| {
        var w = w0;
        for (0..10 * 60 * ticks_per_second) |i| {
            w.tick = @intCast(i);
            const h = sounds(w);
            const blow = @abs(wind.blow(w.tick, w.at[0], w.at[1], w.weather.gusts()));
            try t.expectEqual(wind_drive(blow), h.beds.get(.air).drive);
            try t.expectEqual(h.beds.get(.air).drive, h.beds.get(.cliff).drive);
            const sings = h.beds.get(.whistle).drive > 0;
            if (blow <= whistle_from) try t.expect(!sings);
            n.* += @intFromBool(sings);
        }
    }
    try t.expect(whistles[0] > 0 and whistles[1] > 4 * whistles[0]);
}

fn crown_leaves(kinds: []const particles.Kind) u32 {
    var n: u32 = 0;
    for (kinds) |k| n += @intFromBool(switch (k) {
        .leaf_lime, .leaf_sand, .leaf_orange, .leaf_rust => true,
        else => false,
    });
    return n;
}

test "leaves rustle only near crowns, never in still air, swelling the tick a crown sheds" {
    const t = std.testing;
    var still = at_hour(12, @splat(far));
    still.crowns = .{ .around = 1 };
    var bare = still;
    bare.crowns = .{};
    for (0..10 * 60 * ticks_per_second) |i| {
        still.tick = @intCast(i);
        bare.tick = still.tick;
        try t.expectEqual(@as(u8, 0), bed_gain(sounds(bare), .rustle));
        const blow = @abs(wind.blow(still.tick, still.at[0], still.at[1], 1));
        if (blow < calm_blow) try t.expectEqual(@as(u8, 0), sounds(still).beds.get(.rustle).drive);
    }
    for ([_][2]f32{ .{ 46, 27 }, .{ 6, 30 } }) |tile| for ([_]f32{ 0, 1 }) |windy| {
        var p: particles.Pool = .{};
        var w = at_hour(12, @splat(far));
        w.at = .{ tile[0] * 16, tile[1] * 16 };
        w.weather = .{ .kind = .windy, .strength = windy };
        var shed: u32 = 0;
        for (0..60 * ticks_per_second) |i| {
            w.tick = @intCast(i);
            p.seed(w.tick);
            p.step();
            const kept = p.n;
            const now: air.Now = .{ .tick = w.tick, .at = w.at, .hour = 12, .weather = w.weather };
            w.crowns = air.spawn(&p, &overworld.baked, now);
            if (crown_leaves(p.kind[kept..p.n]) == 0) continue;
            shed += 1;
            var wind_alone = w;
            wind_alone.crowns.tipped = 0;
            const swelled = sounds(w).beds.get(.rustle).drive;
            const steady = sounds(wind_alone).beds.get(.rustle).drive;
            try t.expect(swelled > steady or steady == sfx.full);
        }
        try t.expect(shed >= 2);
    };
}
