//! a tile underfoot and how near forest, water, cliffs and relics lie (the map bakes both)

const std = @import("std");

pub const Surface = enum(u8) { grass, path, sand, wood };

pub const Place = enum(u8) { forest, water, cliff, relic };

pub const places = std.enums.values(Place).len;

pub const Near = [places]u8;

pub const far = 255;
