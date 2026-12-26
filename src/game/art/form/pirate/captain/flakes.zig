//! what fire lets go of: a flake that rises, sways and cools

const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");

pub const ember = [_]palette.Color{ .snow, .sand, .sand, .orange, .orange, .orange, .red };

pub const Flake = struct {
    at: [2]f64,
    up: f64,
    // px a frame as it sets out, to the side and up
    drift: f64,
    rise: f64,
    phase: f64,
    sway: f64,
    life: u32,
    // from its first to its last
    colors: []const palette.Color,
};

const longest = 40;

/// it keeps `slows` of its speed every frame
pub fn draw(pen: anytype, how: Flake, comptime slows: f64, age: u32) void {
    // px it went in so many frames, setting out at 1 px a frame
    const coasted = comptime coasted: {
        var out: [longest + 1]f64 = undefined;
        var far: f64 = 0;
        var speed: f64 = 1;
        for (&out) |*value| {
            value.* = far;
            far += speed;
            speed *= slows;
        }
        break :coasted out;
    };
    const steps = age + 1;
    if (steps >= @min(how.life, longest)) return;
    var sway: f64 = 0;
    for (1..steps + 1) |step| sway += trig.sin(cyborg_ink.float(step) * 0.35 + how.phase);
    const far = coasted[steps];
    const x = number.half_even(how.at[0] + how.drift * far + sway * how.sway);
    const y = number.half_even(how.at[1]) - number.half_even(how.up + how.rise * far);
    const lived = cyborg_ink.float(steps) * cyborg_ink.float(how.colors.len);
    const cooled: usize = @intFromFloat(lived / cyborg_ink.float(how.life));
    const color = how.colors[@min(how.colors.len - 1, cooled)];
    // a corner of three px, it turns by quarters
    const quarter = (steps / 3 + @as(u32, @intFromFloat(how.phase * 2))) % 4;
    pen.put(x, y, color);
    pen.put(x + ([4]f64{ 1, 0, -1, 0 })[quarter], y + ([4]f64{ 0, 1, 0, -1 })[quarter], color);
    pen.put(x + ([4]f64{ 0, -1, 0, 1 })[quarter], y + ([4]f64{ 1, 0, -1, 0 })[quarter], color);
}
