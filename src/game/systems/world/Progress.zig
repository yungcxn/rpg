//! what the world remembers of a run: objects gone, pickups and heart pieces taken, things used,
// gifts given

const std = @import("std");
const entities_objects = @import("../../entities/objects.zig");
const entities_interactables = @import("../../entities/interactables.zig");
const world_overworld_types = @import("../../world/overworld/types.zig");
const ui_dialogue_reactions = @import("../../ui/dialogue/reactions.zig");

gone: std.StaticBitSet(entities_objects.max) = .empty,
taken: std.StaticBitSet(world_overworld_types.max_pickups) = .empty,
pieces_taken: std.StaticBitSet(world_overworld_types.max_heart_pieces) = .empty,
used: std.StaticBitSet(entities_interactables.max) = .empty,
gifts: std.EnumSet(ui_dialogue_reactions.Person) = .empty,
