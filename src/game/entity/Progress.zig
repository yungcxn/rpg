//! what the world remembers of a run: objects gone, pickups taken, things used

const std = @import("std");
const entity_object = @import("object.zig");
const interactable = @import("interactable.zig");

// the most pickups and heart pieces the map places
pub const max_pickups = 32;
pub const max_heart_pieces = 8;

gone: std.StaticBitSet(entity_object.max) = .empty,
taken: std.StaticBitSet(max_pickups) = .empty,
pieces_taken: std.StaticBitSet(max_heart_pieces) = .empty,
used: std.StaticBitSet(interactable.max) = .empty,
