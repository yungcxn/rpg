//! tests: the relics' ping and creak as live calls, their counts, distance and loudness

const std = @import("std");
const engine = @import("engine");
const calls = @import("../calls.zig");
const sfx = @import("../sfx.zig");
const ambience = @import("../ambience.zig");
const probe = @import("probe.zig");
const roll = @import("roll.zig");

const call = engine.call;
const Mixer = engine.Mixer;
const Heard = ambience.Heard;
const Where = ambience.Where;
const RelicSound = ambience.RelicSound;
const relic_away = ambience.relic_away;
const relic_heard = ambience.relic_heard;
const ticks_per_second = roll.ticks_per_second;
const called = probe.called;
const index_of = probe.index_of;
const near_to = probe.near_to;

const ten_minutes = 10 * 60 * ticks_per_second;

fn live(s: RelicSound) *const call.Call {
    return switch (s) {
        .ping => &calls.relic_ping,
        .creak => &calls.relic_creak,
    };
}

fn baked(s: RelicSound) sfx.Sfx {
    return switch (s) {
        .ping => .ping,
        .creak => .creak,
    };
}

test "relics: pings and creaks only near them, never a baked shot, creaks twice as often in wind" {
    const t = std.testing;
    const by: Where = .{ .tick = 0, .hour = 12, .near = near_to(.relic, 1), .at = .{ 0, 0 } };
    const still = called(0, ten_minutes, by);
    const pings = still[index_of(&calls.relic_ping)];
    const creaks = still[index_of(&calls.relic_creak)];
    try t.expect(pings >= 70 and pings <= 130);
    try t.expect(creaks >= 25 and creaks <= 60);
    var windy = by;
    windy.weather = .{ .kind = .windy, .strength = 1 };
    const gusts = called(0, ten_minutes, windy)[index_of(&calls.relic_creak)];
    try t.expect(gusts >= creaks * 3 / 2 and gusts <= creaks * 3);

    var away = by;
    away.near = near_to(.relic, relic_heard);
    const gone = called(0, ten_minutes, away);
    try t.expectEqual(0, gone[index_of(&calls.relic_ping)] + gone[index_of(&calls.relic_creak)]);

    const shots = probe.heard(0, ten_minutes, by);
    try t.expectEqual(0, shots.get(.ping) + shots.get(.creak));
}

test "relics: each tile away duller, wetter and quieter, every call its own singer" {
    const t = std.testing;
    for ([_]RelicSound{ .ping, .creak }) |s| {
        for (1..relic_heard) |tiles| {
            try t.expect(relic_away(s, @intCast(tiles)) > relic_away(s, @intCast(tiles - 1)));
        }
        for (relic_heard..256) |tiles| {
            try t.expectEqual(relic_away(s, relic_heard - 1), relic_away(s, @intCast(tiles)));
        }
    }
    var seeds: [2]?u32 = .{ null, null };
    var same_seed: u32 = 0;
    const by: Where = .{ .tick = 0, .hour = 12, .near = near_to(.relic, 0), .at = .{ 0, 0 } };
    var w = by;
    for (0..ten_minutes) |i| {
        w.tick = @intCast(i);
        const h = ambience.sounds(w);
        for (h.calls.slice()) |c| {
            const slot: usize = if (c.call == &calls.relic_ping) 0 else if (c.call ==
                &calls.relic_creak) 1 else continue;
            if (seeds[slot] == c.seed) same_seed += 1;
            seeds[slot] = c.seed;
        }
    }
    try t.expectEqual(0, same_seed);
}

const take_seeds = 32;
const seed_stride = 7919;
const take_seconds = std.enums.EnumArray(RelicSound, u32).init(.{ .ping = 2, .creak = 3 });

// lufs of `take_seeds` takes as the game plays them `tiles` from a relic, each alone through
// the mixer in the place's room, panned as the game scatters them: the old baked clip with its
// gain and pitch jitter, or the live call
fn takes_lufs(s: RelicSound, tiles: u8, is_live: bool) !f32 {
    const rate = engine.synth.rate;
    const channels = Mixer.channels;
    const frames = take_seconds.get(s) * rate;
    const out = try std.testing.allocator.alloc(i16, frames * channels);
    defer std.testing.allocator.free(out);
    const mixer = try std.testing.allocator.create(Mixer);
    defer std.testing.allocator.destroy(mixer);
    var loudness: engine.Meter.Loudness = .init(rate, channels);
    const by: Where = .{ .tick = 0, .hour = 12, .near = near_to(.relic, tiles), .at = .{ 0, 0 } };
    const room = ambience.sounds(by).room;
    for (1..take_seeds + 1) |k| {
        const tick: u32 = @intCast(k * seed_stride);
        mixer.* = .{};
        mixer.set_room(room);
        var h: Heard = .{ .tick = tick };
        const pan = Heard.scatter(roll.mix(tick, 2));
        if (is_live) {
            h.call_from(live(s), roll.hash(tick, 1), pan, relic_away(s, tiles), 0);
            mixer.play_call(h.calls.items[0]);
        } else {
            h.add(baked(s), Heard.falloff(@floatFromInt(tiles), relic_heard), pan);
            const shot = h.shots.items[0];
            mixer.play(sfx.clip(shot.sound), shot.gain, shot.pan, shot.pitch);
        }
        mixer.mix(out);
        loudness.add(out);
    }
    return loudness.integrated() orelse -std.math.inf(f32);
}

const near_within_lu = 1.0;
const farthest_under_lu = 3.0;

test "exhaustive: relics: within 1 lu of the baked sounds near, quieter every tile away" {
    try @import("../../dev/exhaustive.zig").optimized_only();
    const t = std.testing;
    for ([_]RelicSound{ .ping, .creak }) |s| {
        const old = try takes_lufs(s, 0, false);
        const near = try takes_lufs(s, 0, true);
        try t.expect(@abs(near - old) <= near_within_lu);
        var last = near;
        for (1..relic_heard) |tiles| {
            const now = try takes_lufs(s, @intCast(tiles), true);
            try t.expect(now < last);
            last = now;
        }
        try t.expect(last <= near - farthest_under_lu);
    }
}
