//! the chains he drags: one on his wrist at level 2, one on his ankle too at 3; no foe feels them

own: [shackles.chains_most]Fetter = @splat(.{}),
/// how many hang on him now
count: u8 = 0,
/// where they hang from, px from his feet and up: it follows his hand and foot
hangs: [shackles.chains_most][3]f64 = @splat(.{ 0, 0, 0 }),
feet: [2]f64 = .{ 0, 0 },

const fixed = @import("engine:fixed.zig");
const Player = @import("../../../Player.zig");
const shackles = @import("../../../player/form/zombie/shackles.zig");
const fresh = @import("../../weapon/fresh.zig");
pub const Fetter = @import("Chains/Fetter.zig");

const Chains = @This();
/// the ankle's is a link longer: two of one length drag as one
const links = [shackles.chains_most]u8{ 8, 9 };
/// px a tick, from where it hung in his last picture
const follows = 4;
/// px he is torn away at most in a tick before they lie anew beside him
const torn_px = 24;
const settle_ticks = 90;

pub fn reset(self: *Chains) void {
    if (self.count > 0) fresh.put(self);
}

pub fn of(self: *const Chains) []const Fetter {
    return self.own[0..self.count];
}

/// after the player's update, every tick
pub fn step(self: *Chains, player: *const Player) void {
    const count = shackles.chains(player);
    if (count == 0) {
        self.count = 0;
        return;
    }
    const at = fixed.to_float(player.feet_middle());
    const feet = [2]f64{ at[0], at[1] };
    const held = shackles.held(player, .{ 0, 0 });
    const goals = [_][3]f64{ held.wrist, held.ankle };
    const torn = @abs(feet[0] - self.feet[0]) + @abs(feet[1] - self.feet[1]) > torn_px;
    self.feet = feet;
    if (count != self.count or torn) return self.lay(count, goals, player.dir == .left);
    for (self.hangs[0..count], goals[0..count]) |*hangs, goal| nears(hangs, goal);
    self.drag();
}

fn lay(self: *Chains, count: usize, goals: [2][3]f64, looks_left: bool) void {
    self.count = @intCast(count);
    self.hangs = goals;
    const behind: f64 = if (looks_left) 4 else 176;
    for (self.own[0..count], links[0..count], 0..) |*chain, long, nth| {
        chain.lay(self.anchor(nth), long, behind);
    }
    for (0..settle_ticks) |_| self.drag();
}

fn anchor(self: *const Chains, nth: usize) [3]f64 {
    const hangs = self.hangs[nth];
    return .{ self.feet[0] + hangs[0], self.feet[1] + hangs[1], hangs[2] };
}

fn drag(self: *Chains) void {
    for (self.own[0..self.count], 0..) |*chain, nth| chain.step(self.anchor(nth));
    if (self.count == 2) Fetter.part(&self.own[0], &self.own[1]);
}

fn nears(hangs: *[3]f64, goal: [3]f64) void {
    const way = @as(@Vector(3, f64), goal) - @as(@Vector(3, f64), hangs.*);
    const far = @sqrt(@reduce(.Add, way * way));
    const share: @Vector(3, f64) = @splat(follows / far);
    hangs.* = if (far <= follows) goal else @as(@Vector(3, f64), hangs.*) + way * share;
}

test {
    _ = @import("Chains/test_chains.zig");
}
