//! the box as a thing: where it stands, how it comes after him on its chain, how far it is open

/// px of the world as seen: the middle of its foot
at: [2]f64 = .{ 0, 0 },
stands: nailed_box.Stands = .{},
/// degrees its lid is open, and on its way to
lid: f64 = 0,
lid_from: f64 = 0,
lid_to: f64 = 0,
lid_goes: Glide = .{},
/// degrees a blow of the lid still rocks it by
rock: f64 = 0,
/// px it stands further off him: it has somebody in
away: f64 = 0,
/// px it has slid, and px of that it tore the grass last at
slid: f64 = 0,
torn: f64 = 0,

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const number = @import("../../../art/base/number.zig");
const world_grid = @import("../../../world/grid.zig");
const nailed_box = @import("../../../art/form/zombie/nailed_box.zig");
const Glide = @import("Glide.zig");

// the rule: Jaw.want and Jaw.tick of agent/workfiles/art/zombie/boxjaw.py, a frame of it is two
// ticks: its shares a frame are the roots here
const Chest = @This();
const Dir = SheetStrip.Dir;

/// of the way to its place it goes a tick
const follows = 0.116824;
const leans = 0.225403;
const rocks_on = 0.83666;
const drops = 0.774597;
const falls_px = 0.11;

/// where it wants to be round his feet, px as seen: behind him, beside him from the front and
/// behind
fn place(level: u2, dir: Dir, away: f64) [2]f64 {
    const wide = nailed_box.wide[level - 1];
    return switch (dir) {
        .right => .{ -15 - wide - away, -3 },
        .left => .{ 15 + wide + away, -3 },
        .down => .{ -5, -7 - away * nailed_box.slant },
        .up => .{ -9 - wide, 2 },
    };
}

// a wall behind him: it stands before it, as near to him as that leaves room
fn wants(self: *const Chest, him: [2]f64, dir: Dir, solid: *const world_grid.Tiles.Solid) [2]f64 {
    const off = place(self.stands.level, dir, self.away);
    const steps = 4;
    var spot = him;
    for (1..steps + 1) |further| {
        const share = @as(f64, @floatFromInt(further)) / steps;
        const next = [2]f64{ him[0] + off[0] * share, him[1] + off[1] * share };
        if (blocked(next, solid)) return spot;
        spot = next;
    }
    return spot;
}

fn blocked(at: [2]f64, solid: *const world_grid.Tiles.Solid) bool {
    const spot = fixed.from_floats(.{ @floatCast(at[0]), @floatCast(at[1]) });
    return world_grid.Tiles.first_solid_in(solid, fixed.box_about(spot, .{ 8, 4 })) != null;
}

/// it stands behind him, shut, as he takes it up
pub fn put(
    self: *Chest,
    level: u2,
    him: [2]f64,
    dir: Dir,
    solid: *const world_grid.Tiles.Solid,
) void {
    self.* = .{};
    self.stands.level = level;
    self.turns(dir);
    self.at = self.wants(him, dir, solid);
}

fn turns(self: *Chest, dir: Dir) void {
    self.stands.side = if (dir == .left) -1 else 1;
    self.stands.behind = dir == .up;
}

/// a tick after him; the px it slid
pub fn step(self: *Chest, him: [2]f64, dir: Dir, solid: *const world_grid.Tiles.Solid) f64 {
    self.turns(dir);
    const to = self.wants(him, dir, solid);
    const went = [2]f64{ (to[0] - self.at[0]) * follows, (to[1] - self.at[1]) * follows };
    for (&self.at, went) |*own, px| own.* += px;
    const far = trig.hypot(went[0], went[1]);
    self.slid += far;

    const quick = far * 2;
    const from_side: f64 = if (dir == .right or dir == .left) 1 else 0.3;
    const sways = if (quick > 0.15) 3 * trig.sin(self.slid * 0.5) else 0;
    const goal = @min(16, quick * 11) * from_side + sways + self.rock;
    const stands = &self.stands;
    stands.tilt = number.mix(stands.tilt, goal, leans);
    self.rock *= rocks_on;
    stands.jump = @max(0, stands.jump * drops - falls_px);
    if (self.lid_goes.runs()) {
        self.lid = number.mix(self.lid_from, self.lid_to, self.lid_goes.step());
    }
    return far;
}

pub fn opens(self: *Chest, degrees: f64, ticks: u8, ease: Glide.Ease) void {
    self.lid_from = self.lid;
    self.lid_to = degrees;
    self.lid_goes = .over(ticks, ease);
}

/// its lid fell to
pub fn claps(self: *Chest, hard: f64) void {
    self.rock = -5 * hard;
    self.stands.jump = 1.6 * hard;
}

/// where its `nth` arm leaves the dark, px of the world
pub fn mouth(self: *const Chest, nth: usize) [2]f64 {
    const off = self.stands.mouth(nth);
    return .{ self.at[0] + off[0], self.at[1] + off[1] };
}

test "chest: it comes after him wherever he goes and stands still once it is there" {
    const t = std.testing;
    const solid: world_grid.Tiles.Solid = .empty;
    for (std.enums.values(Dir)) |dir| for (1..4) |level| {
        var chest: Chest = .{};
        chest.put(@intCast(level), .{ 400, 400 }, .down, &solid);
        const to = [2]f64{ 460, 380 };
        for (0..120) |_| _ = chest.step(to, dir, &solid);
        const want = place(@intCast(level), dir, 0);
        for (want, to, chest.at) |off, him, own| try t.expectApproxEqAbs(him + off, own, 0.01);
        try t.expectApproxEqAbs(0, chest.stands.tilt, 0.1);
        try t.expectEqual(dir == .up, chest.stands.behind);
    };
}

test "chest: with a wall behind him it stands before the wall" {
    const t = std.testing;
    const layout = @import("engine:shader/layout.zig");
    const game_overworld = @import("../../../overworld.zig");
    var solid: world_grid.Tiles.Solid = .empty;
    const him = [2]f64{ 402, 400 };
    const wall = @Vector(2, i32){ 402 - 18, 398 };
    solid.set(game_overworld.tile_index(wall));
    var chest: Chest = .{};
    chest.put(1, him, .right, &solid);
    const tile_right = @divFloor(wall[0], layout.tile_px) * layout.tile_px + layout.tile_px;
    try t.expect(chest.at[0] >= @as(f64, @floatFromInt(tile_right)) and chest.at[0] <= him[0]);
}

test "chest: a clap of its lid makes it hop and rock, then it stands again" {
    const t = std.testing;
    const solid: world_grid.Tiles.Solid = .empty;
    var chest: Chest = .{};
    chest.put(2, .{ 400, 400 }, .right, &solid);
    chest.opens(48, 8, .out);
    for (0..8) |_| _ = chest.step(.{ 400, 400 }, .right, &solid);
    try t.expectEqual(48, chest.lid);
    chest.claps(1);
    _ = chest.step(.{ 400, 400 }, .right, &solid);
    try t.expect(chest.stands.jump > 0.8 and chest.stands.tilt < -1);
    for (0..60) |_| _ = chest.step(.{ 400, 400 }, .right, &solid);
    try t.expectEqual(0, chest.stands.jump);
    try t.expectApproxEqAbs(0, chest.stands.tilt, 0.05);
}
