//! the cyborg's arms as the px tool imports them (its module root): their poses, their drawing

pub const arm_band = @import("arm_band.zig");
pub const breath = @import("breath.zig");
pub const ink = @import("ink.zig");
pub const Scratch = @import("Scratch.zig");
pub const fang_blade = @import("fangs/fang_blade.zig");
pub const lines = @import("fangs/lines.zig");
pub const teeth = @import("fangs/teeth.zig");
pub const torn_earth = @import("fangs/torn_earth.zig");
pub const fork_brass = @import("fork/brass.zig");
pub const overtone = @import("fork/overtone.zig");
pub const parted = @import("fork/parted.zig");
pub const sand_figure = @import("fork/sand_figure.zig");
pub const shaft = @import("staff/shaft.zig");
pub const staff_fire = @import("staff/staff_fire.zig");
pub const bent = @import("staff/bent.zig");
pub const rim = @import("staff/rim.zig");
pub const coat = @import("pipe/coat.zig");
pub const pipe_glass = @import("pipe/glass.zig");
pub const pipe_gilding = @import("pipe/gilding.zig");
pub const bat = @import("pipe/bat.zig");
pub const whip = @import("pipe/whip.zig");
pub const punch_drawn = @import("punch/drawn.zig");
pub const arms = struct {
    pub const saber = @import("saber.zig");
    pub const buster = @import("buster.zig");
    pub const punch = @import("punch.zig");
    pub const staff = @import("staff.zig");
    pub const fangs = @import("fangs.zig");
    pub const iron = @import("iron.zig");
    pub const wheel = @import("wheel.zig");
    pub const umbrella = @import("umbrella.zig");
    pub const thrower = @import("thrower.zig");
    pub const pipe = @import("pipe.zig");
    pub const drill = @import("drill.zig");
    pub const fork = @import("fork.zig");
};
