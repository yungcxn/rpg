//! one more rope on the gallows' arm: thrown, open, then a foe hangs in it, a big one by an arm

/// px as `Corpse`, from the arm to its end
at: [links + 1]@Vector(3, f64) = @splat(@splat(0)),
before: [links + 1]@Vector(3, f64) = @splat(@splat(0)),
/// px it is long now
long: f64 = 0,
/// px along the arm it is tied to
spot: f64 = 0,
/// where its end is thrown, null: it hangs
aim: ?@Vector(3, f64) = null,
/// how he kicks, 0 to 1
kick: f64 = 0,
holds: Holds = .nobody,

const trig = @import("engine:trig.zig");
const number = @import("../../../art/base/number.zig");
const Corpse = @import("Corpse.zig");

// the rule is Line in agent/workfiles/art/zombie/gallowsroom.py
const Noose = @This();
const all = Corpse.all;
pub const links = 7;
const passes = 12;
const lies_at = 0.4;

pub const Holds = union(enum) {
    nobody,
    /// a small one, px up his end of the rope is when he stands
    small: f64,
    /// a big one, by the arm that is there
    big: @Vector(3, f64),
};

/// straight down from the arm, still
pub fn hang(self: *Noose, hook: @Vector(3, f64)) void {
    for (&self.at, 0..) |*place, i| {
        const down = self.long * @as(f64, @floatFromInt(i)) / links;
        place.* = hook - @Vector(3, f64){ 0, 0, down };
    }
    self.before = self.at;
}

pub fn end(self: *const Noose) @Vector(3, f64) {
    return self.at[links];
}

/// what a tick is told: `frame` is the clock he kicks by, two ticks each, `ends` its second one
pub const Told = struct {
    hook: @Vector(3, f64),
    frame: u32,
    ends: bool,
    /// he swings all who hang there
    swinging: bool,
};

pub fn step(self: *Noose, told: Told) void {
    for (&self.at, &self.before, 0..) |*place, *old, i| {
        const low = if (i < links) lies_at else switch (self.holds) {
            .nobody => lies_at,
            .small => |up| up,
            .big => |arm| arm[2],
        };
        const was = place.*;
        var way = (was - old.*) * all(Corpse.keeps);
        if (was[2] <= low + 0.1) way *= @Vector(3, f64){ 0.8, 0.8, 1 };
        place.* = was + way - @Vector(3, f64){ 0, 0, Corpse.falls };
        place[2] = @max(low, place[2]);
        old.* = was;
    }
    if (self.aim) |aim| self.at[links] += (aim - self.at[links]) * all(0.28);
    if (self.holds != .nobody and self.kick > 0) {
        const twitch = @as(f64, @floatFromInt(told.frame)) * 0.9 + self.spot;
        self.at[links][0] += trig.sin(twitch) * 0.28 * self.kick;
        self.at[links][1] += trig.cos(twitch * 1.3) * 0.2 * self.kick;
    }
    self.pulls(told.hook);
    if (told.ends) self.settles(told);
}

fn pulls(self: *Noose, hook: @Vector(3, f64)) void {
    const long = self.long / links;
    // how much of a pull its end takes
    const end_gives: f64 = switch (self.holds) {
        .nobody => 0.6,
        .small => 1.0 / 3.0,
        .big => 1.0 / 40.0,
    };
    for (0..passes) |_| {
        self.at[0] = hook;
        for (0..links) |i| {
            const off = self.at[i + 1] - self.at[i];
            const is = @max(1e-6, Corpse.length_of(off));
            if (is <= long) continue;
            const a: f64 = if (i == 0) 0 else 1;
            const b: f64 = if (i + 1 < links) 1 else end_gives;
            const share = (is - long) / is / (a + b);
            self.at[i] += off * all(share * a);
            self.at[i + 1] -= off * all(share * b);
        }
    }
    for (0..links) |i| {
        const off = self.at[i] - self.at[i + 1];
        const is = Corpse.length_of(off);
        if (is > long * Corpse.gives) self.at[i + 1] += off * all(1 - long / is);
    }
}

fn settles(self: *Noose, told: Told) void {
    const last = &self.at[links];
    const old = &self.before[links];
    switch (self.holds) {
        // an empty one hangs, it never stands up over the beam
        .nobody => if (self.aim == null and last[2] > told.hook[2] - 5) {
            last[2] = told.hook[2] - 5;
            old[2] = last[2];
        },
        // heavy: he does not fly up over it, and soon hangs still
        .small => {
            const top = told.hook[2] - 9;
            if (last[2] > top) {
                last[2] = number.mix(last[2], top, 0.6);
                old[2] = last[2];
            }
            if (told.swinging) return;
            const slows = @Vector(3, f64){ 0.86, 0.86, 1 };
            old.* = last.* - (last.* - old.*) * slows;
        },
        .big => |arm| {
            last.* = arm;
            old.* = arm;
        },
    }
}
