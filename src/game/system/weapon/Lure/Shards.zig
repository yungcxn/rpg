//! slivers of a lamp's light, torn off a foe on his far side

const std = @import("std");
const trig = @import("engine:trig.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const game_fx_particle = @import("../../../fx/particle.zig");

const Shards = @This();
const Fx = alien_pack.Tables.Of(.lurefx);

pub const most = 24;
all: [most]Shard = @splat(.{}),
next: u8 = 0,

pub const Shard = struct {
    level: u2 = 1,
    /// px on the ground, and over it
    at: [2]f32 = .{ 0, 0 },
    up: f32 = 0,
    way: [2]f32 = .{ 0, 0 },
    climbs: f32 = 0,
    age: u8 = lives,

    fn step(self: *Shard) void {
        if (self.age >= lives) return;
        self.age += 1;
        for (&self.at, &self.way) |*px, *way| {
            px.* += way.*;
            way.* *= slows;
        }
        self.up = @max(0, self.up + self.climbs);
        self.climbs -= falls;
    }

    pub fn flip(self: *const Shard) bool {
        return self.way[0] < 0;
    }

    /// drawn along its way, smaller as it goes
    pub fn frame(self: *const Shard) ?*const alien_pack.Tables.Frame {
        if (self.age >= lives) return null;
        const moves = [_]Fx.Move{ .shard1, .shard2, .shard3 };
        const strip = Fx.strip(moves[@as(usize, self.age) * moves.len / lives], self.level, .right);
        const down = self.way[1] - self.climbs;
        const steep = trig.atan2(down, @abs(self.way[0])) / (std.math.pi / 6.0);
        const at: usize = @intFromFloat(std.math.clamp(@round(steep) + 3, 0, 6));
        return &alien_pack.Tables.frames[strip.first + at];
    }
};
const lives = 18;
const slows = 0.927;
const falls = 0.04;
const speeds = [alien_pack.levels]f32{ 1.8, 2, 2.2 };

pub fn step(self: *Shards) void {
    for (&self.all) |*shard| shard.step();
}

/// `n` of them off `at` along `way` (one long)
pub fn fly(
    self: *Shards,
    parts: *game_fx_particle.Pool,
    level: u2,
    at: [2]f32,
    up: f32,
    way: [2]f32,
    n: usize,
) void {
    const goes: f32 = @floatCast(trig.atan2(way[1], way[0]));
    for (0..n) |nth| {
        const last: f32 = @floatFromInt(@max(1, n - 1));
        const share = @as(f32, @floatFromInt(nth)) / last - 0.5;
        const angle = goes + (share + parts.range(-0.1, 0.1)) * (std.math.pi / 2.0);
        const speed = speeds[level - 1] * parts.range(0.6, 1.2);
        const turn = [2]f32{ @floatCast(trig.cos(angle)), @floatCast(trig.sin(angle)) };
        self.all[self.next] = .{
            .level = level,
            .at = .{ at[0] + way[0] * 6, at[1] + way[1] * 3 },
            .up = up,
            // half as deep as it is wide: what goes up the picture climbs
            .way = .{ turn[0] * speed, turn[1] * speed / 2 },
            .climbs = 0.275 - turn[1] * speed / 2,
            .age = 0,
        };
        self.next = (self.next + 1) % most;
    }
}

test "lure: a sliver has a picture as long as it flies, whatever way" {
    const t = std.testing;
    var pool: game_fx_particle.Pool = .{};
    const ways = [_][2]f32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 } };
    for (1..alien_pack.levels + 1) |level| for (ways) |way| {
        var shards: Shards = .{};
        shards.fly(&pool, @intCast(level), .{ 50, 50 }, 9, way, 4);
        for (0..lives) |_| {
            for (shards.all[0..4]) |*shard| try t.expect(shard.frame() != null);
            shards.step();
        }
        for (&shards.all) |*shard| try t.expect(shard.frame() == null);
    };
}
