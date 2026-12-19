//! the debug view: hit and hurt boxes, mob senses, walls, water, ledges and numbers

// read from the game, never written to it: off, the frame is the one without it to the byte
// (kb/debug-view.txt)
const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const palette = @import("palette");
const Game = @import("../Game.zig");
const overworld = @import("../overworld.zig");
const EntityMobs = @import("../entity/Mobs.zig");
const fx_particle = @import("../fx/particle.zig");
const view_camera = @import("../view/camera.zig");
const ui_text = @import("../ui/text.zig");
const system_lap = @import("../system/lap.zig");
const entity_mob_collie_drive = @import("../entity/mob/collie_drive.zig");
const entity_mob_special = @import("../entity/mob/special.zig");
const entity_mob_decoy = @import("../entity/mob/decoy.zig");
const EntityMobReel = @import("../entity/mob/Reel.zig");
const WorldClouds = @import("../world/Clouds.zig");
const Player = @import("../Player.zig");

const hurt: palette.Color = .sky;
const collide: palette.Color = .lime;
const striking: palette.Color = .red;
const winding: palette.Color = .orange;
const spots: palette.Color = .sand;
const lets_go: palette.Color = .rust;
const homes: palette.Color = .purple;
const chases: palette.Color = .pink;
const reach: palette.Color = .peach;
const wall: palette.Color = .blue;
const water: palette.Color = .snow;
const ledge: palette.Color = .wine;
const hazard: palette.Color = .red;
const parry: palette.Color = .snow;
const safe: palette.Color = .sand;
const low: palette.Color = .green;
const sees: palette.Color = .lime;
const blocked: palette.Color = .red;
const beam_end: palette.Color = .orange;
const goal: palette.Color = .snow;
const ahead: palette.Color = .pink;
const blast_field: palette.Color = .sand;
const lawn_ring: palette.Color = .snow;
const fetch_ring: palette.Color = .orange;
const open_mouth: palette.Color = .orange;
const shut_mouth: palette.Color = .snow;
const zap_ring: palette.Color = .sky;

const circle_gap = 4;
const line_gap = 2;
const aim_px = 20;
const body_pad = 1;
const body_top = 4;
const margin = 3;

pub const Layer = enum { all, actors, world };

pub const Toggle = struct {
    on: bool = false,
    layer: Layer = .all,

    pub fn press(self: *Toggle, shift: bool) void {
        if (!shift or !self.on) {
            self.on = !self.on;
            return;
        }
        self.layer = switch (self.layer) {
            .all => .actors,
            .actors => .world,
            .world => .all,
        };
    }
};

pub fn overlay(
    out: []engine_shader_layout.Sprite,
    game: *const Game,
    look: View,
    cam: [2]f32,
    view: [2]f32,
    layer: Layer,
    frame_time: engine_pace.FrameTime,
) usize {
    var canvas: Canvas = .{ .out = out, .cam = cam, .view = view };
    if (layer != .actors) the_world(&canvas, game);
    if (layer != .world) {
        canvas.rect(engine_fixed.box_to_float(EntityDummy.body(overworld.baked.dummy)), hurt);
        for (0..game.shots.n) |i| {
            canvas.bold(engine_fixed.box_to_float(game.shots.box(i)), striking);
        }
        for (0..game.mobs.n) |i| mob_boxes(&canvas, game, i);
        the_player(&canvas, &game.player, look);
    }
    corner(&canvas, game, layer, frame_time);
    return canvas.n;
}

fn the_world(canvas: *Canvas, game: *const Game) void {
    const world = &overworld.baked;
    canvas.edges(&game.solid, wall);
    var under: world_grid.Tiles.Solid = undefined;
    for (&under, game.solid, world.cover) |*low_tile, solid, cover| low_tile.* = solid and !cover;
    canvas.edges(&under, low);
    canvas.edges(&world.shallow, water);
    canvas.edges(&world.ledge, ledge);
    for (world.hazards) |box| canvas.rect(engine_fixed.box_to_float(box), hazard);
    clouds(canvas, &game.clouds);
    hedges(canvas, &game.runs.hedgecutter);
    for (world.interactable_pos, world.interactable_kind) |pos, kind| {
        canvas.rect(engine_fixed.box_to_float(entity_interactable.foot(kind, pos)), reach);
    }
    for (world.pickup_pos, 0..) |pos, i| {
        if (!game.progress.taken.isSet(i)) canvas.rect(tile(pos), reach);
    }
    canvas.rect(
        tile(.{ world.princess[0], world.princess[1] + engine_shader_layout.tile_px }),
        reach,
    );
}

// the Hedgecutter's brambles: bold while they hold mobs, thin at the stubs, a waiting tile
// in sand, the ticks the wall still stands over its middle
fn hedges(canvas: *Canvas, hedge: *const SystemWeaponHedgecutter) void {
    for (hedge.walls.items) |hedge_wall| {
        if (!hedge_wall.stands()) continue;
        var up = hedge_wall.up.iterator(.{});
        while (up.next()) |tile_index| {
            const tile_box = SystemWeaponHedgecutter.tile_box(hedge_wall.at[tile_index]);
            const box = engine_fixed.box_to_float(tile_box);
            if (hedge_wall.holds()) canvas.bold(box, hazard) else canvas.rect(box, hazard);
        }
        var waiting = hedge_wall.waiting.iterator(.{});
        while (waiting.next()) |tile_index| {
            const tile_box = SystemWeaponHedgecutter.tile_box(hedge_wall.at[tile_index]);
            canvas.rect(engine_fixed.box_to_float(tile_box), spots);
        }
        const middle_tile = hedge_wall.at[SystemWeaponHedgecutter.tiles / 2];
        const box = engine_fixed.box_to_float(SystemWeaponHedgecutter.tile_box(middle_tile));
        var row: [16]u8 = undefined;
        const left = SystemWeaponHedgecutter.ticks - hedge_wall.age;
        const words = std.fmt.bufPrint(&row, "hedge {d}", .{left}) catch "hedge";
        canvas.label(.{ box[0] + box[2] / 2, box[1] - 2 }, &.{words});
    }
}

// every clouded tile in the color of its thickest kind, scent too (nobody sees it): a plus
// where the air does something to a body, a dot where it is thinner (the overlay shares the
// sprite budget: a plus on every tile pushed the corner's lines out)
fn clouds(canvas: *Canvas, cloud_field: *const WorldClouds) void {
    for (cloud_field.cells, 0..) |cell, tile_index| {
        if (cell == 0) continue;
        var thickest: WorldClouds.Kind = .smoke;
        for (std.enums.values(WorldClouds.Kind)) |kind| {
            if (WorldClouds.density(
                cell,
                kind,
            ) > WorldClouds.density(cell, thickest)) thickest = kind;
        }
        const mid = [2]f32{
            @as(f32, @floatFromInt(tile_index % world_grid.w)) * engine_shader_layout.tile_px +
                engine_shader_layout.tile_px / 2,
            @as(f32, @floatFromInt(tile_index / world_grid.w)) * engine_shader_layout.tile_px +
                engine_shader_layout.tile_px / 2,
        };
        const color = cloud_colors.get(thickest);
        const felt = WorldClouds.density(cell, thickest) >= felt_at.get(thickest);
        if (felt) canvas.plus(mid, color) else canvas.dot(mid, color);
    }
}

// the scrolls' statuses: a charged mob's zap reach and the ticks to its next zap, a burning
// mob's stacks and the share of a hp burning off
fn scrolls_view(
    canvas: *Canvas,
    mobs: *const EntityMobs,
    statuses: *const EntityStatus,
    mob: usize,
    more: *Extra,
) void {
    const carrier = EntityStatus.Carrier.mob(mob);
    const burn = statuses.stacks(carrier, .burn);
    const charge = statuses.stacks(carrier, .charge);
    const at = engine_fixed.to_float(mobs.middle(mob));
    if (charge > 0) canvas.circle(at, EntityStatusCharge.reach[charge], zap_ring);
    if (burn == 0 and charge == 0) return;
    more.add("burn {d} {d:.2} charge {d} zap {d}", .{
        burn,
        statuses.burning(carrier),
        charge,
        statuses.charge.zap_in[@backingInt(carrier)],
    });
}

const felt_at = std.EnumArray(WorldClouds.Kind, u4).init(.{
    .smoke = WorldClouds.smoked_at,
    .dust = WorldClouds.smoked_at,
    .mist = WorldClouds.smoked_at,
    .chaff = WorldClouds.chaffed_at,
    .scent = WorldClouds.tracked_at,
    .musk = WorldClouds.tracked_at,
});

const cloud_colors = std.EnumArray(WorldClouds.Kind, palette.Color).init(.{
    .smoke = .snow,
    .dust = .sand,
    .mist = .sky,
    .chaff = .lime,
    .scent = .orange,
    .musk = .pink,
});

fn mob_boxes(canvas: *Canvas, game: *const Game, mob: usize) void {
    const mobs = &game.mobs;
    const mid = engine_fixed.to_float(mobs.middle(mob));
    const head = [2]f32{ mid[0], engine_fixed.box_to_float(mobs.body_of(mob))[1] - 1 };
    const state = mobs.state[mob];
    var more: Extra = .{};
    kind_view(canvas, mobs, &game.solid, ear(&game.player), mob, &more);
    if (!mobs.alive(mob)) return canvas.label(head, &.{@tagName(state)});
    scrolls_view(canvas, mobs, &game.statuses, mob, &more);
    const home = engine_fixed.to_float(mobs.home[mob] + mobs.middle(mob) - mobs.pos[mob]);
    canvas.plus(home, homes);
    const patrol_radius = @import("../entity/mob/act.zig").patrol_radius;
    canvas.circle(home, engine_fixed.float_of(patrol_radius), homes);
    const senses = mobs.row(mob).senses;
    if (state == .patrol) {
        canvas.circle(mid, engine_fixed.float_of(mobs.spot_reach(mob)), spots);
    } else canvas.circle(mid, engine_fixed.float_of(senses.give_up), lets_go);
    canvas.rect(engine_fixed.box_to_float(mobs.base_of(mob)), collide);
    canvas.rect(engine_fixed.box_to_float(mobs.body_of(mob)), hurt);
    const way = engine_fixed.to_float(mobs.aim[mob]);
    const aim = [2]f32{ mid[0] + way[0] * aim_px, mid[1] + way[1] * aim_px };
    if (mobs.lunging(mob)) {
        canvas.bold(engine_fixed.box_to_float(mobs.strike_box(mob)), striking);
        canvas.line(mid, aim, striking);
    } else if (state == .windup) {
        canvas.rect(engine_fixed.box_to_float(mobs.strike_box(mob)), winding);
        canvas.line(mid, aim, winding);
    } else if (state == .alert or state == .chase) canvas.line(mid, ear(&game.player), chases);
    var rows: [2][40]u8 = undefined;
    const name = @tagName(state);
    const now = if (mobs.timer[mob] == 0) name else std.fmt.bufPrint(&rows[0], "{s} {d}", .{
        name,
        mobs.timer[mob],
    }) catch name;
    const air = mobs.air[mob];
    const bar = std.fmt.bufPrint(&rows[1], "hp {d} po {d}{s}{s}{s}", .{
        mobs.hp[mob],
        mobs.poise[mob],
        if (air.smoked or mobs.target_air.smoked) " smoked" else "",
        if (mobs.tracked(mob)) " tracked" else "",
        if (mobs.chaffed(mob)) " chaffed" else "",
    }) catch "";
    var list: [2 + Extra.most][]const u8 = undefined;
    list[0] = now;
    list[1] = bar;
    for (more.rows[0..more.n], 2..) |row, index| list[index] = row;
    canvas.label(head, list[0 .. 2 + more.n]);
}

const Extra = struct {
    rows: [most][]const u8 = undefined,
    bufs: [most][40]u8 = undefined,
    n: usize = 0,

    const most = 3;

    fn add(self: *Extra, comptime fmt: []const u8, args: anytype) void {
        if (self.n == most) return;
        const row = std.fmt.bufPrint(&self.bufs[self.n], fmt, args) catch "";
        self.rows[self.n] = row;
        self.n += 1;
    }
};

// no else: a new mob kind fails to compile here until its hidden state has a view
// (kb/debug-view.txt, F3 coverage)
fn kind_view(
    canvas: *Canvas,
    mobs: *const EntityMobs,
    solid: *const world_grid.Tiles.Solid,
    heard_at: [2]f32,
    mob: usize,
    more: *Extra,
) void {
    if (mobs.row(mob).blast) |blast| blast_area(canvas, mobs, mob, blast);
    if (!mobs.alive(mob)) return;
    switch (mobs.kind[mob]) {
        .grazer => grazer_view(canvas, mobs, mob, more),
        .crab => crab_view(canvas, mobs, mob, more),
        .collie => collie_view(canvas, mobs, mob, more),
        .tripod => tripod_view(canvas, mobs, solid, heard_at, mob, more),
        .kite => kite_view(mobs, mob, more),
        .pigeonhole => pigeonhole_view(canvas, mobs, mob, more),
        .banger => {},
    }
}

fn grazer_view(canvas: *Canvas, mobs: *const EntityMobs, mob: usize, more: *Extra) void {
    const ring = entity_mob_special.lawn(mobs, mob);
    const center = engine_fixed.to_float(ring.center);
    canvas.circle(center, engine_fixed.float_of(ring.radius), lawn_ring);
    const herd = &mobs.herd;
    more.add("call {d} scatter {d} {s}", .{
        herd.call_of(mob),
        herd.scatter_of(mob),
        if (herd.is_stray(mob)) "stray" else "home",
    });
}

fn crab_view(canvas: *Canvas, mobs: *const EntityMobs, mob: usize, more: *Extra) void {
    const mid = engine_fixed.to_float(mobs.middle(mob));
    switch (mobs.state[mob]) {
        .roll => {
            const aim = engine_fixed.to_float(mobs.aim[mob]);
            const len = @max(engine_vecmath.len(aim), 1);
            const tip = [2]f32{
                mid[0] + aim[0] / len * 2 * aim_px,
                mid[1] + aim[1] / len * 2 * aim_px,
            };
            canvas.line(mid, tip, striking);
        },
        .guard => more.add("clinks under poise {d}", .{mobs.row(mob).guard.?.holds}),
        else => {},
    }
}

fn collie_view(canvas: *Canvas, mobs: *const EntityMobs, mob: usize, more: *Extra) void {
    var members: usize = 0;
    var strays: usize = 0;
    for (mobs.herd.slots.used()) |row| {
        if (row.lead != mob or !mobs.alive(row.mob)) continue;
        members += 1;
        strays += @intFromBool(row.stray);
    }
    more.add("herd {d} strays {d}", .{ members, strays });
    if (mobs.state[mob] != .fetch) return;
    const mid = engine_fixed.to_float(mobs.middle(mob));
    canvas.circle(mid, engine_fixed.float_of(mobs.row(mob).shed.?.reach), fetch_ring);
    if (mobs.herd.nearest_stray(mobs, mob)) |stray| {
        canvas.line(mid, engine_fixed.to_float(mobs.middle(stray)), chases);
    }
}

fn tripod_view(
    canvas: *Canvas,
    mobs: *const EntityMobs,
    solid: *const world_grid.Tiles.Solid,
    heard_at: [2]f32,
    mob: usize,
    more: *Extra,
) void {
    const beam = mobs.row(mob).beam.?;
    beam_kind(canvas, mobs, solid, heard_at, mob, beam);
    const tripod = mobs.tripods.of(mob);
    more.add("count {d} of {d} lost {d}", .{ tripod.count, beam.count, tripod.lost });
    more.add("legs {d}", .{tripod.legs});
}

fn kite_view(mobs: *const EntityMobs, mob: usize, more: *Extra) void {
    const reel = mobs.reels[mob];
    more.add("reel {d} of {d} {s}", .{
        reel.notch,
        EntityMobReel.notches,
        if (reel.in_reach()) "low" else "high",
    });
    more.add("{s} {d} run {d} swaps {d}", .{
        @tagName(reel.hold),
        reel.wait,
        reel.streak,
        reel.changes,
    });
}

fn pigeonhole_view(canvas: *Canvas, mobs: *const EntityMobs, mob: usize, more: *Extra) void {
    const spec = mobs.row(mob).decoy.?;
    const open = mobs.state[mob] == .windup;
    canvas.circle(
        engine_fixed.to_float(entity_mob_decoy.mouth(mobs, mob, spec)),
        engine_fixed.float_of(spec.mouth),
        if (open) open_mouth else shut_mouth,
    );
    const mouth: []const u8 = mouth: {
        if (open) break :mouth "open";
        if (mobs.state[mob] == .file) break :mouth "filing";
        break :mouth "shut";
    };
    more.add("V {s}", .{mouth});
}

fn blast_area(
    canvas: *Canvas,
    mobs: *const EntityMobs,
    mob: usize,
    blast: entity_mob_kind.Blast,
) void {
    const mid = engine_fixed.to_float(mobs.middle(mob));
    const color: palette.Color = switch (mobs.state[mob]) {
        .down => return if (blast.ring_harm > 0 and mobs.timer[mob] > 0)
            canvas.circle(mid, engine_fixed.float_of(blast.ring), winding),
        .brace, .vent, .turn => blast_field,
        .hiss => winding,
        .bang => striking,
        else => return,
    };
    const half = std.math.degreesToRadians(blast.cone / 2);
    const dir = mobs.blasters.cone(mob);
    const depth = engine_fixed.float_of(blast.depth);
    for ([2]f32{ -half, half }) |angle| {
        const turned = engine_fixed.rotate(dir, entity_mob_collie_drive.turn(angle));
        const ray = engine_fixed.to_float(turned);
        canvas.line(mid, .{ mid[0] + ray[0] * depth, mid[1] + ray[1] * depth }, color);
    }
    const n = @max(2, @round(2 * half * depth / circle_gap));
    var k: f32 = 0;
    while (k <= n) : (k += 1) {
        const turned = entity_mob_collie_drive.turn(-half + 2 * half * k / n);
        const ray = engine_fixed.to_float(engine_fixed.rotate(dir, turned));
        canvas.dot(.{ @floor(mid[0] + ray[0] * depth), @floor(mid[1] + ray[1] * depth) }, color);
    }
}

fn beam_kind(
    canvas: *Canvas,
    mobs: *const EntityMobs,
    solid: *const world_grid.Tiles.Solid,
    heard_at: [2]f32,
    mob: usize,
    beam: entity_mob_kind.Beam,
) void {
    const feet = engine_fixed.to_float(mobs.feet(mob));
    const target = heard_at;
    const delta: @Vector(2, f32) = .{ target[0] - feet[0], target[1] - feet[1] };
    const range = engine_fixed.float_of(beam.range);
    if (@reduce(.Add, delta * delta) <= range * range) {
        const from_px = engine_fixed.px(mobs.feet(mob));
        const target_at: @Vector(2, f32) = target;
        const target_px: @Vector(2, i32) = @intFromFloat(@floor(target_at));
        const cover = &overworld.baked.cover;
        if (world_grid.Sight.clear(cover, from_px, target_px)) {
            canvas.line(feet, target, sees);
        } else {
            const last_px: @Vector(2, i32) = world_grid.Sight.last_clear(cover, from_px, target_px);
            const at: [2]f32 = @as(@Vector(2, f32), @floatFromInt(last_px));
            canvas.line(feet, at, blocked);
            const len = @max(engine_vecmath.len(delta), 1);
            const inside = [2]f32{ at[0] + delta[0] / len, at[1] + delta[1] / len };
            canvas.rect(tile_around(inside), blocked);
        }
    }
    switch (mobs.state[mob]) {
        .count, .burst => canvas.plus(engine_fixed.to_float(mobs.tripods.of(mob).beam), beam_end),
        .chase => {
            var rated: world_grid.Sight.Scores = .{};
            const target_at = engine_fixed.from_floats(target);
            _ = mobs.plan(mob, target_at, solid, &overworld.baked.cover, &rated);
            for (rated.tile[0..rated.n], rated.score[0..rated.n]) |rated_tile, score| {
                if (score <= EntityMobs.Lookout.closing / 2) continue;
                const middle = engine_fixed.to_float(EntityMobs.tile_mid(rated_tile));
                canvas.dot(
                    middle,
                    if (world_grid.Sight.clear(
                        &overworld.baked.cover,
                        engine_fixed.px(EntityMobs.tile_mid(rated_tile)),
                        engine_fixed.px(target_at),
                    )) sees else spots,
                );
            }
            const goal_tile = EntityMobs.tile_xy(mobs.tripods.of(mob).goal);
            canvas.rect(tile_around(engine_fixed.to_float(EntityMobs.tile_mid(goal_tile))), goal);
            const lookout = mobs.lookout(mob, target_at, &overworld.baked.cover);
            canvas.plus(engine_fixed.to_float(lookout.ahead), ahead);
        },
        else => {},
    }
}

fn the_player(canvas: *Canvas, player: *const Player, look: View) void {
    const now = player_look.sprite(player);
    const drawn = player_look.sprite_at(player, look.draw_t);
    const lag = [2]f32{ drawn.x - now.x, drawn.y - now.y };
    const feet = moved(engine_fixed.box_to_float(player.feet()), lag);
    const top = drawn.y + body_top;
    const bottom = feet[1] + feet[3];
    const body: [4]f32 = .{ feet[0] - body_pad, top, feet[2] + 2 * body_pad, bottom - top };
    if (player.parrying()) {
        canvas.rect(body, parry);
    } else if (player.invulnerable()) canvas.rect(body, safe);
    canvas.rect(feet, hurt);
    if (player.mode == .attack) {
        const spec = player.spec();
        if (player.sword_box()) |sword| {
            canvas.bold(moved(engine_fixed.box_to_float(sword), lag), striking);
        } else if (spec.blade() and player.mode_ticks < spec.windup) {
            canvas.rect(moved(engine_fixed.box_to_float(player.reach_box(spec)), lag), winding);
        }
    }
    var buf: [40]u8 = undefined;
    const mode = @tagName(player.mode);
    const line = if (player.mode == .attack)
        std.fmt.bufPrint(&buf, "{s} {s} {d}", .{ mode, @tagName(player.move), player.mode_ticks })
    else
        std.fmt.bufPrint(&buf, "{s} {d}", .{ mode, player.mode_ticks });
    canvas.label(.{ feet[0] + feet[2] / 2, top - 1 }, &.{line catch mode});
}

fn corner(
    canvas: *Canvas,
    game: *const Game,
    layer: Layer,
    frame_time: engine_pace.FrameTime,
) void {
    var awake: usize = 0;
    for (0..game.mobs.n) |i| awake += @intFromBool(game.mobs.alive(i));
    const heard = ear(&game.player);
    const gust = engine_shader_wind.blow(game.tick, heard[0], heard[1], game.weather().gusts());
    var rate_buf: [24]u8 = undefined;
    const ms = frame_time.ms orelse 0;
    const rate: []const u8 = rate: {
        if (frame_time.ms == null) break :rate "paused";
        if (ms == 0) break :rate "fps -";
        const fps = 1000 / ms;
        break :rate std.fmt.bufPrint(&rate_buf, "fps {d:.0} {d:.1} ms", .{ fps, ms }) catch "";
    };
    var first_buf: [48]u8 = undefined;
    var second_buf: [48]u8 = undefined;
    const tag = @tagName(layer);
    const first = std.fmt.bufPrint(&first_buf, "{s}, tick {d}, {s}", .{
        tag,
        game.tick,
        rate,
    }) catch tag;
    const second = std.fmt.bufPrint(&second_buf, "bots {d} of {d}, parts {d}, wind {d:.2}", .{
        awake,
        game.mobs.n,
        game.parts.n,
        gust,
    }) catch "";
    var cost_bufs: [system_lap.row_count][system_lap.row_len]u8 = undefined;
    var lines: [2 + system_lap.row_count][]const u8 = undefined;
    lines[0] = first;
    lines[1] = second;
    lines[2..].* = system_lap.rows(&cost_bufs);
    for (lines, 0..) |row, line_index| {
        const width: f32 = @floatFromInt(ui_text.layout.line_px(row));
        const y: f32 = @floatFromInt(margin + line_index * art_font.line);
        canvas.write(row, canvas.view[0] - margin - width, y);
    }
}

fn ear(player: *const Player) [2]f32 {
    return engine_fixed.to_float(engine_fixed.middle(player.feet()));
}

fn tile(pos: [2]f32) [4]f32 {
    return .{ pos[0], pos[1], engine_shader_layout.tile_px, engine_shader_layout.tile_px };
}

fn tile_around(pos: [2]f32) [4]f32 {
    return tile(
        .{
            @floor(pos[0] / engine_shader_layout.tile_px) * engine_shader_layout.tile_px,
            @floor(pos[1] / engine_shader_layout.tile_px) * engine_shader_layout.tile_px,
        },
    );
}

fn moved(box: [4]f32, offset: [2]f32) [4]f32 {
    return .{ box[0] + offset[0], box[1] + offset[1], box[2], box[3] };
}

const Canvas = struct {
    out: []engine_shader_layout.Sprite,
    n: usize = 0,
    cam: [2]f32,
    view: [2]f32,

    // x, y on the view; drawn in the world (unlit), so it moves with it to the art px
    fn put(self: *Canvas, x: f32, y: f32, cell: u32) void {
        if (self.n == self.out.len) return;
        const at = engine_sheet_cell.sprite(x + self.cam[0], y + self.cam[1], cell, 1, 1);
        self.out[self.n] = engine_sheet_cell.unlit(at);
        self.n += 1;
    }

    fn shows(self: *const Canvas, x: f32, y: f32, width: f32, height: f32) bool {
        return x + width > 0 and y + height > 0 and x < self.view[0] and y < self.view[1];
    }

    fn dot(self: *Canvas, at: [2]f32, color: palette.Color) void {
        const x = at[0] - self.cam[0];
        const y = at[1] - self.cam[1];
        if (!self.shows(x, y, 1, 1)) return;
        const origin = fx_particle.origin;
        self.put(x - origin[0], y - origin[1], fx_particle.shape_cell(.dot, color, false));
    }

    fn run(self: *Canvas, at: [2]f32, len: f32, down: bool, color: palette.Color) void {
        const axis: usize = @intFromBool(down);
        var k: f32 = 0;
        if (len < engine_shader_layout.tile_px) {
            while (k < len) : (k += 1) {
                var point = at;
                point[axis] += k;
                self.dot(point, color);
            }
            return;
        }
        const long: [2]f32 = if (down) .{
            1,
            engine_shader_layout.tile_px,
        } else .{ engine_shader_layout.tile_px, 1 };
        while (k < len) : (k += engine_shader_layout.tile_px) {
            const x =
                at[0] - self.cam[0] + if (down) 0 else @min(k, len - engine_shader_layout.tile_px);
            const y =
                at[1] - self.cam[1] + if (down) @min(k, len - engine_shader_layout.tile_px) else 0;
            if (self.shows(x, y, long[0], long[1])) self.put(x, y, debug_line(color, down));
        }
    }

    fn rect(self: *Canvas, box: [4]f32, color: palette.Color) void {
        if (box[2] < 1 or box[3] < 1) return;
        if (!self.shows(box[0] - self.cam[0], box[1] - self.cam[1], box[2], box[3])) return;
        self.run(.{ box[0], box[1] }, box[2], false, color);
        if (box[3] < 2) return;
        self.run(.{ box[0], box[1] + box[3] - 1 }, box[2], false, color);
        if (box[3] < 3) return;
        self.run(.{ box[0], box[1] + 1 }, box[3] - 2, true, color);
        if (box[2] >= 2) self.run(.{ box[0] + box[2] - 1, box[1] + 1 }, box[3] - 2, true, color);
    }

    fn bold(self: *Canvas, box: [4]f32, color: palette.Color) void {
        self.rect(box, color);
        self.rect(.{ box[0] + 1, box[1] + 1, box[2] - 2, box[3] - 2 }, color);
    }

    fn circle(self: *Canvas, mid: [2]f32, radius: f32, color: palette.Color) void {
        const left = mid[0] - radius - self.cam[0];
        const top = mid[1] - radius - self.cam[1];
        if (!self.shows(left, top, 2 * radius + 1, 2 * radius + 1)) return;
        const n = @max(12, @round(2 * std.math.pi * radius / circle_gap));
        var k: f32 = 0;
        while (k < n) : (k += 1) {
            const angle = k * 2 * std.math.pi / n;
            self.dot(.{
                @floor(mid[0] + radius * @cos(angle)),
                @floor(mid[1] + radius * @sin(angle)),
            }, color);
        }
    }

    fn line(self: *Canvas, from: [2]f32, to: [2]f32, color: palette.Color) void {
        const delta = [2]f32{ to[0] - from[0], to[1] - from[1] };
        const n = @max(1, @floor(engine_vecmath.len(delta) / line_gap));
        var k: f32 = 0;
        while (k <= n) : (k += 1) {
            self.dot(.{
                @floor(from[0] + delta[0] * k / n),
                @floor(from[1] + delta[1] * k / n),
            }, color);
        }
    }

    fn plus(self: *Canvas, at: [2]f32, color: palette.Color) void {
        const pixel = [2]f32{ @floor(at[0]), @floor(at[1]) };
        self.dot(pixel, color);
        for ([_]f32{ 1, 2 }) |k| {
            self.dot(.{ pixel[0] - k, pixel[1] }, color);
            self.dot(.{ pixel[0] + k, pixel[1] }, color);
            self.dot(.{ pixel[0], pixel[1] - k }, color);
            self.dot(.{ pixel[0], pixel[1] + k }, color);
        }
    }

    fn edges(
        self: *Canvas,
        mask: *const [world_grid.w * world_grid.h]bool,
        color: palette.Color,
    ) void {
        const columns = world_grid.w;
        const first = tile_of(self.cam);
        const last = tile_of(.{ self.cam[0] + self.view[0] - 1, self.cam[1] + self.view[1] - 1 });
        for (first[1]..last[1] + 1) |ty| for (first[0]..last[0] + 1) |tx| {
            if (!mask[ty * columns + tx]) continue;
            const x: f32 = @floatFromInt(tx * engine_shader_layout.tile_px);
            const y: f32 = @floatFromInt(ty * engine_shader_layout.tile_px);
            const edge = engine_shader_layout.tile_px - 1;
            if (ty > 0 and !mask[(ty - 1) * columns + tx]) self.run(
                .{ x, y },
                engine_shader_layout.tile_px,
                false,
                color,
            );
            if (ty + 1 < world_grid.h and !mask[(ty + 1) * columns + tx]) {
                self.run(.{ x, y + edge }, engine_shader_layout.tile_px, false, color);
            }
            if (tx > 0 and !mask[ty * columns + tx - 1]) self.run(
                .{ x, y },
                engine_shader_layout.tile_px,
                true,
                color,
            );
            if (tx + 1 < columns and !mask[ty * columns + tx + 1]) self.run(
                .{ x + edge, y },
                engine_shader_layout.tile_px,
                true,
                color,
            );
        };
    }

    fn label(self: *Canvas, at: [2]f32, rows: []const []const u8) void {
        const line_h: f32 = art_font.line;
        var y = @round(at[1] - self.cam[1]) - line_h * @as(f32, @floatFromInt(rows.len));
        for (rows) |row| {
            const width: f32 = @floatFromInt(ui_text.layout.line_px(row));
            self.write(row, @round(at[0] - self.cam[0] - width / 2), y);
            y += line_h;
        }
    }

    fn write(self: *Canvas, words: []const u8, x: f32, y: f32) void {
        if (self.out.len - self.n < words.len) return;
        const width: f32 = @floatFromInt(ui_text.layout.line_px(words));
        if (!self.shows(x, y, width, art_font.line)) return;
        self.n += view_ui_lettering.text_at(self.out[self.n..], words, x, y, .{});
    }
};

fn tile_of(pos: [2]f32) [2]usize {
    var out: [2]usize = undefined;
    const size = [2]f32{ world_grid.w, world_grid.h };
    inline for (0..2) |i| {
        out[i] = @intFromFloat(
            std.math.clamp(@floor(pos[i] / engine_shader_layout.tile_px), 0, size[i] - 1),
        );
    }
    return out;
}

const input_control = @import("../input/control.zig");
const art_font = @import("../art/font.zig");
const art_base_sheet = @import("../art/base/sheet.zig");
const engine_pace = @import("engine:pace.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_shader_wind = @import("engine:shader/wind.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const entity_mob_kind = @import("../entity/mob/kind.zig");
const world_grid = @import("../world/grid.zig");
const View = @import("../View.zig");
const EntityDummy = @import("../entity/Dummy.zig");
const entity_interactable = @import("../entity/interactable.zig");
const SystemWeaponHedgecutter = @import("../system/weapon/Hedgecutter.zig");
const EntityStatus = @import("../entity/Status.zig");
const view_ui_lettering = @import("../view/ui/lettering.zig");
const entity_mob = @import("../entity/mob.zig");
const fight_status = @import("../fight/status.zig");
const player_look = @import("../player/look.zig");
const EntityStatusCharge = @import("../entity/Status/Charge.zig");
const system_test_util = @import("../system/test_util.zig");

test "the key turns it on and off, shift cycles the layers only while it is on" {
    const t = std.testing;
    var toggle: Toggle = .{};
    toggle.press(true);
    try t.expect(toggle.on and toggle.layer == .all);
    for ([_]Layer{ .actors, .world, .all }) |want| {
        toggle.press(true);
        try t.expect(toggle.on and toggle.layer == want);
    }
    toggle.press(false);
    try t.expect(!toggle.on);
}

fn covered(list: []const engine_shader_layout.Sprite, color: palette.Color) [64][64]bool {
    var px: [64][64]bool = @splat(@splat(false));
    const origin = fx_particle.origin;
    for (list) |sprite| {
        const x: i32 = @intFromFloat(sprite.x);
        const y: i32 = @intFromFloat(sprite.y);
        const down = sprite.cell == debug_line(color, true);
        if (sprite.cell == fx_particle.shape_cell(.dot, color, false)) {
            const origin_x: i32 = @intFromFloat(origin[0]);
            const origin_y: i32 = @intFromFloat(origin[1]);
            mark(&px, x + origin_x, y + origin_y);
        } else if (down or sprite.cell == debug_line(color, false)) {
            for (0..engine_shader_layout.tile_px) |k| {
                const offset: i32 = @intCast(k);
                if (down) mark(&px, x, y + offset) else mark(&px, x + offset, y);
            }
        }
    }
    return px;
}

fn mark(px: *[64][64]bool, x: i32, y: i32) void {
    const inside = x >= 0 and y >= 0 and x < 64 and y < 64;
    if (inside) px[@intCast(y)][@intCast(x)] = true;
}

test "a box's rim covers its edge px and nothing else, every size up to 40 x 40" {
    var buf: [64]engine_shader_layout.Sprite = undefined;
    for (1..41) |width| for (1..41) |height| {
        var canvas: Canvas = .{ .out = &buf, .cam = .{ 0, 0 }, .view = .{ 64, 64 } };
        canvas.rect(.{ 3, 5, @floatFromInt(width), @floatFromInt(height) }, .lime);
        const most = 2 * @as(usize, @min(width, 15)) + 2 * @as(usize, @min(height, 15));
        try std.testing.expect(canvas.n <= most);
        const px = covered(buf[0..canvas.n], .lime);
        for (0..64) |y| for (0..64) |x| {
            const in_box = x >= 3 and x < 3 + width and y >= 5 and y < 5 + height;
            const rim = in_box and (x == 3 or x == 2 + width or y == 5 or y == 4 + height);
            try std.testing.expectEqual(rim, px[y][x]);
        };
    };
}

test "culled to the view: nothing drawn that does not show, a full buffer stops it" {
    var buf: [8]engine_shader_layout.Sprite = undefined;
    var canvas: Canvas = .{ .out = &buf, .cam = .{ 100, 100 }, .view = .{ 64, 64 } };
    canvas.rect(.{ 0, 0, 40, 40 }, .red);
    canvas.circle(.{ 0, 0 }, 30, .red);
    canvas.line(.{ 0, 0 }, .{ 90, 90 }, .red);
    try std.testing.expectEqual(@as(usize, 0), canvas.n);
    canvas.rect(.{ 90, 90, 40, 40 }, .red);
    try std.testing.expectEqual(@as(usize, 6), canvas.n);
    canvas.circle(.{ 132, 132 }, 30, .red);
    try std.testing.expectEqual(buf.len, canvas.n);
}

fn fight(tick: usize) input_control.Actions {
    var actions: input_control.Actions = .empty;
    if (tick % 37 == 0) actions.insert(.attack);
    if (tick % 70 == 20) actions.insert(.parry);
    if (tick % 90 == 60) actions.insert(.roll);
    if (tick % 200 < 20) actions.insert(.left);
    return actions;
}

test "drawn every tick in every layer, the overlay changes nothing in the game" {
    const t = std.testing;
    var drawn = Game.init();
    drawn.teleport(21, 23);
    var hedge: SystemWeaponHedgecutter.Wall = .{
        .age = 0,
        .at = .{ .{ 23, 22 }, .{ 23, 23 }, .{ 23, 24 } },
    };
    hedge.up.set(0);
    hedge.waiting.set(2);
    drawn.runs.hedgecutter.walls.items[0] = hedge;
    var plain = drawn;
    var buf: [4096]engine_shader_layout.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    var lunges: usize = 0;
    var most: usize = 0;
    for (0..900) |k| {
        drawn.step(fight(k));
        plain.step(fight(k));
        const cam = view_camera.corner(&drawn.player, .{}, view);
        for (std.enums.values(Layer)) |layer| {
            most = @max(most, overlay(&buf, &drawn, .{}, cam, view, layer, .{ .ms = 16 }));
        }
        for (0..drawn.mobs.n) |i| lunges += @intFromBool(drawn.mobs.lunging(i));
    }
    try t.expect(lunges > 0 and most > 100);
    try t.expectEqual(plain, drawn);
}

test "layers: walls only in world and all, the mobs' boxes only in actors and all" {
    const t = std.testing;
    var game = Game.init();
    game.teleport(21, 23);
    var buf: [4096]engine_shader_layout.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    const cam = view_camera.corner(&game.player, .{}, view);
    const walls = [_]u32{ debug_line(wall, false), debug_line(wall, true) };
    const bodies = [_]u32{fx_particle.shape_cell(.dot, hurt, false)};
    for (std.enums.values(Layer)) |layer| {
        const list = buf[0..overlay(&buf, &game, .{}, cam, view, layer, .{})];
        var seen = [2]bool{ false, false };
        for (list) |sprite| {
            const size: engine_shader_layout.Size = @bitCast(sprite.size);
            try t.expect(size.screen or size.unlit);
            seen[0] = seen[0] or std.mem.indexOfScalar(u32, &walls, sprite.cell) != null;
            seen[1] = seen[1] or std.mem.indexOfScalar(u32, &bodies, sprite.cell) != null;
        }
        try t.expectEqual(layer != .actors, seen[0]);
        try t.expectEqual(layer != .world, seen[1]);
    }
}

test "the corner lines fit the narrowest view at their longest" {
    const longest = [_][]const u8{
        "actors, tick 4294967295, fps 1000 999.9 ms",
        "bots 8 of 8, parts 160, wind -2.00",
    };
    for (longest) |line| {
        try std.testing.expect(ui_text.layout.line_px(line) + 2 * margin <= view_camera.min_view_w);
    }
}

test "the cost rows fit the narrowest view and use only glyphs the font has" {
    system_lap.laps.avg = @splat(99.9);
    system_lap.laps.peak = @splat(99.9);
    defer system_lap.laps.reset();
    var cost_bufs: [system_lap.row_count][system_lap.row_len]u8 = undefined;
    for (system_lap.rows(&cost_bufs)) |row| {
        try std.testing.expect(ui_text.layout.line_px(row) + 2 * margin <= view_camera.min_view_w);
        for (row) |char| try std.testing.expect(char == ' ' or
            std.mem.indexOfScalar(u8, art_font.chars, char) != null);
    }
}

test "every kind in every state, burning and charged, draws its view and changes nothing" {
    const t = std.testing;
    var buf: [4096]engine_shader_layout.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    for (std.enums.values(entity_mob.Kind)) |kind| {
        var game = Game.init_plain();
        system_test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{kind});
        const middle = engine_fixed.to_float(game.mobs.middle(0));
        game.player.place(engine_fixed.from_floats(.{ middle[0] - 8, middle[1] + 24 }));
        const cam = view_camera.corner(&game.player, .{}, view);
        for ([_]fight_status.Kind{ .burn, .charge }) |status_kind| {
            game.statuses.add(EntityStatus.Carrier.mob(0), status_kind, 600, 3);
        }
        for (std.enums.values(entity_mob.State)) |state| {
            game.mobs.state[0] = state;
            game.mobs.timer[0] = 5;
            const twin = game;
            try t.expect(overlay(&buf, &game, .{}, cam, view, .actors, .{}) > 0);
            try t.expectEqual(twin, game);
        }
    }
}

test "the pigeonhole's V is drawn in its own color while open" {
    const t = std.testing;
    var buf: [4096]engine_shader_layout.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    var game = Game.init_plain();
    system_test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{.pigeonhole});
    game.player.place(game.mobs.middle(0));
    const cam = view_camera.corner(&game.player, .{}, view);
    const open_dot = fx_particle.shape_cell(.dot, open_mouth, false);
    var seen: [2]usize = undefined;
    for ([2]entity_mob.State{ .patrol, .windup }, &seen) |state, *count| {
        game.mobs.state[0] = state;
        count.* = 0;
        for (buf[0..overlay(&buf, &game, .{}, cam, view, .actors, .{})]) |sprite| {
            count.* += @intFromBool(sprite.cell == open_dot);
        }
    }
    try t.expect(seen[0] == 0 and seen[1] > 0);
}

// the debug view's line cells: a row of one color a palette entry, flat or down
fn debug_line(color: palette.Color, down: bool) u32 {
    const first: u8 = if (down) 80 else 64;
    return engine_sheet_cell.at(first + @backingInt(color), 2);
}

test "the debug lines: 16 px of one color along the cell's top or left, the rest clear" {
    for (1..16) |color| for ([_]bool{ false, true }) |down| {
        const at: engine_shader_layout.Cell = @bitCast(
            debug_line(@fromBackingInt(@as(u4, @intCast(color))), down),
        );
        for (0..engine_shader_layout.tile_px) |y| for (0..engine_shader_layout.tile_px) |x| {
            const on = if (down) x == 0 else y == 0;
            const tile_x = @as(usize, at.tx) * engine_shader_layout.tile_px;
            const px =
                art_base_sheet.pixel(
                    tile_x + x,
                    @as(usize, at.ty) * engine_shader_layout.tile_px + y,
                );
            try std.testing.expectEqual(if (on) color else 0, px);
        };
    };
}
