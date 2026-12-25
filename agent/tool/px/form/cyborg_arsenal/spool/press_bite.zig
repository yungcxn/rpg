//! the driven wheel's blow, the saber's press: for a frame foe and spikes stand in two hard tones

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const wheel_bite = @import("cyborg_drawn").wheel_bite;
const wheel_flecks = @import("wheel_flecks.zig");

pub const Bite = struct {
    at: usize,
    foe: usize,
    // the count in its row: each one a little bigger
    nth: usize = 0,
    // the one that lets go
    last: bool = false,
    // the way the wheel runs
    lean: f64 = 1,
    high: f64 = 0,
    // the grass under it
    floor: f64 = kit.ground,
};

/// a bite as its foe shows it now
pub const Stamped = struct { bite: Bite, age: usize, level: usize, heavy: bool = false };

const lives = wheel_bite.lives;

pub fn on(bites: []const Bite, foe: usize, t: usize, level: usize) ?Stamped {
    var found: ?Stamped = null;
    for (bites) |bite| {
        const age = kit.since(t, bite.at) orelse continue;
        if (bite.foe == foe and age < lives) found = .{ .bite = bite, .age = age, .level = level };
    }
    return found;
}

fn drawn(blow: Stamped, floor: f64) wheel_bite.Blow {
    return .{
        .age = blow.age,
        .level = blow.level,
        .seed = blow.bite.at,
        .nth = blow.bite.nth,
        .last = blow.bite.last,
        .lean = blow.bite.lean,
        .heavy = blow.heavy,
        .floor = floor,
    };
}

pub fn behind(c: Canvas, blow: Stamped, met: [2]f64) void {
    wheel_bite.behind(c, met, drawn(blow, kit.ground));
}

/// the foe in two tones: dark in the light, a last blow turns it over once more
pub fn print(layer: Canvas, blow: Stamped) bool {
    if (blow.age > 1 or (blow.age == 1 and !blow.bite.last)) return false;
    const dark = blow.age == 0;
    for (layer.px, 0..) |index, i| {
        if (index == 0) continue;
        const line = index == @backingInt(kit.Color.ink) or index == @backingInt(kit.Color.snow);
        layer.set(i % layer.w, i / layer.w, if (line == dark) .snow else .ink);
    }
    return true;
}

/// what the teeth throw out of it, up and back over the wheel
pub fn front(c: Canvas, bite: Bite, at: [2]f64, age: usize, level: usize) void {
    const floor = wheel_flecks.floor_of(level, bite.floor);
    const one = drawn(.{ .bite = bite, .age = age, .level = level }, floor);
    wheel_bite.front(c, at, one, if (bite.floor == kit.ground) 3 else 2);
}
