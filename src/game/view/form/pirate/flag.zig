//! the pirate's flag as drawn on the world: cloth, pole, skull, its men, what they leave behind

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Player = @import("../../../Player.zig");
const Layer = @import("../../fight/Layer.zig");
const blink = @import("../../blink.zig");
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
const crew_weapon_skull = @import("../../../art/form/pirate/flag/crew_weapon/skull.zig");
const body_ink = @import("../../../art/form/pirate/body_ink.zig");
const pirate_crew_pack = @import("../../../art/form/pirate/crew_pack.zig");
const pirate_pack = @import("../../../art/form/pirate/pack.zig");
const player_form_pirate = @import("../../../player/form/pirate.zig");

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

    layer.begin(cam);
    on_ground(&layer, flag);
    layer.put(sorted, cam[1] - under_all);

    // he is drawn between two ticks, what he holds goes with him
    const drawn = fixed.px_float(player.pos) - player.drawn_at(look.draw_t);
    const off: [2]f32 = .{ @round(-drawn[0]), @round(-drawn[1]) };
    const feet = Colours.feet_of(player);
    const key: f32 = @floatCast(feet[1] + off[1]);
    const carries = flag.colours.cloth.hung and !blink.off(game);
    if (carries) if (Colours.held(player)) |held| {
        carried(sorted, &layer, flag, player, held, cam, off, key);
    };

    layer.begin(cam);
    flag.colours.scraps.draw(layer.pen(), .behind);
    layer.put(sorted, key + behind_him);
    layer.begin(cam);
    flag.colours.scraps.draw(layer.pen(), .before);
    bursts(&layer, flag);
    layer.put(sorted, key + over_him * 3);

    for (0..Crewman.most) |k| if (flag.crew.men[k].phase != .none) {
        layer.begin(cam);
        man(&layer, &scratch, &flag.crew, k, game.tick);
        layer.put(sorted, fixed.float_of(flag.crew.men[k].at[1]));
    };
    if (flag.skull.out()) {
        layer.begin(cam);
        skull(&layer, &scratch, &flag.skull);
        layer.put(sorted, fixed.float_of(flag.skull.at[1]) + 8);
    }
    for (&flag.hoods) |*hood| if (hood.left > 0 and game.mobs.alive(hood.mob)) {
        layer.begin(cam);
        hooded(&layer, game, hood);
        layer.put(sorted, fixed.float_of(game.mobs.foot_y(hood.mob)) + 1);
    };
}

fn on_ground(layer: *Layer, flag: *const Flag) void {
    const pen = layer.pen();
    for (&flag.colours.marks) |*mark| if (mark.live()) switch (mark.kind) {
        .hem => flag_ground.mark(pen, mark.at, mark.look, mark.level, mark.age, mark.seed),
        .gust => flag_ground.gust(pen, mark.at, mark.level, mark.age, mark.seed),
        .torn => flag_ground.torn(pen, mark.at, mark.look, mark.age, mark.seed, .{
            .spread = mark.size,
            .life = @floatFromInt(mark.life),
        }),
        .flames, .crown, .thorn => {},
    };
    for (&flag.colours.seams, 0..) |*seam, k| if (seam.live) {
        const opened: ?u32 = if (seam.opened) |frames| frames else null;
        flag_ground.seam(pen, seam.at, seam.age, opened, @intCast(k + 1));
    };
    flag.colours.scraps.draw(pen, .ground);
}

// what stands or flies before him: the fire at the hem, behind the run, off a struck body
fn bursts(layer: *Layer, flag: *const Flag) void {
    const pen = layer.pen();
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

fn carried(
    sorted: *Sorted,
    layer: *Layer,
    flag: *const Flag,
    player: *const Player,
    held: Cloth.Held,
    cam: [2]f32,
    off: [2]f32,
    key: f32,
) void {
    const cloth = &flag.colours.cloth;
    // the cloth moves every second tick, his fist each one
    const root = cloth.pole.fist;
    const lag = [2]f32{ @floatCast(held.fist[0] - root[0]), @floatCast(held.fist[1] - root[1]) };
    const grip = player_form_pirate.grip(player).?;

    begin_off(layer, cam, .{ off[0] + @round(lag[0]), off[1] + @round(lag[1]) });
    cloth.draw(layer.pen());
    flag_pole.draw_smear(layer.pen(), cloth);
    // facing up it hangs towards us, but where it lies over his back
    const before = player.dir == .up and !grip.behind;
    const depth: f32 = if (before) over_him else 2 * behind_him;
    layer.put(sorted, key + depth);

    begin_off(layer, cam, off);
    flag_pole.draw(layer.pen(), .{
        .level = cloth.level,
        .fist = held.fist,
        .degrees = held.degrees,
        .long = held.long,
        .look = held.look,
        .soles = held.ground - player.hop_lift(),
    });
    if (!grip.behind) fist(layer, player, held.fist);
    if (cloth.level == 2) cloth.draw_chain(layer.pen());
    if (Colours.swelling(player, flag)) |out| bulge.draw(layer.pen(), cloth, out);
    const pole_depth: f32 = if (grip.behind) behind_him else 2 * over_him;
    layer.put(sorted, key + pole_depth);
}

fn begin_off(layer: *Layer, cam: [2]f32, off: [2]f32) void {
    layer.begin(.{ cam[0] - off[0], cam[1] - off[1] });
    layer.corner[0] += @intFromFloat(off[0]);
    layer.corner[1] += @intFromFloat(off[1]);
}

// his hand closed over what it holds, taken from his own body
fn fist(layer: *Layer, player: *const Player, at: [2]f64) void {
    const frame = player_form_pirate.shown(player).frame();
    const table = &pirate_pack.table;
    var px: body_ink.Px = undefined;
    px.read(table.body[frame], table.foot[frame]);
    const hand = table.hand[frame];
    const pen = layer.lit_pen();
    var y: i32 = -2;
    while (y <= 2) : (y += 1) {
        var x: i32 = -2;
        while (x <= 1) : (x += 1) {
            const corner = (x == -2 or x == 1) and @abs(y) == 2;
            if (corner) continue;
            const color = px.at(hand[0] + x, hand[1] + y);
            const across: f64 = @floatFromInt(if (player.dir == .left) -x - 1 else x);
            pen.put(at[0] + across, at[1] + @as(f64, @floatFromInt(y)), color);
        }
    }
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

fn man(layer: *Layer, scratch: *Scratch, crew: *const Crew, k: usize, tick: u32) void {
    const one = &crew.men[k];
    if (one.phase == .waits) return;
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
        .none, .waits => return,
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
        .scatters => {
            out.move = .hands;
            out.tone = 4;
            out.gone = share(one.age, Crew.scatter_ticks / 2);
        },
    }
    crew_weapon.draw(layer.pen(), scratch, out);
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

fn skull(layer: *Layer, scratch: *Scratch, one: *const Skull) void {
    const falls = one.phase == .ash;
    if (falls and one.age >= Skull.ash_ticks) return;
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
    crew_weapon_skull.draw(layer.pen(), scratch, out);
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
    var buffers: Sorted.Buffers(max_sprites * 3, 0) = .{};
    var game = Game.init();
    game.player.form = .pirate;
    game.skilltree.hats.set(.tricorn, 3);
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
    var buffers: Sorted.Buffers(max_sprites * 3, 0) = .{};
    var most: usize = 0;
    for (1..4) |level| {
        var game = Game.init();
        _ = test_util.mob_target(&game, 40);
        game.mobs.hp[0] = 60_000;
        game.player.form = .pirate;
        game.skilltree.hats.set(.tricorn, @intCast(level));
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
