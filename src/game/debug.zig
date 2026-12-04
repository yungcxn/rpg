// the debug view (F3 in main.zig, shift+F3 the next layer, ctl `debug`): hit, hurt and
// collision boxes, the robots' senses, homes, aims and states, the player's parry and safe
// windows, walls, water, ledges, hazards and what E reaches, two corner lines of numbers.
// screen sprites over everything (unlit, 1 px), read from the game and never written to it:
// off, the frame is the one without it to the byte (kb/debug-view.txt)
const std = @import("std");
const palette = @import("palette");
const art = @import("art.zig");
const Game = @import("Game.zig");
const world_mod = @import("world.zig");
const robots_mod = @import("robots.zig");
const particles = @import("particles.zig");
const scene = @import("scene.zig");
const text = @import("text.zig");
const sight = @import("sight.zig");

const C = palette.Color;
const Box = [4]f32;
const tile_px = art.tile_px;

// a color per kind of thing
const hurt: C = .sky;
const collide: C = .lime;
const striking: C = .red;
const winding: C = .orange;
const spots: C = .sand;
const lets_go: C = .rust;
const homes: C = .purple;
const chases: C = .pink;
const reach: C = .peach;
const wall: C = .blue;
const water: C = .snow;
const ledge: C = .wine;
const hazard: C = .red;
const parry: C = .snow;
const safe: C = .sand;
const low: C = .green;
const sees: C = .lime;
const blocked: C = .red;
const beam_end: C = .orange;
const goal: C = .snow;
const ahead: C = .pink;

// px of rim between two dots of a circle, of a line between two dots; px an aim line reaches
const circle_gap = 4;
const line_gap = 2;
const aim_px = 20;
// the player's body around its feet box: this much wider each side, from this far under its
// sprite's top
const body_pad = 1;
const body_top = 4;
// the corner lines from the view's top right (the hud keeps the top left)
const margin = 3;
// the frame time follows each new frame by this share
const ms_follow = 0.1;

pub const Layer = enum { all, actors, world };

// on or off, and what it shows
pub const Toggle = struct {
    on: bool = false,
    layer: Layer = .all,

    // the key turns it on and off; with shift, while on, it shows the next layer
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

// what the loop knows and the game does not: ms a frame takes (0: no sample yet), null while
// paused (scripted runs: the corner reads the same run to run)
pub const Clock = struct {
    frame_ms: ?f32 = 0,

    // the next frame `ms` long
    pub fn follow(c: *Clock, ms: f32) void {
        const was = c.frame_ms orelse 0;
        c.frame_ms = if (was == 0) ms else was + (ms - was) * ms_follow;
    }
};

// the overlay's screen sprites into `out` for the view at `cam`; returns the count, stops
// when `out` is full
pub fn overlay(
    out: []art.Sprite,
    game: *const Game,
    cam: [2]f32,
    view: [2]f32,
    layer: Layer,
    clock: Clock,
) usize {
    var cv: Canvas = .{ .out = out, .cam = cam, .view = view };
    if (layer != .actors) the_world(&cv, game);
    if (layer != .world) {
        cv.rect(game.dummy_body(), hurt);
        for (0..game.bolts.n) |i| cv.bold(game.bolts.box(i), striking);
        for (0..game.robots.n) |i| robot(&cv, game, i);
        the_player(&cv, game);
    }
    corner(&cv, game, layer, clock);
    return cv.n;
}

// walls (the objects standing on them too), water you wade, ledges you hop, what hurts on
// touch, the tiles E reaches into (things, items, the princess)
fn the_world(cv: *Canvas, game: *const Game) void {
    const w = game.world;
    cv.edges(&game.solid, wall);
    // solid but low (signs, fences, ledges, posts): sight passes over them
    var under: world_mod.Solid = undefined;
    for (&under, game.solid, w.cover) |*u, s, c| u.* = s and !c;
    cv.edges(&under, low);
    cv.edges(&w.shallow, water);
    cv.edges(&w.ledge, ledge);
    for (w.hazards) |r| cv.rect(r, hazard);
    for (w.thing_pos, w.thing_kind) |p, k| cv.rect(world_mod.thing_foot(k, p), reach);
    for (w.pickup_pos, 0..) |p, i| if (!game.taken.isSet(i)) cv.rect(tile(p), reach);
    cv.rect(tile(.{ w.princess[0], w.princess[1] + tile_px }), reach);
}

// robot i: its home and walk, the field that changes its mind (spotting while it patrols,
// giving up once it is after the player), its boxes, the line to the player or its aim, its
// state, timer, hp and poise. any kind: the numbers come from its row
fn robot(cv: *Canvas, game: *const Game, i: usize) void {
    const r = &game.robots;
    const mid = r.middle(i);
    const head = [2]f32{ mid[0], r.body_of(i)[1] - 1 };
    const state = r.state[i];
    if (!r.alive(i)) return cv.label(head, &.{@tagName(state)});
    const off = [2]f32{ mid[0] - r.pos[i][0], mid[1] - r.pos[i][1] };
    const home = [2]f32{ r.home[i][0] + off[0], r.home[i][1] + off[1] };
    cv.plus(home, homes);
    cv.circle(home, robots_mod.patrol_radius, homes);
    const senses = r.row(i).senses;
    if (state == .patrol) {
        cv.circle(mid, senses.spot, spots);
    } else cv.circle(mid, senses.give_up, lets_go);
    cv.rect(r.base_of(i), collide);
    cv.rect(r.body_of(i), hurt);
    const aim = [2]f32{ mid[0] + r.aim[i][0] * aim_px, mid[1] + r.aim[i][1] * aim_px };
    if (r.lunging(i)) {
        cv.bold(strike_box(r, i), striking);
        cv.line(mid, aim, striking);
    } else if (state == .windup) {
        cv.rect(strike_box(r, i), winding);
        cv.line(mid, aim, winding);
    } else if (state == .alert or state == .chase) cv.line(mid, ear(game), chases);
    var rows: [3][32]u8 = undefined;
    const name = @tagName(state);
    const now = if (r.timer[i] == 0) name else std.fmt.bufPrint(&rows[0], "{s} {d}", .{
        name,
        r.timer[i],
    }) catch name;
    const bar = std.fmt.bufPrint(&rows[1], "hp {d} po {d}", .{ r.hp[i], r.poise[i] }) catch "";
    const b = r.row(i).beam orelse return cv.label(head, &.{ now, bar });
    beam_kind(cv, game, i, b);
    const n = std.fmt.bufPrint(&rows[2], "count {d} of {d} lost {d}", .{
        r.count[i],
        b.count,
        r.lost[i],
    }) catch "";
    cv.label(head, &.{ now, bar, n });
}

// a beam kind's sight: the ray from its feet to the player within its range (lime clear; red
// to where a tile blocks it, that tile rimmed), its beam's end while it counts or bursts; while
// it seeks, the tiles it rated (lime: they see the player, sand: they do not), its goal tile
// and where it expects the player to be
fn beam_kind(cv: *Canvas, game: *const Game, i: usize, b: robots_mod.Beam) void {
    const r = &game.robots;
    const f = r.feet(i);
    const me = ear(game);
    const d = [2]f32{ me[0] - f[0], me[1] - f[1] };
    if (d[0] * d[0] + d[1] * d[1] <= b.range * b.range) {
        if (sight.cast(r.cover, f, me)) |s| {
            const at = [2]f32{ f[0] + d[0] * s, f[1] + d[1] * s };
            cv.line(f, at, blocked);
            // just past the border it meets: inside the tile that blocks
            const len = @max(@sqrt(d[0] * d[0] + d[1] * d[1]), 1);
            const in = [2]f32{ at[0] + d[0] / len, at[1] + d[1] / len };
            cv.rect(tile_around(in), blocked);
        } else cv.line(f, me, sees);
    }
    switch (r.state[i]) {
        .count, .burst => cv.plus(r.beam[i], beam_end),
        .chase => {
            var rated: sight.Scores = .{};
            _ = r.plan(i, me, &game.solid, &rated);
            for (rated.tile[0..rated.n], rated.score[0..rated.n]) |t, v| {
                if (v <= robots_mod.Lookout.closing / 2) continue;
                const m = robots_mod.tile_mid(t);
                cv.dot(m, if (sight.clear(r.cover, m, me)) sees else spots);
            }
            cv.rect(tile_around(robots_mod.tile_mid(robots_mod.tile_xy(r.goal[i]))), goal);
            cv.plus(r.lookout(i, me).ahead, ahead);
        },
        else => {},
    }
}

// what a lunging robot hurts with
// shortcut: its body until lane crab's strike_box (the claw's reach) lands, then only that
fn strike_box(r: *const robots_mod.Robots, i: usize) Box {
    if (comptime @hasDecl(robots_mod.Robots, "strike_box")) return r.strike_box(i);
    return r.body_of(i);
}

// the player's feet (it walks into walls and takes hits with them), its swing (wind up
// outlined, the blade out bold), the parry window or a safe stretch (roll, riposte, change)
// around its body, its mode, move and ticks. the boxes ride with the drawn body (it is
// drawn between ticks)
fn the_player(cv: *Canvas, game: *const Game) void {
    const p = &game.player;
    const now = p.sprite();
    const drawn = p.sprite_at(game.draw_t);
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

// the layer, the tick, the frame rate (or paused), robots up of all, particles, the wind
// at the player's feet (signed: + blows right)
fn corner(cv: *Canvas, game: *const Game, layer: Layer, clock: Clock) void {
    var up: usize = 0;
    for (0..game.robots.n) |i| up += @intFromBool(game.robots.alive(i));
    const gust = particles.wind_at(game.tick, ear(game), game.weather().gusts());
    var rate_buf: [24]u8 = undefined;
    const ms = clock.frame_ms orelse 0;
    const rate: []const u8 = if (clock.frame_ms == null)
        "paused"
    else if (ms == 0)
        "fps -"
    else
        std.fmt.bufPrint(&rate_buf, "fps {d:.0} {d:.1} ms", .{ 1000 / ms, ms }) catch "";
    var a: [48]u8 = undefined;
    var b: [48]u8 = undefined;
    const tag = @tagName(layer);
    const first = std.fmt.bufPrint(&a, "{s}, tick {d}, {s}", .{ tag, game.tick, rate }) catch tag;
    const second = std.fmt.bufPrint(&b, "bots {d} of {d}, parts {d}, wind {d:.2}", .{
        up,
        game.robots.n,
        game.parts.n,
        gust,
    }) catch "";
    for ([_][]const u8{ first, second }, 0..) |row, k| {
        const w: f32 = @floatFromInt(text.line_px(row));
        const y: f32 = @floatFromInt(margin + k * art.font.line);
        cv.write(row, cv.view[0] - margin - w, y);
    }
}

// where the robots aim and the senses measure to: the middle of the player's feet
fn ear(game: *const Game) [2]f32 {
    const f = game.player.feet();
    return .{ f[0] + f[2] / 2, f[1] + f[3] / 2 };
}

fn tile(p: [2]f32) Box {
    return .{ p[0], p[1], tile_px, tile_px };
}

// the tile `p` lies in
fn tile_around(p: [2]f32) Box {
    return tile(.{ @floor(p[0] / tile_px) * tile_px, @floor(p[1] / tile_px) * tile_px });
}

fn moved(b: Box, d: [2]f32) Box {
    return .{ b[0] + d[0], b[1] + d[1], b[2], b[3] };
}

// screen sprites from world px: `cam` the view's top left, culled to the view, up to
// `out.len`
const Canvas = struct {
    out: []art.Sprite,
    n: usize = 0,
    cam: [2]f32,
    view: [2]f32,

    fn put(cv: *Canvas, x: f32, y: f32, cell: u32) void {
        if (cv.n == cv.out.len) return;
        cv.out[cv.n] = art.hud(x, y, cell);
        cv.n += 1;
    }

    // a screen rect x, y, w, h touches the view
    fn shows(cv: *const Canvas, x: f32, y: f32, w: f32, h: f32) bool {
        return x + w > 0 and y + h > 0 and x < cv.view[0] and y < cv.view[1];
    }

    // the world px at `at`
    fn dot(cv: *Canvas, at: [2]f32, c: C) void {
        const x = at[0] - cv.cam[0];
        const y = at[1] - cv.cam[1];
        if (!cv.shows(x, y, 1, 1)) return;
        const o = particles.origin;
        cv.put(x - o[0], y - o[1], particles.shape_cell(.dot, c, false));
    }

    // `len` world px from `at` rightward (or down): 16 px lines, the last pulled back to end
    // on the run's end; a run under 16 px dot by dot
    fn run(cv: *Canvas, at: [2]f32, len: f32, down: bool, c: C) void {
        const axis: usize = @intFromBool(down);
        var k: f32 = 0;
        if (len < tile_px) {
            while (k < len) : (k += 1) {
                var p = at;
                p[axis] += k;
                cv.dot(p, c);
            }
            return;
        }
        const long: [2]f32 = if (down) .{ 1, tile_px } else .{ tile_px, 1 };
        while (k < len) : (k += tile_px) {
            const x = at[0] - cv.cam[0] + if (down) 0 else @min(k, len - tile_px);
            const y = at[1] - cv.cam[1] + if (down) @min(k, len - tile_px) else 0;
            if (cv.shows(x, y, long[0], long[1])) cv.put(x, y, art.debug_line(c, down));
        }
    }

    // a box's 1 px rim, inside x, y, w, h
    fn rect(cv: *Canvas, b: Box, c: C) void {
        if (b[2] < 1 or b[3] < 1) return;
        if (!cv.shows(b[0] - cv.cam[0], b[1] - cv.cam[1], b[2], b[3])) return;
        cv.run(.{ b[0], b[1] }, b[2], false, c);
        if (b[3] < 2) return;
        cv.run(.{ b[0], b[1] + b[3] - 1 }, b[2], false, c);
        if (b[3] < 3) return;
        cv.run(.{ b[0], b[1] + 1 }, b[3] - 2, true, c);
        if (b[2] >= 2) cv.run(.{ b[0] + b[2] - 1, b[1] + 1 }, b[3] - 2, true, c);
    }

    // a 2 px rim inside the box (what hits now)
    fn bold(cv: *Canvas, b: Box, c: C) void {
        cv.rect(b, c);
        cv.rect(.{ b[0] + 1, b[1] + 1, b[2] - 2, b[3] - 2 }, c);
    }

    // a dotted circle around `mid`, a dot every `circle_gap` px of its rim
    fn circle(cv: *Canvas, mid: [2]f32, r: f32, c: C) void {
        if (!cv.shows(mid[0] - r - cv.cam[0], mid[1] - r - cv.cam[1], 2 * r + 1, 2 * r + 1)) return;
        const n = @max(12, @round(2 * std.math.pi * r / circle_gap));
        var k: f32 = 0;
        while (k < n) : (k += 1) {
            const a = k * 2 * std.math.pi / n;
            cv.dot(.{ @floor(mid[0] + r * @cos(a)), @floor(mid[1] + r * @sin(a)) }, c);
        }
    }

    // a dotted line from `a` to `b`, both ends dotted
    fn line(cv: *Canvas, a: [2]f32, b: [2]f32, c: C) void {
        const d = [2]f32{ b[0] - a[0], b[1] - a[1] };
        const n = @max(1, @floor(@sqrt(d[0] * d[0] + d[1] * d[1]) / line_gap));
        var k: f32 = 0;
        while (k <= n) : (k += 1) {
            cv.dot(.{ @floor(a[0] + d[0] * k / n), @floor(a[1] + d[1] * k / n) }, c);
        }
    }

    // a small plus (a home)
    fn plus(cv: *Canvas, at: [2]f32, c: C) void {
        const p = [2]f32{ @floor(at[0]), @floor(at[1]) };
        cv.dot(p, c);
        for ([_]f32{ 1, 2 }) |k| {
            cv.dot(.{ p[0] - k, p[1] }, c);
            cv.dot(.{ p[0] + k, p[1] }, c);
            cv.dot(.{ p[0], p[1] - k }, c);
            cv.dot(.{ p[0], p[1] + k }, c);
        }
    }

    // the rim of a tile mask's regions in the view: a 16 px line along each side of a masked
    // tile facing an unmasked one (none along the map's edge)
    fn edges(cv: *Canvas, mask: *const [world_mod.w * world_mod.h]bool, c: C) void {
        const W = world_mod.w;
        const first = tile_of(cv.cam);
        const last = tile_of(.{ cv.cam[0] + cv.view[0] - 1, cv.cam[1] + cv.view[1] - 1 });
        for (first[1]..last[1] + 1) |ty| for (first[0]..last[0] + 1) |tx| {
            if (!mask[ty * W + tx]) continue;
            const x: f32 = @floatFromInt(tx * tile_px);
            const y: f32 = @floatFromInt(ty * tile_px);
            const edge = tile_px - 1;
            if (ty > 0 and !mask[(ty - 1) * W + tx]) cv.run(.{ x, y }, tile_px, false, c);
            if (ty + 1 < world_mod.h and !mask[(ty + 1) * W + tx]) {
                cv.run(.{ x, y + edge }, tile_px, false, c);
            }
            if (tx > 0 and !mask[ty * W + tx - 1]) cv.run(.{ x, y }, tile_px, true, c);
            if (tx + 1 < W and !mask[ty * W + tx + 1]) cv.run(.{ x + edge, y }, tile_px, true, c);
        };
    }

    // rows of text centered on world x `at[0]`, the last row's foot on world y `at[1]`
    fn label(cv: *Canvas, at: [2]f32, rows: []const []const u8) void {
        const line_h: f32 = art.font.line;
        var y = @round(at[1] - cv.cam[1]) - line_h * @as(f32, @floatFromInt(rows.len));
        for (rows) |row| {
            const w: f32 = @floatFromInt(text.line_px(row));
            cv.write(row, @round(at[0] - cv.cam[0] - w / 2), y);
            y += line_h;
        }
    }

    // text from its top left in view px, whole or not at all
    fn write(cv: *Canvas, s: []const u8, x: f32, y: f32) void {
        if (cv.out.len - cv.n < s.len) return;
        const w: f32 = @floatFromInt(text.line_px(s));
        if (!cv.shows(x, y, w, art.font.line)) return;
        cv.n += scene.text_at(cv.out[cv.n..], s, x, y, .{});
    }
};

fn tile_of(p: [2]f32) [2]usize {
    var out: [2]usize = undefined;
    const size = [2]f32{ world_mod.w, world_mod.h };
    inline for (0..2) |i| {
        out[i] = @intFromFloat(std.math.clamp(@floor(p[i] / tile_px), 0, size[i] - 1));
    }
    return out;
}

const input = @import("input.zig");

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

// the view px of color `c` the dots and lines in `list` cover
fn covered(list: []const art.Sprite, c: C) [64][64]bool {
    var px: [64][64]bool = @splat(@splat(false));
    const o = particles.origin;
    for (list) |s| {
        const x: i32 = @intFromFloat(s.x);
        const y: i32 = @intFromFloat(s.y);
        const down = s.cell == art.debug_line(c, true);
        if (s.cell == particles.shape_cell(.dot, c, false)) {
            mark(&px, x + @as(i32, @intFromFloat(o[0])), y + @as(i32, @intFromFloat(o[1])));
        } else if (down or s.cell == art.debug_line(c, false)) for (0..tile_px) |k| {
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
    var buf: [64]art.Sprite = undefined;
    for (1..41) |w| for (1..41) |h| {
        var cv: Canvas = .{ .out = &buf, .cam = .{ 0, 0 }, .view = .{ 64, 64 } };
        cv.rect(.{ 3, 5, @floatFromInt(w), @floatFromInt(h) }, .lime);
        // a run costs a sprite per px under 16 px, else one per 16 px started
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
    var buf: [8]art.Sprite = undefined;
    var cv: Canvas = .{ .out = &buf, .cam = .{ 100, 100 }, .view = .{ 64, 64 } };
    cv.rect(.{ 0, 0, 40, 40 }, .red);
    cv.circle(.{ 0, 0 }, 30, .red);
    cv.line(.{ 0, 0 }, .{ 90, 90 }, .red);
    try std.testing.expectEqual(@as(usize, 0), cv.n);
    // its top and left edges lie above and left of the view: 3 lines each along the others
    cv.rect(.{ 90, 90, 40, 40 }, .red);
    try std.testing.expectEqual(@as(usize, 6), cv.n);
    cv.circle(.{ 132, 132 }, 30, .red);
    try std.testing.expectEqual(buf.len, cv.n);
}

// a fight by the wrecks: light swings, parries, a roll, a step now and then
fn fight(k: usize) input.Actions {
    var acts: input.Actions = .empty;
    if (k % 37 == 0) acts.insert(.attack);
    if (k % 70 == 20) acts.insert(.parry);
    if (k % 90 == 60) acts.insert(.roll);
    if (k % 200 < 20) acts.insert(.left);
    return acts;
}

test "drawn every tick in every layer, the overlay changes nothing in the game" {
    const t = std.testing;
    var drawn = Game.init(&world_mod.overworld);
    drawn.teleport(21, 23);
    var plain = drawn;
    var buf: [4096]art.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    var lunges: usize = 0;
    var most: usize = 0;
    for (0..900) |k| {
        drawn.step(fight(k));
        plain.step(fight(k));
        const cam = scene.camera(scene.focus(&drawn), view);
        for (std.enums.values(Layer)) |l| {
            most = @max(most, overlay(&buf, &drawn, cam, view, l, .{ .frame_ms = 16 }));
        }
        for (0..drawn.robots.n) |i| lunges += @intFromBool(drawn.robots.lunging(i));
    }
    try t.expect(lunges > 0 and most > 100);
    try t.expectEqual(plain, drawn);
}

test "layers: walls only in world and all, the robots' boxes only in actors and all" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.teleport(21, 23);
    var buf: [4096]art.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    const cam = scene.camera(scene.focus(&g), view);
    const walls = [_]u32{ art.debug_line(wall, false), art.debug_line(wall, true) };
    const bodies = [_]u32{particles.shape_cell(.dot, hurt, false)};
    for (std.enums.values(Layer)) |l| {
        const list = buf[0..overlay(&buf, &g, cam, view, l, .{})];
        var seen = [2]bool{ false, false };
        for (list) |s| {
            try t.expect(@as(art.Size, @bitCast(s.size)).screen);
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
    for (longest) |s| try std.testing.expect(text.line_px(s) + 2 * margin <= scene.min_view_w);
}
