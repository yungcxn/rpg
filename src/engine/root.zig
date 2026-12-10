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
// FIXME: wind, sun and normals are cpu math the game, tests and the sheet bake import out of
// renderers/vk/spirv/: they live at the engine top (or a shared math folder) and the shaders
// import them, so a reader finds the wind outside the gpu folder
// the wind the grass sways in, for sound to follow it
pub const wind = @import("renderers/vk/spirv/wind.zig");
pub const args = @import("args.zig");
pub const env = @import("util/env.zig");
pub const io = @import("util/io.zig");
pub const perf = @import("perf.zig");

// FIXME: a hand kept test list (23 entries) that must track every file: the exports by
// std.testing.refAllDecls(@This()), only the unexported files by name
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
