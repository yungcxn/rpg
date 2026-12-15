//! the game's command line: window options for the exe, the rest for the game (dev builds)

const build_options = @import("build_options");

const Options = @This();

ctl: []const u8 = "",
title: []const u8 = "RPG",
width: u32 = 1280,
height: u32 = 720,
record: []const u8 = "",
headless: bool = false,
bless: bool = false,
capture: bool = false,
paused: bool = false,
quiet_window: bool = false,
bare: bool = false,
give: []const u8 = "",
// the sound goes into this file (raw s16 stereo), never to the device: ctl's test games
sound_file: []const u8 = "",
// the game library a dev build runs and reloads (kb/design/code.txt dev mode)
game: []const u8 = "./librpg.so",
// a rewrite of the library never swaps it, only ctl reload: ctl's scripted games, whose run a
// build beside them must not change halfway
no_watch: bool = false,

pub const usage = "usage: rpg [--title <window title>] [--width <px>] [--height <px>] " ++
    "[--headless] [--quiet-window]; dev builds also [--ctl <socket path>] [--record <scenario " ++
    "path>] [--bless] [--capture] [--paused] [--bare] [--give <item or card>[=<count>],...] " ++
    "[--game <library path>] [--sound-file <raw pcm path>] [--no-watch]";

/// the first option only a dev build (-Ddev) takes, when this is a release
pub fn dev_only(self: Options) ?[]const u8 {
    if (build_options.dev) return null;
    if (self.ctl.len > 0) return "--ctl";
    if (self.record.len > 0) return "--record";
    if (self.bless) return "--bless";
    if (self.capture) return "--capture";
    if (self.paused) return "--paused";
    if (self.bare) return "--bare";
    if (self.give.len > 0) return "--give";
    if (self.sound_file.len > 0) return "--sound-file";
    if (self.no_watch) return "--no-watch";
    return null;
}
