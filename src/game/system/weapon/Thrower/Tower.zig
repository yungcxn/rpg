//! the tower of foes on his palm: who lies on it, how it sways, its fall

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const trig = @import("engine:trig.zig");
const club = @import("club.zig");
const fight_form_cyborg_thrower = @import("../../../fight/form/cyborg/thrower.zig");
const Scene = @import("../../Scene.zig");

const Tower = @This();

pub const most = 4;
/// the bodies it holds, by level
pub const holds = [3]u8{ 2, 3, 4 };

mobs: [most]u8 = @splat(0),
// the tick each was taken
taken: [most]u32 = @splat(0),
up: [most]f32 = @splat(0),
strays: [most]u8 = @splat(0),
n: u8 = 0,
// felled it lies on the row; this many of it sprang up again
lies_felled: bool = false,
sprang: u8 = 0,
// the tick the sway began, null: it stands
sways: ?u32 = null,
// the lean he let it go at
leaned: f64 = 0,

const Shape = struct { lean: f64, palm: f64, apart: f64 };
/// the farthest lean, his palm over his shoulder, a body over a body
const shapes = [3]Shape{
    .{ .lean = 0.34, .palm = 13, .apart = 9 },
    .{ .lean = 0.46, .palm = 12, .apart = 9 },
    .{ .lean = 0.56, .palm = 7, .apart = 7 },
};
const shoulder_up = 12;
/// ticks until it leans farthest, a sway after that one
pub const grows = 68;
const turns = 2.5 * std.math.pi;
/// let go so long before the farthest lean ahead at most, so long after it
const ripe_before = 12;
const ripe_after = 4;
/// on the grass: the first before his feet, then one behind the other
pub const first_px = 17;
const lies_apart = 14;
const quick = 16 * fixed.one;
const lifting = 4 * fixed.one;
/// his shoulder goes down and ahead as he bends for the next one
const sunk_px = 4;
const sunk_ahead = 4;

pub fn has(self: *const Tower, mob: usize) ?usize {
    for (self.mobs[0..self.n], 0..) |own, k| if (own == mob) return k;
    return null;
}

pub fn add(self: *Tower, mob: u8, tick: u32) void {
    self.mobs[self.n] = mob;
    self.taken[self.n] = tick;
    self.up[self.n] = 0;
    self.strays[self.n] = 0;
    self.n += 1;
}

pub fn clear(self: *Tower) void {
    self.n = 0;
    self.sways = null;
    self.lies_felled = false;
    self.sprang = 0;
}

/// the ones that died on it are out, those over them come down
pub fn drops_dead(self: *Tower, scene: Scene) void {
    var k: u8 = 0;
    while (k < self.n) {
        if (scene.mobs.alive(self.mobs[k])) k += 1 else self.loses(k);
    }
}

fn loses(self: *Tower, gone: u8) void {
    self.n -= 1;
    for (gone..self.n) |k| {
        self.mobs[k] = self.mobs[k + 1];
        self.taken[k] = self.taken[k + 1];
        self.up[k] = self.up[k + 1];
        self.strays[k] = self.strays[k + 1];
    }
}

/// radians, ahead is more
pub fn lean(self: *const Tower, level: u2, tick: u32) f64 {
    const since = self.sways orelse return 0;
    const u = @as(f64, @floatFromInt(tick -| since)) / grows;
    return shapes[level].lean * (0.45 + 0.55 * @min(1, u)) * trig.sin(turns * u);
}

/// about to lean ahead as far as it goes, or just past it: now it falls where he wants it
pub fn ripe(self: *const Tower, tick: u32) bool {
    const since = self.sways orelse return false;
    const age = tick -| since;
    if (age + ripe_before < grows) return false;
    // a sway is four fifths of the ticks until the first farthest one
    const own = (age + ripe_before - grows) * 5 % (grows * 4);
    return own <= (ripe_before + ripe_after) * 5;
}

/// `sunk`, 0 to 1: his knees bend for the next one, the tower goes down with him
pub fn carries(self: *Tower, scene: Scene, level: u2, sunk: f64) void {
    const now = self.lean(level, scene.tick);
    const on: f64 = switch (scene.player.dir) {
        .right, .left => sunk_ahead,
        .down, .up => 0,
    };
    var k: u8 = 0;
    while (k < self.n) {
        const mob = self.mobs[k];
        const place = lies(scene, level, k, now);
        const up = club.part(scene.tick, self.taken[k], fight_form_cyborg_thrower.rises);
        const tossed = 9 * trig.sin(up * std.math.pi);
        const to: club.Place = .{
            .ahead = place.ahead + on * sunk,
            .up = @max(0, place.up * up + tossed - sunk_px * sunk),
            .nearer = over(k),
        };
        self.up[k] = to.height();
        const side = if (up < 1) club.side_of(up * 4, scene.player.dir) else seen(scene, now);
        const step: i32 = if (up < 1) lifting else quick;
        if (club.holds(scene, mob, to, side, step, &self.strays[k])) k += 1 else self.loses(k);
    }
}

/// px his palm is over his feet
pub fn palm_up(level: u2) f64 {
    return shoulder_up + shapes[level].palm;
}

// each lies over the one under it
fn over(k: usize) f64 {
    return @floatFromInt(k + 1);
}

// upright they look at the viewer, leaning along the sway
fn seen(scene: Scene, now: f64) @TypeOf(scene.player.dir) {
    if (@abs(now) <= 0.1) return .down;
    return if (now > 0) scene.player.dir else club.side_of(0, scene.player.dir);
}

fn lies(scene: Scene, level: u2, k: usize, now: f64) club.Place {
    const shape = shapes[level];
    const high = shape.apart * @as(f64, @floatFromInt(k));
    const bend = high * high / 70 + high * 0.5;
    // toward the viewer a full lean would lay them all on one another: each keeps its face
    const shown: f64 = if (scene.player.dir == .down) 0.35 else 1;
    return .{
        .ahead = 1 + bend * trig.sin(now) * 2 * shown,
        .up = palm_up(level) + high * trig.cos(now),
    };
}

/// px from his feet to the end of what lies on the grass
pub fn length(self: *const Tower) i32 {
    return first_px + lies_apart * @as(i32, self.n);
}

/// a tick of the fall: the whole length turns about his palm, slow, then all at once
pub fn comes_down(self: *Tower, scene: Scene, level: u2, ticks: u32) void {
    const u = club.part(ticks, 0, fight_form_cyborg_thrower.falls);
    const palm = palm_up(level);
    const dir = scene.player.dir;
    for (self.mobs[0..self.n], 0..) |mob, k| {
        if (k < self.sprang or !scene.mobs.alive(mob)) continue;
        // toward the viewer all of it would be one body high halfway: there the lowest goes first
        const late = if (dir == .down) whips * over(k) / over(self.n) else 0;
        const long: f64 = if (dir == .down) 1 - whips else 1;
        const own = std.math.clamp((u - late) / long, 0, 1);
        const fallen = own * own;
        const from = lies(scene, level, k, self.leaned);
        const place = @as(f64, @floatFromInt(k)) + 0.4;
        const far = first_px + lies_apart * place;
        const start = trig.atan2(from.up - palm + 1, from.ahead);
        const turn = @min(start, std.math.pi / 2.0 * (1 - fallen));
        const out = trig.hypot(from.ahead, from.up - palm + 1);
        const reach = out + (far - out) * fallen;
        const ahead = trig.cos(turn) * reach;
        var up = palm * (1 - fallen) + trig.sin(turn) * reach;
        if (scene.player.dir == .up) {
            // away from the viewer ahead and high are one way: it only goes on to where it lies
            const seen_from = from.ahead * club.depth + from.up;
            const seen_now = seen_from + (far * club.depth - seen_from) * fallen;
            up = seen_now - ahead * club.depth;
        }
        const to: club.Place = .{ .ahead = ahead, .up = @max(0, up), .nearer = over(k) };
        self.up[k] = to.height();
        _ = club.holds(scene, mob, to, rolls_over(dir, fallen), quick, &self.strays[k]);
    }
}

// away from the viewer it hardly moves on the screen: that it goes over is seen by its sides
fn rolls_over(dir: SheetStrip.Dir, fallen: f64) SheetStrip.Dir {
    if (dir != .up or fallen < 0.2) return dir;
    return if (fallen < 0.7) .right else .down;
}

const whips = 0.45;

test "tower: ripe only round its farthest lean ahead, again every sway" {
    const t = std.testing;
    var tower: Tower = .{ .n = 3, .sways = 0 };
    for (shapes, 0..) |shape, level| {
        var ripe_ticks: usize = 0;
        for (0..grows + 200) |tick| {
            if (!tower.ripe(@intCast(tick))) continue;
            ripe_ticks += 1;
            try t.expect(tower.lean(@intCast(level), @intCast(tick)) > shape.lean * 0.1);
        }
        try t.expect(ripe_ticks >= 3 * (ripe_before + ripe_after));
    }
    try t.expect(!tower.ripe(14));
    try t.expect(tower.ripe(grows));
}
