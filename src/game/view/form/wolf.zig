//! the werewolf beside his body: his weapon's other layers, the claws in the foes, torn ground

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const cell = @import("engine:sheet/cell.zig");
const daylight = @import("engine:daylight.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../Game.zig");
const stored = @import("../../art/base/stored.zig");
const wolf_pack = @import("../../art/form/wolf/pack.zig");
const fight_form_wolf = @import("../../fight/form/wolf.zig");
const player_form_wolf = @import("../../player/form/wolf.zig");
const lighting = @import("../../world/lighting.zig");
const Status = @import("../../entity/Status.zig");
const Claws = @import("../../system/weapon/Claws.zig");
const key_bias = @import("../key_bias.zig");
const view_form_wolf_night = @import("wolf/night.zig");
const view_form_wolf_jaw = @import("wolf/jaw.zig");
const view_form_wolf_tree = @import("wolf/tree.zig");
const view_form_wolf_bone = @import("wolf/bone.zig");
const view_form_wolf_howl = @import("wolf/howl.zig");
const view_form_wolf_ring = @import("wolf/ring.zig");
const view_form_wolf_swap = @import("wolf/swap.zig");
const view_form_wolf_change = @import("wolf/change.zig");

pub const light = view_form_wolf_change.light;

/// him or what he carries, from dusk on in its own colours: he holds no lantern
pub fn by_night(drawn: layout.Sprite, hour: f32) layout.Sprite {
    return if (daylight.luma(lighting.ambient(hour)) < dusk_sky) cell.unlit(drawn) else drawn;
}
// under a darker sky the shade alone turns his dark fur to ink
const dusk_sky = 0.46;

/// what he tore, threw and left behind: it lies and flies apart from him
pub fn add_field(sorted: *Sorted, game: *const Game) void {
    const player = &game.player;
    if (game.runs.claws.awake) add_claws(sorted, game);
    if (game.runs.jaw.awake) add_marks(sorted, .jawfx, &game.runs.jaw.traces);
    view_form_wolf_night.add(sorted, &game.runs.night, game.tick);
    if (game.runs.tree.awake) add_marks(sorted, .treefx, &game.runs.tree.traces);
    view_form_wolf_tree.add(sorted, &game.runs.tree, player);
    if (game.runs.bone.awake) add_marks(sorted, .bonefx, &game.runs.bone.traces);
    view_form_wolf_bone.add(sorted, &game.runs.bone);
    view_form_wolf_howl.add_field(sorted, &game.runs.howl);
    if (game.runs.ring.awake) {
        add_marks(sorted, .ringfx, &game.runs.ring.ways);
        add_marks(sorted, .ringfx, &game.runs.ring.traces);
    }
    view_form_wolf_ring.add(sorted, game);
    if (game.runs.swap.awake) {
        add_marks(sorted, .swapfx, &game.runs.swap.traces);
        view_form_wolf_swap.add(sorted, &game.runs.swap, player, game.tick);
    }
    view_form_wolf_change.add(sorted, &game.change);
}

pub fn add(
    sorted: *Sorted,
    game: *const Game,
    _: f32,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const player = &game.player;
    if (player.drawn_id() == .wolf) {
        const now = player_form_wolf.shown(player);
        const flip = player_form_wolf.mirrored(player);
        // his body's own feet: a hop lifts what he carries with him
        const own = now.body();
        const of_night = now.sheet == .night;
        const of_jaw = now.sheet == .jaw;
        const of_tree = now.sheet == .tree;
        const dark = player.beast.dark;
        const at = if (own) |piece| under(body, piece, flip) else stored.stand(body);
        const look = now.look();
        for (look.all()) |piece| {
            if (piece.layer == now.own_layer) continue;
            const count = player.beast.how.count;
            if (of_jaw and !view_form_wolf_jaw.shows(look.all(), piece.layer, count)) continue;
            if (now.sheet == .bone and !view_form_wolf_bone.shows(player, piece.layer)) continue;
            if (now.sheet == .morph) {
                const nudge = view_form_wolf_change.layer_key(player, piece.layer) orelse continue;
                const part = player_form_wolf.worn_piece(player, piece, at);
                sorted.add_keyed(part, feet_key + nudge);
                continue;
            }
            const tree_part: view_form_wolf_tree.Part = if (of_tree)
                view_form_wolf_tree.part_of(&game.runs.tree, piece.layer, player.beast.how.count)
            else
                .shown;
            if (tree_part == .hidden) continue;
            const key = feet_key + if (tree_part == .behind)
                -key_bias.sword_front
            else
                key_bias.sword_front;
            const of_change: view_form_wolf_night.Part = if (now.sheet == .swap)
                view_form_wolf_swap.part_of(piece.layer)
            else
                .plain;
            const part = if (of_night)
                view_form_wolf_night.part_of(piece.layer, dark)
            else
                of_change;
            switch (part) {
                .none => {},
                .plain => sorted.add_keyed(
                    by_night(player_form_wolf.worn_piece(player, piece, at), game.hour()),
                    key,
                ),
                .burns => sorted.add_keyed(
                    cell.unlit(player_form_wolf.worn_piece(player, piece, at)),
                    key,
                ),
                .stars => {
                    if (!dark) view_form_wolf_night.stars(
                        sorted,
                        piece,
                        at,
                        flip,
                        now.level,
                        game.tick,
                        key,
                    );
                },
            }
        }
    }
    if (game.runs.jaw.awake) {
        const key = feet_key + key_bias.sword_front;
        const level = fight_form_wolf.level_of(player.beast.held.levels, .jaw);
        view_form_wolf_jaw.add_chain(sorted, &game.runs.jaw.chain, level, key);
    }
    view_form_wolf_howl.add(sorted, &game.runs.howl, player, feet_key);
}

/// a small foe thrown up is off the ground
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    const runs = &game.runs;
    sprite.* = cell.off_ground(sprite.*, @max(
        runs.jaw.lifts.height(i, game.tick),
        runs.tree.lifts.height(i, game.tick),
        runs.bone.height(i, game.tick),
        runs.howl.lifts.height(i, game.tick),
        runs.ring.height(i),
        runs.driven.lifts.height(i, game.tick),
        runs.arm.height(i, game.tick),
        runs.irons.height(i, game.tick),
        runs.gallows.height(i, game.tick),
        runs.candelabra.height(i, game.tick),
        runs.plough.height(i, game.tick),
        runs.casket.height(i, game.tick),
        runs.mantis.height(i, game.tick),
        runs.lure.height(i, game.tick),
        runs.colony.height(i, game.tick),
        runs.plumb.height(i, game.tick),
        runs.shard.height(i, game.tick),
        game.statuses.lift.height(.mob(i)),
        runs.nerve.height(i, game.tick),
    ));
}

// the ground point a drawn piece stands on
fn under(drawn: layout.Sprite, piece: wolf_pack.Piece, flip: bool) [2]f32 {
    const corner = stored.stand(drawn);
    const x: f32 = @floatFromInt(piece.foot[0]);
    const up: f32 = @floatFromInt(piece.foot[1]);
    return .{ corner[0] + if (flip) -x else x, corner[1] - up };
}

fn add_marks(sorted: *Sorted, comptime sheet: wolf_pack.Sheet, marks: anytype) void {
    const turf = comptime wolf_pack.layer_named(sheet, "turf").?;
    const turf_far = comptime wolf_pack.layer_named(sheet, "turffar") orelse turf;
    for (&marks.all) |*mark| {
        const frame = mark.frame() orelse continue;
        const at = fixed.px_float(mark.at);
        if (mark.up) |up| {
            const raised = [2]f32{ at[0], at[1] - @as(f32, @floatFromInt(up)) };
            add_frame(sorted, frame, raised, mark.flip, at[1] + key_bias.shot);
        } else for (wolf_pack.pieces(frame)) |piece| {
            if (!mark.grass and (piece.layer == turf or piece.layer == turf_far)) continue;
            const torn = player_form_wolf.placed_piece(piece, at, mark.flip);
            sorted.add_ground(cell.flat(torn));
        }
    }
}

fn add_claws(sorted: *Sorted, game: *const Game) void {
    const claws = &game.runs.claws;
    add_marks(sorted, .clawfx, &claws.traces);
    for (&claws.flung) |*claw| {
        if (!claw.live()) continue;
        const at = fixed.px_float(claw.ground());
        const frame = &wolf_pack.frames[claw.picture().first];
        add_frame(sorted, frame, .{ at[0], at[1] - claw.up() }, false, at[1]);
    }
    add_stuck(sorted, game);
}

// the claws left in each foe, they move with it
fn add_stuck(sorted: *Sorted, game: *const Game) void {
    const strip = wolf_pack.Of(.clawfx).strip(.claw, game.runs.claws.level + 1, .right);
    for (0..game.mobs.n) |i| {
        const stuck = game.statuses.stacks(Status.Carrier.mob(i), .clawed);
        if (stuck == 0 or !game.mobs.alive(i)) continue;
        const middle = fixed.px_float(game.mobs.drawn_middle(i));
        const key = fixed.float_of(game.mobs.foot_y(i)) + key_bias.sword_front;
        for (Claws.spots[0..stuck], 0..) |spot, nth| {
            const at = [2]f32{
                middle[0] + @as(f32, @floatFromInt(spot[0])),
                middle[1] + @as(f32, @floatFromInt(spot[1])),
            };
            add_frame(sorted, &wolf_pack.frames[strip.first + nth], at, false, key);
        }
    }
}

fn add_frame(
    sorted: *Sorted,
    frame: *const wolf_pack.Frame,
    at: [2]f32,
    flip: bool,
    key: f32,
) void {
    for (wolf_pack.pieces(frame)) |piece| {
        sorted.add_keyed(player_form_wolf.placed_piece(piece, at, flip), key);
    }
}

test "a swipe draws its smear before him, a foe carries each claw left in it" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.form = .wolf;
    const draw = struct {
        fn count(of: *const Game) usize {
            var room: Sorted.Buffers(64, 64) = .{};
            var out = room.sorted();
            const player_look = @import("../../player/look.zig");
            const figure = player_look.sprite(&of.player);
            add_field(&out, of);
            add(&out, of, 0, player_look.drawn(&of.player, figure), 0);
            return out.n;
        }
    }.count;
    try t.expectEqual(0, draw(&game));
    game.player.mode = .attack;
    game.player.move = .light1;
    var smeared = false;
    for (0..24) |tick| {
        game.player.mode_ticks = @intCast(tick);
        smeared = smeared or draw(&game) > 0;
    }
    try t.expect(smeared);
    game.player.mode = .idle;
    game.runs.claws.awake = true;
    for (1..4) |stuck| {
        _ = game.statuses.inflict(0, .clawed, 5, 1);
        try t.expectEqual(stuck, draw(&game));
    }
}

test "he keeps his own colours from dusk on, by day the light falls on him" {
    const lit: layout.Sprite = .{ .x = 0, .y = 0, .cell = 0, .size = 0 };
    try std.testing.expectEqual(lit, by_night(lit, 12));
    try std.testing.expectEqual(cell.unlit(lit), by_night(lit, 23));
}

test "a foe thrown up by him, or by the cyborg, leaves its shadow on the ground" {
    const t = std.testing;
    const cull = @import("engine:cull.zig");
    var game = Game.init_plain();
    const size: u32 = @bitCast(layout.Size{});
    const stood: layout.Sprite = .{ .x = 40, .y = 60, .cell = 0, .size = size };
    game.runs.jaw.lifts.up(2, game.tick, 20, 20);
    game.runs.rockets.tosses.list[0] = .{ .live = true, .mob = 2, .up = 20, .ticks = 20 };
    game.statuses.spin.whirls[3].perch = 9;
    game.tick += 10;
    for ([_]*const fn (*const Game, usize, *layout.Sprite) void{
        lift,
        @import("cyborg/rockets.zig").lift,
        @import("cyborg/drill.zig").lift,
    }) |raise| {
        var thrown = stood;
        raise(&game, 2, &thrown);
        try t.expect(thrown.y < stood.y);
        try t.expectEqual(cull.feet(stood), cull.feet(thrown));
    }
}
