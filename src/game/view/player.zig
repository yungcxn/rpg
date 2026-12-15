//! the player as sprites: body, vampire eyes, sword overlay, held lantern, carried thing, wading

const std = @import("std");
const overworld = @import("../overworld.zig");
const Game = @import("../Game.zig");
const View = @import("../View.zig");
const Player = @import("../Player.zig");
const world_flora = @import("../world/flora.zig");
const Sorted = @import("Sorted.zig");
const systems_world_lantern = @import("../systems/world/lantern.zig");
const player_carry = @import("player/carry.zig");
const fight_rewind = @import("fight/rewind.zig");
const player_vampire = @import("player/vampire.zig");
const fx_particles = @import("../fx/particles.zig");
const fx_particles_kinds = @import("../fx/particles/kinds.zig");
const fight_combat = @import("../fight/combat.zig");
const fight_wellchain = @import("fight/wellchain.zig");
const art_base_blade_pack = @import("../art/base/blade_pack.zig");
const art_forms_cyborg = @import("../art/forms/cyborg.zig");
const art_base_ink = @import("../art/base/ink.zig");
const art_player = @import("../art/player.zig");
const art_base_sheet = @import("../art/base/sheet.zig");
const blade_room = @import("blade_room");
const art_props = @import("../art/props.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const SystemsWeaponsGlowy = @import("../systems/weapons/Glowy.zig");
const SystemsWeaponsWellchain = @import("../systems/weapons/Wellchain.zig");
const CardsWorn = @import("../cards/Worn.zig");
const world_grid = @import("../world/grid.zig");
const player_look = @import("../player/look.zig");

// the body's 48 px frame in the overlay: its corner from the body cell
const frame_offset = [2]f32{ -engine_shaders_layout.tile_px, -engine_shaders_layout.tile_px / 2 };

comptime {
    if (art_base_blade_pack.FeetX != @FieldType(engine_shaders_layout.Size, "feet_x")) {
        @compileError("pack feet x: Size's");
    }
    if (art_base_blade_pack.FeetUp != @FieldType(engine_shaders_layout.Size, "feet_up")) {
        @compileError("pack feet up: Size's");
    }
}

fn sword_sprite(
    player: *const Player,
    look: art_player.sword.BladeLook,
    figure: engine_shaders_layout.Sprite,
) ?engine_shaders_layout.Sprite {
    // turning through the facings, the left one's trail comes from below: its frame is the other
    const swung = player.swing_phase();
    const rounds = player_look.pose(player).rounds;
    const turning = player.mode == .attack and rounds > 0 and (swung == 1 or swung == 2);
    const phase: u32 = phase: {
        if (!turning) break :phase swung;
        if (player_look.shown_dir(player) == .left) break :phase 2;
        break :phase 1;
    };
    return blade_at(
        player,
        player_look.blade_block(player),
        player_look.smeared(player),
        look,
        figure,
        phase,
        .{ 0, 0 },
    );
}

// Shears' off hand blade: the far hand's but facing down
fn off_sprite(
    player: *const Player,
    look: art_player.sword.BladeLook,
    figure: engine_shaders_layout.Sprite,
) ?engine_shaders_layout.Sprite {
    const block = player_look.off_blade(player) orelse return null;
    return blade_at(player, block, null, look, figure, player.swing_phase(), .{ 0, 0 });
}

// the blade's frame of `phase`, moved by `shift` px (a chain head the game holds elsewhere)
fn blade_at(
    player: *const Player,
    block: art_player.sword.Source,
    own_smear: ?art_player.sword.Source,
    look: art_player.sword.BladeLook,
    figure: engine_shaders_layout.Sprite,
    phase: u32,
    shift: [2]f32,
) ?engine_shaders_layout.Sprite {
    // a scroll is read aloud, no blade comes out (the body strips hold the roll)
    const bladeless = player.mode != .attack or player.fighter() == .strikes or
        player.shape().arms or player.casts();
    if (bladeless) return null;
    const shown = art_player.sword.frame(
        block,
        own_smear,
        look,
        player_look.shown_dir(player),
        phase,
    ) orelse return null;
    var cell: engine_shaders_layout.Cell = @bitCast(shown.cell);
    cell.flip = player_look.shown_dir(player) == .left;

    const corner = cell_corner(player, figure);
    const box_w = @as(u32, shown.w) * engine_shaders_layout.tile_px;
    const cell_w = blade_room.cell_px[0];
    const box_x = if (cell.flip) cell_w - shown.at[0] - box_w else shown.at[0];
    const x = corner[0] + @as(f32, @floatFromInt(box_x)) + @round(shift[0]);
    const y = corner[1] + @as(f32, @floatFromInt(shown.at[1])) + @round(shift[1]);
    const sprite = engine_sheet_cell.sprite(x, y, @bitCast(cell), shown.w, shown.h);
    const feet = box_feet(shown);
    const feet_x: art_base_blade_pack.FeetX = @intCast(if (cell.flip) -feet[0] else feet[0]);
    return engine_sheet_cell.feet_x(engine_sheet_cell.feet_up(sprite, @intCast(feet[1])), feet_x);
}

// a blade's charge come full: a star twinkles on its tip, a step every `glint_step_ticks`
const glint_steps = [_]fx_particles_kinds.Shape{ .dot, .plus, .star, .star, .plus, .dot };
const glint_step_ticks = 2;

fn charge_glint(
    player: *const Player,
    look: art_player.sword.BladeLook,
    figure: engine_shaders_layout.Sprite,
) ?engine_shaders_layout.Sprite {
    const since = player.charge_full_for() orelse return null;
    const step = since / glint_step_ticks;
    if (step >= glint_steps.len) return null;
    const dir = player_look.shown_dir(player);
    const shown = art_player.sword.frame(
        player_look.blade_block(player),
        null,
        look,
        dir,
        player.swing_phase(),
    ) orelse return null;
    const cell_w = blade_room.cell_px[0];
    const tip_x = if (dir == .left) cell_w - 1 - shown.tip[0] else shown.tip[0];
    const corner = cell_corner(player, figure);
    const cell = fx_particles.shape_cell(glint_steps[step], .snow, true);
    return engine_sheet_cell.sprite(
        corner[0] + @as(f32, @floatFromInt(tip_x)) - fx_particles.origin[0],
        corner[1] + @as(f32, @floatFromInt(shown.tip[1])) - fx_particles.origin[1],
        cell,
        1,
        1,
    );
}

// the blade cell's top left corner, the left facing mirrored about the body's frame
fn cell_corner(player: *const Player, figure: engine_shaders_layout.Sprite) [2]f32 {
    const room = blade_room.room;
    const before = if (player_look.shown_dir(player) == .left) room.right else room.left;
    const frame_left = figure.x + player_look.overhang(player) + frame_offset[0];
    const x = frame_left - @as(f32, @floatFromInt(before));
    return .{ x, figure.y + frame_offset[1] - @as(f32, @floatFromInt(room.up)) };
}

// the body's feet from a right facing box: px right of its middle, px above its bottom
fn box_feet(shown: art_player.sword.Shown) [2]i32 {
    const at = [2]i32{ @intCast(shown.at[0]), @intCast(shown.at[1]) };
    const middle = at[0] + @as(i32, shown.w) * (engine_shaders_layout.tile_px / 2);
    const bottom = at[1] + @as(i32, shown.h) * engine_shaders_layout.tile_px;
    return .{ blade_room.feet[0] - middle, bottom - blade_room.feet[1] };
}

// the player's attack ticks on to phase f, false when its move never shows it
fn at_phase(player: *Player, phase: usize) bool {
    player.mode_ticks = 0;
    while (player.mode_ticks < 1000) : (player.mode_ticks += 1) {
        if (player.swing_phase() == phase) return true;
    }
    return false;
}

test "the sword overlay stands on the player's feet (its shadow and light count from there)" {
    var game = Game.init();
    game.player.mode = .attack;
    const dirs = [_]EngineSheetStrip.Dir{ .right, .left, .down, .up };
    for (dirs) |dir| for (0..art_player.sword.frames) |phase| {
        game.player.dir = dir;
        if (!at_phase(&game.player, phase)) continue;
        const figure = player_look.sprite_at(&game.player, 0);
        const blade = sword_sprite(&game.player, 0, figure) orelse continue;
        const size: engine_shaders_layout.Size = @bitCast(blade.size);
        try std.testing.expect(!size.flat);
        const feet_up: f32 = @floatFromInt(size.feet_up);
        const blade_feet = engine_cull.bottom(blade) - feet_up;
        try std.testing.expectEqual(engine_cull.bottom(figure), blade_feet);
        if (dir == .down or dir == .up) continue;
        const middle =
            blade.x + @as(f32, @floatFromInt(size.w)) * engine_shaders_layout.tile_px / 2;
        const feet_x: f32 = @floatFromInt(size.feet_x);
        try std.testing.expectEqual(figure.x + engine_shaders_layout.tile_px / 2, middle + feet_x);
    };
}

test "every packed blade frame's feet fit the sprite's feet fields, either facing" {
    const facings = [_]EngineSheetStrip.Dir{ .right, .down, .up };
    const sources = art_base_blade_pack.names.len;
    for (0..sources) |source| for (0..blade_room.looks) |look_index| for (facings) |dir| {
        for (0..art_player.sword.frames) |frame| {
            const look: art_player.sword.BladeLook = @intCast(look_index);
            const shown = art_player.sword.frame(
                @intCast(source),
                null,
                look,
                dir,
                @intCast(frame),
            ) orelse
                continue;
            const feet = box_feet(shown);
            const x_most = std.math.maxInt(art_base_blade_pack.FeetX);
            try std.testing.expect(feet[0] >= -x_most and feet[0] <= x_most);
            try std.testing.expect(feet[1] >= std.math.minInt(art_base_blade_pack.FeetUp));
            try std.testing.expect(feet[1] <= std.math.maxInt(art_base_blade_pack.FeetUp));
        }
    };
}

test "a charge come full glints on its blade's tip in every facing, then stops" {
    var game = Game.init();
    const player = &game.player;
    const no_glint: ?engine_shaders_layout.Sprite = null;
    player.mode = .attack;
    player.move = .charge;
    player.charge_from = .light1;
    for ([_]fight_combat.Weapon{
        .hedgecutter,
        .bridgebreaker,
        .glowy,
        .moon,
        .wellchain,
    }) |weapon| {
        player.weapon = weapon;
        for ([_]EngineSheetStrip.Dir{ .right, .left, .down, .up }) |dir| {
            player.dir = dir;
            player.mode_ticks = fight_combat.charge_full - 1;
            const figure = player_look.sprite_at(player, 0);
            try std.testing.expectEqual(no_glint, charge_glint(player, 0, figure));
            player.mode_ticks = fight_combat.charge_full + 2 * glint_step_ticks;
            const glint = charge_glint(player, 0, figure).?;
            const blade = sword_sprite(player, 0, figure).?;
            const cell: engine_shaders_layout.Cell = @bitCast(blade.cell);
            const size: engine_shaders_layout.Size = @bitCast(blade.size);
            const box_w = @as(usize, size.w) * engine_shaders_layout.tile_px;
            const in_x: usize = @intFromFloat(glint.x + fx_particles.origin[0] - blade.x);
            const in_y: usize = @intFromFloat(glint.y + fx_particles.origin[1] - blade.y);
            const sheet_x = @as(usize, cell.tx) * engine_shaders_layout.tile_px +
                if (cell.flip) box_w - 1 - in_x else in_x;
            const sheet_y = @as(usize, cell.ty) * engine_shaders_layout.tile_px + in_y;
            try std.testing.expect(art_base_sheet.pixel(sheet_x, sheet_y) != 0);
            player.mode_ticks = fight_combat.charge_full + glint_steps.len * glint_step_ticks;
            try std.testing.expectEqual(no_glint, charge_glint(player, 0, figure));
        }
    }
}

// the lowest inked px of a frame's box, from the box's top (the sheet's ink per tile)
fn ink_bottom(shown: art_player.sword.Shown) ?u32 {
    const cell: engine_shaders_layout.Cell = @bitCast(shown.cell);
    var row: u32 = shown.h;
    while (row > 0) {
        row -= 1;
        var lowest: ?u32 = null;
        for (0..shown.w) |col| {
            const ink = art_base_ink.tile(cell.tx + col, cell.ty + row);
            if (ink.y1 > ink.y0) lowest = @max(lowest orelse 0, ink.y1);
        }
        if (lowest) |y| return row * engine_shaders_layout.tile_px + y;
    }
    return null;
}

test "facing up no blade reaches below the feet: behind the body it reads as through it" {
    const sources = art_base_blade_pack.names.len;
    const frames = art_player.sword.frames;
    for (0..sources) |source| for (0..blade_room.looks) |look_index| for (0..frames) |frame| {
        const look: art_player.sword.BladeLook = @intCast(look_index);
        const shown = art_player.sword.frame(
            @intCast(source),
            null,
            look,
            .up,
            @intCast(frame),
        ) orelse continue;
        const bottom = ink_bottom(shown) orelse continue;
        const under = @as(i32, @intCast(shown.at[1] + bottom)) - blade_room.feet[1];
        if (under > 0) std.debug.print("{s} look {d} frame {d}: {d} px under\n", .{
            art_base_blade_pack.names[source], look_index, frame, under,
        });
        try std.testing.expect(under <= 0);
    };
}

test "every blade frame's box lies in the blade cell at its place, the left facing mirrored" {
    var game = Game.init();
    game.player.mode = .attack;
    const dirs = [_]EngineSheetStrip.Dir{ .right, .left, .down, .up };
    for (dirs) |dir| for (0..art_player.sword.frames) |phase| {
        game.player.dir = dir;
        if (!at_phase(&game.player, phase)) continue;
        const figure = player_look.sprite_at(&game.player, 0);
        const corner = cell_corner(&game.player, figure);
        const frame_left = figure.x + player_look.overhang(&game.player) + frame_offset[0];
        const room = blade_room.room;
        const before: f32 = @floatFromInt(if (dir == .left) room.right else room.left);
        const up: f32 = @floatFromInt(room.up);
        try std.testing.expectEqual(frame_left - before, corner[0]);
        try std.testing.expectEqual(figure.y + frame_offset[1] - up, corner[1]);
        const blade = sword_sprite(&game.player, 0, figure) orelse continue;
        const size: engine_shaders_layout.Size = @bitCast(blade.size);
        const cell_px: [2]f32 = .{
            @floatFromInt(blade_room.cell_px[0]),
            @floatFromInt(blade_room.cell_px[1]),
        };
        try std.testing.expect(blade.x >= corner[0] and blade.y >= corner[1]);
        const box = [2]f32{
            @floatFromInt(size.w * engine_shaders_layout.tile_px),
            @floatFromInt(size.h * engine_shaders_layout.tile_px),
        };
        try std.testing.expect(blade.x + box[0] <= corner[0] + cell_px[0]);
        try std.testing.expect(blade.y + box[1] <= corner[1] + cell_px[1]);
    };
}

const blink_ticks = 4;
const Stance = struct { figure: engine_shaders_layout.Sprite, feet_key: f32 };

fn stance(player: *const Player, look: View) Stance {
    const on_ground = player_look.sprite_at(player, look.draw_t);
    var figure = on_ground;
    figure.y -= player.hop_lift();
    return .{ .figure = figure, .feet_key = engine_cull.bottom(on_ground) };
}

const behind_player = 0.01;

// the dash's afterimages as picked: tinted silhouettes of the lean where the body was, drawn
// between ticks like the body; the dither that thins the older ones is baked in their cells
fn add_afterimages(sorted: *Sorted, player: *const Player, draw_t: f32, feet_key: f32) void {
    if (player.form != .cyborg) return;
    var found: [Player.trail_ticks / Player.trail_gap]@Vector(2, f32) = undefined;
    const width = art_forms_cyborg.afterimage_w;
    const centered = @as(f32, @floatFromInt(width - 1)) * engine_shaders_layout.tile_px / 2;
    for (player.afterimages(&found, draw_t), 0..) |was, i| {
        const cell = art_forms_cyborg.afterimage(player.dir, i);
        const ghost = engine_sheet_cell.sprite(
            was[0] - centered,
            was[1] - engine_shaders_layout.tile_px,
            cell,
            width,
            width,
        );
        const age: f32 = @floatFromInt(i + 1);
        const key = feet_key + was[1] - player.pos[1] - behind_player * age;
        sorted.add_keyed(ghost, key);
    }
}

pub fn add(sorted: *Sorted, game: *const Game, look: View) world_flora.Wade {
    const bias = Sorted.key_bias;
    const here = stance(&game.player, look);
    const figure = here.figure;
    const feet_key = here.feet_key;
    // the hurt blink stops with the world: the body rides the rewind seen
    const blinked = game.vitals.hurt_cool > 0 and game.vitals.hurt_cool / blink_ticks % 2 == 1;
    const shown = !blinked or game.worn.rewind.holding();
    const wade = CardsWorn.wade(&game.player);

    if (wade.kind != .none) {
        sorted.add_keyed(world_flora.parted(wade), feet_key + bias.wade_back);
        const body: engine_shaders_layout.Size = @bitCast(figure.size);
        const player = &game.player;
        const stepping = player.mode == .walk or player.mode == .run;
        const half_steps = player_look.frame(player) * 2 / player_look.strip(player).frames % 2;
        const rustle: u1 = if (stepping) @intCast(half_steps) else 0;
        if (shown) for (0..body.w) |object| {
            const x = figure.x + @as(f32, @floatFromInt(object * engine_shaders_layout.tile_px));
            const front = world_flora.front(wade, x, feet_key, rustle);
            sorted.add_keyed(front, feet_key + bias.wade_front);
        };
    }

    if (game.worn.soul.shown()) |soul| sorted.add_keyed(soul, engine_cull.bottom(soul));
    fight_rewind.add(sorted, &game.worn.rewind, look.draw_t);
    if (shown) {
        add_afterimages(sorted, &game.player, look.draw_t, feet_key);
        const body = player_carry.body(
            &game.player,
            &game.carry,
            figure,
        ) orelse player_look.drawn(&game.player, figure);
        sorted.add_keyed(body, feet_key);
        player_vampire.add(sorted, game, body, feet_key);
        const dir = player_look.shown_dir(&game.player);
        const side = dir == .left or dir == .right;
        const wound = game.player.swing_phase() == 0;
        const behind = dir == .up or (wound and switch (player_look.pose(&game.player).wound) {
            .side => side,
            .before => false,
            .behind => true,
        });
        const blade_key = feet_key + if (behind) bias.sword_behind else bias.sword_front;
        if (game.player.fighter() == .wellchain and game.player.mode == .attack) {
            add_chain(sorted, game, figure, blade_key);
        } else if (SystemsWeaponsGlowy.thrown(&game.shots) != null and
            player_look.pose(&game.player).arc != .glowy_throw)
        {
            // the blade flies (view/fight/effects.zig add_thrown): the hand is bare; the throw's
            // own frames past the coil hold only the hand's whip
        } else if (game.runs.boulderhead.rolling(&game.player)) {
            // shortcut: the mast is not drawn while its millstone rolls on the rope (the look is
            // mast and stone in one), a mast alone look when Boulderhead gets one
        } else if (sword_sprite(&game.player, game.blade_look(), figure)) |blade| {
            sorted.add_keyed(blade, blade_key);
            const glint = charge_glint(&game.player, game.blade_look(), figure);
            if (glint) |lit| sorted.add_keyed(lit, blade_key);
        }
        if (off_sprite(&game.player, game.blade_look(), figure)) |blade| {
            const far = game.player.dir != .down;
            sorted.add_keyed(blade, feet_key + if (far) bias.sword_behind else bias.sword_front);
        }
        if (systems_world_lantern.held(
            &game.player,
            &game.inventory,
            figure,
        )) |lamp| sorted.add(lamp);
        if (game.carry.held) |object| player_carry.add_object(
            sorted,
            &game.player,
            &game.carry,
            figure,
            feet_key,
            object,
        );
    }

    return wade;
}

// Well Chain (view/fight/wellchain.zig): the links from the hand along the frame's angle to the
// head, or to the head the game holds (the cast's line, the catch, the leap's hold, the slam's
// ring), the contact frame's head moved there; slack hangs most at the ends of a swing
const head_hook_px = 5;
const contact_phase = 2;
const pull_frame = 4;
const slack = [_]f32{ 3, 1, 0, 2, 5 };
const slam_rest_slack = 3;

fn add_chain(
    sorted: *Sorted,
    game: *const Game,
    figure: engine_shaders_layout.Sprite,
    key: f32,
) void {
    const player = &game.player;
    const look = game.blade_look();
    const phase = player.swing_phase();
    const grip_frame = if (player.move == .reel) pull_frame else phase;
    const held = grip_at(player, figure, grip_frame) orelse return;
    var head = held.head;
    var sag = slack[@min(phase, slack.len - 1)];
    var shift = [2]f32{ 0, 0 };
    var head_phase = phase;
    if (SystemsWeaponsWellchain.head(
        &game.runs.wellchain,
        &game.player,
        &game.mobs,
        &game.skilltree,
        &game.carry,
    )) |tip| {
        const away = player.dir.ahead();
        head = .{ tip[0] - away[0] * head_hook_px, tip[1] - away[1] * head_hook_px };
        head_phase = contact_phase;
        const resting = player.move == .charged and phase > contact_phase;
        sag = if (resting) slam_rest_slack else 0;
        const drawn = (grip_at(player, figure, contact_phase) orelse return).head;
        shift = .{ head[0] - drawn[0], head[1] - drawn[1] };
    }
    fight_wellchain.add(sorted, .{ .hand = held.hand, .head = head, .sag = sag }, look, key);
    const blade = blade_at(
        player,
        player_look.blade_block(player),
        player_look.smeared(player),
        look,
        figure,
        head_phase,
        shift,
    );
    if (blade) |sprite| sorted.add_keyed(sprite, key);
    if (charge_glint(player, look, figure)) |glint| sorted.add_keyed(glint, key);
}

// a chain frame's hand in the world and where its head starts, the left facing mirrored
fn grip_at(
    player: *const Player,
    figure: engine_shaders_layout.Sprite,
    frame: u32,
) ?struct { hand: [2]f32, head: [2]f32 } {
    const facing: usize = switch (player.dir) {
        .right, .left => 0,
        .down => 1,
        .up => 2,
    };
    const block = player_look.blade_block(player);
    const grip = art_base_blade_pack.grip(block, facing, frame) orelse return null;
    const flip = player.dir == .left;
    const corner = cell_corner(player, figure);
    const cell_x = @as(f32, @floatFromInt(@as(i32, blade_room.room.left) + grip.x)) + 0.5;
    const cell_w: f32 = @floatFromInt(blade_room.cell_px[0]);
    const hand = [2]f32{
        corner[0] + if (flip) cell_w - cell_x else cell_x,
        corner[1] + @as(f32, @floatFromInt(@as(i32, blade_room.room.up) + grip.y)) + 0.5,
    };
    const degrees: f32 = @floatFromInt(if (flip) 180 - @as(i32, grip.ang) else grip.ang);
    const radians = degrees * std.math.pi / 180;
    const len = blade_room.wellchain_len;
    return .{
        .hand = hand,
        .head = .{ hand[0] + @cos(radians) * len, hand[1] + @sin(radians) * len },
    };
}

pub fn add_ripple(sorted: *Sorted, player: *const Player, look: View) void {
    const bias = Sorted.key_bias;
    const figure = stance(player, look).figure;
    const feet_box = player.feet();
    const max_tile = [2]f32{ world_grid.w - 1, world_grid.h - 1 };
    const middle = [2]f32{ feet_box[0] + feet_box[2] / 2, feet_box[1] + feet_box[3] / 2 };
    const feet_tile = [2]usize{
        @intFromFloat(std.math.clamp(middle[0] / engine_shaders_layout.tile_px, 0, max_tile[0])),
        @intFromFloat(std.math.clamp(middle[1] / engine_shaders_layout.tile_px, 0, max_tile[1])),
    };
    const wading = overworld.baked.shallow[feet_tile[1] * world_grid.w + feet_tile[0]];

    if (wading and player.ledge_hop == null) {
        const ripple = engine_sheet_cell.sprite(
            figure.x,
            figure.y + engine_shaders_layout.tile_px,
            art_props.objects.ripple,
            1,
            1,
        );
        sorted.add_keyed(ripple, stance(player, look).feet_key + bias.ripple);
    }
}

test {
    _ = fight_rewind;
}

test "a scroll is read aloud: no blade overlay through any phase of a cast" {
    var game = Game.init();
    game.player.mode = .attack;
    for ([_]fight_combat.Weapon{ .fire, .thunder }) |weapon| {
        game.player.weapon = weapon;
        game.player.move = .light1;
        for (0..game.player.spec().total()) |tick| {
            game.player.mode_ticks = @intCast(tick);
            try std.testing.expectEqual(
                null,
                sword_sprite(&game.player, 0, player_look.sprite_at(&game.player, 0)),
            );
        }
    }
}

test "Reach's rake: its blade turns with the body, the left one's trail its own frame" {
    var game = Game.init();
    game.player.weapon = .reach;
    game.player.mode = .attack;
    game.player.move = .charged;
    game.player.dir = .right;
    const spec = game.player.spec();
    const rake = player_look.blade_block(&game.player);
    var turned: usize = 0;
    for (spec.windup..spec.windup + spec.active) |tick| {
        game.player.mode_ticks = @intCast(tick);
        const dir = player_look.shown_dir(&game.player);
        const frame: u32 = if (dir == .left) 2 else 1;
        const want: engine_shaders_layout.Cell = @bitCast(
            art_player.sword.frame(rake, null, 0, dir, frame).?.cell,
        );
        const blade = sword_sprite(&game.player, 0, player_look.sprite_at(&game.player, 0)).?;
        const got: engine_shaders_layout.Cell = @bitCast(blade.cell);
        try std.testing.expectEqual([2]u32{ want.tx, want.ty }, [2]u32{ got.tx, got.ty });
        try std.testing.expectEqual(dir == .left, got.flip);
        if (dir == .left) turned += 1;
    }
    try std.testing.expect(turned > 0);
}
