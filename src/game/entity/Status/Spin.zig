//! spin: up to three stacks, two seconds each; a small carrier whirls, a big one stands turned

const std = @import("std");
const carrier = @import("carrier.zig");
const Status = @import("../Status.zig");

const Spin = @This();

pub const most = 3;
/// a stack so long, and all over again with each bump
pub const stack_ticks = 120;
/// the last stack gone it still turns, ever slower, and strikes nobody
pub const coast_ticks = 24;
/// let go by a blow, two of them are off each other so long before they bump
pub const fresh_ticks = 24;
/// between two quarters of a big one
pub const quarter_ticks = 16;
/// two quarters show its back, a third would turn it on again
pub const quarters_most = 2;
const never = std.math.maxInt(u8);

/// whirling: `way` px a tick over the ground, `turn` radians, `perch` px its coils hold it up;
/// wound, bumped: ticks since a coil was laid, since it met another; fresh: ticks left of
/// `fresh_ticks`, from its first on its coils
pub const Whirl = struct {
    way: @Vector(2, f32) = .{ 0, 0 },
    turn: f32 = 0,
    rate: f32 = 0,
    perch: f32 = 0,
    wound: u8 = never,
    bumped: u8 = never,
    fresh: u8 = 0,
    // so long it shoves past everybody, not only past those let go like itself
    shoves: bool = false,
    // where its last groove ended, null: in the air
    scored: ?[2]f32 = null,
    // the push it was given last: another one since is a blow from outside
    sent: ?@Vector(2, i32) = null,
};

pub const bumps_most = 12;

/// px on the ground between the two; `left`: the stacks both go on with
pub const Bump = struct {
    live: bool = false,
    heard: bool = false,
    tick: u32 = 0,
    at: [2]f32 = .{ 0, 0 },
    left: u8 = 0,
};

pub const grooves_most = 96;
/// ticks a groove is seen, and one a whirling foe leaves
pub const groove_ticks = 68;
pub const groove_every = 4;

/// a stroke scored into the grass by one that whirls, px
const Groove = struct {
    tick: u32 = 0,
    from: [2]f32 = .{ 0, 0 },
    to: [2]f32 = .{ 0, 0 },
    stacks: u8 = 0,
};

stacks: [carrier.count]u8 = @splat(0),
// ticks the topmost stack still has
left: [carrier.count]u16 = @splat(0),
// ticks it is still in the air: the stacks lie, they do not run yet
waits: [carrier.count]u16 = @splat(0),
coasts: [carrier.count]u8 = @splat(0),
// a big one's quarters as it stands now, ticks since the last
quarters: [carrier.count]u8 = @splat(0),
quartered: [carrier.count]u8 = @splat(never),
whirls: [carrier.count]Whirl = @splat(.{}),
// where two met lately, the oldest one's place taken
bumps: [bumps_most]Bump = @splat(.{}),
next_bump: u8 = 0,
// stacks 0: none
grooves: [grooves_most]Groove = @splat(.{}),
next_groove: u8 = 0,

/// `n` stacks, never fewer than it has; they run once it is down again after `waits`
pub fn lay(self: *Spin, holder: Status.Carrier, n: u8, waits: u16) void {
    if (n == 0) return;
    const k = @backingInt(holder);
    const count = @min(n, most);
    if (count > self.stacks[k]) {
        self.stacks[k] = count;
        self.whirls[k].wound = 0;
    }
    self.left[k] = stack_ticks;
    self.waits[k] = waits;
    self.coasts[k] = 0;
}

/// in a hand or thrown: it hangs still so long, its stacks wait, laid anew as it is let go; with
/// no stack left it is over
pub fn hangs(self: *Spin, holder: Status.Carrier, ticks: u16) void {
    const k = @backingInt(holder);
    if (self.stacks[k] > 0) {
        self.waits[k] = @max(self.waits[k], ticks);
    } else if (self.coasts[k] > 0) self.clear(holder);
}

/// a bump: what is left after it, never more than it had if it had some
pub fn cut(self: *Spin, holder: Status.Carrier, to: u8) void {
    const k = @backingInt(holder);
    if (self.stacks[k] > to) self.stacks[k] = to;
    if (to == 0) self.coasts[k] = coast_ticks;
}

/// whether anything of it is left on the carrier
pub fn on(self: *const Spin, holder: Status.Carrier) bool {
    const k = @backingInt(holder);
    return self.stacks[k] > 0 or self.coasts[k] > 0 or self.quarters[k] > 0;
}

/// its stacks run: down on its coils
pub fn runs(self: *const Spin, holder: Status.Carrier) bool {
    const k = @backingInt(holder);
    return self.stacks[k] > 0 and self.waits[k] == 0;
}

/// a way turned by quarters, two at most
pub fn turned(way: @Vector(2, i32), quarters: u8) @Vector(2, i32) {
    return switch (quarters) {
        0 => way,
        1 => .{ -way[1], way[0] },
        else => -way,
    };
}

/// where a big one at `middle` takes what it is after to be: as far off, its quarters round;
/// null: it sees it
pub fn looks_past(
    self: *const Spin,
    holder: Status.Carrier,
    middle: @Vector(2, i32),
    at: @Vector(2, i32),
) ?@Vector(2, i32) {
    const quarters = self.quarters[@backingInt(holder)];
    return if (quarters == 0) null else middle + turned(at - middle, quarters);
}

pub fn clear(self: *Spin, holder: Status.Carrier) void {
    const k = @backingInt(holder);
    self.stacks[k] = 0;
    self.left[k] = 0;
    self.waits[k] = 0;
    self.coasts[k] = 0;
    self.quarters[k] = 0;
    self.quartered[k] = never;
    self.whirls[k] = .{};
}

pub fn tick(self: *Spin) void {
    for (0..carrier.count) |k| {
        self.quartered[k] +|= 1;
        self.coasts[k] -|= 1;
        const whirl = &self.whirls[k];
        whirl.wound +|= 1;
        whirl.bumped +|= 1;
        if (self.waits[k] == 0) whirl.fresh -|= 1;
        if (self.stacks[k] == 0) continue;
        if (self.waits[k] > 0) {
            self.waits[k] -= 1;
            if (self.waits[k] == 0) whirl.wound = 0;
            continue;
        }
        self.left[k] -= 1;
        if (self.left[k] > 0) continue;
        self.stacks[k] -= 1;
        self.left[k] = stack_ticks;
        if (self.stacks[k] == 0) self.coasts[k] = coast_ticks;
    }
}

const t = std.testing;

test "spin: a stack runs two seconds, then the next; laid again the time starts over" {
    var spin: Spin = .{};
    const holder: Status.Carrier = .mob(4);
    spin.lay(holder, 3, 5);
    for (0..5) |_| {
        try t.expect(!spin.runs(holder));
        spin.tick();
    }
    try t.expect(spin.runs(holder));
    for (0..stack_ticks - 1) |_| spin.tick();
    try t.expectEqual(3, spin.stacks[5]);
    spin.lay(holder, 1, 0);
    for (0..stack_ticks - 1) |_| spin.tick();
    try t.expectEqual(3, spin.stacks[5]);
    for ([_]u8{ 2, 1, 0 }) |left| {
        spin.tick();
        try t.expectEqual(left, spin.stacks[5]);
        for (0..stack_ticks - 1) |_| spin.tick();
    }
    try t.expect(!spin.on(holder));
    spin.lay(holder, 9, 0);
    try t.expectEqual(most, spin.stacks[5]);
    spin.clear(holder);
    try t.expect(!spin.on(holder));
}
