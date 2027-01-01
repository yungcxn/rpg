//! the chains he drags: one on his wrist at level 2, one on his ankle too at 3; no foe feels them

own: [shackles.chains_most]Fetter = @splat(.{}),
/// how many hang on him now
count: u8 = 0,
/// where they hang from, px from his feet and up: it follows his hand and foot
hangs: [shackles.chains_most][3]f64 = @splat(.{ 0, 0, 0 }),
feet: [2]f64 = .{ 0, 0 },
/// ticks since he lives again and they let go of him; null: they hang on him
rusts: ?u8 = null,

const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Player = @import("../../../Player.zig");
const shackles = @import("../../../player/form/zombie/shackles.zig");
const player_form_zombie_old_wound = @import("../../../player/form/zombie/old_wound.zig");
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
/// px a tick what hung on him comes down, and how high a ring lies
const drops = 0.8;
const lies_up = 0.4;
/// a stage of their rust (chain_moves.py) stands so long, then nothing of them is left
pub const stage_ticks = 6;
pub const stages = 5;

pub fn reset(self: *Chains) void {
    if (self.count > 0) fresh.put(self);
}

pub fn of(self: *const Chains) []const Fetter {
    return self.own[0..self.count];
}

/// after the player's update, every tick
pub fn step(self: *Chains, player: *const Player) void {
    const count = shackles.chains(player);
    if (count == 0) return self.let_go(player);
    self.rusts = null;
    const at = fixed.to_float(player.feet_middle());
    const feet = [2]f64{ at[0], at[1] };
    const held = shackles.held(player, .{ 0, 0 });
    const goals = [_][3]f64{ held.wrist, held.ankle };
    const torn = @abs(feet[0] - self.feet[0]) + @abs(feet[1] - self.feet[1]) > torn_px;
    self.feet = feet;
    if (count != self.count or torn) return self.lay(count, goals, player.dir);
    for (self.hangs[0..count], goals[0..count]) |*hangs, goal| nears(hangs, goal);
    self.drag();
}

// they lie where they fell off him and go to rust; put away any other way they are gone at once
fn let_go(self: *Chains, player: *const Player) void {
    const lives = player_form_zombie_old_wound.changes(player);
    const rusts = (self.rusts orelse 0) + 1;
    if (!lives or rusts > stages * stage_ticks) self.count = 0;
    self.rusts = if (self.count > 0) rusts else null;
    for (self.hangs[0..self.count]) |*hangs| hangs[2] = @max(lies_up, hangs[2] - drops);
    self.drag();
}

/// how far gone they are, 1 to `stages`; 0: whole
pub fn stage(self: *const Chains) usize {
    const rusts = self.rusts orelse return 0;
    return (rusts - 1) / stage_ticks + 1;
}

fn lay(self: *Chains, count: usize, goals: [2][3]f64, dir: SheetStrip.Dir) void {
    self.count = @intCast(count);
    self.hangs = goals;
    for (self.own[0..count], links[0..count], behind(dir)[0..count], 0..) |*chain, long, way, nth| {
        chain.lay(self.anchor(nth), long, way);
    }
    for (0..settle_ticks) |_| self.drag();
}

// degrees on the screen: behind him, the two apart where that is up or down it
fn behind(dir: SheetStrip.Dir) [shackles.chains_most]f64 {
    return switch (dir) {
        .right => .{ 176, 176 },
        .left => .{ 4, 4 },
        .down => .{ 150, 12 },
        .up => .{ -28, 242 },
    };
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
