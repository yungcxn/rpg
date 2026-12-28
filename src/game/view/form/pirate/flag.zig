//! the pirate's flag as drawn on the world: cloth, pole, skull, its men, what they leave behind

const std = @import("std");
const palette = @import("palette");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Layer = @import("../../fight/Layer.zig");
const blink = @import("../../blink.zig");
const Ground = @import("Ground.zig");
const hand = @import("hand.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const trig = @import("engine:trig.zig");
const Flag = @import("../../../system/weapon/Flag.zig");
const Colours = @import("../../../system/weapon/Flag/Colours.zig");
const Crew = @import("../../../system/weapon/Flag/Crew.zig");
const Crewman = @import("../../../entity/Crewman.zig");
const Hood = @import("../../../entity/Hood.zig");
const Skull = @import("../../../system/weapon/Flag/Skull.zig");
const Scratch = @import("../../../art/form/cyborg/Scratch.zig");
const Cloth = @import("../../../art/form/pirate/flag/Cloth.zig");
const bulge = @import("../../../art/form/pirate/flag/Cloth/bulge.zig");
const flag_pole = @import("../../../art/form/pirate/flag/pole.zig");
const flag_ground = @import("../../../art/form/pirate/flag/ground.zig");
const crew_weapon = @import("../../../art/form/pirate/flag/crew_weapon.zig");
const FelledMan = @import("../../../art/form/pirate/FelledMan.zig");
const crew_weapon_skull = @import("../../../art/form/pirate/flag/crew_weapon/skull.zig");
const pirate_crew_pack = @import("../../../art/form/pirate/crew_pack.zig");
const player_form_pirate = @import("../../../player/form/pirate.zig");
const Color = palette.Color;

/// the most sprites a frame: the third level's sweep with its men out
pub const max_sprites = 3200;

const behind_him = -0.04;
const over_him = 0.04;
const under_all = 10_000;

pub fn add(sorted: *Sorted, game: *const Game, look: GameView, cam: [2]f32) void {
    const flag = &game.runs.flag;
    if (!flag.awake) return;
    const player = &game.player;
    // begin sets what it reads: a default would copy its whole 100 KB
    var layer: Layer = undefined;
    var scratch: Scratch = undefined;

    const feet = Colours.feet_of(player);
    layer.begin(cam);
    const ground: Ground = .of(game, cam);
    layer.floats = ground.has_water;
    on_ground(ground.earth(layer.pen()), flag);
    shades(ground.shade(layer.pen()), flag, game.tick);
    layer.put(sorted, cam[1] - under_all);

    // he is drawn between two ticks, what he holds goes with him
    const drawn = fixed.px_float(player.pos) - player.drawn_at(look.draw_t);
    const off: [2]f32 = .{ @round(-drawn[0]), @round(-drawn[1]) };
    const key: f32 = @floatCast(feet[1] + off[1]);
    const carries = flag.colours.cloth.hung and !blink.off(game);
    if (carries) if (Colours.held(player)) |held| {
        carried(sorted, &layer, game, held, cam, off, key, ground.has_water);
    };

    layer.begin(cam);
    layer.floats = ground.has_water;
    flag.colours.scraps.draw(ground.stands(layer.pen(), feet), .behind);
    layer.put(sorted, key + behind_him);
    layer.begin(cam);
    layer.floats = ground.has_water;
    flag.colours.scraps.draw(ground.stands(layer.pen(), feet), .before);
    bursts(ground.stands(layer.pen(), feet), flag);
    layer.put(sorted, key + over_him * 3);

    for (0..Crewman.most) |k| if (shown_man(&flag.crew, k, game.tick)) |man| {
        const one = &flag.crew.men[k];
        layer.begin(cam);
        if (one.phase == .scatters) {
            falls_apart(&layer, &scratch, ground, man, one.age / 2);
        } else crew_weapon.draw(layer.pen(), &scratch, man);
        const line = fixed.float_of(one.at[1]);
        hand.put_standing(&layer, sorted, line, line, ground.has_water);
    };
    if (shown_skull(&flag.skull)) |skull| {
        layer.begin(cam);
        layer.floats = ground.has_water;
        crew_weapon_skull.draw(layer.pen(), &scratch, skull);
        layer.put(sorted, fixed.float_of(flag.skull.at[1]) + 8);
    }
    for (&flag.hoods) |*hood| if (hood.left > 0 and game.mobs.alive(hood.mob)) {
        layer.begin(cam);
        layer.floats = ground.has_water;
        hooded(&layer, game, hood);
        layer.put(sorted, fixed.float_of(game.mobs.foot_y(hood.mob)) + 1);
    };
}

// 30 KB of him on the stack: gone before the next is drawn
noinline fn falls_apart(
    layer: *Layer,
    scratch: *Scratch,
    ground: Ground,
    man: crew_weapon.Man,
    age: u32,
) void {
    var felled: FelledMan = undefined;
    felled.break_up(scratch, man);
    felled.shade(ground.shade(layer.pen()), age);
    felled.draw(layer.pen(), age);
}

fn on_ground(pen: anytype, flag: *const Flag) void {
    for (&flag.colours.marks) |*mark| {
        if (!mark.live()) continue;
        const at = mark.at;
        switch (mark.kind) {
            .hem => flag_ground.mark(pen, at, mark.look, mark.level, mark.age, mark.seed),
            .gust => flag_ground.gust(pen, at, mark.level, mark.age, mark.seed),
            .torn => flag_ground.torn(pen, at, mark.look, mark.age, mark.seed, .{
                .spread = mark.size,
                .life = @floatFromInt(mark.life),
            }),
            .flames, .crown, .thorn => {},
        }
    }
    for (&flag.colours.seams, 0..) |*seam, k| if (seam.live) {
        const opened: ?u32 = if (seam.opened) |frames| frames else null;
        flag_ground.seam(pen, seam.at, seam.age, opened, @intCast(k + 1));
    };
    flag.colours.scraps.draw(pen, .ground);
}

fn shades(pen: anytype, flag: *const Flag, tick: u32) void {
    for (0..Crewman.most) |k| {
        if (flag.crew.men[k].phase == .scatters) continue;
        if (shown_man(&flag.crew, k, tick)) |man| crew_weapon.shade(pen, man);
    }
    if (shown_skull(&flag.skull)) |skull| crew_weapon_skull.shade(pen, skull);
}

// what stands or flies before him: the fire at the hem, behind the run, off a struck body
fn bursts(pen: anytype, flag: *const Flag) void {
    for (&flag.colours.marks) |*mark| if (mark.live()) switch (mark.kind) {
        .hem => if (mark.level == 3 and mark.age < flag_ground.mark_fire_life) {
            flag_ground.mark_fire(pen, mark.at, mark.look, mark.age, mark.seed);
        },
        .flames => flag_ground.flames(pen, mark.at, mark.look, mark.age, mark.seed, .{
            .count = 3,
            .spread = 5,
            .wide = 6,
            .high = 6,
            .life = Colours.flames_life,
        }),
        .crown => flag_ground.crown(pen, mark.at, mark.level, mark.size, mark.age, mark.seed),
        .thorn => flag_pole.draw_thorn(pen, mark.level - 1, mark.at, mark.look, mark.age),
        .gust, .torn => {},
    };
}

/// the pole draws its cloth together as it goes down through the water
const Furled = struct {
    pen: Layer.Pen,
    pole: f64,
    share: f64,

    pub fn put(furled: Furled, x: f64, y: f64, color: Color) void {
        const across = @round((x - furled.pole) * furled.share);
        furled.pen.put(furled.pole + across, y, color);
    }
};

fn carried(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    held: Cloth.Held,
    cam: [2]f32,
    off: [2]f32,
    key: f32,
    has_water: bool,
) void {
    const flag = &game.runs.flag;
    const player = &game.player;
    const cloth = &flag.colours.cloth;
    // the cloth moves every second tick, his fist each one
    const root = cloth.pole.fist;
    const lag = [2]f32{ @floatCast(held.fist[0] - root[0]), @floatCast(held.fist[1] - root[1]) };
    const grip = player_form_pirate.grip(player).?;

    const swung = [2]f32{ off[0] + @round(lag[0]), off[1] + @round(lag[1]) };
    hand.begin_held(layer, cam, swung, game);
    const dips = game.under.held_dips(player);
    if (dips == 0) cloth.draw(layer.pen()) else cloth.draw(Furled{
        .pen = layer.pen(),
        .pole = root[0],
        .share = @max(0.35, 1 - dips / 40),
    });
    flag_pole.draw_smear(layer.pen(), cloth);
    // facing up it hangs towards us, but where it lies over his back
    const before = player.dir == .up and !grip.behind;
    const depth: f32 = if (before) over_him else 2 * behind_him;
    hand.put_standing(layer, sorted, key + depth, key, has_water);

    hand.begin_held(layer, cam, off, game);
    flag_pole.draw(layer.pen(), .{
        .level = cloth.level,
        .fist = held.fist,
        .degrees = held.degrees,
        .long = held.long,
        .look = held.look,
        .soles = held.ground - player.hop_lift(),
    });
    if (!grip.behind) hand.fist(layer, player, held.fist);
    if (cloth.level == 2) cloth.draw_chain(layer.pen());
    if (Colours.swelling(player, flag)) |out| bulge.draw(layer.pen(), cloth, out);
    const pole_depth: f32 = if (grip.behind) behind_him else 2 * over_him;
    hand.put_standing(layer, sorted, key + pole_depth, key, has_water);
}

const stand_ticks = 96;
const step_px = 2.2;

/// him at his deed: its strip's frame, the smear of a blow
fn at_deed(out: crew_weapon.Man, one: *const Crewman) crew_weapon.Man {
    var shown = out;
    shown.move = switch (one.deed) {
        .stand, .feint => .stand,
        .walk => if (one.kind == .pike) .guardwalk else .walk,
        .guard => .guard,
        .upright => .upright,
        .aside => .aside,
        .back => .back,
        .cut => .cut,
        .low => .low,
        .thrust => .thrust,
        .chop => .chop,
    };
    if (one.deed == .walk) {
        const steps = @floor(fixed.float_of(one.walked) / step_px);
        shown.frame = @intFromFloat(steps - @floor(steps / 6) * 6);
        return shown;
    }
    if (one.deed == .stand) return shown.at_tick(one.age % stand_ticks);
    if (one.deed != .feint) {
        shown.stride = stride(one);
        return shown.at_tick(one.deed_age);
    }
    // half a cut: in with the blade up, down, out again
    if (one.deed_age >= 14) return shown.at_tick(0);
    shown.move = .cut;
    shown.frame = if (one.deed_age < 10) 0 else 2;
    return shown;
}

// px a strip frame he goes ahead in his blow, there on the tick it lands
fn stride(one: *const Crewman) f64 {
    const lands = one.deed.lands() orelse return 0;
    const gone = fixed.float_of((one.at[0] - one.from[0]) * one.ahead());
    return gone * 2 / @as(f64, @floatFromInt(std.math.clamp(one.deed_age, 1, lands)));
}

// null: nothing of him is seen
fn shown_man(crew: *const Crew, k: usize, tick: u32) ?crew_weapon.Man {
    const one = &crew.men[k];
    if (one.phase == .none or one.phase == .waits) return null;
    const who: pirate_crew_pack.Man = @fromBackingInt(@backingInt(one.kind));
    const level = @max(crew.level + 1, @backingInt(one.kind) + 1);
    const at = fixed.to_float(one.at);
    var out: crew_weapon.Man = .{
        .who = who,
        .level = level,
        .move = .stand,
        .feet = .{ at[0], at[1] },
        .left = one.left,
        .t = tick / 2,
        .seed = @intCast(k * 7 + 1),
    };
    switch (one.phase) {
        .none, .waits => unreachable,
        .climbs => {
            const u = @as(f64, @floatFromInt(one.age + 1)) / Crew.climb_ticks;
            out.climbed = @min(1, 0.1 + climb(u));
            if (one.age < 20) {
                out.move = .rise;
                out.frame = @intFromBool(one.age >= 14);
            }
        },
        .fights => {
            out = at_deed(out, one);
            out.up = lifted(one);
        },
        .leaves => {
            const sinks = Crew.sink_ticks[@intFromBool(crew.held)];
            out.move = .hands;
            const sunk: u2 = @intFromFloat(@min(3, share(one.age, sinks) * 4));
            out.tone = 1 + @as(u3, sunk);
            out.gone = share(one.age -| sinks, Crew.rags_ticks);
        },
        // no light in him any more: bones and cloth
        .scatters => out.tone = 2,
    }
    return out;
}

fn share(ticks: u16, whole: u16) f64 {
    return @min(1, @as(f64, @floatFromInt(ticks)) / @as(f64, @floatFromInt(whole)));
}

// a knee first, a breath, then up
fn climb(u: f64) f64 {
    if (u < 0.3) return u * 1.5;
    if (u < 0.55) return 0.45 + (u - 0.3) * 0.3;
    return 0.525 + (u - 0.55) * 1.06;
}

// the jump away and the hop under the axe
fn lifted(one: *const Crewman) f64 {
    const high: f64, const from: f64, const to: f64 = switch (one.deed) {
        .back => .{ 3, 0, 14 },
        .chop => .{ 4, 8, 24 },
        .stand, .walk, .guard, .upright, .aside => return 0,
        .feint, .cut, .low, .thrust => return 0,
    };
    const u = (@as(f64, @floatFromInt(one.deed_age)) - from) / (to - from);
    return if (u <= 0 or u >= 1) 0 else high * 4 * u * (1 - u);
}

fn shown_skull(one: *const Skull) ?crew_weapon_skull.Head {
    const falls = one.phase == .ash;
    if (!one.out() or (falls and one.age >= Skull.ash_ticks)) return null;
    const frame: u32 = one.age / 2;
    const sideways = one.dir == .left or one.dir == .right;
    const at = fixed.to_float(one.at);
    var out: crew_weapon_skull.Head = .{
        .level = if (one.lit) one.level + 1 else 1,
        .flight = flight_of(one),
        .facing = switch (one.dir) {
            .right, .left => .right,
            .up => .up,
            .down => .down,
        },
        .left = one.dir == .left,
        .frame = @intCast(if (one.lit) frame % 8 else @min(6, frame)),
        .feet = .{ at[0] + if (sideways) 0 else one.off, at[1] },
        .up = one.lift,
    };
    if (one.phase == .bites) {
        // it grinds: to and fro in the foe
        const rocks = trig.sin(@as(f64, @floatFromInt(frame)) * 0.95);
        out.feet[0] += rocks * 1.4;
        out.up += @abs(rocks);
    }
    if (falls) {
        const dead = @as(f64, @floatFromInt(frame + 1)) / crew_weapon_skull.ash_frames;
        out.up *= 1 - dead * dead;
        out.ash = @intCast(frame);
        // the jaw stays as the last bite left it
        out.frame = if (out.flight == .bite) ([3]u8{ 4, 0, 2 })[one.level] else 0;
    }
    return out;
}

fn flight_of(one: *const Skull) pirate_crew_pack.Flight {
    if (!one.lit) return .dark;
    if (one.phase == .bites or one.prey != null) return .bite;
    return if (one.phase == .flies and one.age < 16) .out else .fly;
}

fn hooded(layer: *Layer, game: *const Game, hood: *const Hood) void {
    const mobs = &game.mobs;
    const body = mobs.body_of(hood.mob);
    const middle = mobs.drawn_at(hood.mob) + fixed.to_float(mobs.middle(hood.mob) -
        mobs.pos[hood.mob]);
    const way: f64 = if (mobs.aim[hood.mob][0] < 0) -1 else 1;
    const top: f64 = @floatFromInt(body[1]);
    const head = [2]f64{ @round(middle[0]), top };
    flag_ground.hood(layer.pen(), head, .{ way, 0 }, game.runs.flag.crew.level + 1, hood.left / 2);
}

test "flag: he blinks after a hit and what he holds with him" {
    const t = std.testing;
    var buffers: Sorted.Buffers(max_sprites * 3, Ground.max_shades) = .{};
    var game = Game.init();
    game.player.form = .pirate;
    game.skilltree.set_blade_level(.flag, 3);
    for (0..30) |_| game.step(.empty);
    var drawn: [2]usize = undefined;
    for (&drawn, [2]u8{ 0, 4 }) |*n, cool| {
        game.vitals.hurt_cool = cool;
        try t.expectEqual(cool > 0, blink.off(&game));
        const at = fixed.px_float(game.player.pos);
        var sorted = buffers.sorted();
        add(&sorted, &game, .{ .draw_t = 1 }, .{ at[0] - 160, at[1] - 90 });
        n.* = sorted.n;
    }
    // the cloth and pole are most of what he shows, the rest is loose in the air
    try t.expect(drawn[0] > 100 and drawn[1] * 4 < drawn[0]);
}

test "flag: every move and level to the right with its men out, within its sprites" {
    try expect_room(@import("../../../system/test_util.zig"), .right);
}

test "flag: every move and level to the left with its men out, within its sprites" {
    try expect_room(@import("../../../system/test_util.zig"), .left);
}

test "flag: every move and level down with its men out, within its sprites" {
    try expect_room(@import("../../../system/test_util.zig"), .down);
}

test "flag: every move and level up with its men out, within its sprites" {
    try expect_room(@import("../../../system/test_util.zig"), .up);
}

fn expect_room(comptime test_util: type, dir: SheetStrip.Dir) !void {
    const t = std.testing;
    const health = @import("../../../player/health.zig");
    var buffers: Sorted.Buffers(max_sprites * 3, Ground.max_shades) = .{};
    var most: usize = 0;
    for (1..4) |level| {
        var game = Game.init();
        _ = test_util.mob_target(&game, 40);
        game.mobs.hp[0] = 60_000;
        game.player.form = .pirate;
        game.skilltree.set_blade_level(.flag, @intCast(level));
        game.player.dir = dir;
        for (0..900) |tick| {
            game.vitals.stamina = (health.Vitals{}).stamina;
            const down = switch (tick / 150 % 3) {
                0 => tick % 8 < 3,
                1 => tick % 150 < 90,
                else => tick % 150 < 60,
            };
            const heavy = tick / 150 % 3 == 1;
            const held = test_util.press(if (heavy) .heavy else .attack);
            game.step(if (down) held else .empty);
            const at = fixed.px_float(game.player.pos);
            var sorted = buffers.sorted();
            add(&sorted, &game, .{ .draw_t = 1 }, .{ at[0] - 160, at[1] - 90 });
            most = @max(most, sorted.n);
        }
    }
    errdefer std.debug.print("most {d}\n", .{most});
    try t.expect(most <= max_sprites and most * 2 > max_sprites);
}
