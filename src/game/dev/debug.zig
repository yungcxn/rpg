//! the debug view: hit and hurt boxes, mob senses, walls, water, ledges and numbers

// read from the game, never written to it: off, the frame is the one without it to the byte
// (kb/debug-view.txt)
const std = @import("std");
const palette = @import("palette");
const Game = @import("../Game.zig");
const overworld = @import("../world/overworld.zig");
const Mobs = @import("../entities/Mobs.zig");
const particles = @import("../fx/particles.zig");
const scene = @import("../view/scene.zig");
const text = @import("../ui/text.zig");
const laps = @import("../systems/laps.zig");
const collie_drive = @import("../entities/mobs/collie_drive.zig");
const mob_specials = @import("../entities/mobs/specials.zig");
const decoy = @import("../entities/mobs/decoy.zig");
const Reel = @import("../entities/mobs/Reel.zig");
const Clouds = @import("../world/Clouds.zig");

const Box = [4]f32;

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
const ms_follow = 0.1;

pub const Layer = enum { all, actors, world };

pub const Toggle = struct {
    on: bool = false,
    layer: Layer = .all,

    pub fn press(t: *Toggle, shift: bool) void {
        if (!shift or !t.on) {
            t.on = !t.on;
            return;
        }
        t.layer = switch (t.layer) {
            .all => .actors,
            .actors => .world,
            .world => .all,
        };
    }
};

pub const Clock = struct {
    frame_ms: ?f32 = 0,

    pub fn follow(c: *Clock, ms: f32) void {
        const was = c.frame_ms orelse 0;
        c.frame_ms = if (was == 0) ms else was + (ms - was) * ms_follow;
    }
};

pub fn overlay(
    out: []engine.layout.Sprite,
    game: *const Game,
    look: View,
    cam: [2]f32,
    view: [2]f32,
    layer: Layer,
    clock: Clock,
) usize {
    var cv: Canvas = .{ .out = out, .cam = cam, .view = view };
    if (layer != .actors) the_world(&cv, game);
    if (layer != .world) {
        cv.rect(Dummy.body(overworld.baked.dummy), hurt);
        for (0..game.shots.n) |i| cv.bold(game.shots.box(i), striking);
        for (0..game.mobs.n) |i| mob_boxes(&cv, game, i);
        the_player(&cv, game, look);
    }
    corner(&cv, game, layer, clock);
    return cv.n;
}

fn the_world(cv: *Canvas, game: *const Game) void {
    const w = &overworld.baked;
    cv.edges(&game.solid, wall);
    var under: grid.Tiles.Solid = undefined;
    for (&under, game.solid, w.cover) |*u, s, c| u.* = s and !c;
    cv.edges(&under, low);
    cv.edges(&w.shallow, water);
    cv.edges(&w.ledge, ledge);
    for (w.hazards) |r| cv.rect(r, hazard);
    clouds(cv, &game.clouds);
    hedges(cv, &game.hedge);
    for (w.interactable_pos, w.interactable_kind) |p, k| {
        cv.rect(interactables.foot(k, p), reach);
    }
    for (w.pickup_pos, 0..) |p, i| if (!game.progress.taken.isSet(i)) cv.rect(tile(p), reach);
    cv.rect(tile(.{ w.princess[0], w.princess[1] + engine.layout.tile_px }), reach);
}

// the Hedgecutter's brambles: bold while they hold mobs, thin at the stubs, a waiting tile
// in sand, the ticks the wall still stands over its middle
fn hedges(cv: *Canvas, h: *const Hedge) void {
    for (h.walls.items) |w| {
        if (!w.stands()) continue;
        var up = w.up.iterator(.{});
        while (up.next()) |k| {
            const b = Hedge.tile_box(w.at[k]);
            if (w.holds()) cv.bold(b, hazard) else cv.rect(b, hazard);
        }
        var waiting = w.waiting.iterator(.{});
        while (waiting.next()) |k| cv.rect(Hedge.tile_box(w.at[k]), spots);
        const b = Hedge.tile_box(w.at[Hedge.tiles / 2]);
        var row: [16]u8 = undefined;
        const left = Hedge.ticks - w.age;
        const words = std.fmt.bufPrint(&row, "hedge {d}", .{left}) catch "hedge";
        cv.label(.{ b[0] + b[2] / 2, b[1] - 2 }, &.{words});
    }
}

// every clouded tile in the color of its thickest kind, scent too (nobody sees it): a plus
// where the air does something to a body, a dot where it is thinner (the overlay shares the
// sprite budget: a plus on every tile pushed the corner's lines out)
fn clouds(cv: *Canvas, d: *const Clouds) void {
    for (d.cells, 0..) |cell, t| {
        if (cell == 0) continue;
        var thickest: Clouds.Kind = .smoke;
        for (std.enums.values(Clouds.Kind)) |k| {
            if (Clouds.density(cell, k) > Clouds.density(cell, thickest)) thickest = k;
        }
        const mid = [2]f32{
            @as(f32, @floatFromInt(t % grid.w)) * engine.layout.tile_px + engine.layout.tile_px / 2,
            @as(f32, @floatFromInt(t / grid.w)) * engine.layout.tile_px + engine.layout.tile_px / 2,
        };
        const color = cloud_colors.get(thickest);
        const felt = Clouds.density(cell, thickest) >= felt_at.get(thickest);
        if (felt) cv.plus(mid, color) else cv.dot(mid, color);
    }
}

// the scrolls' statuses: a charged mob's zap reach and the ticks to its next zap, a burning
// mob's stacks and the share of a hp burning off
fn scrolls_view(cv: *Canvas, game: *const Game, i: usize, more: *Extra) void {
    const c = Status.Carrier.mob(i);
    const burn = game.statuses.stacks(c, .burn);
    const charge = game.statuses.stacks(c, .charge);
    if (charge > 0) cv.circle(game.mobs.middle(i), status_charge.reach[charge], zap_ring);
    if (burn == 0 and charge == 0) return;
    more.add("burn {d} {d:.2} charge {d} zap {d}", .{
        burn,
        game.statuses.burning(c),
        charge,
        game.statuses.charge.zap_in[@backingInt(c)],
    });
}

const felt_at = std.EnumArray(Clouds.Kind, u4).init(.{
    .smoke = Clouds.smoked_at,
    .dust = Clouds.smoked_at,
    .mist = Clouds.smoked_at,
    .chaff = Clouds.chaffed_at,
    .scent = Clouds.tracked_at,
    .musk = Clouds.tracked_at,
});

const cloud_colors = std.EnumArray(Clouds.Kind, palette.Color).init(.{
    .smoke = .snow,
    .dust = .sand,
    .mist = .sky,
    .chaff = .lime,
    .scent = .orange,
    .musk = .pink,
});

fn mob_boxes(cv: *Canvas, game: *const Game, i: usize) void {
    const r = &game.mobs;
    const mid = r.middle(i);
    const head = [2]f32{ mid[0], r.body_of(i)[1] - 1 };
    const state = r.state[i];
    var more: Extra = .{};
    kind_view(cv, game, i, &more);
    if (!r.alive(i)) return cv.label(head, &.{@tagName(state)});
    scrolls_view(cv, game, i, &more);
    const off = [2]f32{ mid[0] - r.pos[i][0], mid[1] - r.pos[i][1] };
    const home = [2]f32{ r.home[i][0] + off[0], r.home[i][1] + off[1] };
    cv.plus(home, homes);
    cv.circle(home, @import("../entities/mobs/act.zig").patrol_radius, homes);
    const senses = r.row(i).senses;
    if (state == .patrol) {
        cv.circle(mid, r.spot_px(i), spots);
    } else cv.circle(mid, senses.give_up, lets_go);
    cv.rect(r.base_of(i), collide);
    cv.rect(r.body_of(i), hurt);
    const aim = [2]f32{ mid[0] + r.aim[i][0] * aim_px, mid[1] + r.aim[i][1] * aim_px };
    if (r.lunging(i)) {
        cv.bold(r.strike_box(i), striking);
        cv.line(mid, aim, striking);
    } else if (state == .windup) {
        cv.rect(r.strike_box(i), winding);
        cv.line(mid, aim, winding);
    } else if (state == .alert or state == .chase) cv.line(mid, ear(game), chases);
    var rows: [2][40]u8 = undefined;
    const name = @tagName(state);
    const now = if (r.timer[i] == 0) name else std.fmt.bufPrint(&rows[0], "{s} {d}", .{
        name,
        r.timer[i],
    }) catch name;
    const air = r.air[i];
    const bar = std.fmt.bufPrint(&rows[1], "hp {d} po {d}{s}{s}{s}", .{
        r.hp[i],
        r.poise[i],
        if (air.smoked or r.target_air.smoked) " smoked" else "",
        if (r.tracked(i)) " tracked" else "",
        if (r.chaffed(i)) " chaffed" else "",
    }) catch "";
    var list: [2 + Extra.most][]const u8 = undefined;
    list[0] = now;
    list[1] = bar;
    for (more.rows[0..more.n], 2..) |row, k| list[k] = row;
    cv.label(head, list[0 .. 2 + more.n]);
}

const Extra = struct {
    rows: [most][]const u8 = undefined,
    bufs: [most][40]u8 = undefined,
    n: usize = 0,

    const most = 3;

    fn add(e: *Extra, comptime fmt: []const u8, args: anytype) void {
        if (e.n == most) return;
        const s = std.fmt.bufPrint(&e.bufs[e.n], fmt, args) catch "";
        e.rows[e.n] = s;
        e.n += 1;
    }
};

// no else: a new mob kind fails to compile here until its hidden state has a view
// (kb/debug-view.txt, F3 coverage)
fn kind_view(cv: *Canvas, game: *const Game, i: usize, more: *Extra) void {
    const r = &game.mobs;
    if (r.row(i).blast) |b| blast_area(cv, r, i, b);
    if (!r.alive(i)) return;
    switch (r.kind[i]) {
        .grazer => grazer_view(cv, r, i, more),
        .crab => crab_view(cv, r, i, more),
        .collie => collie_view(cv, r, i, more),
        .banger => {},
        .tripod => tripod_view(cv, game, i, more),
        .kite => kite_view(r, i, more),
        .pigeonhole => pigeonhole_view(cv, r, i, more),
    }
}

fn grazer_view(cv: *Canvas, r: *const Mobs, i: usize, more: *Extra) void {
    const ring = mob_specials.lawn(r, i);
    cv.circle(ring.center, ring.radius, lawn_ring);
    const h = &r.herd;
    more.add("call {d} scatter {d} {s}", .{
        h.call_of(i),
        h.scatter_of(i),
        if (h.is_stray(i)) "stray" else "home",
    });
}

fn crab_view(cv: *Canvas, r: *const Mobs, i: usize, more: *Extra) void {
    const mid = r.middle(i);
    switch (r.state[i]) {
        .roll => {
            const a = r.aim[i];
            const len = @max(engine.vecmath.len(a), 1);
            const e = [2]f32{ mid[0] + a[0] / len * 2 * aim_px, mid[1] + a[1] / len * 2 * aim_px };
            cv.line(mid, e, striking);
        },
        .guard => more.add("clinks under poise {d}", .{r.row(i).guard.?.holds}),
        else => {},
    }
}

fn collie_view(cv: *Canvas, r: *const Mobs, i: usize, more: *Extra) void {
    var members: usize = 0;
    var strays: usize = 0;
    for (r.herd.slots.used()) |row| {
        if (row.lead != i or !r.alive(row.mob)) continue;
        members += 1;
        strays += @intFromBool(row.stray);
    }
    more.add("herd {d} strays {d}", .{ members, strays });
    if (r.state[i] != .fetch) return;
    const mid = r.middle(i);
    cv.circle(mid, r.row(i).shed.?.reach, fetch_ring);
    if (r.herd.nearest_stray(r, i)) |s| cv.line(mid, r.middle(s), chases);
}

fn tripod_view(cv: *Canvas, game: *const Game, i: usize, more: *Extra) void {
    const r = &game.mobs;
    const b = r.row(i).beam.?;
    beam_kind(cv, game, i, b);
    const t = r.tripods.of(i);
    more.add("count {d} of {d} lost {d}", .{ t.count, b.count, t.lost });
    more.add("legs {d}", .{t.legs});
}

fn kite_view(r: *const Mobs, i: usize, more: *Extra) void {
    const reel = r.reels[i];
    more.add("reel {d} of {d} {s}", .{
        reel.notch,
        Reel.notches,
        if (reel.in_reach()) "low" else "high",
    });
    more.add("{s} {d} run {d} swaps {d}", .{
        @tagName(reel.hold),
        reel.wait,
        reel.streak,
        reel.changes,
    });
}

fn pigeonhole_view(cv: *Canvas, r: *const Mobs, i: usize, more: *Extra) void {
    const d = r.row(i).decoy.?;
    const open = r.state[i] == .windup;
    cv.circle(decoy.mouth(r, i, d), d.mouth_px, if (open) open_mouth else shut_mouth);
    const mouth: []const u8 = mouth: {
        if (open) break :mouth "open";
        if (r.state[i] == .file) break :mouth "filing";
        break :mouth "shut";
    };
    more.add("V {s}", .{mouth});
}

fn blast_area(cv: *Canvas, r: *const Mobs, i: usize, b: mob_kinds.Blast) void {
    const mid = r.middle(i);
    const c: palette.Color = switch (r.state[i]) {
        .down => return if (b.ring_harm > 0 and r.timer[i] > 0) cv.circle(mid, b.ring, winding),
        .brace, .vent, .turn => blast_field,
        .hiss => winding,
        .bang => striking,
        else => return,
    };
    const half = std.math.degreesToRadians(b.cone / 2);
    const dir = r.blasters.cone(i);
    for ([2]f32{ -half, half }) |a| {
        const e = collie_drive.turn(dir, a);
        cv.line(mid, .{ mid[0] + e[0] * b.depth, mid[1] + e[1] * b.depth }, c);
    }
    const n = @max(2, @round(2 * half * b.depth / circle_gap));
    var k: f32 = 0;
    while (k <= n) : (k += 1) {
        const e = collie_drive.turn(dir, -half + 2 * half * k / n);
        cv.dot(.{ @floor(mid[0] + e[0] * b.depth), @floor(mid[1] + e[1] * b.depth) }, c);
    }
}

fn beam_kind(cv: *Canvas, game: *const Game, i: usize, b: mob_kinds.Beam) void {
    const r = &game.mobs;
    const f = r.feet(i);
    const me = ear(game);
    const d: @Vector(2, f32) = .{ me[0] - f[0], me[1] - f[1] };
    if (@reduce(.Add, d * d) <= b.range * b.range) {
        if (grid.Sight.cast(r.cover_tiles(), f, me)) |s| {
            const at = [2]f32{ f[0] + d[0] * s, f[1] + d[1] * s };
            cv.line(f, at, blocked);
            const len = @max(engine.vecmath.len(d), 1);
            const in = [2]f32{ at[0] + d[0] / len, at[1] + d[1] / len };
            cv.rect(tile_around(in), blocked);
        } else cv.line(f, me, sees);
    }
    switch (r.state[i]) {
        .count, .burst => cv.plus(r.tripods.of(i).beam, beam_end),
        .chase => {
            var rated: grid.Sight.Scores = .{};
            _ = r.plan(i, me, &game.solid, &rated);
            for (rated.tile[0..rated.n], rated.score[0..rated.n]) |t, v| {
                if (v <= Mobs.Lookout.closing / 2) continue;
                const m = Mobs.tile_mid(t);
                cv.dot(m, if (grid.Sight.clear(r.cover_tiles(), m, me)) sees else spots);
            }
            const goal_tile = Mobs.tile_xy(r.tripods.of(i).goal);
            cv.rect(tile_around(Mobs.tile_mid(goal_tile)), goal);
            cv.plus(r.lookout(i, me).ahead, ahead);
        },
        else => {},
    }
}

fn the_player(cv: *Canvas, game: *const Game, look: View) void {
    const p = &game.player;
    const now = player_look.sprite(p);
    const drawn = player_look.sprite_at(p, look.draw_t);
    const lag = [2]f32{ drawn.x - now.x, drawn.y - now.y };
    const f = moved(p.feet(), lag);
    const top = drawn.y + body_top;
    const body: Box = .{ f[0] - body_pad, top, f[2] + 2 * body_pad, f[1] + f[3] - top };
    if (p.parrying()) cv.rect(body, parry) else if (p.invulnerable()) cv.rect(body, safe);
    cv.rect(f, hurt);
    if (p.mode == .attack) {
        const s = p.spec();
        if (p.sword_box()) |b| {
            cv.bold(moved(b, lag), striking);
        } else if (s.blade() and p.mode_ticks < s.windup) {
            cv.rect(moved(p.reach_box(s), lag), winding);
        }
    }
    var buf: [40]u8 = undefined;
    const mode = @tagName(p.mode);
    const line = if (p.mode == .attack)
        std.fmt.bufPrint(&buf, "{s} {s} {d}", .{ mode, @tagName(p.move), p.mode_ticks })
    else
        std.fmt.bufPrint(&buf, "{s} {d}", .{ mode, p.mode_ticks });
    cv.label(.{ f[0] + f[2] / 2, top - 1 }, &.{line catch mode});
}

fn corner(cv: *Canvas, game: *const Game, layer: Layer, clock: Clock) void {
    var up: usize = 0;
    for (0..game.mobs.n) |i| up += @intFromBool(game.mobs.alive(i));
    const heard = ear(game);
    const gust = engine.wind.blow(game.tick, heard[0], heard[1], game.weather().gusts());
    var rate_buf: [24]u8 = undefined;
    const ms = clock.frame_ms orelse 0;
    const rate: []const u8 = rate: {
        if (clock.frame_ms == null) break :rate "paused";
        if (ms == 0) break :rate "fps -";
        const fps = 1000 / ms;
        break :rate std.fmt.bufPrint(&rate_buf, "fps {d:.0} {d:.1} ms", .{ fps, ms }) catch "";
    };
    var a: [48]u8 = undefined;
    var b: [48]u8 = undefined;
    const tag = @tagName(layer);
    const first = std.fmt.bufPrint(&a, "{s}, tick {d}, {s}", .{ tag, game.tick, rate }) catch tag;
    const second = std.fmt.bufPrint(&b, "bots {d} of {d}, parts {d}, wind {d:.2}", .{
        up,
        game.mobs.n,
        game.parts.n,
        gust,
    }) catch "";
    var c: [80]u8 = undefined;
    var d: [80]u8 = undefined;
    var e: [80]u8 = undefined;
    const costs = laps.rows(&c, &d, &e);
    for ([_][]const u8{ first, second, costs[0], costs[1], costs[2] }, 0..) |row, k| {
        const w: f32 = @floatFromInt(text.layout.line_px(row));
        const y: f32 = @floatFromInt(margin + k * art_font.line);
        cv.write(row, cv.view[0] - margin - w, y);
    }
}

fn ear(game: *const Game) [2]f32 {
    const f = game.player.feet();
    return .{ f[0] + f[2] / 2, f[1] + f[3] / 2 };
}

fn tile(p: [2]f32) Box {
    return .{ p[0], p[1], engine.layout.tile_px, engine.layout.tile_px };
}

fn tile_around(p: [2]f32) Box {
    return tile(
        .{
            @floor(p[0] / engine.layout.tile_px) * engine.layout.tile_px,
            @floor(p[1] / engine.layout.tile_px) * engine.layout.tile_px,
        },
    );
}

fn moved(b: Box, d: [2]f32) Box {
    return .{ b[0] + d[0], b[1] + d[1], b[2], b[3] };
}

const Canvas = struct {
    out: []engine.layout.Sprite,
    n: usize = 0,
    cam: [2]f32,
    view: [2]f32,

    fn put(cv: *Canvas, x: f32, y: f32, cell: u32) void {
        if (cv.n == cv.out.len) return;
        cv.out[cv.n] = engine.cell.hud(x, y, cell);
        cv.n += 1;
    }

    fn shows(cv: *const Canvas, x: f32, y: f32, w: f32, h: f32) bool {
        return x + w > 0 and y + h > 0 and x < cv.view[0] and y < cv.view[1];
    }

    fn dot(cv: *Canvas, at: [2]f32, c: palette.Color) void {
        const x = at[0] - cv.cam[0];
        const y = at[1] - cv.cam[1];
        if (!cv.shows(x, y, 1, 1)) return;
        const o = particles.origin;
        cv.put(x - o[0], y - o[1], particles.shape_cell(.dot, c, false));
    }

    fn run(cv: *Canvas, at: [2]f32, len: f32, down: bool, c: palette.Color) void {
        const axis: usize = @intFromBool(down);
        var k: f32 = 0;
        if (len < engine.layout.tile_px) {
            while (k < len) : (k += 1) {
                var p = at;
                p[axis] += k;
                cv.dot(p, c);
            }
            return;
        }
        const long: [2]f32 = if (down) .{
            1,
            engine.layout.tile_px,
        } else .{ engine.layout.tile_px, 1 };
        while (k < len) : (k += engine.layout.tile_px) {
            const x = at[0] - cv.cam[0] + if (down) 0 else @min(k, len - engine.layout.tile_px);
            const y = at[1] - cv.cam[1] + if (down) @min(k, len - engine.layout.tile_px) else 0;
            if (cv.shows(x, y, long[0], long[1])) cv.put(x, y, debug_line(c, down));
        }
    }

    fn rect(cv: *Canvas, b: Box, c: palette.Color) void {
        if (b[2] < 1 or b[3] < 1) return;
        if (!cv.shows(b[0] - cv.cam[0], b[1] - cv.cam[1], b[2], b[3])) return;
        cv.run(.{ b[0], b[1] }, b[2], false, c);
        if (b[3] < 2) return;
        cv.run(.{ b[0], b[1] + b[3] - 1 }, b[2], false, c);
        if (b[3] < 3) return;
        cv.run(.{ b[0], b[1] + 1 }, b[3] - 2, true, c);
        if (b[2] >= 2) cv.run(.{ b[0] + b[2] - 1, b[1] + 1 }, b[3] - 2, true, c);
    }

    fn bold(cv: *Canvas, b: Box, c: palette.Color) void {
        cv.rect(b, c);
        cv.rect(.{ b[0] + 1, b[1] + 1, b[2] - 2, b[3] - 2 }, c);
    }

    fn circle(cv: *Canvas, mid: [2]f32, r: f32, c: palette.Color) void {
        if (!cv.shows(mid[0] - r - cv.cam[0], mid[1] - r - cv.cam[1], 2 * r + 1, 2 * r + 1)) return;
        const n = @max(12, @round(2 * std.math.pi * r / circle_gap));
        var k: f32 = 0;
        while (k < n) : (k += 1) {
            const a = k * 2 * std.math.pi / n;
            cv.dot(.{ @floor(mid[0] + r * @cos(a)), @floor(mid[1] + r * @sin(a)) }, c);
        }
    }

    fn line(cv: *Canvas, a: [2]f32, b: [2]f32, c: palette.Color) void {
        const d = [2]f32{ b[0] - a[0], b[1] - a[1] };
        const n = @max(1, @floor(engine.vecmath.len(d) / line_gap));
        var k: f32 = 0;
        while (k <= n) : (k += 1) {
            cv.dot(.{ @floor(a[0] + d[0] * k / n), @floor(a[1] + d[1] * k / n) }, c);
        }
    }

    fn plus(cv: *Canvas, at: [2]f32, c: palette.Color) void {
        const p = [2]f32{ @floor(at[0]), @floor(at[1]) };
        cv.dot(p, c);
        for ([_]f32{ 1, 2 }) |k| {
            cv.dot(.{ p[0] - k, p[1] }, c);
            cv.dot(.{ p[0] + k, p[1] }, c);
            cv.dot(.{ p[0], p[1] - k }, c);
            cv.dot(.{ p[0], p[1] + k }, c);
        }
    }

    fn edges(cv: *Canvas, mask: *const [grid.w * grid.h]bool, c: palette.Color) void {
        const W = grid.w;
        const first = tile_of(cv.cam);
        const last = tile_of(.{ cv.cam[0] + cv.view[0] - 1, cv.cam[1] + cv.view[1] - 1 });
        for (first[1]..last[1] + 1) |ty| for (first[0]..last[0] + 1) |tx| {
            if (!mask[ty * W + tx]) continue;
            const x: f32 = @floatFromInt(tx * engine.layout.tile_px);
            const y: f32 = @floatFromInt(ty * engine.layout.tile_px);
            const edge = engine.layout.tile_px - 1;
            if (ty > 0 and !mask[(ty - 1) * W + tx]) cv.run(
                .{ x, y },
                engine.layout.tile_px,
                false,
                c,
            );
            if (ty + 1 < grid.h and !mask[(ty + 1) * W + tx]) {
                cv.run(.{ x, y + edge }, engine.layout.tile_px, false, c);
            }
            if (tx > 0 and !mask[ty * W + tx - 1]) cv.run(
                .{ x, y },
                engine.layout.tile_px,
                true,
                c,
            );
            if (tx + 1 < W and !mask[ty * W + tx + 1]) cv.run(
                .{ x + edge, y },
                engine.layout.tile_px,
                true,
                c,
            );
        };
    }

    fn label(cv: *Canvas, at: [2]f32, rows: []const []const u8) void {
        const line_h: f32 = art_font.line;
        var y = @round(at[1] - cv.cam[1]) - line_h * @as(f32, @floatFromInt(rows.len));
        for (rows) |row| {
            const w: f32 = @floatFromInt(text.layout.line_px(row));
            cv.write(row, @round(at[0] - cv.cam[0] - w / 2), y);
            y += line_h;
        }
    }

    fn write(cv: *Canvas, s: []const u8, x: f32, y: f32) void {
        if (cv.out.len - cv.n < s.len) return;
        const w: f32 = @floatFromInt(text.layout.line_px(s));
        if (!cv.shows(x, y, w, art_font.line)) return;
        cv.n += lettering.text_at(cv.out[cv.n..], s, x, y, .{});
    }
};

fn tile_of(p: [2]f32) [2]usize {
    var out: [2]usize = undefined;
    const size = [2]f32{ grid.w, grid.h };
    inline for (0..2) |i| {
        out[i] = @intFromFloat(
            std.math.clamp(@floor(p[i] / engine.layout.tile_px), 0, size[i] - 1),
        );
    }
    return out;
}

const controls = @import("../input/controls.zig");
const art_font = @import("../art/font.zig");
const art_sheet = @import("../art/base/sheet.zig");
const engine = @import("engine");
const mob_kinds = @import("../entities/mobs/kinds.zig");
const grid = @import("../world/overworld/grid.zig");
const View = @import("../View.zig");
const Dummy = @import("../entities/Dummy.zig");
const interactables = @import("../entities/interactables.zig");
const Hedge = @import("../systems/weapons/Hedge.zig");
const Status = @import("../systems/fight/Status.zig");
const lettering = @import("../view/ui/lettering.zig");
const mob_types = @import("../entities/mobs/types.zig");
const status = @import("../fight/status.zig");
const player_look = @import("../player/look.zig");
const status_charge = @import("../systems/fight/Status/Charge.zig");
const test_util = @import("../systems/test_util.zig");

test "the key turns it on and off, shift cycles the layers only while it is on" {
    const t = std.testing;
    var k: Toggle = .{};
    k.press(true);
    try t.expect(k.on and k.layer == .all);
    for ([_]Layer{ .actors, .world, .all }) |want| {
        k.press(true);
        try t.expect(k.on and k.layer == want);
    }
    k.press(false);
    try t.expect(!k.on);
    var c: Clock = .{ .frame_ms = 0 };
    c.follow(20);
    try t.expectEqual(@as(?f32, 20), c.frame_ms);
    c.follow(10);
    try t.expectEqual(@as(?f32, 20 - 10 * ms_follow), c.frame_ms);
}

fn covered(list: []const engine.layout.Sprite, c: palette.Color) [64][64]bool {
    var px: [64][64]bool = @splat(@splat(false));
    const o = particles.origin;
    for (list) |s| {
        const x: i32 = @intFromFloat(s.x);
        const y: i32 = @intFromFloat(s.y);
        const down = s.cell == debug_line(c, true);
        if (s.cell == particles.shape_cell(.dot, c, false)) {
            mark(&px, x + @as(i32, @intFromFloat(o[0])), y + @as(i32, @intFromFloat(o[1])));
        } else if (down or s.cell == debug_line(c, false)) for (0..engine.layout.tile_px) |k| {
            const d: i32 = @intCast(k);
            if (down) mark(&px, x, y + d) else mark(&px, x + d, y);
        };
    }
    return px;
}

fn mark(px: *[64][64]bool, x: i32, y: i32) void {
    if (x >= 0 and y >= 0 and x < 64 and y < 64) px[@intCast(y)][@intCast(x)] = true;
}

test "a box's rim covers its edge px and nothing else, every size up to 40 x 40" {
    var buf: [64]engine.layout.Sprite = undefined;
    for (1..41) |w| for (1..41) |h| {
        var cv: Canvas = .{ .out = &buf, .cam = .{ 0, 0 }, .view = .{ 64, 64 } };
        cv.rect(.{ 3, 5, @floatFromInt(w), @floatFromInt(h) }, .lime);
        try std.testing.expect(cv.n <= 2 * @as(usize, @min(w, 15)) + 2 * @as(usize, @min(h, 15)));
        const px = covered(buf[0..cv.n], .lime);
        for (0..64) |y| for (0..64) |x| {
            const in_box = x >= 3 and x < 3 + w and y >= 5 and y < 5 + h;
            const rim = in_box and (x == 3 or x == 2 + w or y == 5 or y == 4 + h);
            try std.testing.expectEqual(rim, px[y][x]);
        };
    };
}

test "culled to the view: nothing drawn that does not show, a full buffer stops it" {
    var buf: [8]engine.layout.Sprite = undefined;
    var cv: Canvas = .{ .out = &buf, .cam = .{ 100, 100 }, .view = .{ 64, 64 } };
    cv.rect(.{ 0, 0, 40, 40 }, .red);
    cv.circle(.{ 0, 0 }, 30, .red);
    cv.line(.{ 0, 0 }, .{ 90, 90 }, .red);
    try std.testing.expectEqual(@as(usize, 0), cv.n);
    cv.rect(.{ 90, 90, 40, 40 }, .red);
    try std.testing.expectEqual(@as(usize, 6), cv.n);
    cv.circle(.{ 132, 132 }, 30, .red);
    try std.testing.expectEqual(buf.len, cv.n);
}

fn fight(k: usize) controls.Actions {
    var acts: controls.Actions = .empty;
    if (k % 37 == 0) acts.insert(.attack);
    if (k % 70 == 20) acts.insert(.parry);
    if (k % 90 == 60) acts.insert(.roll);
    if (k % 200 < 20) acts.insert(.left);
    return acts;
}

test "drawn every tick in every layer, the overlay changes nothing in the game" {
    const t = std.testing;
    var drawn = Game.init();
    drawn.teleport(21, 23);
    var hedge: Hedge.Wall = .{ .age = 0, .at = .{ .{ 23, 22 }, .{ 23, 23 }, .{ 23, 24 } } };
    hedge.up.set(0);
    hedge.waiting.set(2);
    drawn.hedge.walls.items[0] = hedge;
    var plain = drawn;
    var buf: [4096]engine.layout.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    var lunges: usize = 0;
    var most: usize = 0;
    for (0..900) |k| {
        drawn.step(fight(k));
        plain.step(fight(k));
        const cam = overworld.camera(scene.focus(&drawn, .{}), view);
        for (std.enums.values(Layer)) |l| {
            most = @max(most, overlay(&buf, &drawn, .{}, cam, view, l, .{ .frame_ms = 16 }));
        }
        for (0..drawn.mobs.n) |i| lunges += @intFromBool(drawn.mobs.lunging(i));
    }
    try t.expect(lunges > 0 and most > 100);
    try t.expectEqual(plain, drawn);
}

test "layers: walls only in world and all, the mobs' boxes only in actors and all" {
    const t = std.testing;
    var g = Game.init();
    g.teleport(21, 23);
    var buf: [4096]engine.layout.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    const cam = overworld.camera(scene.focus(&g, .{}), view);
    const walls = [_]u32{ debug_line(wall, false), debug_line(wall, true) };
    const bodies = [_]u32{particles.shape_cell(.dot, hurt, false)};
    for (std.enums.values(Layer)) |l| {
        const list = buf[0..overlay(&buf, &g, .{}, cam, view, l, .{})];
        var seen = [2]bool{ false, false };
        for (list) |s| {
            try t.expect(@as(engine.layout.Size, @bitCast(s.size)).screen);
            seen[0] = seen[0] or std.mem.indexOfScalar(u32, &walls, s.cell) != null;
            seen[1] = seen[1] or std.mem.indexOfScalar(u32, &bodies, s.cell) != null;
        }
        try t.expectEqual(l != .actors, seen[0]);
        try t.expectEqual(l != .world, seen[1]);
    }
}

test "the corner lines fit the narrowest view at their longest" {
    const longest = [_][]const u8{
        "actors, tick 4294967295, fps 1000 999.9 ms",
        "bots 8 of 8, parts 160, wind -2.00",
    };
    for (longest) |s| {
        try std.testing.expect(text.layout.line_px(s) + 2 * margin <= scene.min_view_w);
    }
}

test "the cost rows fit the narrowest view and use only glyphs the font has" {
    laps.laps.avg = @splat(99.9);
    laps.laps.peak = @splat(99.9);
    laps.gpu_ms = 99.9;
    defer laps.laps.reset();
    var a: [80]u8 = undefined;
    var b: [80]u8 = undefined;
    var c: [80]u8 = undefined;
    for (laps.rows(&a, &b, &c)) |s| {
        try std.testing.expect(text.layout.line_px(s) + 2 * margin <= scene.min_view_w);
        for (s) |ch| try std.testing.expect(ch == ' ' or
            std.mem.indexOfScalar(u8, art_font.chars, ch) != null);
    }
}

test "every kind in every state, burning and charged, draws its view and changes nothing" {
    const t = std.testing;
    var buf: [4096]engine.layout.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    for (std.enums.values(mob_types.Kind)) |k| {
        var g = Game.init_plain();
        test_util.arena(&g, overworld.baked.mob_homes[0..1], &.{k});
        const m = g.mobs.middle(0);
        g.player.place(.{ m[0] - 8, m[1] + 24 });
        const cam = overworld.camera(scene.focus(&g, .{}), view);
        for ([_]status.Kind{ .burn, .charge }) |kind| {
            g.statuses.add(Status.Carrier.mob(0), kind, 600, 3);
        }
        for (std.enums.values(mob_types.State)) |s| {
            g.mobs.state[0] = s;
            g.mobs.timer[0] = 5;
            const twin = g;
            try t.expect(overlay(&buf, &g, .{}, cam, view, .actors, .{}) > 0);
            try t.expectEqual(twin, g);
        }
    }
}

test "the pigeonhole's V is drawn in its own color while open" {
    const t = std.testing;
    var buf: [4096]engine.layout.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    var g = Game.init_plain();
    test_util.arena(&g, overworld.baked.mob_homes[0..1], &.{.pigeonhole});
    g.player.place(g.mobs.middle(0));
    const cam = overworld.camera(scene.focus(&g, .{}), view);
    const open_dot = particles.shape_cell(.dot, open_mouth, false);
    var seen: [2]usize = undefined;
    for ([2]mob_types.State{ .patrol, .windup }, &seen) |s, *n| {
        g.mobs.state[0] = s;
        n.* = 0;
        for (buf[0..overlay(&buf, &g, .{}, cam, view, .actors, .{})]) |sp| {
            n.* += @intFromBool(sp.cell == open_dot);
        }
    }
    try t.expect(seen[0] == 0 and seen[1] > 0);
}

// the debug view's line cells: a row of one color a palette entry, flat or down
fn debug_line(c: @import("palette").Color, down: bool) u32 {
    const first: u8 = if (down) 80 else 64;
    return engine.cell.at(first + @backingInt(c), 2);
}

test "the debug lines: 16 px of one color along the cell's top or left, the rest clear" {
    for (1..16) |c| for ([_]bool{ false, true }) |down| {
        const at: engine.layout.Cell = @bitCast(
            debug_line(@fromBackingInt(@as(u4, @intCast(c))), down),
        );
        for (0..engine.layout.tile_px) |y| for (0..engine.layout.tile_px) |x| {
            const on = if (down) x == 0 else y == 0;
            const tx = @as(usize, at.tx) * engine.layout.tile_px;
            const px = art_sheet.pixel(tx + x, @as(usize, at.ty) * engine.layout.tile_px + y);
            try std.testing.expectEqual(if (on) c else 0, px);
        };
    };
}
