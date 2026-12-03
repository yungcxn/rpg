// what the renderer sees each frame: camera and the y sorted sprite list.
const std = @import("std");
const art = @import("art.zig");
const world_mod = @import("world.zig");
const Game = @import("Game.zig");
const Player = @import("Player.zig");
const lighting = @import("lighting.zig");
const dialogue = @import("dialogue.zig");
const items = @import("items.zig");
const input = @import("input.zig");
const combat = @import("combat.zig");
const particles = @import("particles.zig");
const ambience = @import("ambience.zig");
const robots_mod = @import("robots.zig");
const palette = @import("palette");
const Dir = art.Dir;

const tile_px = art.tile_px;
const hearts = 3;
const hud_margin = 4;
const max_dynamic = 192 + particles.max + robots_mod.max * poise_bar_w;
// a carried pot or rock sits this far above the player's sprite top
const carry_dy = 11;
const max_fireflies = 8;
// fireflies: out at night, drifting around their spots, px and radians per second
const firefly_drift = [2]f32{ 14, 8 };
const firefly_light_radius = 14;
const firefly_color = 0x9c8a30;
const lamp_light_radius = 60;
const firefly_height = 12;
const sunflower_head_height = 23;
const lamp_color = 0xffb060;
const blink_ticks = 4;
const robot_eye_radius = 18;
const robot_eye_color = 0xff7040;
const robot_eye_height = 8;
const robot_walk_ticks = 8;
// a hit dummy leans away while the wobble is above this, swings back past upright, stands
const dummy_back_from = 11;
const dummy_still_from = 4;
const robot_shiver_ticks = 3;
// a chipped robot's poise: a 1 px bar this wide, this far over the robot's highest art px,
// its fill dimming down the ramp (sand, orange, rust) over the last ticks before the bar is
// whole
const poise_bar_w = 10;
const poise_bar_dy = 2;
const poise_fade_ticks = 16;
// the highest art px over the body tile in any frame of a robot on its feet (the lunge's leap
// passes under the bar), from its cell top: the bar stays put while the body bobs
const robot_top: f32 = blk: {
    @setEvalBranchQuota(100_000);
    const r = art.robot;
    const frames = r.walk ++ [_]u32{ r.alert, r.windup[0], r.windup[1], r.recover, r.stagger };
    var top: usize = tile_px;
    for (frames) |f| {
        const c: art.Cell = @bitCast(f);
        const left = (@as(usize, c.tx) + (r.w - 1) / 2) * tile_px;
        for (0..tile_px) |y| for (0..tile_px) |x| {
            if (art.pixel(left + x, @as(usize, c.ty) * tile_px + y) != 0) top = @min(top, y);
        };
    }
    break :blk top;
};
// rain: drop tiles at full rain (two streaks each), splash cells on the ground (px) and the
// share of them splashing at full rain, px per tick a streak falls (sideways a third of
// that, like the streaks lean)
const max_drops = 90;
const storm_pour = 1.6;
const splash_cell = 32;
const splash_share = 0.7;
const fall_px = 5.0;
const splash_ticks = 8;
const rain_margin = 16.0;
// leaves in a windy spell: how many at full wind, px per tick they fly (with the rain) and
// bob, ticks per tumble frame
const max_leaves = 36;
const leaf_px = 2.5;
const leaf_bob = 6.0;
const tumble_ticks = 5;
// the lantern in hand: top left of its cell from the player's top left per facing; down,
// right and left draw it in front (its cell bottom below the player's feet), up behind
const hand = std.enums.EnumArray(Dir, [2]f32).init(.{
    .down = .{ 12, 17 },
    .up = .{ 1, 15 },
    .right = .{ 9, 17 },
    .left = .{ 1, 17 },
});
// the flame inside the held lantern cell
const flame = [2]f32{ 3, 4 };
// the bag: a box of tiles centered in the view, a slot per key item and bag stack
const bag_box_cols = 11;
const bag_box_rows = 5;
const slot_gap = 18;
// dialogue box in tiles, centered at the bottom of the view; text inset in art px. the
// name plate peeks out above its top left, the arrow blinks when the next page waits
const box_cols = 13;
const box_rows = 3;
const box_margin = 6;
const text_inset = 8;
// the controls menu: 13 x 7 tiles fit the narrowest view (4:3 at 160 rows: 213 px)
const menu_box_cols = 13;
const menu_box_rows = 7;
const menu_col_px = 96;
const plate_peek = 12;
const plate_inset = 6;
const plate_max_cols = 6;
const arrow_blink_ticks = 20;
// the narrowest view (4:3 at 180 px, `engine.Renderer.Config.min_aspect`)
const min_view_w = 240;
comptime {
    const text_w = dialogue.cols * art.font.advance + 2 * text_inset;
    if (box_cols * tile_px < text_w) @compileError("dialogue box narrower than its text");
    if (box_cols * tile_px + 2 * box_margin > min_view_w) @compileError("box wider than a view");
}
// bolts fly this high over their ground point; their and the saber's light
const bolt_lift = 10;
const bolt_frame_ticks = 4;
const bolt_light_radius = 14;
const bolt_color = 0x90d8ff;
const saber_light_radius = 44;
const saber_color = 0xb0f0ff;
// the cable's crackle flashes its end this many ticks
const arc_flash_ticks = 4;
const arc_light_radius = 26;
const arc_color = 0xd0f0ff;
const arc_height = 3;
// the "press E" bubble sits just above the princess's head
const bubble_dy = 4;
// screen sprites drawn last: hearts, stamina, mana, the name plate and name, the box, its
// text, the arrow
const max_ui = 2 * hearts + 6 * art.stamina.pieces + 2 + 2 * plate_max_cols + box_cols * box_rows +
    dialogue.cols * dialogue.rows + 1 + bag_box_cols * bag_box_rows +
    3 * (std.enums.values(items.Item).len + items.bag_slots) + 8;

// extra render load for performance tests, spread over the view; not part of the world
pub const Stress = struct {
    sprites: u32 = 0,
    lights: u32 = 0,
};
const stress_spacing = 8;
const stress_light_radius = 48;
const stress_light_color = 0x604830;

// centers `target`, clamps to the map, centers the map when it is smaller than the view
pub fn camera(target: [2]f32, view: [2]f32) [2]f32 {
    const map_px = [2]f32{ world_mod.w * tile_px, world_mod.h * tile_px };
    var cam: [2]f32 = undefined;
    inline for (0..2) |i| {
        cam[i] = if (view[i] >= map_px[i])
            (map_px[i] - view[i]) / 2
        else
            std.math.clamp(target[i] - view[i] / 2, 0, map_px[i] - view[i]);
    }
    return cam;
}

// the sword overlay is 3x3 tiles centered on the player sprite, one frame per swing phase;
// it hangs `sword_feet_up` px below the player's feet and stands on them (shadow, light)
const sword_offset = [2]f32{ -tile_px, -tile_px / 2 };
const sword_feet_up = 8;

fn sword_sprite(p: *const Player, me: art.Sprite) ?art.Sprite {
    if (p.mode != .attack) return null;
    const f = p.swing_phase();
    const b = p.blade_block();
    var c: art.Cell = @bitCast(switch (p.dir) {
        .right, .left => art.sword.right(b)[f],
        .down => art.sword.down(b)[f],
        .up => art.sword.up(b)[f],
    });
    c.flip = p.dir == .left;
    // a wider form's sprite reaches past the feet; the overlay stays on them
    const x = me.x + p.overhang();
    const at = [2]f32{ x + sword_offset[0], me.y + sword_offset[1] };
    return art.feet_up(art.sprite(at[0], at[1], @bitCast(c), 3, 3), sword_feet_up);
}

// the blade passes behind the body facing up, and while raised behind the head on the sides
fn sword_behind(p: *const Player) bool {
    const side = p.dir == .left or p.dir == .right;
    return p.dir == .up or (side and p.swing_phase() == 0);
}

// a robot's frame by what it does, facing the player (or where it lunges); a wreck stays
// where it went down until the robots reset
fn robot_sprite(game: *const Game, i: usize) art.Sprite {
    const r = &game.robots;
    const p = r.pos[i];
    const me = game.player.feet();
    const left = if (r.state[i] == .lunge) r.aim[i][0] < 0 else me[0] + me[2] / 2 < p[0] + 8;
    const step = game.tick / robot_walk_ticks % art.robot.walk.len;
    const shiver = game.tick / robot_shiver_ticks % art.robot.windup.len;
    var c: art.Cell = @bitCast(switch (r.state[i]) {
        .patrol, .chase => art.robot.walk[step],
        .alert => art.robot.alert,
        .windup => art.robot.windup[shiver],
        .lunge => art.robot.lunge,
        .recover => art.robot.recover,
        // shortcut: a parried robot shows its stagger frame until it gets its own
        .stagger, .open => art.robot.stagger,
        .down => art.robot.wreck,
    });
    c.flip = left;
    const w = art.robot.w;
    return art.sprite(p[0] - (w - 1) * tile_px / 2, p[1], @bitCast(c), w, 1);
}

// over a chipped robot: the poise left in its color, the rest ink, a dot sprite per px
// (particle shapes), sorted just in front of the robot
fn poise_bar(dyn: *Dynamic, r: *const robots_mod.Robots, i: usize, key: f32) void {
    const rest = r.poise_rest[i];
    if (rest == 0 or !r.alive(i)) return;
    const fill = poise_bar_w * @as(u32, r.poise[i]) / r.row(i).poise;
    const half = poise_fade_ticks / 2;
    const c: palette.Color = if (rest > poise_fade_ticks)
        .sand
    else if (rest > half) .orange else .rust;
    const p = r.pos[i];
    const left = p[0] + (tile_px - poise_bar_w) / 2 - particles.origin[0];
    const top = p[1] + robot_top - poise_bar_dy - particles.origin[1];
    for (0..poise_bar_w) |x| {
        const lit = x < fill;
        const cell = particles.shape_cell(.dot, if (lit) c else .ink, lit);
        const at = left + @as(f32, @floatFromInt(x));
        dyn.add_keyed(art.flat(art.sprite(at, top, cell, 1, 1)), key + 0.1);
    }
}

// a small shake of the view after a hit: one art px, side to side, fading
pub fn shake(game: *const Game) [2]f32 {
    if (game.shake == 0) return .{ 0, 0 };
    const side: f32 = if (game.shake % 2 == 0) 1 else -1;
    return .{ side, if (game.shake > 3) side * 0.5 else 0 };
}

pub fn focus(game: *const Game) [2]f32 {
    const p = game.player.sprite_at(game.draw_t);
    return .{ p.x + tile_px / 2, p.y + tile_px };
}

// the cable's flash radius: full on its crackle, shrinking over the next ticks, null after
// (the game's tick is past the step that threw the sparks)
fn arc_flash(tick: u32) ?f32 {
    for (1..arc_flash_ticks + 1) |k| if (ambience.cable_spark(tick -% @as(u32, @intCast(k)))) {
        const left: f32 = @floatFromInt(arc_flash_ticks + 1 - k);
        return arc_light_radius * left / arc_flash_ticks;
    };
    return null;
}

fn visible(s: art.Sprite, cam: [2]f32, view: [2]f32) bool {
    return overlaps(s, .{ cam[0], cam[1], cam[0] + view[0], cam[1] + view[1] });
}

// on screen or close enough to throw a sun shadow into it
fn casts_in(s: art.Sprite, cam: [2]f32, view: [2]f32) bool {
    const r = art.cast_reach;
    const right = cam[0] + view[0] + r[0];
    return overlaps(s, .{ cam[0] - r[0], cam[1] - r[1], right, cam[1] + view[1] + r[1] });
}

fn rain_hash(i: usize, salt: u32) u32 {
    var v = @as(u32, @intCast(i)) *% 0x9E3779B1 +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    return v ^ v >> 12;
}

// falling streaks over the view (and a margin), on top of the world; flat so they are lit
// like the ground and throw no shadow
fn drops(out: []art.Sprite, rain: f32, t: f32, cam: [2]f32, view: [2]f32) usize {
    const count = @min(out.len, @as(usize, @intFromFloat(@round(rain * max_drops))));
    const span = [2]f32{ view[0] + 2 * rain_margin, view[1] + 2 * rain_margin };
    for (out[0..count], 0..) |*s, i| {
        const x0: f32 = @floatFromInt(rain_hash(i, 1) % 4096);
        const y0: f32 = @floatFromInt(rain_hash(i, 2) % 4096);
        const x = @mod(x0 - t * fall_px / 3, span[0]);
        const y = @mod(y0 + t * fall_px, span[1]);
        const at = [2]f32{ cam[0] - rain_margin + x, cam[1] - rain_margin + y };
        s.* = art.flat(art.sprite(at[0], at[1], art.weather.drop, 1, 1));
    }
    return count;
}

// splashes where drops hit the ground, each a crown then a ring, on spots fixed in the world
// (they stay put as the view moves): each `splash_cell` px square of ground holds one now
// and then, more often the harder it rains
fn splashes(out: []art.Sprite, rain: f32, tick: u32, cam: [2]f32, view: [2]f32) usize {
    if (rain <= 0) return 0;
    const cell: f32 = splash_cell;
    const first = [2]i32{
        @intFromFloat(@floor((cam[0] - tile_px) / cell)),
        @intFromFloat(@floor((cam[1] - tile_px) / cell)),
    };
    const last = [2]i32{
        @intFromFloat(@floor((cam[0] + view[0]) / cell)),
        @intFromFloat(@floor((cam[1] + view[1]) / cell)),
    };
    const share: u32 = @intFromFloat(rain * splash_share * 1024);
    var n: usize = 0;
    var cy = first[1];
    while (cy <= last[1]) : (cy += 1) {
        var cx = first[0];
        while (cx <= last[0]) : (cx += 1) {
            if (n == out.len) return n;
            const id: usize = @as(u32, @bitCast(cx)) *% 7919 +% @as(u32, @bitCast(cy)) *% 104729;
            const life = tick + rain_hash(id, 6) % splash_ticks;
            const spot = life / splash_ticks;
            if (rain_hash(id, spot +% 13) % 1024 >= share) continue;
            const x: f32 = @floatFromInt(rain_hash(id, spot) % splash_cell);
            const y: f32 = @floatFromInt(rain_hash(id, spot +% 7) % splash_cell);
            const phase = life % splash_ticks * art.weather.splash.len / splash_ticks;
            const corner = [2]f32{ @floatFromInt(cx), @floatFromInt(cy) };
            const at = [2]f32{ corner[0] * cell + x, corner[1] * cell + y };
            out[n] = art.flat(art.sprite(at[0], at[1], art.weather.splash[phase], 1, 1));
            n += 1;
        }
    }
    return n;
}

// the puddles the ground is wet enough for, on screen
fn puddles(out: []art.Sprite, game: *const Game, cam: [2]f32, view: [2]f32) usize {
    var n: usize = 0;
    const w = game.world;
    for (w.puddle_pos, w.puddle_fill, 0..) |p, fill, i| {
        if (n == out.len) break;
        if (game.wetness < fill) continue;
        const c = art.weather.puddle[i % art.weather.puddle.len];
        const s = art.flat(art.sprite(p[0], p[1], c, 1, 1));
        if (!visible(s, cam, view)) continue;
        out[n] = s;
        n += 1;
    }
    return n;
}

// leaves blown across the view in a windy spell, tumbling (flipping) as they go
fn leaves(out: []art.Sprite, windy: f32, t: f32, cam: [2]f32, view: [2]f32) usize {
    const count = @min(out.len, @as(usize, @intFromFloat(@round(windy * max_leaves))));
    const span = [2]f32{ view[0] + 2 * rain_margin, view[1] + 2 * rain_margin };
    for (out[0..count], 0..) |*s, i| {
        const fi: f32 = @floatFromInt(i);
        const x0: f32 = @floatFromInt(rain_hash(i, 3) % 4096);
        const y0: f32 = @floatFromInt(rain_hash(i, 4) % 4096);
        const x = @mod(x0 - t * leaf_px, span[0]);
        const y = @mod(y0 + t * leaf_px / 6, span[1]) + @sin(t * 0.08 + fi) * leaf_bob;
        const turn = (@as(usize, @intFromFloat(t)) / tumble_ticks + i) % art.weather.leaf_frames;
        const tx = art.weather.leaf[i % 2] + turn;
        var c: art.Cell = @bitCast(art.cell(@intCast(tx), art.weather.leaf_ty));
        c.flip = i % 3 == 0;
        const at = [2]f32{ @floor(cam[0] - rain_margin + x), @floor(cam[1] - rain_margin + y) };
        s.* = art.flat(art.sprite(at[0], at[1], @bitCast(c), 1, 1));
    }
    return count;
}

fn block_casts_in(b: art.Sprite, cam: [2]f32, view: [2]f32) bool {
    const k: art.Block = @bitCast(b.cell);
    const r = art.cast_reach;
    const right = b.x + @as(f32, @floatFromInt(k.w));
    const bottom = b.y + @as(f32, @floatFromInt(k.h));
    return right > cam[0] - r[0] and bottom > cam[1] - r[1] and
        b.x < cam[0] + view[0] + r[0] and b.y < cam[1] + view[1] + r[1];
}

// sprite rect against a world rect: left, top, right, bottom
fn overlaps(s: art.Sprite, r: [4]f32) bool {
    const size: art.Size = @bitCast(s.size);
    const right = s.x + @as(f32, @floatFromInt(@as(u32, size.w) * tile_px));
    return right > r[0] and world_mod.bottom(s) > r[1] and s.x < r[2] and s.y < r[3];
}

fn princess_facing(game: *const Game) art.Dir {
    const p = game.player.sprite();
    const dx = p.x - game.world.princess[0];
    const dy = p.y - game.world.princess[1];
    if (@abs(dx) > @abs(dy)) return if (dx > 0) .right else .left;
    return if (dy > 0) .down else .up;
}

// fills `out` back to front and returns the used part
pub fn sprites(
    out: []art.Sprite,
    game: *const Game,
    cam: [2]f32,
    view: [2]f32,
    // terrain blocks (`world.terrain_blocks`), only their sun shadows show
    blocks: []const art.Sprite,
    stress: Stress,
) []art.Sprite {
    var dyn: Dynamic = .{};
    const me_ground = game.player.sprite_at(game.draw_t);
    var me = me_ground;
    me.y -= game.player.hop_lift();
    const feet_key = world_mod.bottom(me_ground);
    // after a hit the player blinks
    const shown = game.hurt_cool == 0 or game.hurt_cool / blink_ticks % 2 == 0;
    if (shown) {
        dyn.add_keyed(game.player.drawn(me), feet_key);
        if (sword_sprite(&game.player, me)) |sw| {
            const behind = sword_behind(&game.player);
            dyn.add_keyed(sw, if (behind) feet_key - 0.5 else feet_key + 0.5);
        }
        if (held_lantern(game, me)) |s| dyn.add(s);
        // carried over the head, drawn in front of it
        if (game.carry) |i| {
            const c = object_cell(game.world.obj_kind[i]);
            dyn.add_keyed(art.sprite(me.x, me.y - carry_dy, c, 1, 1), feet_key + 0.1);
        }
    }
    // spell bolts, glowing sparks a hand high over their ground point
    const shimmer = game.tick / bolt_frame_ticks % art.bolt.len;
    for (game.bolts.pos[0..game.bolts.n]) |b| {
        const at = [2]f32{ b[0] - tile_px / 2, b[1] - tile_px / 2 - bolt_lift };
        dyn.add_keyed(art.sprite(at[0], at[1], art.bolt[shimmer], 1, 1), b[1] + bolt_lift);
    }
    // the nova's ring grows around where it went off, over everything near it
    if (game.nova_age < Game.nova_ticks) {
        const f = @as(usize, game.nova_age) * art.nova.len / Game.nova_ticks;
        const c = game.nova_at;
        const at = [2]f32{ c[0] - 1.5 * tile_px, c[1] - 1.5 * tile_px - bolt_lift };
        const frames = if (game.nova_howl) art.howl else art.nova;
        const ring = art.sprite(at[0], at[1], frames[f], 3, 3);
        dyn.add_keyed(art.flat(ring), c[1] + tile_px);
    }
    const fe = game.player.feet();
    const wading = game.world.shallow[tile_of_point(.{ fe[0] + fe[2] / 2, fe[1] + fe[3] / 2 })];
    if (wading and game.player.hop == 0) {
        dyn.add_keyed(art.sprite(me.x, me.y + tile_px, art.objects.ripple, 1, 1), feet_key + 0.2);
    }
    for (game.world.obj_pos, game.world.obj_kind, 0..) |p, k, i| {
        if (game.gone.isSet(i)) continue;
        const sp = art.sprite(p[0], p[1], object_cell(k), 1, 1);
        if (casts_in(sp, cam, view)) dyn.add(sp);
    }
    if (game.shot) |sh| {
        const c = object_cell(game.world.obj_kind[sh.obj]);
        const sp = art.sprite(sh.pos[0] - tile_px / 2, sh.pos[1] - tile_px - sh.z, c, 1, 1);
        dyn.add_keyed(sp, sh.pos[1] + 2);
    }
    {
        // the dummy leans away from a hit, back upright as the wobble fades
        const d = game.world.dummy;
        var c: art.Cell = @bitCast(art.dummy.stand);
        if (game.dummy_wobble >= dummy_back_from) {
            c = @bitCast(art.dummy.lean);
            c.flip = game.dummy_side < 0;
        } else if (game.dummy_wobble >= dummy_still_from) {
            c = @bitCast(art.dummy.lean_back);
            c.flip = game.dummy_side < 0;
        }
        const sp = art.sprite(d[0], d[1], @bitCast(c), 1, 2);
        if (casts_in(sp, cam, view)) dyn.add(sp);
    }
    for (0..game.robots.n) |i| {
        const sp = robot_sprite(game, i);
        if (!casts_in(sp, cam, view)) continue;
        dyn.add(sp);
        poise_bar(&dyn, &game.robots, i, world_mod.bottom(sp));
    }
    const parts = &game.parts;
    for (0..parts.n) |i| {
        const s = parts.sprite(i);
        if (visible(s, cam, view)) dyn.add_keyed(s, parts.ground(i)[1]);
    }
    for (game.drops) |dr| if (dr.alive) {
        dyn.add(art.sprite(dr.pos[0], dr.pos[1], items.info.get(dr.item).icon, 1, 1));
    };
    for (game.world.thing_pos, game.world.thing_kind, 0..) |p, k, i| {
        const s = switch (k) {
            .sign => art.sprite(p[0], p[1], art.things.sign, 1, 1),
            .chest => art.sprite(p[0], p[1], if (game.used.isSet(i))
                art.things.chest_open
            else
                art.things.chest, 1, 1),
            .vending => art.sprite(p[0], p[1], art.things.vending, 1, 2),
            // drawn as props
            .well, .dish, .door => continue,
        };
        if (!casts_in(s, cam, view)) continue;
        dyn.add(s);
    }
    var flies: [max_fireflies][2]f32 = undefined;
    for (fireflies(game, &flies)) |f| dyn.add(art.sprite(f[0], f[1], art.things.firefly, 1, 1));
    for (game.world.pickup_pos, game.world.pickup_item, 0..) |p, it, i| {
        if (game.taken.isSet(i)) continue;
        const s = art.sprite(p[0], p[1], items.info.get(it).icon, 1, 1);
        if (!casts_in(s, cam, view)) continue;
        dyn.add(s);
    }
    const pr = game.world.princess;
    dyn.add(art.sprite(pr[0], pr[1], art.princess.get(princess_facing(game)), 1, 2));
    if (game.talk == null and game.can_talk()) {
        dyn.add(art.sprite(pr[0], pr[1] + bubble_dy, art.talk_bubble, 1, 1));
    }
    std.sort.insertion(Keyed, dyn.items[0..dyn.n], {}, by_key);

    const room = out.len - max_ui;
    var n: usize = 0;
    var d: usize = 0;
    // flat sprites lie on the ground: under everything standing
    for (game.world.props) |prop| {
        if (n == room) break;
        if (!is_flat(prop) or !casts_in(prop, cam, view)) continue;
        out[n] = prop;
        n += 1;
    }
    const wx = game.weather();
    const rain = wx.rain();
    // storms pour harder than rain
    const pour = wx.of(.rain) + wx.of(.storm) * storm_pour;
    n += splashes(out[n..room], rain, game.tick, cam, view);
    n += puddles(out[n..room], game, cam, view);
    for (game.world.props) |prop| {
        if (n == room) break;
        if (is_flat(prop) or !casts_in(prop, cam, view)) continue;
        while (d < dyn.n and n < room and dyn.items[d].key <= world_mod.bottom(prop)) {
            out[n] = dyn.items[d].s;
            n += 1;
            d += 1;
        }
        if (n == room) break;
        out[n] = prop;
        n += 1;
    }
    while (d < dyn.n and n < room) : (d += 1) {
        out[n] = dyn.items[d].s;
        n += 1;
    }
    const now = @as(f32, @floatFromInt(game.tick)) + game.draw_t;
    n += drops(out[n..room], pour, now, cam, view);
    n += leaves(out[n..room], wx.of(.windy), now, cam, view);
    for (blocks) |b| {
        if (n == room) break;
        if (!block_casts_in(b, cam, view)) continue;
        out[n] = b;
        n += 1;
    }
    // stress sprites on a grid over the view, on top of the world, unsorted
    const cols: u32 = @max(1, @as(u32, @intFromFloat(view[0])) / stress_spacing);
    for (0..stress.sprites) |i| {
        if (n == room) break;
        const k: u32 = @intCast(i);
        const x: f32 = @floatFromInt(k % cols * stress_spacing);
        const y: f32 = @floatFromInt(k / cols * stress_spacing);
        out[n] = art.sprite(cam[0] + x, cam[1] + @mod(y, view[1]), art.props.sunflower, 1, 2);
        n += 1;
    }
    // hearts from health in halves: full, half (over an empty one) or empty
    for (0..hearts) |i| {
        const x: f32 = @floatFromInt(hud_margin + i * (tile_px + 2));
        const left = @as(i32, game.health) - @as(i32, @intCast(i * 2));
        if (left == 1) {
            out[n] = art.hud(x, hud_margin, art.heart_empty);
            n += 1;
        }
        const c = if (left >= 2)
            art.heart_full
        else if (left == 1)
            art.heart_half
        else
            art.heart_empty;
        out[n] = art.hud(x, hud_margin, c);
        n += 1;
    }
    // stamina under the hearts, mana under it
    const bar_y = hud_margin + tile_px + 2;
    n += gauge(out[n..], bar_y, game.stamina / Game.max_stamina, art.stamina.fill);
    n += gauge(out[n..], bar_y + mana_dy, game.mana / combat.max_mana, art.stamina.mana_fill);
    const wolf_share = game.wolf_time / Game.wolf_max;
    n += wolf_gauge(out[n..], bar_y + 2 * mana_dy, wolf_share);
    const slot_x: f32 = @floatFromInt(hud_margin + hearts * (tile_px + 2) + 4);
    n += slot(out[n..], slot_x, hud_margin, game.inventory.held, 0);
    if (game.bag_open) n += bag(out[n..], game, view);
    if (game.talk) |t| n += talk_box(out[n..], t, view, game.tick);
    if (game.menu_open) n += controls(out[n..], view);
    return out[0..n];
}

// the controls menu: a box with the title, the movement row, the other actions in two
// columns and how to close or quit, all from the bindings (`input.menu_*`)
fn controls(out: []art.Sprite, view: [2]f32) usize {
    const half = (input.menu_cells.len + 1) / 2;
    const w: f32 = menu_box_cols * tile_px;
    const hgt: f32 = menu_box_rows * tile_px;
    const x0 = @floor((view[0] - w) / 2);
    const y0 = @floor((view[1] - hgt) / 2);
    var n: usize = 0;
    for (0..menu_box_rows) |r| for (0..menu_box_cols) |c| {
        const row: usize = if (r == 0) 0 else if (r == menu_box_rows - 1) 2 else 1;
        const col: usize = if (c == 0) 0 else if (c == menu_box_cols - 1) 2 else 1;
        const x = x0 + @as(f32, @floatFromInt(c * tile_px));
        const y = y0 + @as(f32, @floatFromInt(r * tile_px));
        out[n] = art.hud(x, y, art.box[row][col]);
        n += 1;
    };
    const line: f32 = art.font.line;
    const left = x0 + text_inset;
    n += text_at(out[n..], "CONTROLS", left, y0 + text_inset);
    n += text_at(out[n..], input.menu_move, left, y0 + text_inset + line * 1.5);
    for (input.menu_cells, 0..) |cell, i| {
        const col: f32 = @floatFromInt(i / half);
        const row: f32 = @floatFromInt(i % half);
        const x = left + col * menu_col_px;
        n += text_at(out[n..], cell, x, y0 + text_inset + line * (2.5 + row));
    }
    const bottom = y0 + hgt - text_inset - art.font.line + 2;
    n += text_at(out[n..], input.menu_footer, left, bottom);
    return n;
}

fn is_night(game: *const Game) bool {
    const h = game.hour();
    return h >= 20.5 or h < 5;
}

// where the fireflies are now (none by day); they fade out now and then
fn fireflies(game: *const Game, out: *[max_fireflies][2]f32) [][2]f32 {
    if (!is_night(game)) return out[0..0];
    const t = (@as(f32, @floatFromInt(game.tick)) + game.draw_t) / Game.ticks_per_second;
    var n: usize = 0;
    for (game.world.fireflies[0..@min(game.world.fireflies.len, max_fireflies)], 0..) |a, i| {
        const fi: f32 = @floatFromInt(i);
        if (@sin(t * 1.3 + fi * 2.1) < -0.4) continue;
        out[n] = .{
            a[0] + @sin(t * 0.6 + fi * 1.7) * firefly_drift[0],
            a[1] + @sin(t * 0.9 + fi * 2.3) * firefly_drift[1],
        };
        n += 1;
    }
    return out[0..n];
}

// where the held lantern's flame burns (world px) and the feet y its lantern sorts by, at
// the tick's position (embers start there)
pub const Flame = struct { at: [2]f32, foot: f32 };
pub fn lantern_flame(game: *const Game) ?Flame {
    const s = held_lantern(game, game.player.sprite()) orelse return null;
    return .{ .at = .{ s.x + flame[0], s.y + flame[1] }, .foot = world_mod.bottom(s) };
}

// the held lantern as a world sprite at the player's hand (not while rolling)
fn held_lantern(game: *const Game, me: art.Sprite) ?art.Sprite {
    const p = &game.player;
    const hands_free = p.mode != .roll and p.mode != .morph and p.shape().lantern;
    if (game.inventory.held != .lantern or !hands_free) return null;
    const o = hand.get(game.player.dir);
    return art.sprite(me.x + o[0], me.y + o[1], art.items.lantern_held, 1, 1);
}

// the empty capsule, a fill over each piece the share (0..1) reaches (rounded to the
// nearest piece); screen sprites, returns the count
fn gauge(out: []art.Sprite, y: f32, share: f32, fill: [3]u32) usize {
    return gauge_in(out, y, share, art.stamina.box, fill);
}

fn gauge_in(out: []art.Sprite, y: f32, share: f32, box: [3]u32, fill: [3]u32) usize {
    const pieces: f32 = art.stamina.pieces;
    var n: usize = 0;
    var x: f32 = hud_margin;
    for (0..art.stamina.pieces) |i| {
        const kind: usize = if (i == 0) 0 else if (i + 1 == art.stamina.pieces) 2 else 1;
        out[n] = art.hud(x, y, box[kind]);
        n += 1;
        if (share * pieces >= @as(f32, @floatFromInt(i)) + 0.5) {
            out[n] = art.hud(x, y, fill[kind]);
            n += 1;
        }
        x += @floatFromInt(art.stamina.width[kind]);
    }
    return n;
}

const mana_dy = 7;

// the wolf gauge in its own capsule
fn wolf_gauge(out: []art.Sprite, y: f32, share: f32) usize {
    return gauge_in(out, y, share, art.stamina.wolf_box, art.stamina.wolf_fill);
}

// a slot frame with an item icon and, above 1, a count; screen sprites, returns the count
fn slot(out: []art.Sprite, x: f32, y: f32, it: ?items.Item, count: u8) usize {
    out[0] = art.hud(x, y, art.items.slot);
    var n: usize = 1;
    const i = it orelse return n;
    out[n] = art.hud(x, y, items.info.get(i).icon);
    n += 1;
    if (count > 1) {
        const digits = [1]u8{'0' + @as(u8, @min(count, 9))};
        n += text_at(out[n..], &digits, x + tile_px - art.font.advance, y + tile_px - 7);
    }
    return n;
}

// the open bag: a box with the key items in the top row (the held one first) and the
// consumable stacks below
fn bag(out: []art.Sprite, game: *const Game, view: [2]f32) usize {
    const w: f32 = bag_box_cols * tile_px;
    const hgt: f32 = bag_box_rows * tile_px;
    const x0 = @floor((view[0] - w) / 2);
    const y0 = @floor((view[1] - hgt) / 2);
    var n: usize = 0;
    for (0..bag_box_rows) |r| for (0..bag_box_cols) |c| {
        const row: usize = if (r == 0) 0 else if (r == bag_box_rows - 1) 2 else 1;
        const col: usize = if (c == 0) 0 else if (c == bag_box_cols - 1) 2 else 1;
        const x = x0 + @as(f32, @floatFromInt(c * tile_px));
        const y = y0 + @as(f32, @floatFromInt(r * tile_px));
        out[n] = art.hud(x, y, art.box[row][col]);
        n += 1;
    };
    n += text_at(out[n..], "ITEMS", x0 + text_inset, y0 + text_inset);
    const inv = &game.inventory;
    var k: usize = 0;
    for (std.enums.values(items.Item)) |it| {
        if (items.info.get(it).kind != .key or !inv.keys.contains(it)) continue;
        const x = x0 + text_inset + @as(f32, @floatFromInt(k * slot_gap));
        n += slot(out[n..], x, y0 + 20, it, 0);
        k += 1;
    }
    for (inv.item[0..inv.len], inv.count[0..inv.len], 0..) |it, c, i| {
        const x = x0 + text_inset + @as(f32, @floatFromInt(i * slot_gap));
        n += slot(out[n..], x, y0 + 42, it, c);
    }
    return n;
}

// the dialogue: name plate, box, the page typed so far, the blinking arrow once it is done
// and more follows; screen sprites, returns the count
fn talk_box(out: []art.Sprite, t: Game.Talk, view: [2]f32, tick: u32) usize {
    const box_w: f32 = box_cols * tile_px;
    const x0 = @floor((view[0] - box_w) / 2);
    const y0 = view[1] - box_rows * tile_px - box_margin;
    var n: usize = 0;
    // plate first: the box covers its lower part
    const name_w = t.speech.who.len * art.font.advance + 2 * plate_inset;
    const plate_cols = @min((name_w + tile_px - 1) / tile_px, plate_max_cols);
    for (0..plate_cols) |c| {
        const col: usize = if (c == 0) 0 else if (c == plate_cols - 1) 2 else 1;
        const x = x0 + text_inset + @as(f32, @floatFromInt(c * tile_px));
        out[n] = art.hud(x, y0 - plate_peek, art.box[0][col]);
        n += 1;
    }
    n += text_at(out[n..], t.speech.who, x0 + text_inset + plate_inset, y0 - plate_peek + 3);
    for (0..box_rows) |r| for (0..box_cols) |c| {
        const row: usize = if (r == 0) 0 else if (r == box_rows - 1) 2 else 1;
        const col: usize = if (c == 0) 0 else if (c == box_cols - 1) 2 else 1;
        const x = x0 + @as(f32, @floatFromInt(c * tile_px));
        const y = y0 + @as(f32, @floatFromInt(r * tile_px));
        out[n] = art.hud(x, y, art.box[row][col]);
        n += 1;
    };
    n += text_at(out[n..], t.text(), x0 + text_inset, y0 + text_inset);
    if (t.done() and !t.last_page() and tick / arrow_blink_ticks % 2 == 0) {
        const x = x0 + box_w - text_inset - art.font.advance;
        out[n] = art.hud(x, y0 + box_rows * tile_px - text_inset - 2, art.next_arrow);
        n += 1;
    }
    return n;
}

// glyph sprites of text (rows split by '\n') with its top left at x, y; returns the count
fn text_at(out: []art.Sprite, text: []const u8, x: f32, y: f32) usize {
    var n: usize = 0;
    var rows = std.mem.splitScalar(u8, text, '\n');
    var r: usize = 0;
    while (rows.next()) |line| : (r += 1) for (line, 0..) |ch, c| {
        const g = art.glyph(ch) orelse continue;
        const gx = x + @as(f32, @floatFromInt(c * art.font.advance));
        const gy = y + @as(f32, @floatFromInt(r * art.font.line));
        out[n] = art.hud(gx, gy, g);
        n += 1;
    };
    return n;
}

// the held light first (the lantern in hand), then glows of visible sunflowers, up to
// `out.len`
pub fn lights(
    out: []art.Light,
    game: *const Game,
    cam: [2]f32,
    view: [2]f32,
    stress: Stress,
) []art.Light {
    if (out.len == 0) return out[0..0];
    var n: usize = 0;
    const me = game.player.sprite_at(game.draw_t);
    const lantern = if (game.player.shape().lantern) game.inventory.light() else null;
    if (lantern) |l| {
        // standing at the player's feet, shining from the flame in the hand
        const ground = [2]f32{ me.x + tile_px / 2, world_mod.bottom(me) - 1 };
        const height = if (held_lantern(game, me)) |s| ground[1] - (s.y + flame[1]) else tile_px;
        const color = lighting.by_night(l.color, game.hour());
        out[0] = .{
            .x = ground[0],
            .y = ground[1],
            .radius = l.radius,
            .color = color,
            .height = height,
        };
        n = 1;
    }
    for (game.world.lamps) |l| {
        if (n == out.len) break;
        const r = lamp_light_radius;
        const near = l[0] > cam[0] - r and l[0] < cam[0] + view[0] + r and
            l[1] > cam[1] - r and l[1] < cam[1] + view[1] + r;
        if (!near) continue;
        out[n] = .{
            .x = l[0],
            .y = l[1],
            .radius = lamp_light_radius,
            .color = lighting.by_night(lamp_color, game.hour()),
            .height = world_mod.lamp_height,
        };
        n += 1;
    }
    // the light saber glows from the hand, bolts as they fly
    if (game.player.weapon == .saber and n < out.len) {
        out[n] = .{
            .x = me.x + tile_px / 2,
            .y = world_mod.bottom(me) - 1,
            .radius = saber_light_radius,
            .color = lighting.by_night(saber_color, game.hour()),
            .height = tile_px,
        };
        n += 1;
    }
    for (game.bolts.pos[0..game.bolts.n]) |b| {
        if (n == out.len) break;
        out[n] = .{
            .x = b[0],
            .y = b[1] + bolt_lift,
            .radius = bolt_light_radius,
            .color = bolt_color,
            .height = bolt_lift,
        };
        n += 1;
    }
    if (arc_flash(game.tick)) |r| for (game.world.buzz) |b| {
        if (n == out.len) break;
        const end = [2]f32{ b[0] + Game.cable_end[0], b[1] + Game.cable_end[1] };
        const near = end[0] > cam[0] - r and end[0] < cam[0] + view[0] + r and
            end[1] > cam[1] - r and end[1] < cam[1] + view[1] + r;
        if (!near) continue;
        out[n] = .{
            .x = end[0],
            .y = end[1],
            .radius = r,
            .color = arc_color,
            .height = arc_height,
        };
        n += 1;
    };
    // a winding up robot's eye lights its surroundings: the telegraph shows in the dark too
    for (0..game.robots.n) |i| {
        if (n == out.len) break;
        if (game.robots.state[i] != .windup) continue;
        const p = game.robots.pos[i];
        out[n] = .{
            .x = p[0] + 8,
            .y = p[1] + 15,
            .radius = robot_eye_radius,
            .color = robot_eye_color,
            .height = robot_eye_height,
        };
        n += 1;
    }
    var flies: [max_fireflies][2]f32 = undefined;
    for (fireflies(game, &flies)) |f| {
        if (n == out.len) break;
        const glow = firefly_color;
        out[n] = .{
            .x = f[0] + 1,
            .y = f[1] + 1 + firefly_height,
            .radius = firefly_light_radius,
            .color = glow,
            .height = firefly_height,
        };
        n += 1;
    }
    for (game.world.props) |prop| {
        if (n == out.len) break;
        if (prop.cell != art.props.sunflower or !visible(prop, cam, view)) continue;
        // standing at its root, glowing from the flower head
        out[n] = .{
            .x = prop.x + tile_px / 2,
            .y = world_mod.bottom(prop) - 1,
            .height = sunflower_head_height,
            .radius = lighting.sunflower_glow.radius,
            .color = lighting.by_night(lighting.sunflower_glow.color, game.hour()),
        };
        n += 1;
    }
    // stress lights on a coprime walk over the view
    for (0..stress.lights) |i| {
        if (n == out.len) break;
        const fi: f32 = @floatFromInt(i);
        out[n] = .{
            .x = cam[0] + @mod(fi * 97, view[0]),
            .y = cam[1] + @mod(fi * 61, view[1]),
            .radius = stress_light_radius,
            .color = stress_light_color,
        };
        n += 1;
    }
    return out[0..n];
}

// moving and changing sprites with the y they sort by (their feet, unless said otherwise)
const Keyed = struct { s: art.Sprite, key: f32 };
const Dynamic = struct {
    items: [max_dynamic]Keyed = undefined,
    n: usize = 0,

    fn add(d: *Dynamic, s: art.Sprite) void {
        d.add_keyed(s, world_mod.bottom(s));
    }

    fn add_keyed(d: *Dynamic, s: art.Sprite, key: f32) void {
        if (d.n == max_dynamic) return;
        d.items[d.n] = .{ .s = s, .key = key };
        d.n += 1;
    }
};

fn by_key(_: void, a: Keyed, b: Keyed) bool {
    return a.key < b.key;
}

fn object_cell(k: world_mod.Object) u32 {
    return switch (k) {
        .pot => art.objects.pot,
        .rock => art.objects.rock,
        .bush => art.objects.bush,
    };
}

fn tile_of_point(p: [2]f32) usize {
    const tx: usize = @intFromFloat(std.math.clamp(p[0] / tile_px, 0, world_mod.w - 1));
    const ty: usize = @intFromFloat(std.math.clamp(p[1] / tile_px, 0, world_mod.h - 1));
    return ty * world_mod.w + tx;
}

fn is_flat(s: art.Sprite) bool {
    return @as(art.Size, @bitCast(s.size)).flat;
}

fn by_bottom(_: void, a: art.Sprite, b: art.Sprite) bool {
    return world_mod.bottom(a) < world_mod.bottom(b);
}

test "lights: the lantern only while held, first; only visible sunflowers" {
    var g = Game.init(&world_mod.overworld);
    var buf: [art.max_lights]art.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera(focus(&g), view);
    const without = lights(&buf, &g, cam, view, .{}).len;
    _ = g.inventory.add(.lantern, 1);
    const ls = lights(&buf, &g, cam, view, .{});
    try std.testing.expectEqual(without + 1, ls.len);
    try std.testing.expectEqual(items.info.get(.lantern).light.?.radius, ls[0].radius);
    // the sunflowers at tiles 36..38, 26..27 are near the spawn
    try std.testing.expect(ls.len >= 4);
    for (ls[1..]) |l| {
        const on_screen = l.x > cam[0] - tile_px and l.x < cam[0] + view[0] + tile_px;
        try std.testing.expect(on_screen);
    }
    g.inventory.cycle_held();
    try std.testing.expectEqual(without, lights(&buf, &g, cam, view, .{}).len);
}

test "lights: the cable's crackle flashes its end, shrinking, then goes out" {
    var t: u32 = 0;
    while (!ambience.cable_spark(t)) t += 1;
    try std.testing.expectEqual(null, arc_flash(t));
    try std.testing.expectEqual(@as(?f32, arc_light_radius), arc_flash(t + 1));
    try std.testing.expect(arc_flash(t + arc_flash_ticks).? < arc_light_radius / 2);
    try std.testing.expectEqual(null, arc_flash(t + arc_flash_ticks + 1));
}

test "lights: the saber glows from the player at night, every bolt in flight" {
    var g = Game.init(&world_mod.overworld);
    g.day_tick = 21 * lighting.ticks_per_hour;
    var buf: [art.max_lights]art.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera(focus(&g), view);
    const without = lights(&buf, &g, cam, view, .{}).len;
    g.player.weapon = .saber;
    g.bolts.spawn(.{ 100, 100 }, .{ 1, 0 }, 1);
    const ls = lights(&buf, &g, cam, view, .{});
    try std.testing.expectEqual(without + 2, ls.len);
    var saber = false;
    for (ls) |l| saber = saber or (l.radius == saber_light_radius and l.color != 0);
    try std.testing.expect(saber);
}

test "stress adds sprites before the hud and lights up to the cap" {
    const g = Game.init(&world_mod.overworld);
    const view = [2]f32{ 427, 180 };
    const cam = camera(focus(&g), view);
    var sbuf: [2048]art.Sprite = undefined;
    const plain = sprites(&sbuf, &g, cam, view, &.{}, .{}).len;
    const loaded = sprites(&sbuf, &g, cam, view, &.{}, .{ .sprites = 100 });
    try std.testing.expectEqual(plain + 100, loaded.len);
    const last: art.Size = @bitCast(loaded[loaded.len - 1].size);
    try std.testing.expect(last.screen);
    var lbuf: [art.max_lights]art.Light = undefined;
    const many = lights(&lbuf, &g, cam, view, .{ .lights = 99 });
    try std.testing.expectEqual(art.max_lights, many.len);
}

test "talking: every glyph of the page, plate and name inside the narrowest view" {
    var g = Game.init(&world_mod.overworld);
    g.talk = .{ .speech = &dialogue.princess, .ticks = 10_000 };
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ min_view_w, 180 };
    const list = sprites(&buf, &g, camera(focus(&g), view), view, &.{}, .{});
    var want: usize = 0;
    for (dialogue.princess.pages[0] ++ dialogue.princess.who) |ch| {
        want += @intFromBool(art.glyph(ch) != null);
    }
    var glyphs: usize = 0;
    for (list) |s| {
        const size: art.Size = @bitCast(s.size);
        if (!size.screen) continue;
        try std.testing.expect(s.x >= 0 and s.x + art.font.advance <= view[0]);
        try std.testing.expect(s.y >= 0 and s.y < view[1]);
        const c: art.Cell = @bitCast(s.cell);
        glyphs += @intFromBool(c.ty == art.font.ty);
    }
    try std.testing.expectEqual(want, glyphs);
}

test "props just outside the view stay in the list for their sun shadows" {
    var g = Game.init(&world_mod.overworld);
    g.teleport(56, 24);
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ 329, 180 };
    const cam = camera(focus(&g), view);
    var off_screen: usize = 0;
    for (sprites(&buf, &g, cam, view, &.{}, .{})) |s| {
        if (@as(art.Size, @bitCast(s.size)).screen) continue;
        try std.testing.expect(casts_in(s, cam, view));
        off_screen += @intFromBool(!visible(s, cam, view));
    }
    // the tree at tile 44,22 stands just left of this view
    try std.testing.expect(off_screen > 0);
}

test "camera clamps and centers" {
    const t = std.testing;
    const map_w: f32 = world_mod.w * tile_px;
    try t.expectEqual([2]f32{ 0, 0 }, camera(.{ 10, 10 }, .{ 320, 180 }));
    try t.expectEqual([2]f32{ map_w - 320, 0 }, camera(.{ map_w, 0 }, .{ 320, 180 }));
    try t.expectEqual([2]f32{ 500.5 - 160, 400 - 90 }, camera(.{ 500.5, 400 }, .{ 320, 180 }));
    try t.expectEqual((map_w - 4000) / 2, camera(.{ 0, 0 }, .{ 4000, 180 })[0]);
}

test "sprites: flat ground first, standing back to front, the hud last" {
    var g = Game.init(&world_mod.overworld);
    g.weather_forced = .{};
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const list = sprites(&buf, &g, camera(focus(&g), view), view, &.{}, .{});
    var world_part: usize = 0;
    for (list) |s| {
        const size: art.Size = @bitCast(s.size);
        if (size.screen) break;
        world_part += 1;
    }
    // hearts, the stamina bar (box and fill per piece, full at the start), the empty slot
    try std.testing.expectEqual(list.len - hearts - 6 * art.stamina.pieces - 1, world_part);
    // flat ground sprites first (the player is never behind grass), then standing ones
    var flats: usize = 0;
    while (flats < world_part and is_flat(list[flats])) flats += 1;
    try std.testing.expect(flats > 0);
    for (list[flats..world_part]) |sp| try std.testing.expect(!is_flat(sp));
    for (flats + 1..world_part) |i|
        try std.testing.expect(world_mod.bottom(list[i - 1]) <= world_mod.bottom(list[i]));
}

test "rain falls as drops over the view and splashes on the ground, none when clear" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera(focus(&g), view);
    const count = struct {
        fn f(list: []const art.Sprite, c: u32) usize {
            var n: usize = 0;
            for (list) |s| n += @intFromBool(s.cell == c);
            return n;
        }
    }.f;
    g.weather_forced = .{};
    const dry = sprites(&buf, &g, cam, view, &.{}, .{});
    try t.expectEqual(@as(usize, 0), count(dry, art.weather.drop));
    g.weather_forced = .{ .kind = .rain, .strength = 1 };
    const wet = sprites(&buf, &g, cam, view, &.{}, .{});
    try t.expectEqual(@as(usize, max_drops), count(wet, art.weather.drop));
    var splashed: usize = 0;
    for (art.weather.splash) |c| splashed += count(wet, c);
    try t.expect(splashed > 20 and splashed < 100);
    for (wet) |s| if (s.cell == art.weather.drop) {
        try t.expect(s.x >= cam[0] - rain_margin and s.x < cam[0] + view[0] + rain_margin);
        try t.expect(is_flat(s));
    };
    // splashes stay on their ground spots when the view moves
    var a: [256]art.Sprite = undefined;
    var b: [256]art.Sprite = undefined;
    const here = a[0..splashes(&a, 1, 50, .{ 300, 300 }, view)];
    const there = b[0..splashes(&b, 1, 50, .{ 307, 296 }, view)];
    var kept: usize = 0;
    for (here) |s| for (there) |o| {
        kept += @intFromBool(s.x == o.x and s.y == o.y and s.cell == o.cell);
    };
    try t.expect(kept + 12 > here.len and kept > 20);
}

test "puddles fill with the wet, leaves fly only in a windy spell" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.weather_forced = .{};
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ 4000, 4000 };
    const cam = [2]f32{ 0, 0 };
    const count = struct {
        fn f(list: []const art.Sprite) usize {
            var n: usize = 0;
            for (list) |s| for (art.weather.puddle) |c| {
                n += @intFromBool(s.cell == c);
            };
            return n;
        }
    }.f;
    const dry = sprites(&buf, &g, cam, view, &.{}, .{});
    try t.expectEqual(@as(usize, 0), count(dry));
    g.wetness = 0.5;
    const some = count(sprites(&buf, &g, cam, view, &.{}, .{}));
    g.wetness = 1;
    const all = count(sprites(&buf, &g, cam, view, &.{}, .{}));
    try t.expect(some > 0 and some < all and all == world_mod.overworld.puddle_pos.len);
    var leaves_seen: usize = 0;
    for (sprites(&buf, &g, cam, view, &.{}, .{})) |s| {
        const c: art.Cell = @bitCast(s.cell);
        leaves_seen += @intFromBool(c.ty == art.weather.leaf_ty and c.tx >= art.weather.leaf[0] and
            c.tx < art.weather.leaf[1] + art.weather.leaf_frames);
    }
    try t.expectEqual(@as(usize, 0), leaves_seen);
    g.weather_forced = .{ .kind = .windy, .strength = 1 };
    leaves_seen = 0;
    for (sprites(&buf, &g, cam, view, &.{}, .{})) |s| {
        const c: art.Cell = @bitCast(s.cell);
        leaves_seen += @intFromBool(c.ty == art.weather.leaf_ty and c.tx >= art.weather.leaf[0] and
            c.tx < art.weather.leaf[1] + art.weather.leaf_frames);
    }
    try t.expectEqual(@as(usize, max_leaves), leaves_seen);
}

test "the sword overlay stands on the player's feet row (its shadow and light count from there)" {
    var g = Game.init(&world_mod.overworld);
    g.player.mode = .attack;
    const me = g.player.sprite_at(0);
    const sw = sword_sprite(&g.player, me).?;
    const size: art.Size = @bitCast(sw.size);
    try std.testing.expect(!size.flat);
    try std.testing.expectEqual(world_mod.bottom(me), world_mod.bottom(sw) - size.feet_up);
}

test "particles draw with the world, keyed by their ground y, inside the view" {
    var g = Game.init(&world_mod.overworld);
    g.weather_forced = .{};
    g.teleport(24, 30);
    var run: input.Actions = .empty;
    run.insert(.right);
    run.insert(.run);
    for (0..40) |_| g.step(run);
    try std.testing.expect(g.parts.n > 0);
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    const cam = camera(focus(&g), view);
    var drawn: usize = 0;
    for (sprites(&buf, &g, cam, view, &.{}, .{})) |s| {
        const c: art.Cell = @bitCast(s.cell);
        if (c.ty < 6 or c.ty > 9 or @as(art.Size, @bitCast(s.size)).screen) continue;
        drawn += 1;
    }
    try std.testing.expect(drawn > 0);
}

// dots of color `c` on the poise bar's `row` (world px)
fn bar_dots(list: []const art.Sprite, row: f32, c: palette.Color) usize {
    var n: usize = 0;
    for (list) |s| {
        const dot = s.cell == particles.shape_cell(.dot, c, c != .ink);
        n += @intFromBool(dot and s.y + particles.origin[1] == row);
    }
    return n;
}

test "a chipped robot shows its poise bar over it, dimming at the end, gone when whole" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.robots.n = 1;
    const p = g.robots.pos[0];
    const view = [2]f32{ 320, 180 };
    const cam = [2]f32{ p[0] - view[0] / 2, p[1] - view[1] / 2 };
    var buf: [2048]art.Sprite = undefined;
    const row = p[1] + robot_top - poise_bar_dy;
    try t.expectEqual(0, bar_dots(sprites(&buf, &g, cam, view, &.{}, .{}), row, .ink));
    _ = g.robots.hit(0, .{ p[0] - 20, p[1] }, 0, 1);
    const whole: usize = g.robots.row(0).poise;
    const fill = poise_bar_w * (whole - 1) / whole;
    var list = sprites(&buf, &g, cam, view, &.{}, .{});
    try t.expectEqual(fill, bar_dots(list, row, .sand));
    try t.expectEqual(poise_bar_w - fill, bar_dots(list, row, .ink));
    g.robots.poise_rest[0] = poise_fade_ticks / 2;
    list = sprites(&buf, &g, cam, view, &.{}, .{});
    try t.expectEqual(fill, bar_dots(list, row, .rust));
    g.robots.poise_rest[0] = 0;
    g.robots.poise[0] = g.robots.row(0).poise;
    try t.expectEqual(0, bar_dots(sprites(&buf, &g, cam, view, &.{}, .{}), row, .ink));
}
