// spell bolts in flight, struct of arrays: they fly straight at `speed` until they hit
// something (the game decides what, `kill`) or run out of `life` ticks. deterministic.
const std = @import("std");

pub const max = 8;
pub const speed = 3.5;
pub const life = 45;
// a bolt's box around its middle, px
pub const size = 6;
// the nova reaches this far from the caster's feet
pub const nova_radius = 34.0;

pub const Bolts = struct {
    n: usize = 0,
    pos: [max][2]f32 = undefined,
    vel: [max][2]f32 = undefined,
    ticks: [max]u16 = undefined,
    damage: [max]u8 = undefined,

    // a new bolt from `at` (its middle) going `dir` (a unit vector); the oldest makes room
    pub fn spawn(b: *Bolts, at: [2]f32, dir: [2]f32, damage: u8) void {
        if (b.n == max) b.kill(0);
        b.pos[b.n] = at;
        b.vel[b.n] = .{ dir[0] * speed, dir[1] * speed };
        b.ticks[b.n] = life;
        b.damage[b.n] = damage;
        b.n += 1;
    }

    // one tick of flight; spent bolts are gone
    pub fn fly(b: *Bolts) void {
        var i: usize = 0;
        while (i < b.n) {
            b.ticks[i] -= 1;
            if (b.ticks[i] == 0) {
                b.kill(i);
                continue;
            }
            b.pos[i] = .{ b.pos[i][0] + b.vel[i][0], b.pos[i][1] + b.vel[i][1] };
            i += 1;
        }
    }

    // removes bolt i, keeping the order of the rest
    pub fn kill(b: *Bolts, i: usize) void {
        inline for (.{ &b.pos, &b.vel, &b.ticks, &b.damage }) |arr| {
            std.mem.copyForwards(@TypeOf(arr[0]), arr[i .. b.n - 1], arr[i + 1 .. b.n]);
        }
        b.n -= 1;
    }

    pub fn box(b: *const Bolts, i: usize) [4]f32 {
        const p = b.pos[i];
        return .{ p[0] - size / 2, p[1] - size / 2, size, size };
    }
};

test "bolts fly straight, run out, the oldest makes room" {
    const t = std.testing;
    var b: Bolts = .{};
    b.spawn(.{ 10, 10 }, .{ 1, 0 }, 1);
    b.fly();
    try t.expectEqual([2]f32{ 10 + speed, 10 }, b.pos[0]);
    for (0..life) |_| b.fly();
    try t.expectEqual(@as(usize, 0), b.n);
    for (0..max + 1) |k| b.spawn(.{ @floatFromInt(k), 0 }, .{ 0, 1 }, 1);
    try t.expectEqual(@as(usize, max), b.n);
    try t.expectEqual(@as(f32, 1), b.pos[0][0]);
    b.kill(2);
    try t.expectEqual(@as(f32, 4), b.pos[2][0]);
}
