//! what the loose wheel's drawings share in a frame: the pen, the clock, where its hub is

c: Layer.Pen,
layer: *Scratch,
wheel: *const Wheel,
tick: u32,
// frames of the drawings
t: usize,
level: usize,
// his feet on the world
feet: [2]f64,
// where who hangs on the teeth stands
hung: [3]?[2]f64 = @splat(null),
// where those it is called to stand, the ones done with left out
stops: [3]?[2]f64 = @splat(null),
// a hard blow turned him white
white: bool = false,
// his breath left, 0 to 1
breath: f64 = 1,

const Pane = @This();

const Layer = @import("../../../fight/Layer.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Wheel = @import("../../../../system/weapon/Wheel.zig");
const Scratch = @import("../../../../art/form/cyborg/Scratch.zig");
const wheel_rim = @import("../../../../art/form/cyborg/wheel/rim.zig");

/// ticks a frame of the drawings lasts
pub const tick_frames = 2;
const window = [2]usize{ 256, 176 };

/// the layer round a point of the world
pub fn over(pane: Pane, at: [2]f64) void {
    pane.layer.begin(.{ at[0] - window[0] / 2, at[1] - window[1] / 2 }, window);
}

pub fn px64(p: [2]f32) [2]f64 {
    return .{ p[0], p[1] };
}

/// the hub of a wheel that stands on `at`, `up` px over it
pub fn hub(pane: Pane, at: [2]f32, up: f64) [2]f64 {
    return pane.hub_at(.{ at[0], at[1] - up });
}

pub fn hub_at(pane: Pane, at: [2]f64) [2]f64 {
    return .{ at[0], at[1] - wheel_rim.hub_up(pane.level) };
}

/// the way a half turns: as it moves, as it was sent while it stands
pub fn going(pane: Pane, which: usize) SheetStrip.Dir {
    const wheel = pane.wheel;
    const way = &wheel.trail[which];
    if (wheel.trail_n < 2) return wheel.dir;
    const gone = [2]f32{ way[0][0] - way[1][0], way[0][1] - way[1][1] };
    if (@abs(gone[0]) + @abs(gone[1]) < 0.8) return wheel.dir;
    if (@abs(gone[0]) >= @abs(gone[1])) return if (gone[0] < 0) .left else .right;
    return if (gone[1] < 0) .up else .down;
}

/// frames since a mark was left, null: gone
pub fn frames_of(mark: *const Wheel.Mark, tick: u32) ?usize {
    const age = tick -| mark.tick;
    return if (mark.live and age < Wheel.mark_ticks) age / tick_frames else null;
}
