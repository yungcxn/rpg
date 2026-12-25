//! a claw, a piece of the tree, a rag of the collar: it falls beside him, bounces once, lies, goes

strip: Fx.Move = .claw0,
level: u2 = 1,
facing: wolf_pack.Facing = .right,
flip: bool = false,
/// px in the world, the last one over the ground, and px a tick
at: [3]f32 = .{ 0, 0, 0 },
way: [3]f32 = .{ 0, 0, 0 },
bounced: bool = false,
/// ticks in the air, it turns by them; then those it lies yet
flown: u16 = 0,
lies: u8 = 0,

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const player_form_wolf = @import("../../../player/form/wolf.zig");
const Player = @import("../../../Player.zig");

const Shed = @This();
const Fx = wolf_pack.Of(.swapfx);

/// px a tick it falls faster each tick
const gravity = 0.085;
const bounce = 0.2;
const lies_ticks = 18;
/// ticks of its flight to a quarter turn
const quarter = 12;

pub const How = union(enum) {
    /// off his paw before him
    slips,
    /// off him, away from his middle
    bursts: struct { out: f32, up: f32, down: f32, power: f32 },

    /// the `nth` piece of them that burst off him: the same each time, no two alike
    pub fn off(nth: usize, power: f32) How {
        const out = [_]f32{ 0.62, 0.45, 0.7, 0.36, 0.55, 0.66 };
        const up = [_]f32{ 0.55, 0.7, 0.35, 0.62, 0.25, 0.45 };
        const down = [_]f32{ 0.1, -0.08, 0.14, 0, -0.1, 0.06 };
        return .{ .bursts = .{
            .out = out[nth] * power,
            .up = up[nth],
            .down = down[nth],
            .power = power,
        } };
    }
};

/// `strip` where it was on him who stands at `feet`, null: his level has none
pub fn of(
    player: *const Player,
    strip: Fx.Move,
    feet: @Vector(2, i32),
    how: How,
) ?Shed {
    const level = player_form_wolf.level(player);
    const facing: wolf_pack.Facing = switch (player.dir) {
        .down => .down,
        .up => .up,
        .left, .right => .right,
    };
    const flip = player.dir == .left;
    const pictures = Fx.strip(strip, level, facing);
    if (pictures.count == 0) return null;
    // his sheet's mark: its middle round his feet
    const worn = wolf_pack.frames[pictures.first].mark(.mouth);
    const x: f32 = @floatFromInt(if (flip) -@as(i32, worn[0]) else worn[0]);
    const y: f32 = @floatFromInt(worn[1]);
    const at = fixed.px_float(feet);
    const side: f32 = if (x >= 0) 1 else -1;
    var out: Shed = .{
        .strip = strip,
        .level = level,
        .facing = facing,
        .flip = flip,
        .lies = lies_ticks,
    };
    switch (how) {
        .slips => {
            const way: @Vector(2, f32) = @floatFromInt(player.dir.way());
            // from the tip of his paw, before it
            const tip = 7;
            out.at = .{ at[0] + x + tip * way[0], at[1] + 2 + tip * way[1] * 0.5, @max(6, -y) };
            out.way = .{ way[0] * 0.3, way[1] * 0.14 + 0.05, 0.45 };
        },
        .bursts => |burst| {
            out.at = .{ at[0] + x, at[1] + 20 * burst.down, @max(1, -y) };
            out.way = .{ side * burst.out + x * 0.045 * burst.power, burst.down, burst.up };
        },
    }
    return out;
}

pub fn live(self: *const Shed) bool {
    return self.lies > 0;
}

/// true on the tick it is gone
pub fn step(self: *Shed) bool {
    if (!self.live()) return false;
    if (self.at[2] == 0 and self.way[2] == 0) {
        self.lies -= 1;
        return self.lies == 0;
    }
    self.flown += 1;
    for (&self.at, self.way) |*at, way| at.* += way;
    self.way[2] -= gravity;
    if (self.at[2] > 0) return false;
    self.at[2] = 0;
    self.way = if (self.bounced) .{ 0, 0, 0 } else .{
        self.way[0] * 0.5,
        self.way[1] * 0.5,
        -self.way[2] * bounce,
    };
    self.bounced = true;
    return false;
}

/// a picture a quarter turn
pub fn frame(self: *const Shed) *const wolf_pack.Frame {
    const strip = Fx.strip(self.strip, self.level, self.facing);
    return &wolf_pack.frames[strip.first + self.flown / quarter % 4];
}

test "a piece falls, bounces once, lies its ticks and is gone" {
    const t = std.testing;
    var piece: Shed = .{ .at = .{ 10, 20, 24 }, .way = .{ 0.6, 0.1, 0.5 }, .lies = lies_ticks };
    var downs: usize = 0;
    var ticks: usize = 0;
    while (true) : (ticks += 1) {
        const was = piece.at[2];
        if (piece.step()) break;
        downs += @intFromBool(was > 0 and piece.at[2] == 0);
    }
    try t.expectEqual(2, downs);
    try t.expect(ticks > 40 and ticks < 70);
    try t.expect(piece.at[0] > 20 and piece.at[0] < 60);
    try t.expect(!piece.live());
}
