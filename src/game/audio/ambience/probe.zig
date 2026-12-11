//! counts the sounds a stretch of ticks fires, for tests and tools

const std = @import("std");
const engine = @import("engine");
const call = engine.call;
const calls = @import("calls.zig");
const sfx = @import("../sfx.zig");
const overworld = @import("../../world/overworld.zig");
const ambience = @import("../ambience.zig");
const Rng = @import("engine").Rng;
const recipes = @import("recipes");

const Heard = ambience.Heard;
const Where = ambience.Where;
const Bed = ambience.Bed;
const sounds = ambience.sounds;
const far = ambience.far;
const ticks_per_second = Rng.ticks_per_second;
const beds = ambience.beds;

pub fn heard(from: u32, ticks: u32, where: Where) std.enums.EnumArray(recipes.Id, u32) {
    var n = std.enums.EnumArray(recipes.Id, u32).initFill(0);
    var w = where;
    for (from..from + ticks) |t| {
        w.tick = @intCast(t);
        for (sounds(w).shots.slice()) |shot| n.getPtr(shot.sound).* += 1;
    }
    return n;
}

const birds = [_]*const call.Call{
    &calls.lark,      &calls.yellowhammer, &calls.wren,         &calls.chaffinch, &calls.great_tit,
    &calls.blackbird, &calls.pigeon,       &calls.reed_warbler, &calls.coot,      &calls.crow,
    &calls.owl,       &calls.ke_wick,      &calls.fox,          &calls.nightjar,  &calls.steps,
    &calls.twig,      &calls.trunk,        &calls.bubbles,      &calls.pipit,     &calls.quail,
};
const live_ones = [_]*const call.Call{
    &calls.cicada,
    &calls.cicada_abura,
    &calls.higurashi,
    &calls.frog,
    &calls.frog_trill,
    &calls.woodpecker,
    &calls.relic_ping,
    &calls.relic_creak,
};
pub const all_calls = birds ++ live_ones;
pub const Counts = [all_calls.len]u32;

pub fn index_of(c: *const call.Call) usize {
    for (all_calls, 0..) |a, i| if (a == c) return i;
    unreachable;
}

pub fn called(from: u32, ticks: u32, where: Where) Counts {
    var n: Counts = @splat(0);
    var w = where;
    for (from..from + ticks) |t| {
        w.tick = @intCast(t);
        const h = sounds(w);
        for (h.calls.slice()) |e| n[index_of(e.call)] += 1;
    }
    return n;
}

pub fn total(n: Counts, of: []const *const call.Call) u32 {
    var s: u32 = 0;
    for (of) |c| s += n[index_of(c)];
    return s;
}

pub fn render(gpa: std.mem.Allocator, where: Where, seconds: u32) ![]i16 {
    const Mixer = engine.Mixer;
    const frames = engine.synth.rate / ticks_per_second;
    const out = try gpa.alloc(i16, seconds * ticks_per_second * frames * Mixer.channels);
    var m: Mixer = .{};
    m.set_beds(&beds.values);
    var w = where;
    for (0..seconds * ticks_per_second) |i| {
        w.tick = @intCast(i);
        const h = sounds(w);
        for (h.shots.slice()) |s| m.play(sfx.clip(s.sound), s.gain, s.pan, s.pitch);
        m.set_levels(&h.beds.values);
        m.set_room(h.room);
        for (h.calls.slice()) |e| m.play_call(e);
        m.mix(out[i * frames * Mixer.channels ..][0 .. frames * Mixer.channels]);
    }
    return out;
}

pub fn near_to(p: overworld.Place, tiles: u8) overworld.Near {
    var n: overworld.Near = @splat(far);
    n[@backingInt(p)] = tiles;
    return n;
}

pub fn at_hour(hour: f32, near: overworld.Near) Where {
    return .{ .tick = 0, .hour = hour, .near = near, .at = @splat(0) };
}

pub fn bed_gain(h: Heard, b: Bed) u8 {
    return h.beds.get(b).gain;
}

pub const day_birds = [_]*const call.Call{
    &calls.lark,      &calls.yellowhammer, &calls.wren,         &calls.chaffinch, &calls.great_tit,
    &calls.blackbird, &calls.pigeon,       &calls.reed_warbler, &calls.coot,      &calls.crow,
};
pub const night_calls = [_]*const call.Call{
    &calls.owl, &calls.ke_wick, &calls.fox, &calls.nightjar,
};
