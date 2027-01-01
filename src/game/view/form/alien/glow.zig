//! the light of the alien's fires: the one he holds, his ring's, those that fly, run and burst

const Game = @import("../../../Game.zig");
const blink = @import("../../blink.zig");
const player_form_alien_change = @import("../../../player/form/alien/change.zig");
const view_form_alien_change = @import("change.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const daylight = @import("engine:daylight.zig");

const color = 0xffa040;

pub fn lights(game: *const Game, stands: [2]f32, sun: [3]f32, out: []layout.Light) usize {
    const arms = &game.runs.redarms;
    const shone = daylight.by_night(color, sun);
    if (shone == 0) return 0;
    var lit: Lit = .{ .out = out, .color = shone };
    if (view_form_alien_change.light(game, sun)) |seam| if (out.len > 0) {
        out[0] = seam;
        lit.n = 1;
    };
    if (!arms.awake) return lit.n;
    const player = &game.player;
    const seen = player.drawn_id() == .alien and !player_form_alien_change.hidden(player);
    if (seen and !blink.off(game)) carried(&lit, game, stands);
    for (&arms.flights) |*flight| if (flight.live) {
        lit.add(flight.at, 18 + 6 * px(flight.size), flight.up);
    };
    if (arms.wave) |*wave| {
        const gone = @min(1, px(wave.age) / burst_glows);
        lit.add(fixed.to_float(wave.at), burst_wide * (1 - gone * gone), 6);
    }
    // each third is enough: they stand close
    for (0..arms.fires.flames.len / 3) |n| {
        const flame = &arms.fires.flames[3 * n];
        lit.add(flame.at, 1.6 * flame.height(), flame.height() / 2);
    }
    for (&arms.fires.pictures) |*picture| {
        if (!picture.bursts() or picture.age >= blast_glows) continue;
        lit.add(picture.at, blast_wide * (1 - px(picture.age) / blast_glows), 6);
    }
    return lit.n;
}
const burst_glows = 44.0;
const burst_wide = 78.0;
const blast_glows = 16.0;
const blast_wide = 42.0;

fn carried(lit: *Lit, game: *const Game, stands: [2]f32) void {
    const arms = &game.runs.redarms;
    const rig = &arms.rig;
    if (!rig.known()) return;
    const side: f32 = if (rig.flip) -1 else 1;
    if (rig.fire.lit) {
        const x: f32 = @floatCast(rig.fire.at[0]);
        const up: f32 = @floatCast(@max(2, -rig.fire.at[1]));
        lit.add(.{ stands[0] + side * x, stands[1] }, 22 + 8 * px(game.player.alien.coal.size), up);
    }
    if (arms.fed.lit) lit.add(stands, 26 + 1.4 * arms.fed.height, 30);
    if (arms.posts.height < 1) return;
    for (rig.legs[0..rig.legs_shown]) |*leg| {
        const x: f32 = @floatCast(leg.now.foot[0]);
        const y: f32 = @floatCast(leg.now.foot[1]);
        lit.add(.{ stands[0] + side * x, stands[1] + y }, 1.7 * arms.posts.height, 5);
    }
}

const Lit = struct {
    out: []layout.Light,
    color: u32,
    n: usize = 0,

    fn add(lit: *Lit, at: [2]f32, radius: f32, height: f32) void {
        if (lit.n == lit.out.len or radius < least_radius) return;
        lit.out[lit.n] = .{
            .x = at[0],
            .y = at[1],
            .radius = radius,
            .color = lit.color,
            .height = height,
        };
        lit.n += 1;
    }
};
const least_radius = 6;

fn px(whole: anytype) f32 {
    return @floatFromInt(whole);
}
