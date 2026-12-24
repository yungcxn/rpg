//! the vampire's Batcall as its mockups drew it: the bats on their ways, the charge, the bites

const std = @import("std");
const palette = @import("palette");
const Game = @import("../../../Game.zig");
const Bats = @import("../../../system/weapon/Bats.zig");
const Bites = @import("../../../system/weapon/Bats/Bites.zig");
const Cloud = @import("../../../system/weapon/Bats/Cloud.zig");
const Flick = @import("../../../system/weapon/Bats/Flick.zig");
const Rush = @import("../../../system/weapon/Bats/Rush.zig");
const Ward = @import("../../../system/weapon/Bats/Ward.zig");
const game_overworld = @import("../../../overworld.zig");
const base_sheet = @import("../../../art/base/sheet.zig");
const swarm = @import("../../../art/form/vampire/swarm.zig");
const vampire_ink = @import("../../../art/form/vampire/ink.zig");
const trig = @import("engine:trig.zig");
const player_look = @import("../../../player/look.zig");
const lighting = @import("../../../world/lighting.zig");
const Layer = @import("../../fight/Layer.zig");
const Stage = @import("Stage.zig");
const eyes = @import("eyes.zig");
const fixed = @import("engine:fixed.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const draw = @import("engine:draw.zig");

const float = vampire_ink.float;
const tick_frames = Bats.tick_frames;

// the most sprites a frame: the rush's thirty bats, its ribbon, scar and the bodies it tore; the
// bites on a crowd stop at it
pub const max_sprites = 2150;
const bite_most = 60;

// a fx on him sorts just before or behind his body, one on a mob over the mob it is on
const near: f32 = 0.5;
const over_mob: f32 = 12;
const on_ground: f32 = 10;
// the drawn soles lie this far under the feet box's middle
const sole = 2;
// the mockups' feet to his chest, where the drops come home
const chest_ahead = 2;
const chest_up = 13;
// a bat breaks in over the top this many px of the view's sides
const edge_band = 100;
const edge_w: f64 = @floatFromInt(draw.base_view[0]);
const edge_h: f64 = @floatFromInt(draw.base_view[1]);

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const bats = &game.runs.bats;
    if (!bats.busy()) return;
    const seen: Seen = .of(sorted, layer, game, body, feet_key);
    const full = sorted.n + max_sprites - bite_most;
    seen.under(bats);
    seen.around(bats);
    seen.cloud(&bats.cloud);
    seen.rush(&bats.rush, &bats.ward);
    for (&bats.flick.bats) |*bat| seen.flicked(bat);
    for (&bats.ward.bats) |*bat| if (bat.phase == .strike) seen.darting(bat);
    for (&bats.ward.ends) |*end| if (end.live) seen.spent(end);
    for (&bats.bites.fells) |*fell| if (fell.live) seen.fell(fell);
    for (&bats.bites.nips) |*nip| if (nip.live and sorted.n < full) seen.nip(nip);
}

/// mob i's sprite off its feet while a throw has it in the air
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    const px = game.runs.bats.bites.toss_lift(i, game.tick);
    if (px == 0) return;
    var size: layout.Size = @bitCast(sprite.size);
    size.feet_up -|= @intFromFloat(px);
    sprite.size = @bitCast(size);
    sprite.y -= px;
}

// a pen that keeps only a share of what is drawn (a bat fading out)
const Thin = struct {
    pen: Layer.Pen,
    share: f64,

    pub fn put(thin: Thin, x: f64, y: f64, color: palette.Color) void {
        if (thin.pen.kept(x, y, thin.share)) thin.pen.put(x, y, color);
    }

    pub fn kept(thin: Thin, x: f64, y: f64, share: f64) bool {
        return thin.pen.kept(x, y, share);
    }
};

const Seen = struct {
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    key: f32,
    cam: [2]f32,
    // his soles on the px he is drawn at, blended as the body is
    feet: [2]f64,
    frame: usize,
    // the mockups' clock, a half a tick
    t: f64,
    // one size for all his bats: the set's level
    size: swarm.Size,
    // how far the day has gone into the night, 0 to 1
    night: f64,

    fn of(
        sorted: *Sorted,
        layer: *Layer,
        game: *const Game,
        body: layout.Sprite,
        feet_key: f32,
    ) Seen {
        const player = &game.player;
        const still = player_look.drawn(player, player_look.sprite(player));
        const feet = fixed.px_float(player.feet_middle());
        return .{
            .sorted = sorted,
            .layer = layer,
            .game = game,
            .body = body,
            .key = feet_key,
            .cam = .{ @floatFromInt(layer.corner[0]), @floatFromInt(layer.corner[1]) },
            .feet = .{ feet[0] + body.x - still.x, feet[1] + body.y - still.y + sole },
            .frame = game.tick / tick_frames,
            .t = Bats.frames_of(game.tick),
            .size = .of(@as(usize, game.skilltree.blade_gain(.bats)) + 1),
            .night = lighting.night_share(game.hour()),
        };
    }

    fn pen(seen: Seen) Layer.Pen {
        return seen.layer.pen();
    }

    // what was drawn since the last goes out at `key`
    fn put(seen: Seen, key: f32) void {
        seen.layer.put(seen.sorted, key);
        seen.layer.begin(seen.cam);
    }

    fn since(seen: Seen, tick: u32) u32 {
        return seen.game.tick -% tick;
    }

    // over the mobs near `ground`, behind him while the move reaches away up the screen
    fn key_at(seen: Seen, ground: f64, dir: @FieldType(Stage, "dir")) f32 {
        const key = @as(f32, @floatCast(ground)) + sole + over_mob;
        return if (dir == .up) @min(key, seen.key - near) else key;
    }

    fn chest(seen: Seen) [2]f64 {
        const ahead = seen.game.player.dir.ahead()[0] * chest_ahead;
        return .{ seen.feet[0] + ahead, seen.feet[1] - chest_up };
    }

    fn stream(seen: Seen, b: usize, salt: usize) [2]f64 {
        const from = swarm.stream_point(b, salt, edge_w, edge_band);
        return .{ seen.cam[0] + from[0], seen.cam[1] + from[1] };
    }

    // the night torn where a bat breaks in, on the screen's last px
    fn tear(seen: Seen, from: [2]f64, age: usize, seed: usize) void {
        const x = std.math.clamp(from[0], seen.cam[0] + 1, seen.cam[0] + edge_w - 2);
        const y = std.math.clamp(from[1], seen.cam[1] + 1, seen.cam[1] + edge_h - 2);
        swarm.edge_tear(seen.pen(), x, y, age, seed);
    }

    fn fly(seen: Seen, ink: anytype, at: [2]f64, seed: usize, ground: f64) void {
        seen.fly_on(ink, at, seed, ground, null);
    }

    // `spent`: ticks since it can bite nobody any more, null while it can
    fn fly_on(
        seen: Seen,
        ink: anytype,
        at: [2]f64,
        seed: usize,
        ground: f64,
        spent_ticks: ?u32,
    ) void {
        swarm.flyer(ink, at[0], at[1], seen.frame, seed, ground, .{
            .size = seen.size,
            .coat = swarm.coat_at(seen.night, seed),
            .spent = if (spent_ticks) |ticks| Bats.frames_of(ticks) else null,
        });
    }

    // the ground's own blades: lit and dark
    fn turf(seen: Seen) [2]palette.Color {
        const tile = game_overworld.tile_index(fixed.px(seen.game.player.feet_middle()));
        return switch (game_overworld.grids.surface[tile]) {
            .grass => .{ .lime, .green },
            .path, .sand => .{ .peach, .sand },
            .wood => .{ .sand, .rust },
        };
    }

    // on the ground under everyone: the rush's scar, the charge's circle, the ward's reach, the
    // far half of the ring
    fn under(seen: Seen, bats: *const Bats) void {
        const ink = seen.pen();
        const x, const y = seen.feet;
        const ward = &bats.ward;
        if (bats.rush.live) if (bats.rush.landed) |landed| {
            const dried = Bats.frames_of(seen.since(landed)) / swarm.rush.scar_frames;
            swarm.rush.scar(ink, trail(&bats.rush), bats.rush.dashed, 1 - @min(1, dried));
        } else if (bats.rush.dashed > 0) {
            swarm.rush.scar(ink, trail(&bats.rush), bats.rush.dashed, 1);
        };
        if (ward.charging and ward.full_at == null) {
            const filled = ward.filled(seen.game.player.mode_ticks);
            swarm.charge.ground(ink, x, y, seen.frame, filled, seen.turf());
        }
        if (!ward.charging and ward.loose == 1 and ward.ringed() > 0) {
            const reach = Ward.reaches[ward.level - 1];
            swarm.ward.reach(ink, x, y, reach[0], reach[1], seen.frame);
        }
        seen.put(seen.key - on_ground);
        seen.ring(ward, .far);
        seen.put(seen.key - near);
    }

    const Half = enum { far, near };

    // the ward's bats on their ring, those still on their way in from the edge
    fn ring(seen: Seen, ward: *const Ward, half: Half) void {
        const feet = [2]f32{ @floatCast(seen.feet[0]), @floatCast(seen.feet[1]) };
        const salt: usize = if (ward.charging) 4 else 2;
        for (&ward.bats, 0..) |bat, b| {
            if (bat.phase != .ring) continue;
            const tick = seen.game.tick;
            const middle = seen.feet[1] - ward.ring(b / swarm.ward.a_ring).up;
            const slot = ward.slot(b, feet, tick);
            const into = Bats.frames_of(seen.since(bat.since));
            const from = seen.stream(b, salt);
            const at = entering(from, slot, into);
            if ((at[1] < middle) != (half == .far)) continue;
            if (into < swarm.tear_frames) seen.tear(from, @intFromFloat(into), b + 60);
            // its shadow goes round under it, no ruled line at his feet
            const ground = seen.feet[1] + slot[1] - middle;
            seen.fly(seen.pen(), at, b, ground);
        }
    }

    fn entering(from: [2]f64, slot: [2]f64, into: f64) [2]f64 {
        const share = vampire_ink.ease_out(into / swarm.ward.entry);
        return vampire_ink.arc_at(from, slot, 9, share);
    }

    // on and round his body
    fn around(seen: Seen, bats: *const Bats) void {
        const ink = seen.pen();
        const x, const y = seen.feet;
        const ward = &bats.ward;
        const held = seen.game.player.mode_ticks;
        if (ward.charging) {
            const filled = ward.filled(held);
            eyes.flare(ink, seen.body);
            swarm.charge.wind(ink, x, y, seen.frame, filled, seen.size);
            if (ward.full_at == null) swarm.charge.motes(ink, x, y, seen.frame, filled);
        } else if (ward.ringed() > 0) swarm.ward.wind(ink, x, y, seen.frame, seen.size);
        seen.ring(ward, .near);
        if (ward.full_at) |full| {
            swarm.charge.flash(ink, x, y, seen.since(full) / tick_frames);
        }
        if (bats.cloud.gathering) seen.gather(&bats.cloud);
        if (bats.cloud.live) seen.home(&bats.cloud);
        if (bats.flock.live) seen.flock(&bats.flock, ward);
        seen.put(seen.key + near);
        for (&bats.bites.drops) |*flown| if (flown.live) seen.drop(flown);
        seen.put(seen.key + over_mob);
    }

    fn drop(seen: Seen, flown: *const Bites.Drop) void {
        const age = Bites.age_of(seen.game.tick, flown.born) orelse return;
        const to = seen.chest();
        if (age >= Bites.drop_ticks) {
            const into = (age - Bites.drop_ticks) / tick_frames;
            return vampire_ink.pop(seen.pen(), to[0], to[1], into);
        }
        const u = vampire_ink.ease_in(float(age) / Bites.drop_ticks);
        const from = [2]f64{ flown.x, flown.y + sole };
        vampire_ink.drop_home(seen.layer.bleeding(flown.bleeds), from, to, u, float(flown.lift));
    }

    // the cloud's bats landing on the coat, clinging there
    fn gather(seen: Seen, clouded: *const Cloud) void {
        const ink = seen.pen();
        const held = seen.since(clouded.gathered);
        eyes.flare(ink, seen.body);
        swarm.cloud.motes(ink, seen.feet[0], seen.feet[1], seen.frame);
        for (0..swarm.cloud.count(clouded.level)) |b| {
            const from_tick = Cloud.arrival(b, clouded.level);
            if (held < from_tick) continue;
            const perch = swarm.cloud.perch(b);
            const coat = [2]f64{ seen.feet[0] + perch[0], seen.feet[1] + perch[1] };
            const into = Bats.frames_of(held - from_tick);
            const flicked_in = b < clouded.level;
            if (flicked_in or into >= swarm.cloud.gather_flight) {
                const shiver = float(seen.frame % 3 / 2);
                swarm.clinging(ink, coat[0] + shiver, coat[1]);
                continue;
            }
            const from = seen.stream(b, 1);
            if (into < swarm.tear_frames) seen.tear(from, @intFromFloat(into), b);
            const at = landing(from, coat, b, into);
            seen.fly(ink, at, b, seen.feet[1]);
        }
    }

    fn landing(from: [2]f64, coat: [2]f64, b: usize, into: f64) [2]f64 {
        const share = vampire_ink.ease_out(into / swarm.cloud.gather_flight);
        return swarm.cloud.landing(from, coat, b, share);
    }

    // the cloud's burst out of the coat, its bats' folding back in, the blood's warmth rising
    fn home(seen: Seen, clouded: *const Cloud) void {
        const ink = seen.pen();
        const age = seen.since(clouded.sent) / tick_frames;
        const stage = stage_of(clouded);
        for ([_][2]f64{ .{ 4, 14 }, .{ -2, 8 }, .{ 8, 10 } }, 0..) |off, k| {
            if (k == 2 and clouded.stage < 3) break;
            const at = stage.at(off[0], off[1]);
            swarm.coat_burst(ink, at[0], at[1], age -| k, 3 + k);
        }
        if (clouded.stage < 2) return;
        const landed = swarm.cloud.frames(clouded.stage);
        if (age >= landed) for (0..swarm.cloud.count(clouded.stage)) |b| {
            const x = seen.feet[0] + 2 + (vampire_ink.noise(b, 8) - 0.5) * 8;
            swarm.coat_burst(ink, x, seen.feet[1] - 12, age - landed, b);
        };
        const glow = swarm.cloud.sweep + 8;
        if (clouded.fed > 0 and age > glow) {
            swarm.cloud.healed(ink, seen.feet[0], seen.feet[1], age - glow);
        }
    }

    fn flock(seen: Seen, off: *const Bats.Flock, ward: *const Ward) void {
        const into = Bats.frames_of(seen.since(off.tick));
        const share = 1.4 - 1.2 * into * tick_frames / Bats.flock_ticks;
        const thin: Thin = .{ .pen = seen.pen(), .share = share };
        const feet = [2]f32{ off.feet[0], off.feet[1] + sole };
        for (0..off.count) |b| {
            const perch = swarm.cloud.perch(b);
            const from: [2]f64 = if (off.ringed)
                ward.slot(b, feet, off.tick)
            else
                .{ feet[0] + perch[0], feet[1] + perch[1] };
            const at = swarm.leaving(from, b, into);
            seen.fly_on(thin, at, b, feet[1], seen.since(off.tick));
        }
    }

    fn stage_of(clouded: *const Cloud) Stage {
        const feet = [2]f64{ clouded.from[0], clouded.from[1] + sole };
        return .{ .feet = feet, .dir = clouded.way };
    }

    // the cloud out on its sweep and on its way off or home
    fn cloud(seen: Seen, clouded: *const Cloud) void {
        if (!clouded.live) return;
        const ink = seen.pen();
        const stage = stage_of(clouded);
        const level = clouded.stage;
        const sent_for = seen.since(clouded.sent);
        const out = Bats.frames_of(sent_for);
        const age = sent_for / tick_frames;
        const sweeping = out < swarm.cloud.sweep;
        if (sweeping) swarm.cloud.dust(ink, stage, level, out, seen.frame, seen.turf());
        var lost = level == 1 and !sweeping;
        const gone = (out - swarm.cloud.sweep) / swarm.cloud.homing;
        if (lost and gone >= 1) lost = false;
        for (0..swarm.cloud.count(level)) |b| {
            if (level == 1 and gone >= 1) break;
            const now = swarm.cloud.at(level, b, out, seen.t, clouded.home) orelse continue;
            const at = stage.beside(now.ahead, now.aside, now.up);
            const ground = stage.beside(now.ahead, now.aside, 0)[1];
            const spent_ticks = Cloud.spent_for(sent_for);
            if (!lost) seen.fly_on(ink, at, b, ground, spent_ticks) else {
                const thin: Thin = .{ .pen = ink, .share = 1.3 - gone };
                seen.fly_on(thin, at, b, ground, spent_ticks);
            }
        }
        if (level == 3 and age < swarm.cloud.sweep + 4) {
            swarm.cloud.core(ink, stage, out, seen.frame);
        }
        const homing = level >= 2 and !sweeping;
        const front = stage.ground(swarm.cloud.front(level, out));
        const key = if (homing) seen.key + over_mob else seen.key_at(front - sole, clouded.way);
        seen.put(key);
    }

    fn trail(rushed: *const Rush) Stage {
        const feet = [2]f64{ rushed.from[0], rushed.from[1] + sole };
        return .{ .feet = feet, .dir = rushed.way };
    }

    fn rush(seen: Seen, rushed: *const Rush, ward: *const Ward) void {
        if (!rushed.live) return;
        const ink = seen.pen();
        const age = seen.since(rushed.let_go);
        const stage = trail(rushed);
        const start = stage.feet;
        if (rushed.landed == null and age < Rush.dash_from) {
            if (age < Rush.drawn_in) seen.drawn_in(ward, age);
            return seen.put(seen.key + near);
        }
        const burst = (age - Rush.drawn_in) / tick_frames;
        if (burst < 3) seen.ghost(start, .ink, 0.8 - float(burst) * 0.25);
        swarm.coat_burst(ink, start[0], start[1] - 12, burst, 11);
        swarm.coat_burst(ink, start[0] + 4, start[1] - 6, burst, 12);

        const share = @min(1, Bats.frames_of(age - Rush.dash_from) / 6);
        const front = rushed.dashed + 6 + 2 * share;
        const stood = if (rushed.landed) |landed| seen.since(landed) else 0;
        const after = Bats.frames_of(stood);
        if (after < 2) swarm.rush.streaks(ink, stage, front, seen.frame);
        const fade = 1 - after / swarm.rush.ribbon_frames;
        if (fade > 0) {
            const to = @min(front - 6, rushed.dashed);
            swarm.rush.ribbon(ink, stage, front, to, seen.frame, fade);
        }
        if (stood < Rush.reform_after) seen.colony(stage, front, rushed) else seen.reform(stood);
        const ground = stage.ground(rushed.dashed);
        // over a crowd either side of its way, not only the ones on it
        seen.put(@floatCast(ground + 2 * over_mob));
    }

    // the arrowhead, broader where the bats fly up or down the screen side by side
    fn colony(seen: Seen, stage: Stage, front: f64, rushed: *const Rush) void {
        const spent_ticks = if (rushed.landed) |landed| seen.since(landed) else null;
        const loose: f64 = switch (stage.dir) {
            .left, .right => 0,
            .up, .down => 1,
        };
        for (0..swarm.rush.bats) |b| {
            const place = swarm.rush.at(b, front, seen.t, loose, seen.size);
            const at = stage.beside(place.ahead, place.aside, place.up);
            const ground = stage.beside(place.ahead, 0, 0)[1];
            seen.fly_on(seen.pen(), at, b, ground, spent_ticks);
        }
    }

    // let go at full: every bat drawn in tight, the body darkening
    fn drawn_in(seen: Seen, ward: *const Ward, age: u32) void {
        const drawn = float(age) / Rush.drawn_in;
        seen.ghost(seen.feet, .navy, drawn / 2);
        eyes.flare(seen.pen(), seen.body);
        for (0..swarm.rush.bats) |b| {
            seen.fly(seen.pen(), seen.tight(ward, b, drawn), b, seen.feet[1]);
        }
    }

    fn tight(seen: Seen, ward: *const Ward, b: usize, drawn: f64) [2]f64 {
        const ring_shape = swarm.ward.held_ring(b / swarm.ward.a_ring, seen.size);
        const out = 1 - vampire_ink.ease_in(drawn);
        const bob = trig.sin(seen.t * 0.5 + float(b)) * 1.2;
        const x, const y = seen.feet;
        return swarm.ward.slot(ring_shape, x, y, ward.angle(b), bob, out);
    }

    // the spiral the body grows back out of, then he stands: light off him, dust, eyes lit
    fn reform(seen: Seen, stood: u32) void {
        const ink = seen.pen();
        const x, const y = seen.feet;
        const into = Bats.frames_of(stood - Rush.reform_after);
        if (stood >= Rush.body_after) {
            const age = (stood - Rush.body_after) / tick_frames;
            if (stood < Rush.whole_after) {
                seen.ghost(seen.feet, .navy, 1);
                seen.grown(float(stood - Rush.body_after + 1) / 7);
            }
            if (age < 10) eyes.flare(ink, seen.body);
            swarm.coat_burst(ink, x, y - 12, age, 14);
            swarm.rush.whole(ink, x, y, age, seen.frame);
        }
        for (0..swarm.rush.bats) |b| {
            const at = swarm.rush.reforming(b, x, y, into, seen.t) orelse continue;
            seen.fly_on(ink, at, b, y, stood);
        }
    }

    // his body's shape at `feet` in one color, `share` of it kept
    fn ghost(seen: Seen, feet: [2]f64, color: palette.Color, share: f64) void {
        var body_px: BodyPx = .of(seen.body);
        const dx = feet[0] - seen.feet[0];
        const dy = feet[1] - seen.feet[1];
        const ink = seen.pen();
        while (body_px.next()) |px| {
            if (ink.kept(px.x + dx, px.y + dy, share)) ink.put(px.x + dx, px.y + dy, color);
        }
    }

    fn grown(seen: Seen, share: f64) void {
        var body_px: BodyPx = .of(seen.body);
        const ink = seen.pen();
        const by_day = lighting.night_share(seen.game.hour()) < 0.5;
        while (body_px.next()) |px| {
            if (!ink.kept(px.x, px.y, share)) continue;
            const worn = if (by_day) palette.day_coat[@backingInt(px.color)] else px.color;
            ink.put(px.x, px.y, worn);
        }
    }

    fn flicked(seen: Seen, bat: *const Flick.Bat) void {
        if (bat.phase == .gone) return;
        const ink = seen.pen();
        const age = seen.since(bat.since);
        if (bat.phase == .come) {
            const into = Bats.frames_of(age) - float(bat.lane) * swarm.flick.apart;
            if (into < 0) return;
            const off = swarm.edge_point(bat.seed, edge_w, edge_band);
            const from = [2]f64{ seen.cam[0] + off[0], seen.cam[1] + off[1] };
            seen.tear(from, @intFromFloat(into), bat.seed);
            const palm = Bats.hand(&seen.game.player).shown();
            const at = coming(from, palm, into);
            seen.fly(ink, at, bat.seed, seen.feet[1]);
            return seen.put(seen.key + over_mob);
        }
        if (bat.phase == .flung) {
            const at = bat.from.shown();
            const frames = age / tick_frames;
            if (frames < 5) swarm.coat_burst(ink, at[0], at[1], frames, @as(usize, bat.seed) + 1);
        }
        const now = bat.at;
        const at = now.shown();
        const ground = now.ground + sole;
        // one thrown at nobody thins out on its way off, a fed one only at the end
        const most: f64 = if (bat.lost) 0.75 else 1.5;
        const share = if (bat.phase == .away) most * (1 - float(age) / Flick.away_ticks) else 1;
        const thin: Thin = .{ .pen = ink, .share = share };
        seen.fly_on(thin, at, bat.seed, ground, if (bat.spent()) age else null);
        seen.put(seen.key_at(now.ground, bat.way));
    }

    fn coming(from: [2]f64, palm: [2]f64, into: f64) [2]f64 {
        const share = vampire_ink.ease_in(into / swarm.flick.come);
        return vampire_ink.arc_at(from, palm, swarm.flick.come_lift, share);
    }

    fn darting(seen: Seen, bat: *const Ward.Bat) void {
        const tick = seen.game.tick;
        const at = Ward.striking(bat, tick);
        seen.fly(seen.pen(), at.shown(), bat.mob, at.ground + sole);
        seen.put(@max(seen.key + near, at.ground + sole + over_mob));
    }

    fn spent(seen: Seen, end: *const Ward.End) void {
        const ink = seen.pen();
        const age = seen.since(end.tick) / tick_frames;
        const at = end.at.shown();
        const ground = end.at.ground + sole;
        switch (end.kind) {
            .shot => {
                swarm.ward.spent(ink, at, ground, age, end.seed);
                swarm.ward.quenched(ink, at, age);
            },
            .dart, .contact => if (age < 2) {
                const x = at[0] + trig.cos(float(age) * 2) * 2;
                seen.fly(ink, .{ x, at[1] + 1 }, end.seed, ground);
            } else swarm.ward.spent(ink, at, ground, age - 2, end.seed),
        }
        seen.put(@floatCast(ground + over_mob));
    }

    fn nip(seen: Seen, bite: *const Bites.Nip) void {
        const ink = seen.layer.bleeding(bite.bleeds);
        const age = seen.since(bite.tick) / tick_frames;
        swarm.nip(ink, bite.x, bite.y + sole, bite.ground + sole, age, bite.seed);
        seen.put(bite.ground + sole + over_mob + near);
    }

    // felled: its wounds gush, the bats' night closes over it
    fn fell(seen: Seen, dead: *const Bites.Fell) void {
        const age = seen.since(dead.tick) / tick_frames;
        const ground = dead.ground + sole;
        swarm.coat_burst(seen.pen(), dead.x, ground - 8, age, 21);
        const ink = seen.layer.bleeding(dead.bleeds);
        vampire_ink.gout(ink, dead.x, ground - 9, ground, age, 5, 1.5);
        seen.put(ground + over_mob);
    }
};

// the px of a drawn body in world px, holes and clear ones passed by
const BodyPx = struct {
    left: usize,
    top: usize,
    w: usize,
    h: usize,
    flip: bool,
    corner: [2]f64,
    x: usize = 0,
    y: usize = 0,

    const Px = struct { x: f64, y: f64, color: palette.Color };

    fn of(body: layout.Sprite) BodyPx {
        const cells: layout.Cell = @bitCast(body.cell);
        const size: layout.Size = @bitCast(body.size);
        return .{
            .left = @as(usize, cells.tx) * layout.tile_px,
            .top = @as(usize, cells.ty) * layout.tile_px,
            .w = @as(usize, size.w) * layout.tile_px,
            .h = @as(usize, size.h) * layout.tile_px,
            .flip = cells.flip,
            .corner = .{ @floor(body.x), @floor(body.y) },
        };
    }

    fn next(self: *BodyPx) ?Px {
        while (self.y < self.h) {
            const x = self.x;
            const y = self.y;
            self.x += 1;
            if (self.x == self.w) {
                self.x = 0;
                self.y += 1;
            }
            const index = base_sheet.pixel(self.left + x, self.top + y);
            if (index == 0) continue;
            return .{
                .x = self.corner[0] + float(if (self.flip) self.w - 1 - x else x),
                .y = self.corner[1] + float(y),
                .color = @fromBackingInt(@intCast(index)),
            };
        }
        return null;
    }
};

test "bats: every move at level 3 draws every facing within its share of sprites" {
    const test_util = @import("../../../system/test_util.zig");
    const input_control = @import("../../../input/control.zig");
    const Way = @FieldType(Stage, "dir");
    var buffers: Sorted.Buffers(4 * max_sprites, 0) = .{};
    var most: usize = 0;
    errdefer std.debug.print("most {d}\n", .{most});
    for (std.enums.values(Way)) |way| for ([_]usize{ 1, 60, 96 }) |ticks| {
        for ([_]input_control.Action{ .attack, .heavy }) |key| {
            var game = Game.init_plain();
            // the widest coat
            game.skilltree.owned.insert(.coat_2);
            game.skilltree.owned.insert(.coat_3);
            game.player.form = .vampire;
            game.skilltree.set_blade_level(.bats, 3);
            game.player.sets.levels = game.skilltree.vampire_sets();
            game.player.sets.set = .batcall;
            // the ring under both coats, the rest by day
            if (ticks == 1) game.counters.day_tick = 0;
            for (0..game.mobs.n) |i| {
                game.mobs.pos[i] = game.player.pos;
                game.mobs.pos[i] += way.way() * @as(@Vector(2, i32), @splat(fixed.sub(48)));
                game.mobs.hp[i] = 1000;
                _ = game.statuses.inflict(i, .wound, 3, 3);
            }
            game.player.dir = way;
            var drew = false;
            for (0..ticks + 160) |tick| {
                game.step(if (tick < ticks) test_util.press(key) else .empty);
                const feet = fixed.to_float(game.player.feet_middle());
                var layer: Layer = .{};
                layer.begin(.{ feet[0] - 160, feet[1] - 90 });
                var sorted = buffers.sorted();
                const body = player_look.drawn(&game.player, player_look.sprite(&game.player));
                add(&sorted, &layer, &game, body, 0);
                drew = drew or sorted.n > 0;
                most = @max(most, sorted.n);
            }
            try std.testing.expect(drew);
        }
    };
    try std.testing.expect(most > max_sprites * 2 / 3 and most <= max_sprites);
}
