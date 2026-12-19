//! counts the sounds a stretch of ticks fires, for tests and tools

const std = @import("std");
const Mixer = @import("engine:audio/Mixer.zig");
const maker_call = @import("engine:audio/maker/call.zig");
const audio_synth = @import("engine:audio/synth.zig");
const layout = @import("engine:shader/layout.zig");
const ambience_call = @import("call.zig");
const ambience = @import("../ambience.zig");
const Where = @import("Where.zig");
const recipe = @import("recipe");
const ambience_bed = @import("bed.zig");
const world_ground = @import("../ground.zig");
const Heard = @import("Heard.zig");
const call_id = @import("call_id.zig");
const table = @import("table.zig");

pub fn heard(from: u32, ticks: u32, where: Where) std.enums.EnumArray(recipe.Id, u32) {
    var counts = std.enums.EnumArray(recipe.Id, u32).initFill(0);
    var moment = where;
    for (from..from + ticks) |t| {
        moment.tick = @intCast(t);
        for (ambience.sounds(moment).shots.slice()) |shot| counts.getPtr(shot.sound).* += 1;
    }
    return counts;
}

pub const Counts = [call_id.table.len]u32;

pub fn index_of(animal_call: *const maker_call.Call) usize {
    return call_id.id(animal_call);
}

pub fn called(from: u32, ticks: u32, where: Where) Counts {
    var counts: Counts = @splat(0);
    var moment = where;
    for (from..from + ticks) |t| {
        moment.tick = @intCast(t);
        const heard_now = ambience.sounds(moment);
        for (heard_now.calls.slice()) |played| counts[played.call] += 1;
    }
    return counts;
}

pub fn count(counts: Counts, of: *const maker_call.Call) u32 {
    return counts[index_of(of)];
}

pub fn total(counts: Counts, of: []const *const maker_call.Call) u32 {
    var sum: u32 = 0;
    for (of) |animal_call| sum += counts[index_of(animal_call)];
    return sum;
}

pub fn render(gpa: std.mem.Allocator, where: Where, seconds: u32) ![]i16 {
    const frames = audio_synth.rate / layout.ticks_per_second;
    const out = try gpa.alloc(
        i16,
        seconds * layout.ticks_per_second * frames * Mixer.channels,
    );
    var mixer: Mixer = .init(table.all);
    var moment = where;
    for (0..seconds * layout.ticks_per_second) |i| {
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

pub fn at_hour(hour: f32, near: world_ground.Near) Where {
    return .{ .tick = 0, .hour = hour, .near = near, .at = @splat(0) };
}

pub fn bed_gain(sounds: Heard, which: ambience_bed.Bed) u8 {
    return sounds.levels.get(which).gain;
}

pub const day_birds = [_]*const maker_call.Call{
    &ambience_call.lark,      &ambience_call.yellowhammer,
    &ambience_call.wren,      &ambience_call.chaffinch,
    &ambience_call.great_tit, &ambience_call.blackbird,
    &ambience_call.pigeon,    &ambience_call.reed_warbler,
    &ambience_call.coot,      &ambience_call.crow,
};
pub const night_calls = [_]*const maker_call.Call{
    &ambience_call.owl, &ambience_call.ke_wick, &ambience_call.fox, &ambience_call.nightjar,
};
