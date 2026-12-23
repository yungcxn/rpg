//! the pipe as a bat (the game's own drawing, art/form/cyborg/pipe/bat.zig)

const cyborg_drawn = @import("cyborg_drawn");
const blower_glass = @import("glass.zig");

const bat = cyborg_drawn.bat;
const Scene = blower_glass.Scene;
const Scratch = cyborg_drawn.Scratch;
pub const Ball = bat.Ball;

const rise = 6;
const chop = 8;

pub fn swing(s: Scene, age: usize) void {
    var scratch: Scratch = undefined;
    bat.swing(s.pane(&scratch), age, switch (s.pose.frame) {
        rise => .rise,
        chop => .chop,
        else => .flat,
    });
}

pub fn touch(s: Scene, at: [2]f64, age: usize, heat: f64) void {
    var scratch: Scratch = undefined;
    bat.touch(s.pane(&scratch), at, age, heat);
}

pub fn wake(s: Scene, at: [2]f64, r: f64, far: f64, heat: f64) void {
    var scratch: Scratch = undefined;
    bat.wake(s.pane(&scratch), at, r, far, heat);
}

pub fn ball(s: Scene, how: Ball, heat: f64, neck: ?[2]f64) void {
    var scratch: Scratch = undefined;
    bat.ball(s.pane(&scratch), how, heat, neck);
}
