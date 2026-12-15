//! a spray of bits a blade look throws on a hit; up: straight down the screen, not away

const particles_kinds = @import("particles/kinds.zig");

kind: particles_kinds.Id,
count: usize,
spread: f32,
speed: f32,
lift: f32,
up: bool = false,

const Spray = @This();

/// a class's sprays per blade look (0, 1, 2 and up) when it throws none
pub const none: [3][]const Spray = .{ &.{}, &.{}, &.{} };

pub fn of(kind: particles_kinds.Id, count: usize, spread: f32, speed: f32, lift: f32) Spray {
    return .{ .kind = kind, .count = count, .spread = spread, .speed = speed, .lift = lift };
}
