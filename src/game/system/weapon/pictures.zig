//! what plays once where a blow of the alien's struck: on a foe, over the land or lying on it

const alien_pack = @import("../../art/form/alien/pack.zig");
const form_pack = @import("form_pack");

/// px a tick, each tick
const faster = 0.12;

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
            facing: form_pack.Facing = .right,
            /// px on the ground, and over it
            at: [2]f32 = .{ 0, 0 },
            up: f32 = 0,
            /// px a tick it falls, faster each tick; it plays once it is down
            falls: ?f32 = null,
            flip: bool = false,
            /// it lies there, else it stands over the foe
            lies: bool = false,
            age: u16 = 0,

            pub fn frame(self: *const Picture) ?*const alien_pack.Tables.Frame {
                const move = self.move orelse return null;
                if (self.age >= Fx.ticks(move, self.level, self.facing)) return null;
                const strip = Fx.strip(move, self.level, self.facing);
                const at = alien_pack.Tables.frame_at(strip, self.age);
                return &alien_pack.Tables.frames[strip.first + at];
            }
        };

        pub fn show(self: *Self, picture: Picture) void {
            self.all[self.next] = picture;
            self.next = (self.next + 1) % most;
        }

        pub fn step(self: *Self) void {
            for (&self.all) |*picture| {
                if (picture.falls) |speed| if (picture.up > 0) {
                    picture.up = @max(0, picture.up - speed);
                    picture.falls = speed + faster;
                    continue;
                };
                picture.age +|= 1;
            }
        }
    };
}
