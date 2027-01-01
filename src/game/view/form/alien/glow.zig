//! the light of the alien's own: Red Arms' fires, the Lure's lamps and beast, the Colony's beads

const Game = @import("../../../Game.zig");
const blink = @import("../../blink.zig");
const player_form_alien_change = @import("../../../player/form/alien/change.zig");
const view_form_alien_change = @import("change.zig");
const view_form_alien_lure = @import("lure.zig");
const Lure = @import("../../../system/weapon/Lure.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const daylight = @import("engine:daylight.zig");

const of_fire = 0xffa040;
/// the Lure's lamps out in the land by level, and as they hang on his crest
const of_lamps = [_]u32{ 0x86b4ff, 0xffcf70, 0xffe08a };
const of_crest = 0x7a9cff;

pub fn lights(game: *const Game, stands: [2]f32, sun: [3]f32, out: []layout.Light) usize {
    const arms = &game.runs.redarms;
    if (daylight.by_night(of_fire, sun) == 0) return 0;
    var lit: Lit = .{ .out = out, .color = of_fire, .sun = sun };
    if (view_form_alien_change.light(game, sun)) |seam| if (out.len > 0) {
        out[0] = seam;
        lit.n = 1;
    };
    const player = &game.player;
    const there = player.drawn_id() == .alien and !player_form_alien_change.hidden(player);
    const seen = there and !blink.off(game);
    if (game.runs.colony.awake) of_line(&lit, game, stands, seen);
    if (game.runs.lure.awake) of_lure(&lit, game, stands, seen);
    if (!arms.awake) return lit.n;
    lit.color = of_fire;
    if (seen) carried(&lit, game, stands);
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

// the flame of the imp's bead, and what waits in the grass: he finds it by night
fn of_line(lit: *Lit, game: *const Game, stands: [2]f32, seen: bool) void {
    const colony = &game.runs.colony;
    for (&colony.pictures.all) |*picture| {
        const move = picture.move orelse continue;
        const great = move == .fire_big;
        if (!great and move != .fire or picture.frame() == null) continue;
        lit.add(picture.at, if (great) 64 else 40, picture.up);
    }
    const fire = lit.color;
    lit.color = pale;
    if (seen and game.player.alien.held.set == .colony) {
        lit.add(.{ stands[0], stands[1] + before_him }, pale_skin, 12);
        for (&colony.trades) |*trade| if (trade.live and !trade.waits()) {
            const spot = trade.spot(stands);
            lit.add(spot.at, pale_bead + spot.size, @max(4, spot.up));
        };
    }
    for (&colony.parts.all) |*part| if (part.live) lit.add(fixed.to_float(part.at), 15, 4);
    lit.color = fire;
}
const pale = 0x9cc8ff;
/// px his white skin shines round him, and a bead at its trade past its edge
const pale_skin = 24.0;
const pale_bead = 12.0;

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

fn of_lure(lit: *Lit, game: *const Game, stands: [2]f32, seen: bool) void {
    const lure = &game.runs.lure;
    const level: usize = @max(1, game.player.alien.held.levels.get(.lure));
    lit.color = of_lamps[level - 1];
    const great = &lure.sun;
    if (great.part != .none) {
        const grown = if (great.part == .grows) @min(1, px(great.ticks) / grows_for) else 1;
        lit.add(great.at, grown * sun_wide[great.level - 1], @max(6, great.up));
    }
    const beast = &lure.beast;
    if (beast.live) lit.add(beast.at, beast_wide * Lure.Beast.half(beast.kind, beast.level), 4);
    for (&lure.lamps.all) |*lamp| if (lamp.lures() or lamp.flies()) {
        const opens: f32 = if (lamp.strikes()) 6 else 0;
        lit.add(lamp.at, lamp_wide[level - 1] + opens, lamp.up);
    };
    for (&lure.pictures.all) |*picture| if (picture.move == .flare) {
        if (picture.frame() == null) continue;
        lit.add(picture.at, flare_wide * (1 - px(picture.age) / flare_glows), 8);
    };
    if (!seen or game.player.alien.held.set != .lure) return;
    lit.color = of_crest;
    // before him, so that his face and chest take it
    const front = [2]f32{ stands[0], stands[1] + before_him };
    lit.add(front, skin_wide + 8 * lure.coat, 14);
    const own = lure.lamps.all[0..level];
    for (own, 0..) |*lamp, j| if (!lamp.is_out()) {
        const hangs = view_form_alien_lure.crest(game, j) orelse continue;
        lit.add(.{ stands[0] + hangs[0], stands[1] }, crest_wide, @max(4, -hangs[1]));
    };
}
const before_him = 6;
/// his skin glimmers as a deep fish's: with every lamp away he is still seen
const skin_wide = 23.0;
const grows_for = 30.0;
const sun_wide = [_]f32{ 42, 52, 64 };
const beast_wide = 1.7;
const lamp_wide = [_]f32{ 26, 30, 32 };
const flare_wide = 62.0;
const flare_glows = 24.0;
const crest_wide = 20.0;

const Lit = struct {
    out: []layout.Light,
    color: u32,
    sun: [3]f32,
    n: usize = 0,

    fn add(lit: *Lit, at: [2]f32, radius: f32, height: f32) void {
        if (lit.n == lit.out.len or radius < least_radius) return;
        lit.out[lit.n] = .{
            .x = at[0],
            .y = at[1],
            .radius = radius,
            .color = daylight.by_night(lit.color, lit.sun),
            .height = height,
        };
        lit.n += 1;
    }
};
const least_radius = 6;

fn px(whole: anytype) f32 {
    return @floatFromInt(whole);
}
