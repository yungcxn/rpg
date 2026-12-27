//! where the beam came down and which way it lies: points along it, foreshortened up and down

at: [2]f64,
dir: SheetStrip.Dir,

const SheetStrip = @import("engine:sheet/Strip.zig");

const Place = @This();

/// what is left of a length that runs up or down the screen
pub const share_seen = 0.8;
/// px beside his feet it goes over as he looks at the eye, and lies on his shoulder
pub const beside_px = 11;

pub fn upright(place: Place) bool {
    return place.dir == .up or place.dir == .down;
}

/// `aside`: to the viewer's side of it from the side, to his right up and down
pub fn point(place: Place, along: f64, aside: f64) [2]f64 {
    const x, const y = place.at;
    return switch (place.dir) {
        .right => .{ x + along, y + aside },
        .left => .{ x - along, y + aside },
        .down => .{ x + aside, y + along * share_seen },
        .up => .{ x + aside, y - along * share_seen },
    };
}

/// which way what stands along it leans: 1 right, -1 left
pub fn leans(place: Place, nth: usize) f64 {
    return switch (place.dir) {
        .right => 1,
        .left => -1,
        .down, .up => if (nth % 2 == 0) 1 else -1,
    };
}
