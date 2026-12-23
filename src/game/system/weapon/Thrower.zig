//! the cyborg's thrower in the run: its state, what its hooks do (system/weapon.zig files)

// a move of this arm was made since the last reset: only then anything here can be live
awake: bool = false,

const Thrower = @This();

const Context = @import("Context.zig");

/// a respawn or a change back: nothing of a move left over
pub fn reset(self: *Thrower, _: Context) void {
    self.awake = false;
}
