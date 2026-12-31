//! the grass the candelabra set alight: tongues on black ground, who stands in it, how it goes up

beds: [beds_most]Bed = @splat(.{}),
next_bed: u8 = 0,
pillars: [pillars_most]Pillar = @splat(.{}),
next_pillar: u8 = 0,
/// ticks till a fire that runs strikes who it struck again
spared: [entity_mob.max]u8 = @splat(0),

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const foe = @import("../foe.zig");
const Context = @import("../Context.zig");
const Knocks = @import("../Knocks.zig");
const CandelabraDin = @import("Din.zig");
const Scene = @import("../../Scene.zig");
const entity_mob = @import("../../../entity/mob.zig");
const number = @import("../../../art/base/number.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const fight_form_zombie_candelabra = @import("../../../fight/form/zombie/candelabra.zig");
const burn = @import("../../fight/burn.zig");
const fight_hit = @import("../../fight/hit.zig");

const Blazes = @This();
const Tables = zombie_pack.Tables;
pub const Fx = Tables.Of(.candlefx);
const beds_most = 40;
const pillars_most = 20;
/// the ground stays black so long after the last tongue
const stays_black = 24;
const slant = 2.2;

pub const Bed = struct {
    /// px of the world as seen
    at: [2]f32 = .{ 0, 0 },
    /// px it reaches to a side
    radius: f32 = 0,
    flames: u8 = 0,
    seed: u8 = 0,
    level: u2 = 1,
    /// of the heavy: the big black ground
    big: bool = false,
    /// one of a row that runs ahead of him: it strikes
    runs: bool = false,
    /// ticks it burns, ticks till it does, ticks it has
    life: u16 = 0,
    waits: u8 = 0,
    age: u16 = 0,

    pub fn live(self: *const Bed) bool {
        return self.waits == 0 and self.age < self.life;
    }

    /// null: the grass has closed over it
    pub fn ground(self: *const Bed) ?*const Tables.Frame {
        const lasts = self.life + stays_black;
        if (self.life == 0 or self.waits > 0 or self.age >= lasts) return null;
        const move: Fx.Move = if (self.big) .burnt1 else .burnt0;
        const strip = Fx.strip(move, self.level, .right);
        // it closes in its last ticks, whatever it burnt before
        const tick = Fx.ticks(move, self.level, .right) -| (lasts - self.age);
        return &Tables.frames[strip.first + Tables.frame_at(strip, tick)];
    }

    /// a tongue on it: px off its middle, how high, how wide; null: it is out
    pub const Flame = struct { off: [2]f64, high: f64, wide: f64, frame: u32 };

    pub fn flame(self: *const Bed, nth: usize) ?Flame {
        if (!self.live()) return null;
        const i: f64 = @floatFromInt(nth);
        const share = i / @as(f64, @floatFromInt(self.flames));
        const frame = @as(f64, @floatFromInt(self.age)) / 2 - @as(f64, @floatFromInt(nth % 4));
        // the outer ones go first
        const gone = frame / (@as(f64, @floatFromInt(self.life)) / 2 * (1 - 0.45 * share));
        const ends: f64 = if (gone < 0.6) 1 else @max(0, 1 - (gone - 0.6) / 0.4);
        const size = @min(1, frame / 4) * ends;
        if (size <= 0.15) return null;
        const angle = i * 2.4 + @as(f64, @floatFromInt(self.seed));
        const out = self.radius * @sqrt(share + 0.5 / @as(f64, @floatFromInt(self.flames)));
        const own: i32 = @intCast(nth);
        return .{
            .off = .{ trig.cos(angle) * out, trig.sin(angle) * out * 0.42 },
            .high = (7 + 5 * number.noise(own, self.seed, 0)) * size,
            .wide = (2 + number.noise(own, 3, 0)) * @sqrt(size),
            .frame = self.age / 2 + @as(u32, @intCast(nth)) * 5,
        };
    }
};

/// a fire that goes up, torn off its ground
const Pillar = struct {
    at: [2]f32 = .{ 0, 0 },
    level: u2 = 1,
    waits: u8 = 0,
    age: u16 = gone,

    const gone = std.math.maxInt(u16);

    pub fn frame(self: *const Pillar) ?*const Tables.Frame {
        if (self.waits > 0 or self.age >= Fx.ticks(.pillar, self.level, .right)) return null;
        const strip = Fx.strip(.pillar, self.level, .right);
        return &Tables.frames[strip.first + Tables.frame_at(strip, self.age)];
    }
};

pub const Lit = struct {
    at: [2]f64,
    radius: f64,
    flames: u8,
    level: u2,
    /// ticks
    life: u16,
    waits: u8 = 0,
    big: bool = false,
    runs: bool = false,
};

/// nothing burns on water
pub fn lights(self: *Blazes, scene: Scene, how: Lit) void {
    const px = @Vector(2, i32){ @intFromFloat(how.at[0]), @intFromFloat(how.at[1]) };
    if (scene.wetness.is_water(px)) return;
    self.beds[self.next_bed] = .{
        .at = .{ @floatCast(@round(how.at[0])), @floatCast(@round(how.at[1])) },
        .radius = @floatCast(how.radius),
        .flames = how.flames,
        .seed = @truncate(@as(u32, @bitCast(px[0] *% 7 +% px[1] *% 13 +% self.next_bed)) % 50),
        .level = how.level,
        .life = how.life,
        .waits = how.waits,
        .big = how.big,
        .runs = how.runs,
    };
    self.next_bed = (self.next_bed + 1) % beds_most;
}

/// every fire that lies there goes up
pub fn go_up(self: *Blazes, scene: Scene) void {
    const least = 16;
    var nth: u8 = 0;
    for (&self.beds) |*bed| {
        if (!bed.live() or bed.life - bed.age < least) continue;
        self.pillars[self.next_pillar] = .{
            .at = .{ bed.at[0], bed.at[1] + 1 },
            .level = bed.level,
            .waits = nth % 4 * 2,
            .age = 0,
        };
        self.next_pillar = (self.next_pillar + 1) % pillars_most;
        nth += 1;
        scene.parts.burst(.ember_flake, fixed.from_floats(bed.at), 6, 2, 1, 2);
    }
}

/// `at` lies in one of them
pub fn burns_at(self: *const Blazes, at: [2]f32, wide: f32) bool {
    for (&self.beds) |*bed| {
        if (!bed.live()) continue;
        const off = [2]f32{ at[0] - bed.at[0], at[1] - bed.at[1] };
        if (@abs(off[0]) < 11 + wide and @abs(off[1]) < 10) return true;
    }
    return false;
}

pub fn step(self: *Blazes, context: Context) void {
    for (&self.spared) |*left| left.* -|= 1;
    for (&self.pillars) |*pillar| {
        if (pillar.waits > 0) pillar.waits -= 1 else pillar.age +|= 1;
    }
    for (&self.beds) |*bed| {
        if (bed.waits > 0) {
            bed.waits -= 1;
            continue;
        }
        bed.age +|= 1;
        if (bed.live()) self.bites(context, bed);
    }
}

const bites_every = 8;

fn bites(self: *Blazes, context: Context, bed: *const Bed) void {
    const scene = context.scene;
    if (bed.age % bites_every != 1 or bed.age > bed.life - bed.life / 5) return;
    if (bed.runs) fight_hit.hit_objects_near(
        scene,
        fixed.from_floats(bed.at),
        fixed.from_float(bed.radius + 4),
        .light,
    );
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        const its = fixed.to_float(scene.mobs.feet(i));
        const half = @as(f32, @floatFromInt(scene.mobs.row(i).base[2])) / 2;
        const off = [2]f32{ its[0] - bed.at[0], (its[1] - bed.at[1]) * slant };
        // a row that runs leaves no gap to stand in
        const reach = bed.radius + half + @as(f32, if (bed.runs) 5 else 0);
        if (off[0] * off[0] + off[1] * off[1] > reach * reach) continue;
        if (bed.runs) self.runs_into(context, bed, i) else if (is_cold(scene, i)) {
            burn.ignite(scene, i, 1);
        }
    }
}

fn is_cold(scene: Scene, i: usize) bool {
    return scene.statuses.stacks(.mob(i), .burn) == 0;
}

fn runs_into(self: *Blazes, context: Context, bed: *const Bed, i: usize) void {
    if (self.spared[i] > 0) return;
    self.spared[i] = 40;
    const scene = context.scene;
    const own = fight_form_zombie_candelabra;
    const harm = own.fire_harm[bed.level - 1];
    if (!fight_hit.hit_mob(scene, i, .flown, harm, 1, scene.player.feet_middle(), null)) return;
    CandelabraDin.drips(scene, fixed.to_float(scene.mobs.feet(i)));
    kindles(scene, i, bed.level);
    if (!scene.mobs.alive(i) or !foe.light(scene.mobs, i)) return;
    const way = scene.player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
    context.knocks.hurl(scene, i, way, fixed.sub(1.6), Knocks.slam_harm(harm));
}

/// as many stacks as a blow of that level leaves, never more
pub fn kindles(scene: Scene, i: usize, level: u2) void {
    const most = fight_form_zombie_candelabra.stacks[level - 1];
    const has = scene.statuses.stacks(.mob(i), .burn);
    if (has < most) burn.ignite(scene, i, most - has);
}

test "blazes: a bed grows, burns down from its edge, its ground closes after it" {
    const t = std.testing;
    var bed: Bed = .{ .radius = 12, .flames = 6, .life = 116, .age = 40 };
    for (0..6) |nth| {
        const own = bed.flame(nth).?;
        try t.expect(own.high >= 7 and own.high <= 12);
        try t.expect(@abs(own.off[0]) <= 12 and @abs(own.off[1]) <= 6);
    }
    bed.age = 100;
    try t.expect(bed.flame(5) == null and bed.flame(0) != null);
    try t.expect(bed.ground() != null);
    bed.age = bed.life;
    try t.expect(bed.flame(0) == null and bed.ground() != null);
    bed.age = bed.life + stays_black;
    try t.expect(bed.ground() == null);
}
