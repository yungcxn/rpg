//! module engine: the renderer, control socket, capture, audio and shared helpers the game imports

const std = @import("std");

pub const Renderer = @import("Renderer.zig");
pub const frame = @import("frame.zig");
pub const input = @import("input.zig");
pub const Ctl = @import("Ctl.zig");
pub const capture = @import("dev/capture.zig");
pub const perf = @import("dev/perf.zig");
pub const Meter = @import("dev/meter.zig");
pub const Audio = @import("audio/Audio.zig");
pub const synth = @import("synth");
pub const bed = @import("audio/makers/bed.zig");
pub const Mixer = @import("audio/Mixer.zig");
pub const call = Mixer.call;
// the wind the grass sways in, for sound to follow it; it stays beside the shaders that also
// import it (a shader's module root is its own folder)
pub const wind = @import("Renderer/shaders/wind.zig");
pub const args = @import("args.zig");
pub const vec = @import("math/vec.zig");
pub const cell = @import("sheet/cell.zig");
pub const strip = @import("sheet/strip.zig");
pub const roll = @import("math/roll.zig");
pub const golden = @import("dev/golden.zig");
pub const exhaustive = @import("dev/exhaustive.zig");
pub const grid = @import("tiles/grid.zig");
pub const Band = @import("tiles/Band.zig");
pub const Slots = @import("data/Slots.zig").Slots;
pub const Pool = @import("data/Pool.zig").Pool;
pub const Sounds = @import("audio/Sounds.zig").Sounds;
pub const cull = @import("cull.zig");
pub const daylight = @import("daylight.zig");
pub const sight = @import("tiles/sight.zig");

test {
    std.testing.refAllDecls(@This());
    _ = Mixer.adpcm;
    _ = @import("audio/makers/cricket.zig");
    _ = @import("audio/makers/rustle.zig");
    _ = @import("dev/frame_stats.zig");
    _ = @import("Renderer/shaders/sun.zig");
    _ = @import("Renderer/shaders/layout.zig");
    _ = @import("Renderer/mem.zig");
    _ = @import("math/rng.zig");
}
