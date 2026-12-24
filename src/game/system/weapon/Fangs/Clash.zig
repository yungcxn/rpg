//! the foes the drag slung: where each lands, breaks on another, or two are clapped together

const Clash = @This();

flung: [2]Flung = @splat(.{}),
// the last landings, a new one takes the oldest's place
hits: [3]Hit = @splat(.{}),
next: u8 = 0,

const fixed = @import("engine:fixed.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Context = @import("../Context.zig");

/// px between the middles of two that broke on each other
const beside_px = 26;

const Flung = struct { live: bool = false, mob: u8 = 0 };
pub const Kind = enum { lands, breaks, claps };
pub const Hit = struct {
    live: bool = false,
    kind: Kind = .lands,
    tick: u32 = 0,
    level: u2 = 0,
    left: bool = false,
    // px, on the ground
    x: f32 = 0,
    y: f32 = 0,
};

/// mob i left the line; one that did not fly (it died of the pull) is none of these
pub fn sling(self: *Clash, context: Context, k: usize, i: usize) void {
    self.flung[k] = .{ .live = context.knocks.flying.isSet(i), .mob = @intCast(i) };
}

/// two were slung and neither has come down yet
pub fn both_fly(self: *const Clash, context: Context) bool {
    for (self.flung) |one| if (!one.live or !context.knocks.flying.isSet(one.mob)) return false;
    return true;
}

/// where two slung ones met each other this tick, if they did
pub fn step(self: *Clash, context: Context) ?@Vector(2, i32) {
    const mobs = context.scene.mobs;
    const both = self.flung[0].live and self.flung[1].live;
    var clapped: ?@Vector(2, i32) = null;
    for (&self.flung, 0..) |*one, k| {
        if (!one.live or context.knocks.flying.isSet(one.mob)) continue;
        one.live = false;
        const at = mobs.middle(one.mob);
        const other = self.flung[1 - k].mob;
        const claps = both and fixed.within(at, mobs.middle(other), beside_px * fixed.one);
        if (claps) clapped = @divTrunc(at + mobs.middle(other), @as(@Vector(2, i32), @splat(2)));
        const alone: Kind = if (beside(mobs, one.mob)) .breaks else .lands;
        const kind: Kind = if (claps) .claps else alone;
        self.put(context, kind, clapped orelse at, mobs.foot_y(one.mob));
        if (claps) self.flung[1 - k].live = false;
    }
    return clapped;
}

fn beside(mobs: *const Mobs, i: usize) bool {
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j)) continue;
        if (fixed.within(mobs.middle(i), mobs.middle(j), beside_px * fixed.one)) return true;
    }
    return false;
}

fn put(self: *Clash, context: Context, kind: Kind, at: @Vector(2, i32), foot: i32) void {
    const px = fixed.to_float(.{ at[0], foot });
    const player = context.scene.player;
    self.hits[self.next] = .{
        .live = true,
        .kind = kind,
        .tick = context.scene.tick,
        .level = player.gain,
        .left = at[0] < player.feet_middle()[0],
        .x = px[0],
        .y = px[1],
    };
    self.next = @intCast((self.next + 1) % self.hits.len);
}
