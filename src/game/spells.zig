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
    pub fn spawn(self: *Bolts, at: [2]f32, dir: [2]f32, damage: u8) void {
        if (self.n == max) self.kill(0);

        self.pos[self.n] = at;
        self.vel[self.n] = .{ dir[0] * speed, dir[1] * speed };
        self.ticks[self.n] = life;
        self.damage[self.n] = damage;
        self.n += 1;
    }

    // one tick of flight; spent bolts are gone
    pub fn fly(self: *Bolts) void {
        var bolt: usize = 0;
        while (bolt < self.n) {
            self.ticks[bolt] -= 1;
            if (self.ticks[bolt] == 0) {
                self.kill(bolt);
                continue;
            }

            self.pos[bolt] = .{
                self.pos[bolt][0] + self.vel[bolt][0],
                self.pos[bolt][1] + self.vel[bolt][1],
            };
            bolt += 1;
        }
    }

    // removes the bolt at `bolt`, keeping the order of the rest
    pub fn kill(self: *Bolts, bolt: usize) void {
        inline for (.{ &self.pos, &self.vel, &self.ticks, &self.damage }) |column| {
            const Cell = @TypeOf(column[0]);
            std.mem.copyForwards(Cell, column[bolt .. self.n - 1], column[bolt + 1 .. self.n]);
        }
        self.n -= 1;
    }

    pub fn box(self: *const Bolts, bolt: usize) [4]f32 {
        const middle = self.pos[bolt];
        return .{ middle[0] - size / 2, middle[1] - size / 2, size, size };
    }
};

test "bolts fly straight, run out, the oldest makes room" {
    const t = std.testing;
    var bolts: Bolts = .{};
    bolts.spawn(.{ 10, 10 }, .{ 1, 0 }, 1);
    bolts.fly();
    try t.expectEqual([2]f32{ 10 + speed, 10 }, bolts.pos[0]);
    for (0..life) |_| bolts.fly();
    try t.expectEqual(@as(usize, 0), bolts.n);
    for (0..max + 1) |shot| bolts.spawn(.{ @floatFromInt(shot), 0 }, .{ 0, 1 }, 1);
    try t.expectEqual(@as(usize, max), bolts.n);
    try t.expectEqual(@as(f32, 1), bolts.pos[0][0]);
    bolts.kill(2);
    try t.expectEqual(@as(f32, 4), bolts.pos[2][0]);
}
