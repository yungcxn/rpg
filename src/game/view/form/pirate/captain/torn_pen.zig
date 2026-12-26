//! a pen for what lies over more than one kind of ground: each px of turf in the color of its own

const palette = @import("palette");
const Wet = @import("../../../../overworld/Wet.zig");
const bare_ground = @import("../bare_ground.zig");
const Color = palette.Color;

/// what lies on the ground is not there on water, a shade or a light on it is
const OnWater = enum { sinks, stays };

/// `pen` with all it draws `down` px lower: a place of the field on the screen
pub fn over(pen: anytype, wet: Wet, down: f64, on_water: OnWater) TornPen(@TypeOf(pen)) {
    return .{ .pen = pen, .wet = wet, .down = down, .on_water = on_water };
}

fn TornPen(comptime Pen: type) type {
    return struct {
        pen: Pen,
        wet: Wet,
        down: f64,
        on_water: OnWater,

        const Self = @This();

        pub fn put(torn: Self, x: f64, given: f64, color: Color) void {
            const y = given + torn.down;
            const turf = color == .lime or color == .green;
            if (!turf and torn.on_water == .stays) return torn.pen.put(x, y, color);
            if (torn.wet.is_over_water(.{ @intFromFloat(@floor(x)), @intFromFloat(@floor(y)) })) {
                // the grass in its shade is green, water in its own is blue
                if (torn.on_water == .stays) torn.pen.put(x, y, .blue);
                return;
            }
            const pen = if (turf) bare_ground.on(torn.pen, .{ x, y }) else torn.pen;
            pen.put(x, y, color);
        }

        pub fn in_light(torn: Self, burning: []const Color) Self {
            var out = torn;
            out.pen = torn.pen.in_light(burning);
            return out;
        }
    };
}
