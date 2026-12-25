//! pictures that run once where they were made: a cut on a body, torn ground

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const wolf_pack = @import("../../art/form/wolf/pack.zig");
const fight_form_wolf = @import("../../fight/form/wolf.zig");
const game_overworld = @import("../../overworld.zig");
const Scene = @import("../Scene.zig");

/// the side a picture is drawn for the way `dir`, left is right mirrored
pub fn facing_of(dir: SheetStrip.Dir) wolf_pack.Facing {
    return switch (dir) {
        .down => .down,
        .up => .up,
        .left, .right => .right,
    };
}

// whose mark it is, null: a change of weapon has two, each mark says its level itself
fn set_of(sheet: wolf_pack.Sheet) ?fight_form_wolf.Set {
    return switch (sheet) {
        .clawfx => .claws,
        .nightfx => .night,
        .jawfx => .jaw,
        .treefx => .tree,
        .bonefx => .bone,
        .howlfx => .howl,
        .ringfx => .ring,
        .swapfx => null,
        .base, .claws, .night, .jaw, .tree, .stand, .bone, .grave => unreachable,
        .howl, .ring, .hound, .swap, .morph, .morphfx => unreachable,
    };
}

/// the last `most` of them, out of one of the werewolf's sheets
pub fn Of(comptime sheet: wolf_pack.Sheet, comptime most: usize) type {
    const Fx = wolf_pack.Of(sheet);
    return struct {
        all: [most]Mark = @splat(.{}),
        next: u8 = 0,

        const Self = @This();

        pub const Mark = struct {
            strip: Fx.Move = @fromBackingInt(@as(@typeInfo(Fx.Move).@"enum".tag_type, 0)),
            level: u2 = 1,
            facing: wolf_pack.Facing = .right,
            flip: bool = false,
            at: @Vector(2, i32) = .{ 0, 0 },
            /// px over the ground, null: it lies flat on it
            up: ?i32 = null,
            /// grass grows there: its torn blades lie about
            grass: bool = false,
            age: u16 = std.math.maxInt(u16),

            /// null: it is over
            pub fn frame(self: *const Mark) ?*const wolf_pack.Frame {
                if (self.age >= Fx.ticks(self.strip, self.level, self.facing)) return null;
                const strip = Fx.strip(self.strip, self.level, self.facing);
                return &wolf_pack.frames[strip.first + wolf_pack.frame_at(strip, self.age)];
            }
        };

        pub fn step(self: *Self) void {
            for (&self.all) |*mark| mark.age +|= 1;
        }

        pub fn leave(self: *Self, scene: Scene, mark: Mark) void {
            const spot = fixed.px(mark.at);
            // water closes over it
            if (mark.up == null and scene.wetness.is_water(spot)) return;
            const slot = &self.all[self.next];
            slot.* = mark;
            // his weapon may have changed since the blow, or he is a man again
            if (comptime set_of(sheet)) |set| {
                slot.level = fight_form_wolf.level_of(scene.player.beast.held.levels, set);
            }
            slot.age = 0;
            const tile = game_overworld.tile_index(spot);
            slot.grass = game_overworld.grids.surface[tile] == .grass;
            self.next = @intCast((self.next + 1) % most);
        }

        /// on the ground, drawn for the way `dir`
        pub fn lie(
            self: *Self,
            scene: Scene,
            strip: Fx.Move,
            at: @Vector(2, i32),
            dir: SheetStrip.Dir,
        ) void {
            self.leave(scene, .{
                .strip = strip,
                .at = at,
                .facing = facing_of(dir),
                .flip = dir == .left,
            });
        }

        /// on the body of mob i
        pub fn gash(self: *Self, scene: Scene, i: usize, strip: Fx.Move, flip: bool) void {
            const middle = scene.mobs.middle(i);
            const foot = scene.mobs.foot_y(i);
            self.leave(scene, .{
                .strip = strip,
                .flip = flip,
                .at = .{ middle[0], foot },
                .up = @divTrunc(foot - middle[1], fixed.one),
            });
        }
    };
}
