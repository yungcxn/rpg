//! the turf the cowboy's wheel throws behind him

const Game = @import("../../../../Game.zig");
const cell = @import("engine:sheet/cell.zig");
const stored = @import("../../../../art/base/stored.zig");
const alien_pack = @import("../../../../art/form/alien/pack.zig");
const Shard = @import("../../../../system/weapon/Shard.zig");
const bare_ground = @import("../../pirate/bare_ground.zig");
const view_form_alien_shard = @import("../shard.zig");

const Tables = alien_pack.Tables;
const Fx = Shard.Pictures2.Fx;
pub const max_sprites = 2 * Shard.Cowboy.most_clods;

pub fn add(drawing: *view_form_alien_shard.Drawing, game: *const Game) void {
    for (&game.runs.shard.heavies.cowboy.clods) |*clod| {
        if (!clod.live) continue;
        const strip = Fx.strip(.clod, game.player.gain + 1, .right);
        const big: usize = if (clod.seed % 3 == 0) 4 else 0;
        const frame = &Tables.frames[strip.first + big + (clod.age / 3 + clod.seed) % 4];
        for (Tables.pieces(frame)) |piece| {
            const bare = bare_ground.is_bare(.{ clod.at[0], clod.at[1] });
            const own = if (bare) piece.on_bare_ground() else piece;
            const at = view_form_alien_shard.whole(.{ clod.at[0], clod.at[1] - clod.up });
            const drawn = stored.standing(at, @intCast(own.body), own.foot, clod.goes[0] < 0);
            drawing.sorted.add_keyed(cell.of_earth(drawn), clod.at[1]);
        }
    }
}
