//! the cyborg's arms as the px tool imports them (its module root): their poses, their drawing

pub const arm_band = @import("arm_band.zig");
pub const breath = @import("breath.zig");
pub const ink = @import("ink.zig");
pub const Scratch = @import("Scratch.zig");
pub const shaft = @import("staff/shaft.zig");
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
