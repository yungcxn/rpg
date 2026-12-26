//! take a, press: a bite is one stamp of a press: foe and spark in two hard tones

const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const HitReel = @import("HitReel.zig");
const bite_scene = @import("bite_scene.zig");
const cutout = @import("cutout.zig");

const float = kit.float;

pub const take: bite_scene.Take = .{
    .rhythm = .{
        .teeth = .{ &.{5}, &.{5}, &.{4} },
        .late = .{ 7, 6, 5 },
        .hang = 3,
        .held = .{ 4, 5, 5 },
        .held_teeth = &.{5},
        .held_late = 8,
    },
    .lies = 1,
    .under = under,
    .behind = behind,
    .foe = foe,
    .front = front,
};

const print_life = 26;

// where the last blow fell the press leaves its mark in the grass
fn under(c: Canvas, reel: *const HitReel, t: usize) void {
    slots(c, reel, t);
    if (reel.level == 0) return;
    for (reel.bites[0..reel.bite_count]) |bite| {
        const age = cutout.age_of(bite, t) orelse continue;
        if (!bite.last or age < 2 or age > print_life) continue;
        const layer = kit.fresh(reel.cast) catch return;
        if (reel.level == 2) {
            pressed(layer, reel, bite) catch return;
            kit.tear(layer, @max(0, float(age) / print_life * 1.3 - 0.35), bite.at);
            bite_scene.lay_plain(c, layer);
            continue;
        }
        const at = [2]f64{ reel.spot(bite.foe, bite.at), kit.ground };
        const long = 14 + 3 * float(reel.level);
        cutout.spikes(layer, at, .{
            .n = 11,
            .long = long,
            .aim = if (bite.cut == .back) 180 else 0,
            .wide = 2.4,
            .flat = 0.42,
            .sinks = 7,
            .seed = bite.at,
            .from = 0.18,
        }, .navy);
        kit.tear(layer, @max(0, float(age) / print_life * 1.3 - 0.35), bite.at);
        bite_scene.lay_plain(c, layer);
    }
}

// where the blade went into the earth
fn slots(c: Canvas, reel: *const HitReel, t: usize) void {
    for (reel.bites[0..reel.bite_count]) |bite| {
        const age = cutout.age_of(bite, t) orelse continue;
        if (!bite.last or (bite.cut != .chop and bite.cut != .saw)) continue;
        const tip = kit.polar(reel.steps[bite.at].hand, bite.angle, reel.reach())[0] + 4;
        cyborg_drawn.impact.slot(c, c, .{ tip, kit.ground }, reel.level, age, bite.at);
    }
}

// the foe itself, pressed flat into the grass
fn pressed(layer: Canvas, reel: *const HitReel, bite: HitReel.Bite) !void {
    const stood = try kit.fresh(reel.cast);
    const x = reel.spot(bite.foe, bite.at);
    if (bite.foe == .crab) {
        try kit.crab(stood, reel.cast, 0, x, .{ .hurt = 1, .floor_shade = false });
    } else try kit.banger(stood, reel.cast, 0, x, .{ .hurt = 1 });
    for (0..60) |down| for (0..stood.w) |i| {
        const from = kit.ground - float(down) / 0.42 + 8;
        if (from < 0 or from > kit.ground) continue;
        const index = stood.index_at(float(i), from) orelse continue;
        if (index == 0) continue;
        const row = kit.ground + 4 - float(down);
        const line = index == @backingInt(kit.Color.ink);
        layer.put(float(i) - 3, row, if (line) .ink else .navy);
    };
}

fn blow_of(reel: *const HitReel, bite: HitReel.Bite, age: usize) cyborg_drawn.impact.Blow {
    return .{
        .level = reel.level,
        .age = age,
        .nth = bite.nth,
        .last = bite.last,
        .thrust = bite.cut == .lance or bite.cut == .saw,
        .heavy = bite.foe == .heavy,
        .aim = if (bite.foe == .heavy) bite.angle + 180 else bite.angle,
        .seed = bite.at * 3,
        .floor = kit.ground - 1,
    };
}

fn behind(c: Canvas, reel: *const HitReel, t: usize) void {
    for (reel.bites[0..reel.bite_count]) |bite| {
        const age = cutout.age_of(bite, t) orelse continue;
        // it stands out from behind the big one, on his side
        const out: f64 = if (bite.foe == .heavy and !bite.last and reel.level < 2) 4 else 0;
        const at = [2]f64{ bite.point[0] - out, bite.point[1] };
        cyborg_drawn.impact.star(c, at, blow_of(reel, bite, age));
    }
}

fn foe(c: Canvas, _: *const HitReel, _: usize, shown: bite_scene.Shown) void {
    if (shown.thrown) |age| if (age >= bite_scene.flight) {
        if (age == bite_scene.flight) return cutout.print(c, shown.layer, .ink, .snow);
        return cutout.print(c, shown.layer, .snow, .ink);
    };
    const bite = if (shown.bites.len > 0) shown.bites[shown.bites.len - 1] else null;
    if (bite != null) switch (shown.bitten.?) {
        0 => return cutout.print(c, shown.layer, .ink, .snow),
        1 => if (bite.?.last) return cutout.print(c, shown.layer, .snow, .ink),
        else => {},
    };
    bite_scene.lay_plain(c, shown.layer);
}

fn front(c: Canvas, reel: *const HitReel, t: usize) void {
    for (reel.bites[0..reel.bite_count]) |bite| {
        const age = cutout.age_of(bite, t) orelse continue;
        if (!bite.last) continue;
        cutout.scatter(c, bite.point, age, bite.at, .{
            .n = 2 + reel.level,
            .aim = if (bite.foe == .heavy) -120 else -55,
            .speed = 3.4,
            .rest = 4,
        });
    }
    const landed = kit.since(t, reel.thrown_at + bite_scene.flight) orelse return;
    burst(c, reel, landed);
}

// it comes down and is stamped flat
fn burst(c: Canvas, reel: *const HitReel, age: usize) void {
    const at = [2]f64{ reel.spot(.crab, HitReel.frames - 1), kit.ground - 5 };
    const ramp = cutout.ramps[reel.level];
    var s: cutout.Spikes = .{
        .n = 9,
        .long = 13,
        .aim = 0,
        .wide = 3.4,
        .seed = 5,
        .flat = 0.7,
        .sinks = 2,
    };
    switch (age) {
        0 => cutout.stamp(c, at, s, .snow, .ink),
        1 => cutout.stamp(c, at, s, .ink, ramp[1]),
        2...4 => {
            s.from = 0.3 + 0.2 * float(age - 1);
            cutout.stamp(c, at, s, ramp[1], ramp[3]);
        },
        else => {},
    }
    if (age > 0) cutout.scatter(c, at, age, 41, .{
        .n = 7,
        .aim = -90,
        .fan = 80,
        .speed = 2.6,
        .rest = 5,
    });
}
