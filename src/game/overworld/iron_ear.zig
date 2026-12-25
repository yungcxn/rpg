//! what of the humming line and the cable car is near an ear this tick (world/ambience/place)

const std = @import("std");
const ambience_iron = @import("../world/ambience/iron.zig");
const place_humming_line = @import("../world/ambience/place/humming_line.zig");
const rope = @import("things/rope.zig");
const game_overworld = @import("../overworld.zig");

const moving = game_overworld.built.moving;
const heard_px = 640.0;
// the car's two rollers, px apart
const rollers = 12;

pub fn near(ear: [2]f32, tick: u32, strength: f32) ambience_iron.Near {
    var out: ambience_iron.Near = .{ .car = car(ear, tick) };
    var pole_far: f32 = heard_px;
    var tap_far: f32 = place_humming_line.tap_reach;
    for (moving.line, 0..) |span, i| {
        const off = [2]f32{
            @as(f32, @floatFromInt(span.foot[0])) - ear[0],
            @as(f32, @floatFromInt(span.foot[1])) - ear[1],
        };
        const far = std.math.hypot(off[0], off[1]);
        if (far > heard_px) continue;
        if (span.pole and far < pole_far) {
            pole_far = far;
            out.pole = off;
        }
        if (far < tap_far and rope.hangs(span)) {
            if (rope.strikes(i, span, tick, strength)) |hard| {
                tap_far = far;
                out.tap = .{ .off = off, .hard = hard };
            }
        }
    }
    return out;
}

fn car(ear: [2]f32, tick: u32) ?ambience_iron.Car {
    const one = moving.car;
    const gone = one.away(tick);
    const cabin = one.cabin(gone);
    const off = [2]f32{
        @as(f32, @floatFromInt(cabin.x)) - ear[0],
        @as(f32, @floatFromInt(cabin.cable + 80)) - ear[1],
    };
    if (std.math.hypot(off[0], off[1]) > heard_px) return null;

    const before = one.away(tick -| 1);
    const pace = one.pace(tick);
    const was = one.pace(tick -| 1);
    var has: std.enums.EnumSet(ambience_iron.Event) = .empty;
    if (pace == 0 and was != 0) has.insert(.stops);
    if (pace != 0 and was == 0) has.insert(.leaves);
    for (one.hangs) |hang| for ([_]f32{ -rollers / 2, rollers / 2 }) |roller| {
        const way = hang.way - one.stops[0] + roller;
        if ((gone < way) != (before < way)) has.insert(.pillar);
    };
    return .{ .cabin = off, .pace = @abs(pace), .has = has };
}

test "ropes along the line: enough to meet, most of it bare" {
    var poles: usize = 0;
    var ropes: usize = 0;
    for (moving.line) |span| {
        poles += @intFromBool(span.pole);
        ropes += @intFromBool(rope.hangs(span));
    }
    try std.testing.expect(ropes > poles / 3 and ropes < poles * 2 / 3);
}
