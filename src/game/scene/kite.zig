//! the kite's reel as a sprite: crawling, winding, hauled with the kite tangled on it, stalled

const art = @import("../art.zig");
const Game = @import("../Game.zig");
const common = @import("frames.zig");
const tile_px = art.tile_px;

const kite_art = art.kite;

pub const wind_ticks = 6;

pub const on_feet = common.feet_cells(
    &.{},
    &.{ kite_art.crawl, kite_art.wind, kite_art.haul, kite_art.stall },
);

pub fn sprite(game: *const Game, i: usize) art.Sprite {
    const robots = &game.robots;
    const dir = common.facing(robots.face[i]);
    const tick = game.tick;
    const anim: art.Strip, const frame: u32 = switch (robots.state[i]) {
        .windup, .lunge, .recover => .{ kite_art.wind.get(dir), tick / wind_ticks },
        .open, .stagger => if (robots.reels[i].hold == .tangled)
            .{ kite_art.haul.get(dir), 0 }
        else
            .{ kite_art.stall.get(dir), 0 },
        .down => .{ kite_art.stall.get(dir), 0 },
        else => .{ kite_art.crawl.get(dir), tick / common.walk_ticks },
    };
    const pos = robots.pos[i];
    const x = pos[0] + robots.row(i).size / 2 - kite_art.w * tile_px / 2;
    const cell = art.strip_cell(anim, frame);
    return art.feet_up(art.sprite(x, pos[1], cell, kite_art.w, 2), kite_art.feet_up);
}
