//! what the use key works on where it stands: signs, chests, vending, wells, dishes, doors
const engine_shaders_layout = @import("engine:shaders/layout.zig");

pub const max = 32;

pub const Interactable = enum(u8) { sign, chest, vending, well, dish, door };

/// the texts the world's signs, dish, well and doors say (ui/dialogue.zig signs, by name);
/// the order is the byte the baked world keeps
pub const Text = enum(u8) { east_road, live_cable, thorns, dish, locked_door, well };

/// an interactable as the map places it, with what it holds: a sign, well, dish or door says
/// its text, a chest gives apples; the world keeps the kind and one byte
pub const Placed = union(Interactable) {
    sign: Text,
    chest: u8,
    vending,
    well: Text,
    dish: Text,
    door: Text,

    pub fn arg(self: Placed) u8 {
        return switch (self) {
            .vending => 0,
            .chest => |apples| apples,
            .sign, .well, .dish, .door => |text| @backingInt(text),
        };
    }

    pub fn of(kind: Interactable, held: u8) Placed {
        return switch (kind) {
            .vending => .vending,
            .chest => .{ .chest = held },
            inline .sign, .well, .dish, .door => |tag| {
                const text: Text = @fromBackingInt(held);
                return @unionInit(Placed, @tagName(tag), text);
            },
        };
    }
};

pub fn foot(kind: Interactable, pos: @Vector(2, f32)) [4]f32 {
    return switch (kind) {
        .sign, .chest, .door => .{
            pos[0],
            pos[1],
            engine_shaders_layout.tile_px,
            engine_shaders_layout.tile_px,
        },
        .vending => .{
            pos[0],
            pos[1] + engine_shaders_layout.tile_px,
            engine_shaders_layout.tile_px,
            engine_shaders_layout.tile_px,
        },
        .well, .dish => .{
            pos[0],
            pos[1] + engine_shaders_layout.tile_px,
            2 * engine_shaders_layout.tile_px,
            engine_shaders_layout.tile_px,
        },
    };
}
