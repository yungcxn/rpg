//! the irons as they hang on him: the iron, its chain or two, who holds whom each tick

load: Load = .{},
chains: [chains_most]Links = @splat(.{}),
/// it was laid beside him before: from there it goes on
laid: bool = false,

const std = @import("std");
const fresh = @import("../fresh.zig");
pub const Links = @import("Links.zig");
pub const Load = @import("Load.zig");
pub const Him = Load.Him;

// the rule is Irons.step in agent/workfiles/art/zombie/irons.py and Iron in game/iron.py
const Hung = @This();
const chains_most = 2;
const link_long = [3]f64{ 3.3, 4.6, 4.2 };
const chain_long = [3]f64{ 37, 40, 40 };
/// px behind him it lies, px aside when he looks down or up the view
const rests = [3][2]f64{ .{ 30, 13 }, .{ 30, 17 }, .{ 30, 23 } };
const settle_ticks = 120;
const agrees_after = 40;

pub fn count(level: u2) usize {
    return if (level == 3) 2 else 1;
}

pub fn of(self: *const Hung) []const Links {
    return self.chains[0..count(self.load.level)];
}

/// it lies behind him as if he had dragged it here
pub fn lay(self: *Hung, level: u2, him: *const Him) void {
    const back, const aside = rests[level - 1];
    self.laid = true;
    fresh.put(&self.load);
    self.load.level = level;
    const beside: f64 = if (him.way[0] != 0) 1 else 0;
    self.load.at = .{
        him.feet[0] - back * him.way[0] + aside * him.aside(),
        (him.feet[1] + beside) / Links.slant - back * him.way[1],
        0,
    };
    for (self.chains[0..count(level)], 0..) |*chain, nth| {
        const own = level - 1;
        chain.lay(link_long[own], chain_long[own], hand(him, nth), self.load.staple(him, nth));
    }
    for (0..settle_ticks) |_| _ = self.step(him);
}

fn hand(him: *const Him, nth: usize) [3]f64 {
    return if (nth == 0) him.wrist else him.ankle;
}

pub fn step(self: *Hung, him: *const Him) Load.News {
    const load = &self.load;
    const aside = him.aside();
    const is_behind = (load.seen_y() - him.feet[1]) * him.way[1] < 0;
    load.lead = if (aside != 0 and is_behind)
        him.feet[0] + aside * rests[load.level - 1][1]
    else
        null;
    const news = load.step(him);
    const chains = self.chains[0..count(load.level)];
    for (chains, 0..) |*chain, nth| {
        chain.step(hand(him, nth), load.staple(him, nth), him.feet);
    }
    // each chain has its say till none is too long
    for (0..agrees_after) |_| {
        load.keeps_off(him);
        var missing: [chains_most]?[3]f64 = @splat(null);
        for (chains, missing[0..chains.len], 0..) |*chain, *off, nth| {
            off.* = chain.fit(hand(him, nth), load.staple(him, nth));
        }
        var agreed = true;
        for (missing) |each| if (each) |off| {
            load.pulled(off);
            agreed = false;
        };
        if (agreed) break;
    }
    self.fits(him);
    return news;
}

/// the chains end where it is now
pub fn fits(self: *Hung, him: *const Him) void {
    for (self.chains[0..count(self.load.level)], 0..) |*chain, nth| {
        _ = chain.fit(hand(him, nth), self.load.staple(him, nth));
    }
}

pub const Throw = enum { jerk, jerk_back, stop, slam, let_fly, takes_him };

const Aim = struct { ahead: f64, frames: f64, hops: bool = false, aside: f64 };
const aims = std.EnumArray(Throw, Aim).init(.{
    .jerk = .{ .ahead = 43, .frames = 9, .aside = 0.2 },
    .jerk_back = .{ .ahead = -34, .frames = 9, .aside = 1 },
    .stop = .{ .ahead = 46, .frames = 11, .aside = 0.2 },
    .slam = .{ .ahead = 43, .frames = 14, .hops = true, .aside = 0.5 },
    .let_fly = .{ .ahead = 44, .frames = 8, .hops = true, .aside = 0.4 },
    // from where it is
    .takes_him = .{ .ahead = 15, .frames = 11, .aside = 0 },
});

/// the iron's part of a move of his
pub fn throw(self: *Hung, him: *const Him, what: Throw) void {
    const aim = aims.get(what);
    const load = &self.load;
    const ticks = 2 * aim.frames;
    // ahead of him down the view it covers his feet, up it he covers it
    const more: f64 = if (him.way[1] != 0 and what != .jerk_back) 7 else 0;
    const ahead = aim.ahead + more;
    if (what == .takes_him) return load.throw(him, .{
        load.at[0] + him.way[0] * ahead,
        load.seen_y() + him.way[1] * ahead * Links.slant,
    }, ticks, false);
    const aside = aim.aside * rests[load.level - 1][1] * him.aside();
    const nearer: f64 = if (aim.hops) -1 else 2;
    const lane = if (him.way[1] != 0) 0 else nearer;
    load.throw(him, .{
        him.feet[0] + him.way[0] * ahead + aside,
        him.feet[1] + lane + him.way[1] * ahead * Links.slant,
    }, ticks, aim.hops);
}

/// he turns with it, `share` of the way to its fastest
pub fn turns(self: *Hung, share: f64) void {
    self.load.drives = share;
    self.load.path = null;
    self.load.smears = true;
}

pub fn lets_go(self: *Hung) void {
    self.load.drives = null;
    self.load.way[0] *= 0.2;
    self.load.way[1] *= 0.2;
}

test {
    _ = @import("test_hung.zig");
}
