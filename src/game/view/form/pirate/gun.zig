//! the pirate's swivel gun as drawn on the world: in his hands, its fire and shots, what it tears

const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const daylight = @import("engine:daylight.zig");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Player = @import("../../../Player.zig");
const Layer = @import("../../fight/Layer.zig");
const blink = @import("../../blink.zig");
const Ground = @import("Ground.zig");
const hand = @import("hand.zig");
const Gun = @import("../../../system/weapon/Gun.zig");
const InHands = @import("../../../system/weapon/Gun/InHands.zig");
const Marks = @import("../../../system/weapon/Gun/Marks.zig");
const Salvo = @import("../../../system/weapon/Gun/Salvo.zig");
const fight_form_pirate_gun = @import("../../../fight/form/pirate/gun.zig");
const player_form_pirate = @import("../../../player/form/pirate.zig");
const stored = @import("../../../art/base/stored.zig");
const pirate_pack = @import("../../../art/form/pirate/pack.zig");
const scraps_shape = @import("../../../art/form/pirate/flag/Scraps/shape.zig");
const barrel = @import("../../../art/form/pirate/gun/barrel.zig");
const muzzle = @import("../../../art/form/pirate/gun/muzzle.zig");
const outburst = @import("../../../art/form/pirate/gun/outburst.zig");
const carried = @import("../../../art/form/pirate/gun/carried.zig");
const torn_coat = @import("../../../art/form/pirate/gun/torn_coat.zig");
const gun_crown = @import("../../../art/form/pirate/gun/crown.zig");
const furrow = @import("../../../art/form/pirate/gun/furrow.zig");
const leap_fire = @import("../../../art/form/pirate/gun/leap_fire.zig");
const ride = @import("../../../art/form/pirate/gun/ride.zig");
const Scar = @import("../../../art/form/pirate/gun/Scar.zig");
const loads_out = @import("../../../art/form/pirate/gun/loads_out.zig");
const struck_foe = @import("../../../art/form/pirate/gun/struck_foe.zig");
const swing = @import("../../../art/form/pirate/gun/swing.zig");

/// the most sprites a frame: the third level's burst out of a volley's smoke
pub const max_sprites = 5400;

const behind: f64 = -0.04;
const before: f64 = 0.04;
// over his gun and all that hangs on it
const over_him = 5 * before;
const under_all = 10_000;
// px from his feet up the field a flame behind him lights the ground
const flame_beyond = 16;
// the earth's jets stand this far up the field from where the blow fell
const jets_px = 5;

const level_under = 8;

pub const Seen = struct {
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    gun: *const Gun,
    player: *const Player,
    ground: Ground,
    // he does not blink away
    bodied: bool,
    held: ?InHands,
    cam: [2]f32,
    tick: u32,

    fn begin(seen: Seen) Layer.Pen {
        seen.layer.begin(seen.cam);
        seen.layer.floats = seen.ground.has_water;
        return seen.layer.pen();
    }

    fn put(seen: Seen, key: f64) void {
        seen.layer.put(seen.sorted, @floatCast(key));
    }
};

pub fn add(sorted: *Sorted, game: *const Game, look: GameView, cam: [2]f32) void {
    const gun = &game.runs.gun;
    if (!gun.awake) return;
    const player = &game.player;
    const bodied = !blink.off(game);
    var layer: Layer = undefined;
    const seen: Seen = .{
        .sorted = sorted,
        .layer = &layer,
        .game = game,
        .gun = gun,
        .player = player,
        .ground = .of(game, cam),
        .bodied = bodied,
        .held = if (bodied) InHands.of(player, gun, game.tick) else null,
        .cam = cam,
        .tick = game.tick,
    };
    _ = seen.begin();
    on_ground(seen);
    seen.put(cam[1] - under_all);

    for (&gun.marks.list) |*mark| if (mark.age(game.tick)) |age| standing(seen, mark, age);
    for (&gun.shots.list) |*shot| if (shot.live) flying(seen, shot);
    if (gun.stand) |*stand| for ([_]ride.Side{ .behind, .before }) |side| {
        const at = ground(stand.at);
        const pen = seen.ground.stands(seen.begin(), at);
        ride.stands(pen, at, stand.shown(game.tick), side, stand.bit);
        seen.put(at[1] + if (side == .behind) 2 * behind else over_him);
    };
    const held = seen.held orelse return;
    // he is drawn between two ticks, what he holds goes with him
    const drawn = fixed.px_float(player.pos) - player.drawn_at(look.draw_t);
    for (&gun.breaths.list) |*slot| if (slot.live) {
        carried.breathe(seen.begin(), slot.given);
        // walking on up the field he comes past it, it stays behind him all the same
        const own = slot.given.at[1];
        seen.put(if (slot.beyond) @min(own, feet_y(seen)) + 2 * behind else own + over_him);
    };
    in_hand(seen, held, .{ @round(-drawn[0]), @round(-drawn[1]) });
}

/// mob i's sprite as high as a blow of the gun threw it
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    if (!game.runs.gun.awake) return;
    sprite.* = cell.off_ground(sprite.*, game.runs.gun.tosses.height(i, game.tick));
}

// the color of every fire of his, a lamp's as the day goes
const fire_color = 0xffa040;

/// what burns of it lights the night, him too: written to `out`, how many. by day none
pub fn lights(game: *const Game, sun: [3]f32, out: []layout.Light) usize {
    const gun = &game.runs.gun;
    const color = daylight.by_night(fire_color, sun);
    if (!gun.awake or color == 0) return 0;
    var n: usize = 0;
    if (gun.stand) |*stand| if (stand.stage == 3 and out.len > 0) {
        const at = ground(stand.at);
        out[0] = .{
            .x = @floatCast(at[0]),
            .y = @floatCast(at[1]),
            .radius = seams_shine(stand, game.tick),
            .color = color,
            .height = 4,
        };
        n = 1;
    };
    if (n < out.len) if (swung(game)) |light| {
        out[n] = light;
        out[n].color = color;
        n += 1;
    };
    for (&gun.marks.list) |*mark| {
        const age = mark.age(game.tick) orelse continue;
        const shines = shine_of(mark, age) orelse continue;
        if (n == out.len) break;
        const at = ground(mark.at);
        out[n] = .{
            .x = @floatCast(at[0]),
            .y = @floatCast(at[1]),
            .radius = shines.radius,
            .color = color,
            .height = shines.height,
        };
        n += 1;
    }
    return n;
}

// the air it tears burns as he swings it: the light goes with its mouth
fn swung(game: *const Game) ?layout.Light {
    const player = &game.player;
    if (player.form != .pirate or player.hats.set != .bicorn or player.mode != .attack) return null;
    const one = player_form_pirate.shown(player);
    if (one.move != .turn and one.move != .swing) return null;
    const held = InHands.of(player, &game.runs.gun, game.tick) orelse return null;
    const end = barrel.mouth(held.gun);
    return .{
        .x = @floatCast(end[0]),
        .y = @floatCast(held.ground),
        .radius = 24 + 6 * @as(f32, @floatFromInt(held.gun.level)),
        .color = 0,
        .height = @floatCast(@max(0, held.ground - end[1])),
    };
}

// light comes out of the cracks round the gun's foot, they cool after the burst
fn seams_shine(stand: *const Gun.Stand, tick: u32) f32 {
    const whole = 44;
    const since = stand.shown(tick).burst orelse return whole;
    return whole * @max(0.2, 1 - @as(f32, @floatFromInt(since)) / ride.cools);
}

const Shine = struct { radius: f32, height: f32 };

// px it lights on its first frame, less and less till its fire is out
fn shine_of(mark: *const Marks.Mark, age: u32) ?Shine {
    const level: f32 = @floatFromInt(mark.level);
    const whole: Shine, const life: u32 = switch (mark.kind) {
        .blast => .{
            .{ .radius = (44 + 8 * level) * mark.size, .height = mark.up },
            muzzle.fire_life[mark.level - 1] + 3,
        },
        .leap_fire => .{ .{ .radius = 32 + 8 * level, .height = mark.up + 6 }, 12 },
        .burst => .{ .{ .radius = 34 + 20 * @as(f32, mark.stage), .height = 10 }, 12 },
        .crown => if (mark.level < 3)
            return null
        else
            .{ .{ .radius = 34, .height = 8 }, gun_crown.jets_life },
        .burning => .{ .{ .radius = 8 + 2 * mark.high, .height = mark.high }, mark.life },
        .rush => .{ .{ .radius = 20 + 4 * level, .height = mark.up }, 6 },
        .strike, .seat, .wake, .scar, .plough, .furrow, .scorch, .turf, .dirt => return null,
    };
    if (age >= life) return null;
    const gone = @as(f32, @floatFromInt(age)) / @as(f32, @floatFromInt(life));
    return .{ .radius = whole.radius * (1 - 0.6 * gone * gone), .height = whole.height };
}

fn wide(way: [2]f32) [2]f64 {
    return .{ way[0], way[1] };
}

// where he stands on the screen with his box's middle at `field`: all is drawn from there
fn ground(field: [2]f32) [2]f64 {
    return .{ field[0], field[1] + InHands.soles_px };
}

fn on_ground(seen: Seen) void {
    const pen = seen.layer.pen();
    const gun = seen.gun;
    for (&gun.marks.list) |*mark| if (mark.age(seen.tick)) |age| {
        lying(seen, mark, age);
    };
    if (gun.stand) |*stand| {
        const at = ground(stand.at);
        ride.lies(seen.ground.earth(pen), at, stand.shown(seen.tick), stand.bit);
    }
    if (seen.bodied) lies_flat(seen.ground.shade(pen), seen.player);
    const held = seen.held orelse return;
    const hangs_out = InHands.lies_back(held.one) and held.one.dir != .down;
    if (hangs_out) barrel.shadow(seen.ground.shade(pen), held.gun, held.feet);
}

// up or down the field he lies on it in the air: his whole shape is his shadow
fn lies_flat(pen: anytype, player: *const Player) void {
    if (player.mode != .attack or player.move != .heavy) return;
    const one = player_form_pirate.shown(player);
    if (player_form_pirate.gripped(player, one) != null) return;
    const nearer = 4;
    const body_rows = 64;
    const at = wide(player_form_pirate.ground(player.pos));
    const shade = comptime @as([16]palette.Color, @splat(.green));
    var px: stored.Px = undefined;
    px.read(pirate_pack.table.body[one.frame()], pirate_pack.table.foot[one.frame()]);
    const over = scraps_shape.spot(pen, .{ at[0], at[1] + nearer });
    px.draw(over.in_light(&.{}), &shade, -body_rows, body_rows);
}

// flat on the grass, under all that stands
fn lying(seen: Seen, mark: *const Marks.Mark, age: u32) void {
    const at = ground(mark.at);
    const pen = seen.ground.earth(seen.layer.pen());
    const shone = seen.ground.light(seen.layer.pen(), at);
    const look = wide(mark.look);
    const seed = mark.seed;
    switch (mark.kind) {
        .blast => muzzle.glow(shone, shot_of(mark), age),
        .leap_fire => {
            var lies = lying_of(mark);
            // leaping towards us his flame is on the far side of him
            if (lies.down) lies.feet[1] -= flame_beyond;
            leap_fire.glow(shone, lies, age);
        },
        .crown => gun_crown.lies(pen, at, blow_of(mark), age, seed),
        .scar => scar_of(mark).draw(pen, age, seed),
        .plough => furrow.plough(pen, .{
            .at = at,
            .look = look,
            .long = mark.far,
            .how = if (mark.braced) .braced else .thrown,
        }, age, seed),
        .furrow => furrow.torn(pen, leap_of(mark), age, seed),
        .scorch => outburst.scorch(pen, at, mark.size, age, seed),
        .turf => loads_out.turf(pen, flight_of(mark), age, seed, .lying),
        .dirt => loads_out.dirt(pen, at, age, seed, .lying),
        .burst => {
            const how: outburst.How = .{ .level = mark.level, .stage = mark.stage };
            outburst.lies(pen, shone, at, how, age, seed);
        },
        .rush, .strike, .seat, .wake, .burning => {},
    }
}

// what stands or flies, each at its own place on the field: a foe never hides what strikes it
pub fn standing(seen: Seen, mark: *const Marks.Mark, age: u32) void {
    const at = ground(mark.at);
    const look = wide(mark.look);
    const seed = mark.seed;
    if (!stands(mark, age)) return;
    const pen = seen.ground.stands(seen.begin(), at);
    var key = at[1] + over_him;
    switch (mark.kind) {
        .blast => {
            const shot = shot_of(mark);
            if (mark.smokes) muzzle.smoke(pen, shot, age, seed);
            muzzle.embers(pen, shot, age, seed);
            muzzle.fire(pen, on_mouth(seen, shot, age), age, seed);
            // up the field it goes off behind him
            if (mark.look[1] < -0.9) key = @min(key, feet_y(seen) + behind);
        },
        .leap_fire => {
            const lies = lying_of(mark);
            if (lies.down) leap_fire.smoke(pen, lies, age, seed);
            leap_fire.flame(pen, under_him(seen, lies), age);
            seen.put(feet_y(seen) + behind);
            _ = seen.begin();
            if (!lies.down) leap_fire.smoke(pen, lies, age, seed);
            leap_fire.embers(pen, lies, age, seed);
        },
        .rush => swing.rush(pen, at, mark.up, look, mark.level, age),
        .strike => {
            const hit: struck_foe.Hit = .{
                .at = at,
                .up = mark.up,
                .look = look,
                .level = mark.level,
                .size = mark.size,
            };
            struck_foe.sparks(pen, hit, age, seed);
            struck_foe.rays(pen, hit, age);
            key = at[1] + 1;
        },
        .seat => gun_crown.seat(pen, .{
            .band = at,
            .up = mark.up,
            .foot = at,
            // his sword side lies the other way as he looks down the field
            .look = if (look[1] > 0) .{ -1, 0 } else look,
            .level = mark.level,
        }, age, seed),
        .wake => {
            leap_fire.wake(pen, .{
                .feet = at,
                .up = mark.up,
                .leap = look,
                .level = mark.level,
                .share = mark.size,
            }, age, seed);
            key = at[1] + 2 * behind;
        },
        .crown => {
            if (age < gun_crown.jets_life) {
                gun_crown.jets(pen, at, blow_of(mark), age, seed);
                seen.put(at[1] - jets_px);
                _ = seen.begin();
            }
            gun_crown.flies(pen, at, blow_of(mark), age, seed);
            if (mark.level == 2) gun_crown.stamp_sparks(pen, at, age, seed);
        },
        .scar => scar_of(mark).fires(pen, age, seed),
        .furrow => furrow.sparks(pen, leap_of(mark), age, seed),
        .turf => loads_out.turf(pen, flight_of(mark), age, seed, .flying),
        .dirt => loads_out.dirt(pen, at, age, seed, .flying),
        .burst => {
            const how: outburst.How = .{ .level = mark.level, .stage = mark.stage };
            outburst.stands(pen, at, how, .behind, age, seed);
            seen.put(at[1] + 2 * behind);
            _ = seen.begin();
            outburst.stands(pen, at, how, .before, age, seed);
        },
        .burning => {
            const tuft: struck_foe.Fire = .{ .high = mark.high, .life = mark.life };
            struck_foe.burning(pen, at, tuft, age, seed);
        },
        .plough, .scorch => {},
    }
    seen.put(key);
}

// whether any of it is off the ground: a layer costs its whole pass, drawn on or not
fn stands(mark: *const Marks.Mark, age: u32) bool {
    return switch (mark.kind) {
        .plough, .scorch => false,
        .scar => mark.level == 3,
        .furrow => mark.level == 2 and age < furrow.sparks_life,
        .crown => age < gun_crown.flies_life,
        .burst => age < outburst.stands_life,
        .blast, .leap_fire, .rush, .strike, .seat, .wake, .turf, .dirt, .burning => true,
    };
}

fn feet_y(seen: Seen) f64 {
    return player_form_pirate.ground(seen.player.pos)[1];
}

fn shot_of(mark: *const Marks.Mark) muzzle.Shot {
    return .{
        .at = ground(mark.at),
        .up = mark.up,
        .look = wide(mark.look),
        .level = mark.level,
        .size = mark.size,
    };
}

fn lying_of(mark: *const Marks.Mark) leap_fire.Lying {
    return .{
        .feet = ground(mark.at),
        .up = mark.up,
        .down = mark.look[1] > 0,
        .level = mark.level,
    };
}

fn blow_of(mark: *const Marks.Mark) gun_crown.Blow {
    return .{ .size = mark.size, .hot = mark.level == 3 };
}

fn scar_of(mark: *const Marks.Mark) Scar {
    return .{
        .at = ground(mark.at),
        .look = wide(mark.look),
        .long = mark.far,
        .level = mark.level,
    };
}

fn leap_of(mark: *const Marks.Mark) furrow.Leap {
    return .{
        .at = ground(mark.at),
        .look = wide(mark.look),
        .long = mark.far,
        .level = mark.level,
        .frames = mark.life,
    };
}

fn flight_of(mark: *const Marks.Mark) loads_out.Flight {
    return .{ .from = ground(mark.at), .look = wide(mark.look), .frames = mark.life };
}

// the fire hangs on the mouth for its first frames, then it stays in the air
fn on_mouth(seen: Seen, shot: muzzle.Shot, age: u32) muzzle.Shot {
    const held = seen.held orelse return shot;
    if (age >= muzzle.hangs or seen.player.mode != .attack) return shot;
    const end = held.mouth();
    var out = shot;
    out.at = ground(end.at);
    out.up = end.up;
    return out;
}

fn under_him(seen: Seen, lies: leap_fire.Lying) leap_fire.Lying {
    const player = seen.player;
    if (player.mode != .attack or player.move != .heavy) return lies;
    var out = lies;
    out.feet = wide(player_form_pirate.ground(player.pos));
    out.up = player.hop_lift();
    return out;
}

fn flying(seen: Seen, shot: *const Salvo.Shot) void {
    const at = ground(shot.at);
    const pen = seen.ground.stands(seen.begin(), at);
    const look = wide(shot.way);
    const level = shot.gain + 1;
    const age = shot.age / 2;
    switch (shot.load) {
        .ball => loads_out.ball(pen, at, shot.up, look, level, age),
        .chain => loads_out.chain(pen, at, shot.up, level, age),
        .grape => {
            const drifts = shot.drift / shot.pace;
            loads_out.grape(pen, at, shot.up, look, drifts, shot.seed);
        },
    }
    seen.put(at[1] + 2 * before);
}

fn in_hand(seen: Seen, held: InHands, off: [2]f32) void {
    // it lies level: all of it is under at once, no edge of it is left over the grass
    if (seen.game.under.held_dips(seen.player) > level_under) return;
    const layer = seen.layer;
    const pen = layer.pen();
    const gun = held.gun;
    const player = seen.player;
    const key = held.ground + off[1];
    const turns = held.one.move == .turn and player.mode == .attack and player.move == .light2;

    hand.begin_held(layer, seen.cam, off, seen.game);
    torn_air(seen, pen, held);
    if (turns) ring(pen, player, held, .behind);
    const under: f32 = @floatCast(key + 2 * behind);
    hand.put_standing(layer, seen.sorted, under, key, seen.ground.has_water);

    hand.begin_held(layer, seen.cam, off, seen.game);
    if (gun.level == 1) carried.rope_end(pen, gun, 0);
    barrel.draw(pen, gun);
    if (held.one.move == .leap) torn_coat.torn(pen, .{
        .at = held.feet,
        .up = held.lift,
        .sunk = if (held.one.at < 2) 2 else 0,
        .left = gun.left,
        .level = gun.level,
        .t = gun.t,
    });
    if (!held.behind) hand.fist(layer, player, held.fist);
    puts_held(seen, key + if (held.behind) behind else 2 * before, key);

    // over all of him: the chain it hangs by, the loads he stands on
    hand.begin_held(layer, seen.cam, off, seen.game);
    if (gun.level == 3 and !gun.tail) if (shoulder(held)) |from| carried.sling(pen, gun, from, 0);
    if (held.one.move == .ride) barrel.collars(pen, gun);
    if (turns) ring(pen, player, held, .before);
    puts_held(seen, key + 3 * before, key);
}

// what floats over the ground is lit where it stands, not where each of its rows would
fn puts_held(seen: Seen, key: f64, soles: f64) void {
    const from = seen.sorted.n;
    seen.put(key);
    const where: hand.Where = if (seen.ground.has_water) .by_water else .on_land;
    hand.stand_on(seen.sorted.items[from..seen.sorted.n], soles, where);
}

fn shoulder(held: InHands) ?[2]f64 {
    const place = carried.shoulder(held.one.move, held.one.at) orelse return null;
    const x = if (held.gun.left) -place[0] else place[0];
    return .{ held.feet[0] + x, held.feet[1] - held.lift + place[1] };
}

fn ring(pen: Layer.Pen, player: *const Player, held: InHands, half: swing.Half) void {
    const from = fight_form_pirate_gun.Turn.from;
    if (player.mode_ticks < from) return;
    swing.ring(pen, .{
        .level = held.gun.level,
        .feet = held.feet,
        .look = wide(player.dir.ahead()),
        .age = (player.mode_ticks - from) / 2,
    }, half);
}

// where it was on the last frames, worked out of the move anew: nothing is kept
fn torn_air(seen: Seen, pen: Layer.Pen, held: InHands) void {
    const player = seen.player;
    if (player.mode != .attack or !held.gun.left and held.one.dir != .right) return;
    // he turned about on his heel under it: it lay right already
    const was = player.niche.turned_from orelse player.dir;
    const on_heel = was != player.dir and !fight_form_pirate_gun.upright(was) and
        !fight_form_pirate_gun.upright(player.dir);
    if (on_heel and held.one.move == .swing) return;
    const now = player.mode_ticks;
    const gain = player.gain;
    const move = player.move;
    if (!fight_form_pirate_gun.tears(move, gain, now) and
        !fight_form_pirate_gun.tears(move, gain, now -| 2)) return;
    var ways: [swing.swept_ways]swing.Way = undefined;
    var n: usize = 0;
    for (0..swing.swept_ways) |k| {
        const back: u32 = @intCast((swing.swept_ways - 1 - k) * 2);
        if (back > now) continue;
        const then = now - back;
        const one = player_form_pirate.fighting(player, then);
        const grip = player_form_pirate.gripped(player, one) orelse continue;
        if (one.dir != held.one.dir) continue;
        const gone: f64 = fight_form_pirate_gun.way(move, gain, then) -
            fight_form_pirate_gun.way(move, gain, now);
        const ahead: f64 = if (held.gun.left) -gone else gone;
        var degrees = InHands.angle(player, seen.gun, one, grip.degrees);
        if (n > 0) {
            while (degrees - ways[n - 1].degrees > 180) degrees -= 360;
            while (degrees - ways[n - 1].degrees < -180) degrees += 360;
        }
        ways[n] = .{
            .hand = .{ held.feet[0] + ahead + grip.fist[0], held.feet[1] + grip.fist[1] },
            .degrees = degrees,
            .long = grip.long,
            .tears = fight_form_pirate_gun.tears(move, gain, then),
        };
        n += 1;
    }
    swing.swept(pen, held.gun.level, ways[0..n], held.feet[1]);
}

test {
    _ = @import("test_gun_drawn.zig");
}
