//! a form's review strip for px page: its file name, frame count, maker and canvas size

const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");

name: []const u8,
frames: usize,
make: *const fn (Env) anyerror![]Canvas,
// short makers repeat from the start (else they hold their last frame)
cycle: bool = false,
w: usize = Canvas.width,
h: usize = Canvas.height,
