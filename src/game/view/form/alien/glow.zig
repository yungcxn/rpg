//! the light of the alien's own: fires, lamps, beads, what runs in the nerve

const std = @import("std");
const Game = @import("../../../Game.zig");
const shard_heavies = @import("shard/heavies.zig");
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
    add_stone(&lit, game);
    add_shard(&lit, game, stands);
    const player = &game.player;
    const there = player.drawn_id() == .alien and !player_form_alien_change.hidden(player);
    const seen = there and !blink.off(game);
    if (game.runs.colony.awake) of_line(&lit, game, stands, seen);
    if (game.runs.lure.awake) of_lure(&lit, game, stands, seen);
    if (game.runs.nerve.awake) of_nerve(&lit, game, stands, seen);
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

// the metal in the Shard's hand is cold light, brighter as it strikes, learns, rolls
fn add_shard(lit: *Lit, game: *const Game, stands: [2]f32) void {
    const player = &game.player;
    if (player.form != .alien or player.alien.held.set != .shard) return;
    if (player_form_alien_change.hidden(player) or blink.off(game)) return;
    const run = &game.runs.shard;
    lit.color = of_metal;
    const strikes = run.out != null or run.ball.live or run.teacher != null;
    const wide: f32 = if (strikes) 30 else 20;
    const way = player.dir.way();
    const out: f32 = if (run.ball.live) 0 else 20;
    const hand = [2]f32{ stands[0] + out * toward(way[0]), stands[1] + out * toward(way[1]) };
    lit.add(hand, wide + 3 * px(player.gain), 14);
    if (run.hound.phase != .none) lit.add(run.hound.at, 18, 8);
    const blow = &run.tail_blow;
    if (blow.is_there()) {
        const x = if (blow.dir == .left) -blow.to[0] else blow.to[0];
        lit.add(.{ stands[0] + x, stands[1] + blow.foot }, 28, 12);
    }
    inline for (comptime std.meta.declarations(shard_heavies)) |name| {
        const own = @field(shard_heavies, name);
        if (comptime @hasDecl(own, "lights")) own.lights(lit, game);
    }
}
const of_metal = 0x9fe0d8;

fn toward(way: i32) f32 {
    return @floatFromInt(way);
}

// the seam of Plumb's second stone is cold light, the third's shells hold violet
fn add_stone(lit: *Lit, game: *const Game) void {
    const plumb = &game.runs.plumb;
    const player = &game.player;
    if (!plumb.stone.known or player.form != .alien or player.gain == 0) return;
    if (player_form_alien_change.hidden(player) or blink.off(game)) return;
    const down = plumb.down(player);
    const opens: f32 = @floatCast(plumb.stone.now.gap);
    const fire = lit.color;
    lit.color = if (player.gain == 1) 0xa0c8ff else 0xd880e0;
    lit.add(down.at, 20 + 1.6 * opens + px(plumb.shines), down.up);
    lit.color = fire;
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

// by night he is a few nerves in the dark: each light and lump shows the land it runs over
fn of_nerve(lit: *Lit, game: *const Game, stands: [2]f32, seen: bool) void {
    const nerve = &game.runs.nerve;
    const chain = &nerve.chain;
    const fire = lit.color;
    defer lit.color = fire;
    lit.color = of_pulse;
    for (&nerve.tongues.all) |*tongue| if (tongue.live()) {
        const gone = px(tongue.age) / px(tongue.flame.life);
        const size: f32 = @floatCast(tongue.flame.size);
        const wide = tongue_wide * size * (1 - gone * gone);
        const middle = [2]f32{
            (tongue.at[0] + tongue.far[0]) / 2, (tongue.at[1] + tongue.far[1]) / 2,
        };
        lit.add(middle, wide, 8);
    };
    if (!seen or !nerve.his) return;
    lit.add(.{ stands[0], stands[1] + before_him }, nerve_skin, 14);
    for (nerve.feed.lumps[0..nerve.feed.n]) |*lump| {
        lit.along(chain.spot(lump.at), lump_lights - 5 * px(lump.passed));
    }
    for (&nerve.pulses) |*pulse| if (pulse.live) {
        const size: f32 = @floatCast(pulse.light.size);
        lit.along(chain.spot(pulse.light.at), pulse_lights * size);
    };
    for (chain.links[0..chain.n]) |*link| {
        lit.along(link.neck, hangs_lit + 5 * @min(4, link.fill));
        if (link.rope.sings > 0) lit.along(link.rope.p[link.rope.n / 2], sings_lit);
    }
    const tail = &chain.tail;
    lit.along(tail.p[tail.n - 1], hangs_lit);
}
// a warm light would turn the lawn it falls on orange
const of_pulse = 0xe8a8ff;
const nerve_skin = 24.0;
const tongue_wide = 56.0;
const pulse_lights = 30.0;
const lump_lights = 40.0;
const hangs_lit = 16.0;
const sings_lit = 20.0;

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

pub const Lit = struct {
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

    // a place on the nerve: its light falls on the ground it hangs over
    fn along(lit: *Lit, at: [3]f64, radius: f32) void {
        const ground = [2]f32{ @floatCast(at[0]), @floatCast(at[1]) };
        lit.add(ground, radius, @max(4, @as(f32, @floatCast(at[2]))));
    }
};
const least_radius = 6;

fn px(whole: anytype) f32 {
    return @floatFromInt(whole);
}
