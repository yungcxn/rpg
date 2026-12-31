//! burning wax off the candelabra: lumps that fly, stick to a foe and bite, lie in the grass

all: [most]Lump = @splat(.{}),
next: u8 = 0,

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const Scene = @import("../../Scene.zig");
const CandelabraDin = @import("Din.zig");
const number = @import("../../../art/base/number.zig");
const fight_form_zombie_candelabra = @import("../../../fight/form/zombie/candelabra.zig");
const fight_hit = @import("../../fight/hit.zig");

const Lumps = @This();
pub const most = 24;
const flies_for = 16;
const bites_every = 32;
/// ticks what is left of it lies there cold
const cold_for = 40;

pub const Lump = struct {
    doing: enum {
        gone,
        flies,
        sticks,
        lies,
        cold,
        /// it flew on ahead: where it comes down the grass burns
        drops,
    } = .gone,
    level: u2 = 1,
    /// one of three shapes
    shape: u2 = 0,
    mob: ?u8 = null,
    /// px of the world as seen, how far up
    at: [3]f32 = .{ 0, 0, 0 },
    from: [3]f32 = .{ 0, 0, 0 },
    /// where it comes down; on a foe: px off his feet, how far up him
    to: [3]f32 = .{ 0, 0, 0 },
    ticks: u16 = 0,
    takes: u16 = flies_for,
    /// ticks it burns after it came down
    life: u16 = 0,

    pub fn burns(self: *const Lump) bool {
        return switch (self.doing) {
            .flies, .sticks, .lies => true,
            .gone, .cold, .drops => false,
        };
    }

    /// 0 to 1: how much of its flame is left
    pub fn flame(self: *const Lump) f64 {
        if (self.doing == .flies) return 1;
        const gone = @as(f64, @floatFromInt(self.ticks)) / @as(f64, @floatFromInt(self.life));
        return if (gone < 0.7) 1 else @max(0.3, 1 - (gone - 0.7) / 0.4);
    }

    /// px it goes in a tick as it drops, up too: its tail lies behind it
    pub fn goes(self: *const Lump) [2]f32 {
        const next_at = self.falls_to(self.ticks + 1);
        return .{
            next_at[0] - self.at[0],
            next_at[1] - next_at[2] - self.at[1] + self.at[2],
        };
    }

    fn falls_to(self: *const Lump, ticks: u16) [3]f32 {
        const share = @min(1, @as(f32, @floatFromInt(ticks)) / @as(f32, @floatFromInt(self.takes)));
        const down: f32 = @floatCast(number.power(1.6, share));
        const arc: f32 = @floatCast(7 * trig.sin(share * std.math.pi));
        return .{
            self.from[0] + (self.to[0] - self.from[0]) * share,
            self.from[1] + (self.to[1] - self.from[1]) * share,
            self.from[2] * (1 - down) + arc,
        };
    }
};

fn put(self: *Lumps, lump: Lump) void {
    self.all[self.next] = lump;
    self.all[self.next].at = lump.from;
    self.all[self.next].shape = @intCast(self.next % 3);
    self.next = (self.next + 1) % most;
}

/// it flies at mob `mob` and sticks there `life` ticks
pub fn flings_at(self: *Lumps, scene: Scene, level: u2, from: [3]f32, mob: u8, life: u16) void {
    const high = scene.mobs.size_px(mob);
    self.put(.{
        .doing = .flies,
        .level = level,
        .mob = mob,
        .from = from,
        .to = .{
            scene.parts.range(-6, 6),
            1,
            high * scene.parts.range(0.2, 0.7),
        },
        .life = life,
    });
}

/// it flies into the grass
pub fn flings(self: *Lumps, level: u2, from: [3]f32, to: [2]f32, life: u16) void {
    self.put(.{
        .doing = .flies,
        .level = level,
        .from = from,
        .to = .{ to[0], to[1], 0 },
        .life = life,
    });
}

/// it flies on ahead, `takes` ticks, and burns there
pub fn drops(self: *Lumps, level: u2, from: [3]f32, to: [2]f32, takes: u16) void {
    self.put(.{
        .doing = .drops,
        .level = level,
        .from = from,
        .to = .{ to[0], to[1], 0 },
        .takes = takes,
    });
}

/// where those that dropped came down on this tick
pub const Landed = struct {
    all: [most]struct { at: [2]f32, level: u2 } = undefined,
    count: usize = 0,
};

pub fn step(self: *Lumps, scene: Scene, landed: *Landed) void {
    landed.count = 0;
    for (&self.all) |*lump| {
        if (lump.doing == .gone) continue;
        lump.ticks +|= 1;
        switch (lump.doing) {
            .gone => {},
            .drops => {
                lump.at = lump.falls_to(lump.ticks);
                if (lump.ticks < lump.takes) continue;
                landed.all[landed.count] = .{
                    .at = .{ lump.to[0], lump.to[1] },
                    .level = lump.level,
                };
                landed.count += 1;
                lump.doing = .gone;
            },
            .flies => flies(scene, lump),
            .sticks => sticks(scene, lump),
            .lies => {
                lump.at[2] = @max(0, lump.at[2] - 1);
                if (lump.ticks >= lump.life) goes_cold(scene, lump);
            },
            .cold => if (lump.ticks >= cold_for) {
                lump.doing = .gone;
            },
        }
    }
}

// null: he is dead or gone
fn on_him(scene: Scene, lump: *const Lump) ?[3]f32 {
    const i = lump.mob orelse return null;
    if (i >= scene.mobs.n or !scene.mobs.alive(i)) return null;
    const feet = fixed.to_float(scene.mobs.feet(i));
    return .{ feet[0] + lump.to[0], feet[1] + lump.to[1], lump.to[2] };
}

fn flies(scene: Scene, lump: *Lump) void {
    const goal = if (lump.mob != null) on_him(scene, lump) orelse blk: {
        // he fell before it was there
        lump.mob = null;
        lump.to = .{ lump.at[0], lump.at[1], 0 };
        break :blk lump.to;
    } else lump.to;
    const share = @as(f32, @floatFromInt(lump.ticks)) / flies_for;
    const arc: f32 = @floatCast(9 * trig.sin(share * std.math.pi));
    for (&lump.at, lump.from, goal) |*px, from, to| px.* = from + (to - from) * share;
    lump.at[2] += arc;
    if (lump.ticks < flies_for) return;
    lump.ticks = 0;
    lump.doing = if (lump.mob != null) .sticks else .lies;
    if (lump.doing == .sticks) CandelabraDin.drips(scene, .{ lump.at[0], lump.at[1] });
    spatters(scene, lump, 3);
}

fn sticks(scene: Scene, lump: *Lump) void {
    lump.at = on_him(scene, lump) orelse {
        lump.mob = null;
        lump.doing = .lies;
        return;
    };
    if (lump.ticks >= lump.life) return goes_cold(scene, lump);
    if (lump.ticks % bites_every != bites_every - 1) return;
    const i = lump.mob.?;
    const harm = fight_form_zombie_candelabra.lump_harm;
    // no blow: one thrown through the air flies on
    _ = fight_hit.drain(scene, i, harm, .burn);
    const at = fixed.from_floats(.{ lump.at[0], lump.at[1] });
    scene.parts.burst(.ember_flake, at, lump.at[2], 2, 0.8, 1);
}

fn goes_cold(scene: Scene, lump: *Lump) void {
    lump.doing = .cold;
    lump.ticks = 0;
    lump.mob = null;
    spatters(scene, lump, 2);
}

// crumbs of its own wax: yellow fat, white, black
fn spatters(scene: Scene, lump: *const Lump, count: usize) void {
    const kinds = [_]@TypeOf(scene.parts.kind[0]){ .honey, .bone_chip, .gloom };
    const at = fixed.from_floats(.{ lump.at[0], lump.at[1] });
    scene.parts.burst(kinds[lump.level - 1], at, lump.at[2], count, 0.8, 0.8);
}
