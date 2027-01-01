//! small foes a blow threw: how high each is now, how it turns over in the air, when it lands

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Knocks = @import("Knocks.zig");
const foe = @import("foe.zig");

const Tosses = @This();

const most = 8;
// from this height on it turns by its four sides
const turns_px = 10;
const turns_from = 4;
/// a stop in the air throws it back at him: so fast it goes on instead, subpixels a tick
const goes_on = fixed.sub(0.9);

/// ticks a side as it turns over, no turns: it flies as it stood
const Turns = enum(u8) { quick = 4, plain = 5, slow = 6 };

fn sides_shown(turns: Turns, ticks: u32) u32 {
    return switch (turns) {
        inline .quick, .plain, .slow => |each| ticks / @backingInt(each),
    };
}

const Toss = struct {
    live: bool = false,
    mob: u8 = 0,
    tick: u32 = 0,
    way: @Vector(2, i32) = .{ 0, 0 },
    from: f32 = 0,
    up: f32 = 0,
    ticks: u16 = 1,
    lies: ?u16 = 0,
    turns: ?Turns = null,
    rolls: bool = false,
};

list: [most]Toss = @splat(.{}),
// a new one past `most` takes the oldest's place
next: u8 = 0,

/// `way` `one` long; `px` far, from `from` px off the ground `up` px higher, down again after
/// `ticks` and on its back for `lies` more, null: free as it lands; what it meets takes
/// `harm`, 0: it is thrown into nobody; `rolls`: it turns over however low, as it did when struck
pub const Fling = struct {
    way: @Vector(2, i32),
    px: f32,
    from: f32 = 0,
    up: f32,
    ticks: u16,
    lies: ?u16 = 12,
    harm: u16 = 0,
    turns: ?Turns = .plain,
    rolls: bool = false,
};

/// a small one flies, a big one only slides, what no grab takes stays on its feet
pub fn fling(self: *Tosses, context: Context, mob: u8, how: Fling) void {
    self.goes(context.scene, if (how.harm > 0) context.knocks else null, mob, how);
}

/// thrown so that nobody in its way is hurt
pub fn tosses_up(self: *Tosses, scene: Scene, mob: u8, how: Fling) void {
    std.debug.assert(how.harm == 0);
    self.goes(scene, null, mob, how);
}

fn goes(self: *Tosses, scene: Scene, knocks: ?*Knocks, mob: u8, how: Fling) void {
    if (!scene.mobs.alive(mob)) return;
    const light = foe.light(scene.mobs, mob);
    const far: i32 = @intFromFloat((if (light) how.px else how.px / 4) * fixed.one);
    const down = how.ticks + (how.lies orelse 0);
    if (light) scene.mobs.grab(mob, scene.player.feet_middle(), down);
    const speed = Mobs.push_for(far);
    if (knocks) |bodies| {
        bodies.hurl(scene, mob, how.way, speed, how.harm);
    } else _ = scene.mobs.hurl(mob, fixed.scale(how.way, speed));
    if (!light or !foe.gripped(scene.mobs, mob)) return;
    scene.mobs.in_hand.set(mob);
    self.forget(mob);
    self.list[self.next] = .{
        .live = true,
        .mob = mob,
        .tick = scene.tick,
        .way = how.way,
        .from = how.from,
        .up = how.up,
        .ticks = how.ticks,
        .lies = how.lies,
        .turns = how.turns,
        .rolls = how.rolls,
    };
    self.next = (self.next + 1) % most;
}

/// caught out of the air
pub fn forget(self: *Tosses, mob: u8) void {
    for (&self.list) |*toss| if (toss.mob == mob) {
        toss.live = false;
    };
}

/// px mob i is in the air now
pub fn height(self: *const Tosses, i: usize, tick: u32) f32 {
    for (&self.list) |*toss| {
        if (!toss.live or toss.mob != i) continue;
        const age: f32 = @floatFromInt(tick -| toss.tick);
        const share = age / @as(f32, @floatFromInt(toss.ticks));
        if (share >= 1) return 0;
        return toss.from * (1 - share * share) + toss.up * 4 * share * (1 - share);
    }
    return 0;
}

/// until it has landed and lain it strikes nobody, whatever it met on its way: a body it flew
/// into shortens its reeling and pushes it back; thrown high it turns by its four sides, down
/// again it faces him: those that landed now
pub fn step(self: *Tosses, scene: Scene) Mobs.Set {
    var landed: Mobs.Set = .empty;
    for (&self.list) |*toss| {
        if (!toss.live) continue;
        const mob = toss.mob;
        const age = scene.tick -| toss.tick;
        const down = toss.ticks + (toss.lies orelse 0);
        if (mob >= scene.mobs.n or age > down) {
            toss.live = false;
            continue;
        }
        if (!scene.mobs.alive(mob)) continue;
        const free = toss.lies == null and age == down;
        if (!free and !keeps_down(scene, mob, @intCast(down - age))) {
            toss.live = false;
            continue;
        }
        if (age == toss.ticks) landed.set(mob);
        if (age < toss.ticks and fixed.dot(scene.mobs.aim[mob], toss.way) < 0) {
            scene.mobs.aim[mob] = fixed.scale(toss.way, goes_on);
        }
        if (toss.up < turns_px and !toss.rolls) continue;
        if (age < turns_from or age > toss.ticks) continue;
        const turns = toss.turns orelse continue;
        const off = scene.player.feet_middle() - scene.mobs.feet(mob);
        const sides = [4]SheetStrip.Dir{ .left, .up, .right, .down };
        const side = if (age == toss.ticks)
            SheetStrip.facing(off)
        else
            sides[sides_shown(turns, age - turns_from) % sides.len];
        scene.mobs.face[mob] = side.way() * @as(@Vector(2, i32), @splat(fixed.one));
    }
    return landed;
}

// off its feet for `ticks` more at least; false: it is about something else
fn keeps_down(scene: Scene, mob: u8, ticks: u16) bool {
    const mobs = scene.mobs;
    if (!foe.gripped(mobs, mob)) mobs.grab(mob, scene.player.feet_middle(), ticks);
    if (!foe.gripped(mobs, mob)) return false;
    mobs.timer[mob] = @max(mobs.timer[mob], ticks);
    if (mobs.state[mob] == .stagger) mobs.held.set(mob);
    mobs.in_hand.set(mob);
    return true;
}

pub fn clear(self: *Tosses) void {
    for (&self.list) |*toss| toss.live = false;
}
