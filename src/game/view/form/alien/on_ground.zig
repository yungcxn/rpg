//! what lies under the alien: burnt turf, the grass bent away from him, his feet's shadows

const AlienRig = @import("../../../art/form/alien/Rig.zig");
const Fires = @import("../../../system/weapon/RedArms/Fires.zig");
const Sorted = @import("engine:Sorted.zig");
const Layer = @import("../../fight/Layer.zig");
const bare_ground = @import("../pirate/bare_ground.zig");
const cell = @import("engine:sheet/cell.zig");
const stored = @import("../../../art/base/stored.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const game_overworld = @import("../../../overworld.zig");

const Fire = Fires.Fx;
pub const max_ground = Fires.most_burns + 2;
/// three rows a foot
pub const max_sprites = 3 * AlienRig.most;

pub fn add_burns(sorted: *Sorted, fires: *const Fires) void {
    for (&fires.burns) |*burn| {
        const at = burn.frame() orelse continue;
        lay(sorted, burn.move(), at, burn.at);
    }
}

/// at the third level the grass lies down away from him
pub fn add_grass(sorted: *Sorted, feet: [2]f32, clock: u32) void {
    const tile = game_overworld.tile_index(.{ @intFromFloat(feet[0]), @intFromFloat(feet[1]) });
    if (game_overworld.grids.surface[tile] != .grass) return;
    const count = Fire.strip(.grass, alien_pack.levels, .right).count;
    lay(sorted, .grass, turned(clock / frames_a_sway, count), feet);
}
const frames_a_sway = 6;

/// `clock` round and round through `count`: floats, no runtime integer divide
pub fn turned(clock: u32, count: usize) usize {
    const ticks: f64 = @floatFromInt(clock);
    const round: f64 = @floatFromInt(count);
    return @intFromFloat(ticks - @floor(ticks / round) * round);
}

fn lay(sorted: *Sorted, move: Fire.Move, frame: usize, at: [2]f32) void {
    const strip = Fire.strip(move, alien_pack.levels, .right);
    const drawn = &alien_pack.Tables.frames[strip.first + frame];
    for (alien_pack.Tables.pieces(drawn)) |piece| {
        const lying = stored.standing(at, @intCast(piece.body), piece.foot, false);
        sorted.add_ground(cell.flat(lying));
    }
}

/// `ends` his feet on the ground, px from where he stands
pub fn add_shadows(layer: *Layer, feet: [2]f32, ends: []const [2]f64) void {
    for (ends) |end| {
        // his own shadow is there already
        if (@abs(end[0]) <= his_own) continue;
        const at = [2]f64{ feet[0] + end[0], feet[1] + end[1] };
        const pen = bare_ground.on(layer.lit_pen(), at);
        for ([_]struct { f64, i32 }{ .{ -1, 2 }, .{ 0, 4 }, .{ 1, 2 } }) |row| {
            var x = -row[1];
            while (x <= row[1]) : (x += 1) {
                pen.put(at[0] + @as(f64, @floatFromInt(x)), at[1] + row[0], .green);
            }
        }
    }
}
const his_own = 6;
