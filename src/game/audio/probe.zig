//! counts the sounds a stretch of ticks fires, for tests and tools

const std = @import("std");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const engine_audio_makers_call = @import("engine:audio/makers/call.zig");
const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const ambience_calls = @import("ambience/calls.zig");
const ambience = @import("ambience.zig");
const AmbienceWhere = @import("ambience/Where.zig");
const recipes = @import("recipes");
const ambience_beds = @import("ambience/beds.zig");
const world_ground = @import("../world/ground.zig");
const AmbienceHeard = @import("ambience/Heard.zig");
const ambience_call_ids = @import("ambience/call_ids.zig");
const tables = @import("tables.zig");

pub fn heard(from: u32, ticks: u32, where: AmbienceWhere) std.enums.EnumArray(recipes.Id, u32) {
    var counts = std.enums.EnumArray(recipes.Id, u32).initFill(0);
    var moment = where;
    for (from..from + ticks) |t| {
        moment.tick = @intCast(t);
        for (ambience.sounds(moment).shots.slice()) |shot| counts.getPtr(shot.sound).* += 1;
    }
    return counts;
}

pub const Counts = [ambience_call_ids.table.len]u32;

pub fn index_of(call: *const engine_audio_makers_call.Call) usize {
    return ambience_call_ids.id(call);
}

pub fn called(from: u32, ticks: u32, where: AmbienceWhere) Counts {
    var counts: Counts = @splat(0);
    var moment = where;
    for (from..from + ticks) |t| {
        moment.tick = @intCast(t);
        const heard_now = ambience.sounds(moment);
        for (heard_now.calls.slice()) |played| counts[played.call] += 1;
    }
    return counts;
}

pub fn total(counts: Counts, of: []const *const engine_audio_makers_call.Call) u32 {
    var sum: u32 = 0;
    for (of) |call| sum += counts[index_of(call)];
    return sum;
}

pub fn render(gpa: std.mem.Allocator, where: AmbienceWhere, seconds: u32) ![]i16 {
    const Mixer = EngineAudioMixer;
    const frames = engine_audio_synth.rate / engine_shaders_layout.ticks_per_second;
    const out = try gpa.alloc(
        i16,
        seconds * engine_shaders_layout.ticks_per_second * frames * Mixer.channels,
    );
    var mixer: Mixer = .init(tables.all);
    var moment = where;
    for (0..seconds * engine_shaders_layout.ticks_per_second) |i| {
        moment.tick = @intCast(i);
        const heard_now = ambience.sounds(moment);
        for (heard_now.shots.slice()) |shot| {
            mixer.play(@backingInt(shot.sound), shot.gain, shot.pan, shot.pitch);
        }
        mixer.set_levels(&heard_now.levels.values);
        mixer.set_room(heard_now.room);
        for (heard_now.calls.slice()) |played| mixer.play_call(played);
        mixer.mix(out[i * frames * Mixer.channels ..][0 .. frames * Mixer.channels]);
    }
    return out;
}

pub fn near_to(place: world_ground.Place, tiles: u8) world_ground.Near {
    var near: world_ground.Near = @splat(world_ground.far);
    near[@backingInt(place)] = tiles;
    return near;
}

pub fn at_hour(hour: f32, near: world_ground.Near) AmbienceWhere {
    return .{ .tick = 0, .hour = hour, .near = near, .at = @splat(0) };
}

pub fn bed_gain(sounds: AmbienceHeard, which: ambience_beds.Bed) u8 {
    return sounds.levels.get(which).gain;
}

pub const day_birds = [_]*const engine_audio_makers_call.Call{
    &ambience_calls.lark,      &ambience_calls.yellowhammer,
    &ambience_calls.wren,      &ambience_calls.chaffinch,
    &ambience_calls.great_tit, &ambience_calls.blackbird,
    &ambience_calls.pigeon,    &ambience_calls.reed_warbler,
    &ambience_calls.coot,      &ambience_calls.crow,
};
pub const night_calls = [_]*const engine_audio_makers_call.Call{
    &ambience_calls.owl, &ambience_calls.ke_wick, &ambience_calls.fox, &ambience_calls.nightjar,
};
