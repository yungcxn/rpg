//! the iron at the chain's end: a mass with its own speed; he starts it, it does not stop with him

/// px: x, y on the ground as it is (Links.slant), up
at: [3]f64 = .{ 0, 0, 0 },
way: [3]f64 = .{ 0, 0, 0 },
level: u2 = 1,
/// the way a throw leads it along the ground, null: it goes by itself
path: ?Path = null,
/// he turns with it: how far it has got, 0 to 1
drives: ?f64 = null,
/// the x it is led to while it is dragged down or up the view
lead: ?f64 = null,
/// it was thrown over his head and is not down yet
flies: bool = false,
/// it goes fast enough to smear
smears: bool = false,
/// it was thrown from behind him over his head: it passes behind it
behind: bool = false,
/// degrees it leans, and how far it has rolled
leans: f64 = 0,
roll: f64 = 0,
/// how much speed it has gathered: what it glows by and strikes with
heat: f64 = 0,
taut: bool = false,

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../art/base/number.zig");
const Links = @import("Links.zig");

// the rule is Load in agent/workfiles/art/zombie/irons.py and Weight in game/iron.py
const Load = @This();
const slant = Links.slant;
pub const heat_most = 3;

/// px half across
pub const wide = [3]f64{ 5, 8, 13 };
/// px from his hand at most
pub const free = [3]f64{ 43, 50, 53 };
const rubs = [3]f64{ 0.09, 0.075, 0.085 };
/// px on the near side of him it comes past, seen from the side; the wall on the far one
const bows = [3]f64{ 8, 11, -13 };
/// px a tick as he begins to turn with it and at its fastest
const speeds = [3][2]f64{ .{ 6, 8.4 }, .{ 5.6, 8.5 }, .{ 7.2, 11.1 } };
const fastest = 9;

const Path = struct {
    ticks: f64 = 0,
    whole: f64,
    /// px as seen
    from: [2]f64,
    to: [2]f64,
    /// px beside him it comes past, 0: it does not pass him
    bow: f64,
    /// px before and behind him the bow is wide
    span: f64,
    /// ticks it stands in who it met
    held: u8 = 0,
    /// he looks down or up the view: it comes past him at his side
    upright: bool,
};

/// him, as the iron has to do with him; px as seen
pub const Him = struct {
    feet: [2]f64,
    /// the way he looks
    way: [2]f64,
    /// px he is off the ground
    lift: f64 = 0,
    wrist: [3]f64,
    ankle: [3]f64,
    /// px his hand goes this tick
    hand_goes: [3]f64 = .{ 0, 0, 0 },

    /// the side of the hand it hangs from, 0: he looks to a side
    pub fn aside(him: *const Him) f64 {
        return -std.math.sign(him.way[1]);
    }
};

pub fn seen_y(self: *const Load) f64 {
    return self.at[1] * slant;
}

pub fn speed(self: *const Load) f64 {
    return Links.length_of(self.way);
}

fn side_of(value: f64) f64 {
    return if (value >= 0) 1 else -1;
}

/// it is at `to`, px as seen, in `ticks`: through the air with `hops`, else along the ground
pub fn throw(self: *Load, him: *const Him, to: [2]f64, ticks: f64, hops: bool) void {
    const own = self.level - 1;
    const aside = him.aside();
    self.smears = true;
    self.flies = hops;
    self.behind = hops and aside == 0;
    self.path = null;
    if (hops) {
        self.way = .{
            (to[0] - self.at[0]) / ticks,
            (to[1] / slant - self.at[1]) / ticks,
            Links.falls * ticks / 2 - self.at[2] / ticks,
        };
        return;
    }
    self.way[2] = 0.5;
    const before = if (aside == 0)
        (self.at[0] - him.feet[0]) * (to[0] - him.feet[0])
    else
        (self.at[1] - him.feet[1] / slant) * (to[1] - him.feet[1]);
    const bow = if (aside == 0) bows[own] else aside * (wide[own] + 10);
    self.path = .{
        .whole = ticks,
        .from = .{ self.at[0], self.seen_y() },
        .to = to,
        .bow = if (before < 0) bow else 0,
        .span = wide[own] * 0.8 + 17,
        .upright = aside != 0,
    };
}

fn steers(self: *Load, him: *const Him) void {
    const path = &self.path.?;
    if (path.held > 0) {
        path.held -= 1;
        self.way[0] = 0;
        self.way[1] = 0;
        return;
    }
    path.ticks += 1;
    const share = 1 - number.power(1.7, 1 - path.ticks / path.whole);
    var x = number.mix(path.from[0], path.to[0], share);
    var y = number.mix(path.from[1], path.to[1], share);
    if (path.bow != 0) {
        const off = if (path.upright) @abs(y - him.feet[1]) / slant else @abs(x - him.feet[0]);
        const turned = 0.5 + 0.5 * trig.cos(@min(1, off / path.span) * std.math.pi);
        if (path.upright) {
            x = number.mix(x, him.feet[0] + path.bow, turned);
        } else {
            y = number.mix(y, him.feet[1] + path.bow, turned);
        }
    }
    self.way[0] = x - self.at[0];
    self.way[1] = y / slant - self.at[1];
    const goes = trig.hypot(self.way[0], self.way[1]);
    if (goes > fastest) {
        self.way[0] *= fastest / goes;
        self.way[1] *= fastest / goes;
    }
    if (path.ticks >= path.whole) self.path = null;
}

/// he only gives it speed, the chain holds it
fn driven(self: *Load, him: *const Him, share: f64) void {
    const across = self.at[0] - him.feet[0];
    const down = self.at[1] - him.feet[1] / slant;
    const hypot = trig.hypot(across, down);
    const off = if (hypot > 0) hypot else 1;
    const own = speeds[self.level - 1];
    const goes = @min(number.mix(own[0], own[1], number.power(0.7, share)), @max(3, off * 0.34));
    self.way[0] += (-down / off * goes - self.way[0]) * 0.3 + across / off * 0.22;
    self.way[1] += (across / off * goes - self.way[1]) * 0.3 + down / off * 0.22;
    const high: f64 = if (self.at[2] < 40) 3 + 2 * share else 0;
    self.way[2] += (high - self.at[2]) * 0.05 + Links.falls * 0.9 - self.way[2] * 0.2;
}

/// the iron is solid to him
pub fn keeps_off(self: *Load, him: *const Him) void {
    if (self.at[2] > 14 or him.lift > 8) return;
    const a = (wide[self.level - 1] * 0.8 + 3) * 1.19 + 0.5;
    const b = 6.2;
    const across = self.at[0] - him.feet[0];
    const down = self.seen_y() - him.feet[1];
    if (fourth(across / a) + fourth(down / b) >= 1) return;
    if (@abs(across) > a * 0.72) {
        const out = @sqrt(@sqrt(@max(0, 1 - fourth(down / b))));
        self.at[0] = him.feet[0] + side_of(across) * a * out;
        if (self.way[0] * across < 0 and self.at[2] <= 0) self.way[0] = 0;
        return;
    }
    const over: f64 = if (down < -1) -1 else 1;
    self.at[1] = (him.feet[1] + over * b) / slant;
    self.way[1] = 0;
}

fn fourth(value: f64) f64 {
    return value * value * value * value;
}

pub const News = struct {
    /// px a tick it came down with, null: it did not
    lands: ?f64 = null,
    /// px along the ground it went
    goes: f64 = 0,
};

pub fn step(self: *Load, him: *const Him) News {
    var news: News = .{};
    const own = self.level - 1;
    self.way[2] -= Links.falls;
    if (self.path != null) self.steers(him);
    if (self.drives) |share| self.driven(him, share);
    const from = self.at;
    for (&self.at, self.way) |*axis, goes| axis.* += goes;
    if (self.at[2] <= 0) {
        self.at[2] = 0;
        const hard = -self.way[2];
        self.way[2] = 0;
        if (hard > 1.3) {
            if (hard > 2) self.way[2] = hard * 0.22;
            self.way[0] *= 0.55;
            self.way[1] *= 0.55;
            news.lands = hard;
        }
        const goes = trig.hypot(self.way[0], self.way[1]);
        const share = if (goes > 0) @max(0, goes - rubs[own]) / goes else 0;
        self.way[0] *= share;
        self.way[1] *= share;
    }
    self.held_by(him);
    self.keeps_off(him);
    self.roll += (self.at[0] - from[0]) * 6.5;
    news.goes = trig.hypot(self.at[0] - from[0], self.at[1] - from[1]);
    const led = self.lead orelse return news;
    if (self.at[2] > 0 or self.path != null or self.drives != null) return news;
    const most = 0.7 * @abs(self.at[1] - from[1]);
    self.at[0] += std.math.clamp(led - self.at[0], -most, most);
    self.keeps_off(him);
    return news;
}

// no further from his hand than the chain is long
fn held_by(self: *Load, him: *const Him) void {
    const hand = Links.land_of(him.wrist);
    const off = [3]f64{ self.at[0] - hand[0], self.at[1] - hand[1], self.at[2] - hand[2] };
    const far = Links.length_of(off);
    const most = free[self.level - 1];
    self.taut = far >= most - 0.6;
    if (far <= most) return;
    const goes = Links.land_of(him.hand_goes);
    var out: [3]f64 = undefined;
    var pulls: f64 = 0;
    for (&out, off, self.way, goes) |*axis, own, way, hand_way| {
        axis.* = own / far;
        pulls += (way - hand_way) * axis.*;
    }
    self.at = .{
        hand[0] + out[0] * most,
        hand[1] + out[1] * most,
        @max(0, hand[2] + out[2] * most),
    };
    if (pulls <= 0) return;
    for (&self.way, out) |*axis, own| axis.* -= pulls * own;
}

/// the chain is at its end: it comes along
pub fn pulled(self: *Load, off: [3]f64) void {
    const far = Links.length_of(off);
    self.at = .{
        self.at[0] + off[0],
        self.at[1] + off[1],
        @max(0, self.at[2] + off[2]),
    };
    var against: f64 = 0;
    for (self.way, off) |way, own| against -= way * own / far;
    if (against <= 0) return;
    for (&self.way, off) |*axis, own| axis.* += against * own / far;
}

/// where chain `nth` takes hold of it, px as seen
pub fn staple(self: *const Load, him: *const Him, nth: usize) [3]f64 {
    const seen = [3]f64{ self.at[0], self.seen_y(), self.at[2] };
    const across = him.wrist[0] - seen[0];
    const down = him.wrist[1] - seen[1];
    const hypot = trig.hypot(across, down);
    const off = if (hypot > 0) hypot else 1;
    return switch (self.level) {
        0, 1 => .{ seen[0] + across / off * 4, seen[1] + down / off, seen[2] + 9 },
        2 => .{ seen[0] + 10 * side_of(across), seen[1] + down / off * 2 + 0.3, seen[2] + 6 },
        3 => wall: {
            const angle = self.leans * std.math.pi / 180.0;
            const along = std.math.clamp((him.feet[0] - seen[0]) * 0.5, -13, 14);
            const second: f64 = @floatFromInt(2 * nth);
            break :wall .{
                seen[0] + along * trig.cos(angle),
                seen[1] + 0.5 + second,
                @max(0, seen[2] + 5 - second - along * trig.sin(angle)),
            };
        },
    };
}

/// every other tick: how it leans, and what lies still goes out
pub fn looks(self: *Load, him: *const Him) void {
    const flying = self.at[2] > 1;
    const still = self.speed() < 0.5 and self.at[2] <= 0 and self.drives == null;
    if (still) {
        self.smears = false;
        self.heat = @max(0, self.heat - 0.012);
    }
    switch (self.level) {
        0, 1 => {
            const lies = 28 * side_of(him.wrist[0] - self.at[0]);
            const to = if (flying) number.past(self.at[0] * 7, 360) else lies;
            const off = number.past(to - self.leans + 180, 360) - 180;
            self.leans += std.math.clamp(off, -24, 24);
        },
        2 => {},
        3 => {
            const thrown = if (flying) self.way[2] * 3 * side_of(self.way[0]) else 0;
            const to = std.math.clamp(self.way[0] * 5 + thrown, -26, 26);
            self.leans += (to - self.leans) * 0.35;
        },
    }
}
