//! the vampire's Batcall: the flick, the cloud, the ward and the rush, what they bite and drink

flick: Flick = .{},
cloud: Cloud = .{},
ward: Ward = .{},
rush: Rush = .{},
bites: Bites = .{},
// bats let go with nothing to do: a cut hold's, a ward run out
flock: Flock = .{},

const Bats = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Context = @import("Context.zig");
const Blow = @import("Blow.zig");
const Player = @import("../../Player.zig");
const Mobs = @import("../../entity/Mobs.zig");
const strips = @import("../../art/form/vampire/strips.zig");
const swarm = @import("../../art/form/vampire/swarm.zig");
const trig = @import("../../art/form/vampire/trig.zig");
const player_look = @import("../../player/look.zig");
const Flick = @import("Bats/Flick.zig");
const Cloud = @import("Bats/Cloud.zig");
const Ward = @import("Bats/Ward.zig");
const Rush = @import("Bats/Rush.zig");
const Bites = @import("Bats/Bites.zig");

/// the mockups' frames are two ticks
pub const tick_frames = 2;

/// `ticks` of the game in the mockups' frames
pub fn frames_of(ticks: u32) f64 {
    return @as(f64, @floatFromInt(ticks)) / tick_frames;
}

/// where a bat is: the ground under it in world px and how high over it
pub const Point = struct {
    x: f32 = 0,
    ground: f32 = 0,
    up: f32 = 0,

    /// on the screen
    pub fn shown(point: Point) [2]f64 {
        return .{ point.x, point.ground - point.up };
    }

    /// `share` of the way on to `to`, the way arched up by `lift`
    pub fn toward(from: Point, to: Point, share: f64, lift: f64) Point {
        const u: f32 = @floatCast(std.math.clamp(share, 0, 1));
        const arch: f32 = @floatCast(trig.sin(u * std.math.pi) * lift);
        return .{
            .x = from.x + (to.x - from.x) * u,
            .ground = from.ground + (to.ground - from.ground) * u,
            .up = from.up + (to.up - from.up) * u + arch,
        };
    }

    /// a bat's own hit box there, over the ground it flies above
    pub fn box(point: Point, level: usize) [4]i32 {
        const middle = fixed.from_floats(.{ point.x, point.ground - bite_up });
        const across: i32 = @intCast(swarm.Size.of(level).across());
        return fixed.box_about(middle, .{ across + 2, bite_down });
    }
};
const bite_down = 10;
const bite_up = 8;

pub const Flock = struct {
    live: bool = false,
    tick: u32 = 0,
    // his feet as they left, how many, off the ring or off the coat
    feet: [2]f32 = .{ 0, 0 },
    count: u8 = 0,
    ringed: bool = false,
};
pub const flock_ticks = 22;

/// bats let go: they fly up and off from where they were
pub fn scatter(self: *Bats, context: Context, count: usize, ringed: bool) void {
    if (count == 0) return;
    const feet = context.scene.player.feet_middle();
    self.flock = .{
        .live = true,
        .tick = context.scene.tick,
        .feet = fixed.to_float(feet),
        .count = @intCast(count),
        .ringed = ringed,
    };
    context.scene.play_at(.vamp_bats_off, feet[0]);
}

/// a respawn: nothing of a move left over
pub fn reset(self: *Bats, _: Context) void {
    self.flick.clear();
    self.cloud.gathering = false;
    self.cloud.live = false;
    self.ward.clear();
    self.rush.live = false;
    self.bites.clear();
    self.flock.live = false;
}

/// the held move's bats and those in the air (they fly on through a swap of the set)
pub fn step(self: *Bats, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const flown = self.busy();
    // the change back takes every bat with it
    if (player.form != .vampire or player.mode == .morph) {
        if (flown) self.reset(context);
        return;
    }
    if (context.held != .bats and !flown) return;
    self.flick.step(self, context);
    self.cloud.step(self, context);
    self.ward.step(self, context);
    self.rush.step(self, context);
    self.bites.step(scene);
    if (self.flock.live and scene.tick -% self.flock.tick >= flock_ticks) self.flock.live = false;
}

/// any bat, bite or trail of his still in the world
pub fn busy(self: *const Bats) bool {
    return self.flick.flying() or self.cloud.gathering or self.cloud.live or
        self.ward.live() or self.rush.live or self.bites.live() or self.flock.live;
}

/// the riposte's own hand: three bites where it lands
pub fn cut(self: *Bats, context: Context, blow: Blow) void {
    if (blow.taken == 0) return;
    const scene = context.scene;
    const at = target(scene.mobs, blow.mob, scene.player.feet_middle(), 0);
    for (0..3) |k| self.bites.mark(scene, blow.mob, at, k);
}

// the mockups' crab: a size 32 mob bitten 6 px off its middle, 14 over its feet
const crab_size = 32;
const near_side = 6;
const bite_height = 14;

/// where a bat bites mob i, coming from `from`: near its close side, over its feet; `fan` px
/// spreads the bats of one flick
pub fn target(mobs: *const Mobs, i: usize, from: @Vector(2, i32), fan: f32) Point {
    const middle = fixed.to_float(mobs.middle(i));
    const scale = mobs.size_px(i) / crab_size;
    const short = std.math.clamp(fixed.float_of(from[0]) - middle[0], -near_side, near_side);
    return .{
        .x = middle[0] + short * scale + fan,
        .ground = fixed.float_of(mobs.foot_y(i)),
        .up = bite_height * scale - fan * 0.5,
    };
}

const flung_frame = 1;
const hand_out = 2;

/// his right hand's palm in the flick
pub fn hand(player: *const Player) Point {
    const facing: usize = switch (player.dir) {
        .down => 0,
        .up => 1,
        .right, .left => 2,
    };
    const px = strips.bats.flick_hands[facing][flung_frame][0];
    const x = if (player.dir == .left) strips.cell_px - 1 - px[0] else px[0];
    const ground = fixed.float_of(player.feet_middle()[1]);
    const body = player_look.drawn(player, player_look.sprite(player));
    return .{
        .x = body.x + @as(f32, @floatFromInt(x)) + player.dir.ahead()[0] * hand_out,
        .ground = ground,
        .up = @max(0, ground - body.y - @as(f32, @floatFromInt(px[1]))),
    };
}

/// `ahead` px along `dir` from `from` and `aside` to its right (mirrored facing left, as
/// view/form/vampire/Stage.zig)
pub fn beside(from: [2]f32, dir: @FieldType(Player, "dir"), ahead: f64, aside: f64) [2]f32 {
    const far: f32 = @floatCast(ahead);
    const off: f32 = @floatCast(aside);
    return switch (dir) {
        .right => .{ from[0] + far, from[1] + off },
        .left => .{ from[0] - far, from[1] + off },
        .down => .{ from[0] - off, from[1] + far },
        .up => .{ from[0] + off, from[1] - far },
    };
}
