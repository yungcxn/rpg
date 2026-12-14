//! the particles heard as they touch down: leaves, crown drips, thrown drops, sparks
// one sound a group a tick, likelier the more touch down at once, placed at the nearest

const std = @import("std");
const engine = @import("engine");
const Game = @import("../../Game.zig");
const kinds = @import("../../fx/particles/kinds.zig");
const particles = @import("../../fx/particles.zig");
const sfx = @import("../../audio/sfx.zig");
const recipes = @import("recipes");
const game_sound = @import("sound.zig");

const Group = enum { leaf, drip, drop, spark };
const salt = 0x700;
// the pitch wanders this far either way, in 1/256 of the speed
const wander = 12;

// a group's sound, its gain up close, and one touch in `odds` heard when it lands alone;
// levels from the listen clips (kb sound): a leaf 4 lu under the windy forest, a crown's drip
// patter 13 under the rain, a foot's drop 5 under its splash, a spark 6 under the clank
const Heard = struct { sound: recipes.Id, gain: u8, odds: u8 };
const heard = std.EnumArray(Group, Heard).init(.{
    .leaf = .{ .sound = .leaf_land, .gain = engine.Mixer.full, .odds = 3 },
    .drip = .{ .sound = .drop_land, .gain = 130, .odds = 3 },
    .drop = .{ .sound = .drop_land, .gain = engine.Mixer.full, .odds = 2 },
    .spark = .{ .sound = .spark_land, .gain = engine.Mixer.full, .odds = 2 },
});

fn group_of(kind: kinds.Id) ?Group {
    return switch (kind) {
        .leaf, .leaf_lime, .leaf_sand, .leaf_orange, .leaf_rust => .leaf,
        .drip => .drip,
        .drop => .drop,
        .spark, .zap => .spark,
        else => null,
    };
}

pub fn hear(game: *Game, touches: []const particles.Pool.Touch) void {
    const ear = game.player.feet_middle();
    const far: @Vector(2, f32) = @splat(std.math.inf(f32));
    var count = std.EnumArray(Group, u8).initFill(0);
    var nearest = std.EnumArray(Group, @Vector(2, f32)).initFill(far);
    for (touches) |touch| {
        const group = group_of(touch.kind) orelse continue;
        const at = @Vector(2, f32){ @floatFromInt(touch.x), @floatFromInt(touch.y) };
        const offset = at / @as(@Vector(2, f32), @splat(engine.particles.pos_one)) - ear;
        count.getPtr(group).* += 1;
        const best = nearest.get(group);
        if (@reduce(.Add, offset * offset) < @reduce(.Add, best * best)) nearest.set(group, offset);
    }

    for (std.enums.values(Group)) |group| {
        const touched = count.get(group);
        const group_sound = heard.get(group);
        const roll = engine.Rng.hash(game.tick, salt + @as(u32, @backingInt(group)));
        if (touched == 0 or roll % group_sound.odds >= touched) continue;
        const offset = nearest.get(group);
        const near_gain: u16 = sfx.gain_of(engine.vecmath.len(offset));
        const gain = near_gain * group_sound.gain / engine.Mixer.full;
        if (gain == 0) continue;
        const pitch: i8 = @intCast(@as(i32, @intCast((roll >> 8) % (2 * wander + 1))) - wander);
        game_sound.put(game, group_sound.sound, @intCast(gain), sfx.pan_of(offset[0]), pitch);
    }
}
