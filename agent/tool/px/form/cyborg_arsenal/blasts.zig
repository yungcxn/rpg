//! the cyborg's arsenal: cannon

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const hung = @import("blasts/hung.zig");
const gust = @import("blasts/gust.zig");
const soil = @import("blasts/soil.zig");

const strip = cyborg_ideas.strip;

pub const poses: []const []const u8 = &.{
    "cn_push", "cn_jab", "cn_backfist", "cn_deep", "cn_knee", "cn_mole", "cn_clap", "cn_flick",
};
pub const strips: []const FormStrip = &.{
    strip("cn_hung_1", hung.at_level(1)),
    strip("cn_hung_2", hung.at_level(2)),
    strip("cn_hung_3", hung.at_level(3)),
    strip("cn_backblast", soil.backblast),
    strip("cn_mole", soil.mole),
    strip("cn_fence", soil.fence),
    strip("cn_thunderclap", gust.clap),
    strip("cn_marble", gust.marble),
};
