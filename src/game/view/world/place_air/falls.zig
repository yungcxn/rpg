//! what hangs over a fall's foot: veils of damp that stand up off it, dew on the bank

const Sorted = @import("engine:Sorted.zig");
const land_pack = @import("../../../art/land/pack.zig");
const cells = @import("../../../art/land/drawn.zig").air_water;
const Game = @import("../../../Game.zig");
const game_overworld = @import("../../../overworld.zig");
const place_falls = @import("../../../world/ambience/place/falls.zig");
const Drops = @import("../../../overworld/Fall/Drops.zig");
const Scatter = @import("Scatter.zig");

const Piece = land_pack.Piece;
const roll = Scatter.roll;
const share = Scatter.share;

/// ages a veil goes through; at the last nothing is left to draw
const veil_ages = 16;
const veil_frames = veil_ages - 1;
const veils = [2][veil_frames]Piece{
    .{
        cells.mist000, cells.mist001, cells.mist002, cells.mist003, cells.mist004,
        cells.mist005, cells.mist006, cells.mist007, cells.mist008, cells.mist009,
        cells.mist010, cells.mist011, cells.mist012, cells.mist013, cells.mist014,
    },
    .{
        cells.mist100, cells.mist101, cells.mist102, cells.mist103, cells.mist104,
        cells.mist105, cells.mist106, cells.mist107, cells.mist108, cells.mist109,
        cells.mist110, cells.mist111, cells.mist112, cells.mist113, cells.mist114,
    },
};
const veil_root = [2]f32{ 40, 60 };
const veil_round = 470;
const dew_beads = 5;
const dew_from = 0.6;

/// a veil a curtain
pub const max_sprites = game_overworld.built.sprays.len;
pub const max_ground = place_falls.all.len * dew_beads;

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (place_falls.all) |fall| {
        if (fall.right + 80 < cam[0] or fall.left - 80 > cam[0] + view[0]) continue;
        if (fall.foot + 130 < cam[1] or fall.rim - 60 > cam[1] + view[1]) continue;
        damp(.of(sorted, game, cam, view), fall);
    }
}

// the curtains of a fall: the foam's runs at its foot, the bare rock between them is none
const Curtains = struct {
    fall: place_falls.Fall,
    i: usize = 0,

    fn next(self: *Curtains) ?Drops {
        const sprays = game_overworld.built.sprays;
        while (self.i < sprays.len) {
            const one = sprays[self.i];
            self.i += 1;
            const middle: f32 = @floatFromInt(@divTrunc(one.left + one.right, 2));
            if (@abs(@as(f32, @floatFromInt(one.foot)) - self.fall.foot) > 8) continue;
            if (middle > self.fall.left - 16 and middle < self.fall.right + 16) return one;
        }
        return null;
    }
};

// the damp stands up off the foam at a curtain's left side, one tall thin veil: it climbs the
// rock, leans out with the wind, thins from its head down and never leaves its place. what it
// carried lies as dew on the bank
fn damp(scatter: Scatter, fall: place_falls.Fall) void {
    var curtains: Curtains = .{ .fall = fall };
    var which: u32 = 0;
    while (curtains.next()) |curtain| : (which += 1) {
        const own = roll(curtain.left, curtain.foot, 61);
        const clock = scatter.tick + own % veil_round;
        const bits = roll(curtain.left, @bitCast(own), clock / veil_round *% 3 + 62);
        const age: f32 = @floatFromInt(clock % veil_round);
        const life = 270 + 80 * share(bits, 0);
        const t = age / life;
        const left: f32 = @floatFromInt(curtain.left);
        const frame: usize = @intFromFloat(t * veil_ages);
        if (frame < veil_frames) {
            const x = left - 2 + 6 * share(bits, 8);
            const shape = bits >> 16 & 1;
            scatter.draw(
                veils[shape][frame],
                x - veil_root[0],
                fall.foot - veil_root[1],
                fall.foot + 1,
            );
        }
        if (which != 0 or t < dew_from) continue;
        const since: u32 = @intFromFloat(age - dew_from * life);
        for (0..dew_beads) |bead| {
            const at = on_bank(fall, bits, @intCast(bead)) orelse continue;
            const glint = 14 + 19 * @as(u32, @intCast(bead));
            if (since < 5 * bead or since > 70 + 9 * bead) continue;
            const shines = since >= glint and since < glint + 16;
            scatter.draw(if (shines) cells.dew1 else cells.dew0, at[0], at[1], null);
        }
    }
}

// where a bead of dew lies: on the grass left of the pool
fn on_bank(fall: place_falls.Fall, bits: u32, bead: i32) ?[2]f32 {
    for (0..6) |try_again| {
        const one = roll(@bitCast(bits), bead, 63 + @as(u32, @intCast(try_again)));
        const x = fall.left - 28 - 70 * share(one, 0);
        const y = fall.foot + 4 + 60 * share(one, 8);
        if (is_bank(x + 7, y + 13)) return .{ x, y };
    }
    return null;
}

/// ground that is neither water nor rock
fn is_bank(x: f32, y: f32) bool {
    const tile = game_overworld.tile_index(.{ @floor(x), @floor(y) });
    const grids = game_overworld.grids;
    return !grids.water.isSet(tile) and !grids.solid.isSet(tile);
}
