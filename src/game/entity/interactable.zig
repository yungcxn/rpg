//! what the use key works on where it stands: signs, chests, vending, wells, dishes
const layout = @import("engine:shader/layout.zig");

pub const max = 32;

pub const Kind = enum(u8) { sign, chest, vending, well, dish };

/// the texts the world's signs, dish and well say (ui/dialogue.zig signs, by name);
/// the order is the byte the baked world keeps
pub const Text = enum(u8) { east_road, live_cable, thorns, dish, well };

/// an interactable as the map places it, with what it holds: a sign, well or dish says
/// its text, a chest gives apples; the world keeps the kind and one byte
pub const Placed = union(Kind) {
    sign: Text,
    chest: u8,
    vending,
    well: Text,
    dish: Text,

    pub fn arg(self: Placed) u8 {
        return switch (self) {
            .vending => 0,
            .chest => |apples| apples,
            .sign, .well, .dish => |text| @backingInt(text),
        };
    }

    pub fn of(kind: Kind, held: u8) Placed {
        return switch (kind) {
            .vending => .vending,
            .chest => .{ .chest = held },
            inline .sign, .well, .dish => |tag| {
                const text: Text = @fromBackingInt(held);
                return @unionInit(Placed, @tagName(tag), text);
            },
        };
    }
};

/// its foot in whole px placed at `at`, the baked whole px it stands on
pub fn foot(kind: Kind, at: [2]i32) [4]i32 {
    const tile = layout.tile_px;
    return switch (kind) {
        .sign, .chest => .{ at[0], at[1], tile, tile },
        .vending => .{ at[0], at[1] + tile, tile, tile },
        .well, .dish => .{ at[0], at[1] + tile, 2 * tile, tile },
    };
}
