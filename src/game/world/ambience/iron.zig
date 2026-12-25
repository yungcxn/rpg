//! what of the humming line and the cable car stands or happens near him this tick, px from him

const std = @import("std");

pub const Near = struct {
    /// the foot of the nearest pole
    pole: ?[2]f32 = null,
    /// a loose rope strikes its pole now, 0 to 1 `hard`
    tap: ?struct { off: [2]f32, hard: f32 } = null,
    car: ?Car = null,
};

pub const Car = struct {
    cabin: [2]f32,
    /// 0 it stands, 1 its full way a tick
    pace: f32,
    has: std.enums.EnumSet(Event),
};

/// a roller over a pillar's arm, the cabin standing still, or setting off
pub const Event = enum { pillar, stops, leaves };
