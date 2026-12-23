//! breath knocked out: the carrier starts no attack while ticks are left

const carrier = @import("carrier.zig");
const Status = @import("../Status.zig");

const Breath = @This();

left: [carrier.count]u16 = @splat(0),

/// the longer of what is left and `ticks`
pub fn take(self: *Breath, holder: Status.Carrier, ticks: u16) void {
    const left = &self.left[@backingInt(holder)];
    left.* = @max(left.*, ticks);
}

pub fn gone(self: *const Breath, holder: Status.Carrier) bool {
    return self.left[@backingInt(holder)] > 0;
}

pub fn tick(self: *Breath) void {
    for (&self.left) |*left| left.* -|= 1;
}
