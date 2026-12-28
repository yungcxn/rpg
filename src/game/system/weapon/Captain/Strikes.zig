//! what his blows, balls, arms and guns have lit, torn and thrown up lately, for the drawing

const std = @import("std");
const PoleFires = @import("../../../art/form/pirate/captain/PoleFires.zig");
const spit = @import("../../../art/form/pirate/captain/spit.zig");
const flare = @import("../../../art/form/pirate/captain/flare.zig");
const coals = @import("../../../art/form/pirate/captain/coals.zig");
const burnt_ground = @import("../../../art/form/pirate/captain/burnt_ground.zig");
const fire_pole = @import("../../../art/form/pirate/captain/fire_pole.zig");
const gun_crown = @import("../../../art/form/pirate/gun/crown.zig");
const splash = @import("../../../art/form/pirate/anchor/splash.zig");
const clods = @import("../../../art/form/pirate/anchor/clods.zig");
const hole = @import("../../../art/form/pirate/anchor/hole.zig");
const Hole = @import("../../../art/form/pirate/water/Hole.zig");

const Strikes = @This();

// three slams, a salvo and what drips off their arms
const most = 96;
const frame_ticks = 2;

pub const Kind = enum {
    /// the fire that leaps off the points with a blow, its embers, its light
    spit,
    /// one flake off the points
    flake,
    /// fire where a ball lands
    flare,
    /// coals that burn on, the black under a ball, the line under the swing
    coals,
    scorch,
    scratch,
    /// the gun's: earth thrown up in jets
    crown,
    /// the anchor's: a ring through the grass, tongues of water, a sod on edge
    shock,
    splash,
    slab,
    /// clods, grass and dust to both sides under a weight
    thud,
    /// drops along a slam; `up` over 0: one off an arm
    water,
    /// the turf cut open by the pole's foot
    cut,
    /// where an arm beat one into the ground: cracks, sods on edge
    crater,
    /// what a ball punches into water, `size` 1 a gun's; `count`: which of its sounds
    hole,

    pub fn is_of_earth(kind: Kind) bool {
        return switch (kind) {
            .coals, .scorch, .scratch, .crown, .shock, .slab, .thud, .cut, .crater => true,
            .spit, .flake, .flare, .splash, .water, .hole => false,
        };
    }
};

pub const Mark = struct {
    live: bool = false,
    kind: Kind,
    // the tick it begins, `leave` sets it
    tick: u32 = 0,
    /// on the field, px over it
    at: [2]f32,
    up: f32 = 0,
    /// the way it goes, `one` long
    look: [2]f32 = .{ 1, 0 },
    level: u2 = 1,
    /// whose fire it is
    power: PoleFires.Power = .ball,
    /// a crown's: it glows
    hot: bool = false,
    /// a share, but px to each side for scorch, shock and cut, px high for a slab
    size: f32 = 1,
    /// how broad a flare, a splash
    wide: f32 = 1,
    /// tongues, bits, cracks by its kind; a thud's 0: all of it, else so many clods alone
    count: u8 = 0,
    /// strip frames coals burn, a slab stands, a flare lights the grass; 0: the kind's own
    life: u8 = 0,
    /// px the coals' middle flame is high, px to each side a flare lights the grass
    high: f32 = 0,
    /// how the pole was held as it spat: on the screen, 0 right, 90 down; how much of it shows
    degrees: f32 = 0,
    long: f32 = 1,
    /// px a strip frame the wind takes a flake
    drift: f32 = 0,
    seed: u32 = 0,

    /// strip frames it is old, null: not yet or no more
    pub fn age(mark: *const Mark, tick: u32) ?u32 {
        if (!mark.live or tick < mark.tick) return null;
        const passed = (tick - mark.tick) / frame_ticks;
        return if (passed < mark.lasts()) passed else null;
    }

    fn over(mark: *const Mark, tick: u32) bool {
        return !mark.live or tick >= mark.tick + mark.lasts() * frame_ticks;
    }

    pub fn water_hole(mark: *const Mark) Hole {
        return .{ .size = mark.size, .seed = @truncate(mark.seed) };
    }

    /// as its drawing asks for it, `soles` px down the screen
    pub fn bed(mark: *const Mark, soles: f64) coals.Bed {
        return .{
            .at = .{ mark.at[0], mark.at[1] + soles },
            .burns = mark.life,
            .high = mark.high,
        };
    }

    // strip frames until the last px of its drawing is gone
    fn lasts(mark: *const Mark) u32 {
        return switch (mark.kind) {
            .spit => spit.embers_life,
            .flake => fire_pole.flake_life[mark.level - 1],
            .flare => flare.life,
            .coals => mark.bed(0).life(),
            .scorch, .scratch => burnt_ground.life,
            .crown => gun_crown.lies_life,
            .shock => clods.shock_life,
            .splash => splash.drops_life,
            .slab => if (mark.life > 0) mark.life else 30,
            // its clods lie before they are gone
            .thud => 57,
            .water => 30,
            .cut, .crater => hole.life,
            .hole => mark.water_hole().gone_at(),
        };
    }
};

list: [most]Mark = @splat(.{ .kind = .spit, .at = .{ 0, 0 } }),
// how many were left so far: no two of them look alike
count: u32 = 0,

/// `mark` begins `wait` ticks from `now`; full: the one that began first goes
pub fn leave(marks: *Strikes, now: u32, wait: u32, mark: Mark) void {
    var slot = &marks.list[0];
    for (&marks.list) |*one| {
        if (one.over(now)) {
            slot = one;
            break;
        }
        if (one.tick < slot.tick) slot = one;
    }
    slot.* = mark;
    slot.live = true;
    slot.tick = now + wait;
    slot.seed = marks.count;
    marks.count +%= 1;
}

pub fn any(marks: *const Strikes, now: u32) bool {
    for (&marks.list) |*mark| if (!mark.over(now)) return true;
    return false;
}

test "captain's marks: each lives as long as its drawing, a full list gives up the oldest" {
    const t = std.testing;
    for (std.enums.values(Kind)) |kind| {
        var marks: Strikes = .{};
        marks.leave(100, 6, .{ .kind = kind, .at = .{ 0, 0 }, .life = 22 });
        const mark = &marks.list[0];
        try t.expectEqual(null, mark.age(105));
        const ends = 106 + mark.lasts() * frame_ticks;
        try t.expectEqual(mark.lasts() - 1, mark.age(ends - 1));
        try t.expect(marks.any(ends - 1) and !marks.any(ends));
    }
    var marks: Strikes = .{};
    for (0..most + 1) |k| {
        marks.leave(@intCast(k / 2), 0, .{ .kind = .scorch, .at = .{ @floatFromInt(k), 0 } });
    }
    try t.expectEqual(most, marks.list[0].at[0]);
    try t.expectEqual(1, marks.list[1].at[0]);
}
