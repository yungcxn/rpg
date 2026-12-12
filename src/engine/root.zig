//! module engine: platform, renderer, control socket, capture, audio and the helpers games import

const std = @import("std");

pub const Renderer = @import("Renderer.zig");
pub const Platform = @import("Platform.zig");
pub const frame = @import("frame.zig");
pub const input = @import("input.zig");
pub const Ctl = @import("Ctl.zig");
pub const capture = @import("dev/capture.zig");
pub const perf = @import("dev/perf.zig");
pub const Meter = @import("dev/Meter.zig");
pub const Audio = @import("Audio.zig");
pub const synth = @import("synth");
pub const bed = @import("audio/makers/bed.zig");
pub const Mixer = @import("audio/Mixer.zig");
pub const call = @import("audio/makers/call.zig");
pub const adpcm = @import("adpcm");
// the wind the grass sways in, for sound to follow it; it stays beside the shaders that also
// import it (a shader's module root is its own folder)
pub const wind = @import("Renderer/shaders/wind.zig");
pub const hash = @import("Renderer/shaders/hash.zig");
pub const dither = @import("Renderer/shaders/dither.zig");
pub const args = @import("args.zig");
pub const dump = @import("dump.zig");
pub const Host = @import("Host.zig");
pub const Reload = @import("dev/Reload.zig");
pub const vecmath = @import("vecmath.zig");
pub const cell = @import("sheet/cell.zig");
pub const Strip = @import("sheet/Strip.zig");
pub const Rng = @import("Rng.zig");
pub const golden = @import("dev/golden.zig");
pub const exhaustive = @import("dev/exhaustive.zig");
pub const test_reach = @import("dev/test_reach.zig");
pub const grid = @import("tiles/grid.zig");
pub const Band = @import("tiles/Band.zig");
pub const Slots = @import("data/Slots.zig").Slots;
pub const Pool = @import("data/Pool.zig").Pool;
pub const Sounds = @import("audio/Sounds.zig").Sounds;
pub const cull = @import("cull.zig");
pub const particles = @import("particles.zig");
pub const text = @import("text.zig");
pub const daylight = @import("daylight.zig");
pub const sight = @import("tiles/sight.zig");
pub const layout = @import("Renderer/shaders/layout.zig");
pub const pan = @import("audio/pan.zig");

test {
    std.testing.refAllDecls(@This());
    _ = @import("audio/makers/cricket.zig");
    _ = @import("audio/makers/rustle.zig");
    _ = @import("dev/frame_stats.zig");
    _ = @import("Renderer/shaders/sun.zig");
    _ = @import("Renderer/shaders/layout.zig");
    _ = @import("Renderer/mem.zig");
    _ = @import("Renderer/SwapChain.zig");
    _ = @import("Renderer/shaders/normals.zig");
}

// synth and adpcm are modules of their own: their twins compile their tests (build.zig)
test "every src/engine file's tests are compiled" {
    try test_reach.check(@import("builtin").test_functions, "src/engine", &.{
        "audio/synth.zig", "audio/adpcm.zig",
    });
}
