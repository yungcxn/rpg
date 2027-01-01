//! what plays once where a blow of the alien's struck: on a foe, over the land or lying on it

const alien_pack = @import("../../art/form/alien/pack.zig");

/// the last `most` pictures of one of his sheets
pub fn Of(comptime sheet: alien_pack.Sheet, comptime most: u8) type {
    return struct {
        all: [most]Picture = @splat(.{}),
        next: u8 = 0,

        const Self = @This();
        pub const room: usize = most;
        pub const Fx = alien_pack.Tables.Of(sheet);

        pub const Picture = struct {
            /// null: none was here yet
            move: ?Fx.Move = null,
            level: u2 = 1,
            /// px on the ground, and over it
            at: [2]f32 = .{ 0, 0 },
            up: f32 = 0,
            flip: bool = false,
            /// it lies there, else it stands over the foe
            lies: bool = false,
            age: u16 = 0,

            pub fn frame(self: *const Picture) ?*const alien_pack.Tables.Frame {
                const move = self.move orelse return null;
                if (self.age >= Fx.ticks(move, self.level, .right)) return null;
                const strip = Fx.strip(move, self.level, .right);
                const at = alien_pack.Tables.frame_at(strip, self.age);
                return &alien_pack.Tables.frames[strip.first + at];
            }
        };

        pub fn show(self: *Self, picture: Picture) void {
            self.all[self.next] = picture;
            self.next = (self.next + 1) % most;
        }

        pub fn step(self: *Self) void {
            for (&self.all) |*picture| picture.age +|= 1;
        }
    };
}
