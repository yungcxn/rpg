//! counts the sounds a stretch of ticks fires, for tests and tools

const std = @import("std");
const engine = @import("engine");
const calls = @import("calls.zig");
const ambience = @import("../ambience.zig");
const recipes = @import("recipes");
const beds = @import("beds.zig");
const overworld_types = @import("../../world/overworld/types.zig");
const Heard = @import("Heard.zig");
const call_ids = @import("call_ids.zig");
const tables = @import("../tables.zig");

pub fn heard(from: u32, ticks: u32, where: ambience.Where) std.enums.EnumArray(recipes.Id, u32) {
    var counts = std.enums.EnumArray(recipes.Id, u32).initFill(0);
    var moment = where;
    for (from..from + ticks) |t| {
        moment.tick = @intCast(t);
        for (ambience.sounds(moment).shots.slice()) |shot| counts.getPtr(shot.sound).* += 1;
    }
    return counts;
}

pub const Counts = [call_ids.table.len]u32;

pub fn index_of(call: *const engine.call.Call) usize {
    return call_ids.id(call);
}

pub fn called(from: u32, ticks: u32, where: ambience.Where) Counts {
    var counts: Counts = @splat(0);
    var moment = where;
    for (from..from + ticks) |t| {
        moment.tick = @intCast(t);
        const heard_now = ambience.sounds(moment);
        for (heard_now.calls.slice()) |played| counts[played.call] += 1;
    }
    return counts;
}

pub fn total(counts: Counts, of: []const *const engine.call.Call) u32 {
    var sum: u32 = 0;
    for (of) |call| sum += counts[index_of(call)];
    return sum;
}

pub fn render(gpa: std.mem.Allocator, where: ambience.Where, seconds: u32) ![]i16 {
    const Mixer = engine.Mixer;
    const frames = engine.synth.rate / engine.layout.ticks_per_second;
    const out = try gpa.alloc(
        i16,
        seconds * engine.layout.ticks_per_second * frames * Mixer.channels,
    );
    var mixer: Mixer = .init(tables.all);
    var moment = where;
    for (0..seconds * engine.layout.ticks_per_second) |i| {
        moment.tick = @intCast(i);
        const heard_now = ambience.sounds(moment);
        for (heard_now.shots.slice()) |shot| {
            mixer.play(@backingInt(shot.sound), shot.gain, shot.pan, shot.pitch);
        }
        mixer.set_levels(&heard_now.beds.values);
        mixer.set_room(heard_now.room);
        for (heard_now.calls.slice()) |played| mixer.play_call(played);
        mixer.mix(out[i * frames * Mixer.channels ..][0 .. frames * Mixer.channels]);
    }
    return out;
}

pub fn near_to(place: overworld_types.Place, tiles: u8) overworld_types.Near {
    var near: overworld_types.Near = @splat(overworld_types.far);
    near[@backingInt(place)] = tiles;
    return near;
}

pub fn at_hour(hour: f32, near: overworld_types.Near) ambience.Where {
    return .{ .tick = 0, .hour = hour, .near = near, .at = @splat(0) };
}

pub fn bed_gain(sounds: Heard, which: beds.Bed) u8 {
    return sounds.beds.get(which).gain;
}

pub const day_birds = [_]*const engine.call.Call{
    &calls.lark,      &calls.yellowhammer, &calls.wren,         &calls.chaffinch, &calls.great_tit,
    &calls.blackbird, &calls.pigeon,       &calls.reed_warbler, &calls.coot,      &calls.crow,
};
pub const night_calls = [_]*const engine.call.Call{
    &calls.owl, &calls.ke_wick, &calls.fox, &calls.nightjar,
};
