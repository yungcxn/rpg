//! the push constant block, one declaration for every shader file

const L = @import("layout.zig");

pub const pc = @extern(*addrspace(.push_constant) L.Push, .{ .name = "pc" });
