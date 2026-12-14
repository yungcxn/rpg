//! the push constant block, one declaration for every shader file

const layout = @import("layout.zig");

pub const pc = @extern(*addrspace(.push_constant) layout.Push, .{ .name = "pc" });
