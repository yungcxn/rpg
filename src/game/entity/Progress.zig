//! what the world remembers of a run: objects gone, pickups and heart pieces taken, things used,
// gifts given

const std = @import("std");
const object = @import("object.zig");
const interactable = @import("interactable.zig");
const Onlooker = @import("Onlooker.zig");

// the most pickups and heart pieces the map places
pub const max_pickups = 32;
pub const max_heart_pieces = 8;

gone: std.StaticBitSet(object.max) = .empty,
taken: std.StaticBitSet(max_pickups) = .empty,
pieces_taken: std.StaticBitSet(max_heart_pieces) = .empty,
used: std.StaticBitSet(interactable.max) = .empty,
gifts: std.EnumSet(Onlooker.Person) = .empty,
