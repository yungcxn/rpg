//! module engine: the renderer, control socket, capture, audio and shared helpers the game imports

pub const Renderer = @import("Renderer.zig");
pub const Ctl = @import("Ctl.zig");
pub const capture = @import("capture.zig");
pub const Audio = @import("audio/Audio.zig");
pub const synth = @import("synth");
pub const bed = @import("audio/bed.zig");
pub const Mixer = @import("audio/Mixer.zig");
pub const call = Mixer.call;
pub const Meter = @import("audio/meter.zig");
// the wind the grass sways in, for sound to follow it
pub const wind = @import("renderers/vk/spirv/wind.zig");
pub const args = @import("args.zig");
pub const env = @import("util/env.zig");
pub const io = @import("util/io.zig");
pub const perf = @import("perf.zig");

test {
    _ = Renderer;
    _ = Ctl;
    _ = capture;
    _ = Audio;
    _ = synth;
    _ = bed;
    _ = Mixer;
    _ = Mixer.adpcm;
    _ = Meter;
    _ = call;
    _ = @import("audio/cricket.zig");
    _ = @import("audio/rustle.zig");
    _ = args;
    _ = perf;
    _ = @import("frame_stats.zig");
    _ = @import("renderers/vk/spirv/sun.zig");
    _ = @import("renderers/vk/spirv/wind.zig");
    _ = @import("renderers/vk/spirv/layout.zig");
    _ = @import("renderers/vk/mem.zig");
    _ = @import("renderers/VkRenderer.zig");
    _ = @import("util/hack.zig");
    _ = @import("util/fct.zig");
    _ = @import("util/rng.zig");
}
