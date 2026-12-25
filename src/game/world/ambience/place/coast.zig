//! the coast's sounds: what the wind runs over, the sand or the sea at the wall, and the tower

const Rng = @import("engine:Rng.zig");
const layout = @import("engine:shader/layout.zig");
const wind = @import("engine:shader/wind.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Heard = @import("../Heard.zig");
const Where = @import("../Where.zig");

/// tiles: the beach, the wall and the lawn over it round the lighthouse
const box = [4]f32{ 480, 815, 720, 950 };
const tile: f32 = layout.tile_px;

/// where the lighthouse stands, px
const tower = [2]f32{ 588 * tile, 831 * tile };
const tower_heard = 16 * tile;

pub fn is_here(at: [2]f32) bool {
    return at[0] >= box[0] * tile and at[0] < box[2] * tile and
        at[1] >= box[1] * tile and at[1] < box[3] * tile;
}

const Salt = enum(u32) { sand = 702, tower = 703, take = 707 };

fn is_night(hour: f32) bool {
    return hour >= 20.5 or hour < 5;
}

const sand_from = 0.42;
const tower_from = 0.5;
const moon_wall = 175;

/// high enough for the wall: the sea stands at its foot, in steps of layout.Floor
fn at_wall(where: Where) bool {
    return where.sea > moon_wall;
}

// at night the land is still: the same gust or wave needs less
fn night_hush(where: Where) f32 {
    return if (is_night(where.hour)) 0.72 else 1;
}

pub fn sounds(out: *Heard, where: Where, _: f32) void {
    if (!is_here(where.at)) return;
    const tick = where.tick;
    const gusts = where.weather.gusts();
    const now = -wind.blow(tick, where.at[0], where.at[1], gusts);
    const before = -wind.blow(tick -| wind.wind_ticks, where.at[0], where.at[1], gusts);
    const rises = tick % wind.wind_ticks == 0 and now > before;
    const take = Rng.hash(tick, @backingInt(Salt.take));
    const pan = Heard.scatter(take >> 8);
    const loud = Mixer.gain_of((0.375 + 0.44 * @min(now, 1)) * night_hush(where));
    const fresh = rises and before < sand_from and now >= sand_from;
    if (fresh or Rng.poisson(tick, @backingInt(Salt.sand), 6)) {
        if (at_wall(where)) {
            out.add(if (take & 1 == 0) .air_coast_chop else .air_coast_chop_b, loud, pan);
        } else out.add(if (take & 1 == 0) .air_coast_sand else .air_coast_sand_b, loud, pan);
    }
    const off = [2]f32{ tower[0] - where.at[0], tower[1] - where.at[1] };
    if (Heard.within(off, tower_heard)) |offset| {
        const gust = rises and before < tower_from and now >= tower_from;
        if (gust or Rng.poisson(tick, @backingInt(Salt.tower), 2.5)) {
            out.add_at(.air_coast_tower, offset, tower_heard);
        }
    }
}
