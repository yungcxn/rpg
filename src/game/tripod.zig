// the survey tripod drawn and heard (its rules: robots.zig, its sight: sight.zig): the legs
// by what it does and the head over them turned its own way, the lens a dot in the lamp code
// (sand calm, red counting, snow roll only, navy cooling), the beam strung from 1 px
// chunks (chunk.zig: dashes marching to the player, solid, then the snow, dark on the blink),
// a marker at the screen's edge for a lock from off screen, its lights, its sounds
const std = @import("std");
const art = @import("art.zig");
const palette = @import("palette");
const particles = @import("particles.zig");
const robots_mod = @import("robots.zig");
const lighting = @import("lighting.zig");
const sfx = @import("sfx.zig");
const sounds = @import("sounds");
const scene = @import("scene.zig");
const Game = @import("Game.zig");

const Robots = robots_mod.Robots;
const Dir = art.Dir;
const C = palette.Color;
const look = art.tripod;
const chunk = art.chunk;
const tile_px = art.tile_px;
pub const row = robots_mod.creatures.get(.tripod);
pub const beam = row.beam.?;

// the whine's gaps sit on the blink and the burst (sounds.zig cuts them in seconds)
comptime {
    const tick = 1.0 / 60.0;
    const rise = @as(f32, beam.blink - beam.snow - 1) * tick;
    const last = @as(f32, beam.count - beam.blink - beam.blink_ticks) * tick;
    if (@abs(sounds.tripod_whine_rise - rise) > 1e-4 or
        @abs(sounds.tripod_blink - @as(f32, beam.blink_ticks) * tick) > 1e-4 or
        @abs(sounds.tripod_whine_last - last) > 1e-4)
        @compileError("the tripod's whine no longer matches its beam's blink and burst");
}

// the gait: ticks a leg swings seeking and wandering; a calm planted head pans a quarter
// turn this often; the legs kick on their back this fast
const seek_swing = 10;
const wander_swing = 17;
const pan_ticks = 90;
const kick_ticks = 8;
// the lens core in the head's cell (px) per facing and head frame (idle, droop, hurt; null:
// hidden, facing up behind the head, tipped down when it droops facing a side), where the
// beam leaves when it is hidden; the marks of agent/blender/tripod.py's look b
const lens_px = std.EnumArray(Dir, [3]?[2]f32).init(.{
    .down = .{ .{ 24, 11 }, .{ 24, 16 }, .{ 24, 9 } },
    .up = .{ null, null, null },
    .right = .{ .{ 31, 8 }, null, .{ 29, 6 } },
    .left = .{ .{ 16, 8 }, null, .{ 18, 6 } },
});
const lens_behind = [2]f32{ 23, 5 };
// the head's hub (its bottom middle) in the head cells, and the hub each leg frame carries:
// the head sits on it (each walk frame leans over the two planted legs, a kick rocks it)
const head_hub = [2]f32{ 24, 17 };
const walk_hub = [3][2]f32{ .{ 24, 17.52 }, .{ 22.7, 16.84 }, .{ 25.3, 16.76 } };
const kick_hub = std.EnumArray(Dir, [2][2]f32).init(.{
    .down = .{ .{ 24, 15.96 }, .{ 24, 18.72 } },
    .up = .{ .{ 24, 17.16 }, .{ 24, 17 } },
    .right = .{ .{ 22.4, 16.6 }, .{ 26, 17.8 } },
    .left = .{ .{ 25.6, 16.6 }, .{ 22, 17.8 } },
});
const plant_dip = 1;

// the head's offset on a leg frame carrying its hub at `hub`, in whole px
fn seat(hub: [2]f32) [2]f32 {
    return .{ @round(hub[0] - head_hub[0]), @round(hub[1] - head_hub[1]) };
}
// the beam: drawn from the lens to the player's chest; a burst that hit nothing flies on to
// the wall or its length (falling to the ground); chunks march a chunk every `march_ticks`
const chest = 12;
const march_ticks = 10;
// at most this many sprites a beam (two runs of chunks, four layers)
pub const max_sprites = 4 * (2 + @as(usize, @intFromFloat(beam.length + beam.lens)) / chunk.len);

pub const Phase = enum { sight, focus, snow, blink, burst };

// the beam's phase by the count, or null: no beam
pub fn phase(r: *const Robots, i: usize) ?Phase {
    if (r.state[i] == .burst) return .burst;
    if (r.state[i] != .count or r.count[i] == 0) return null;
    const c = r.count[i];
    if (c >= beam.blink and c < beam.blink + beam.blink_ticks) return .blink;
    if (c >= beam.snow) return .snow;
    return if (c >= beam.focus) .focus else .sight;
}

pub const Drawn = struct { legs: art.Sprite, head: ?art.Sprite, lens: ?art.Sprite };

// tripod i's legs, head and lens
pub fn drawn(game: *const Game, i: usize) Drawn {
    const r = &game.robots;
    const t = game.tick;
    const d = scene.facing(r.face[i]);
    var nod = [2]f32{ 0, 0 };
    var h: ?look.Head = .idle;
    var turn = d;
    const legs: art.Strip, const f: u32 = switch (r.state[i]) {
        .patrol, .chase => if (r.walked[i]) blk: {
            const swing: u32 = if (r.state[i] == .chase) seek_swing else wander_swing;
            const k = t / swing % 3;
            nod = seat(walk_hub[k]);
            if (t % swing < 2) nod[1] += plant_dip;
            break :blk .{ look.walk, k };
        } else blk: {
            // calm and planted it pans its head over the land
            if (r.state[i] == .patrol) turn = pan(t, i);
            break :blk .{ look.plant, 0 };
        },
        .alert, .count, .burst => blk: {
            // the blink jolts the head up a px: the last warning on the body too
            if (phase(r, i) == .blink) nod[1] = -1;
            break :blk .{ look.plant, 0 };
        },
        .plant => blk: {
            if (r.timer[i] > beam.plant / 2) nod[1] = plant_dip;
            break :blk .{ look.plant, 0 };
        },
        .cool => blk: {
            h = .droop;
            break :blk .{ look.plant, 0 };
        },
        .windup, .lunge => blk: {
            const k: look.Kick = if (r.state[i] == .windup) .lift else .stab;
            nod = seat(kick_hub.get(d)[@backingInt(k)]);
            break :blk .{ look.kick.get(d), @backingInt(k) };
        },
        .recover => .{ look.plant, 0 },
        .stagger, .open => blk: {
            h = .hurt;
            break :blk .{ look.plant, 0 };
        },
        .flipped => blk: {
            h = null;
            break :blk .{ mirrored(look.topple, d), t / kick_ticks };
        },
        .down => blk: {
            h = null;
            break :blk .{ mirrored(look.death, d), scene.death_frame(row.death, r.timer[i], 3) };
        },
        .fold => blk: {
            h = null;
            break :blk .{ look.fold, 0 };
        },
        // a tripod has no second snap, guard or blast
        .gap, .again, .guard, .brace, .hiss, .bang, .vent, .turn => unreachable,
    };
    const p = r.pos[i];
    const legs_sp = cell_at(p, art.strip_cell(legs, f));
    const frame = h orelse return .{ .legs = legs_sp, .head = null, .lens = null };
    const at = [2]f32{ p[0] + nod[0], p[1] + nod[1] };
    const head_sp = cell_at(at, art.strip_cell(look.head.get(turn), @backingInt(frame)));
    const core = lens_px.get(turn)[@backingInt(frame)] orelse
        return .{ .legs = legs_sp, .head = head_sp, .lens = null };
    const c = lens_color(r, i);
    const shape: particles.Shape = if (c == .snow) .plus else .dot;
    const o = particles.origin;
    const dot = particles.shape_cell(shape, c, c != .navy);
    const lens_sp = art.flat(art.sprite(at[0] + core[0] - o[0], at[1] + core[1] - o[1], dot, 1, 1));
    return .{ .legs = legs_sp, .head = head_sp, .lens = lens_sp };
}

// a 3x3 cell with the robot's sprite box at `p`, on its feet
fn cell_at(p: [2]f32, c: u32) art.Sprite {
    return art.feet_up(art.sprite(p[0], p[1], c, look.w, 3), look.feet_up);
}

// the lamp code at the lens
fn lens_color(r: *const Robots, i: usize) C {
    if (r.state[i] == .cool) return .navy;
    const ph = phase(r, i) orelse return if (r.state[i] == .count) .red else .sand;
    return switch (ph) {
        .sight, .focus => .red,
        .snow, .burst => .snow,
        .blink => .navy,
    };
}

// the way a calm planted head looks: a quarter turn every pan_ticks, each tripod its own
fn pan(tick: u32, i: usize) Dir {
    return @fromBackingInt(@as(u2, @truncate(tick / pan_ticks + i)));
}

fn mirrored(s: art.Strip, d: Dir) art.Strip {
    var out = s;
    out.flip = d == .left;
    return out;
}

// the lens in world px (on the screen: its ground point less its height)
pub fn lens_at(r: *const Robots, i: usize) [2]f32 {
    const core = lens_px.get(scene.facing(r.face[i]))[0] orelse lens_behind;
    return .{ r.pos[i][0] + core[0], r.pos[i][1] + core[1] };
}

// the beam of tripod i as chunk sprites (`out`), sorted at `key`; none out of its phases, every
// other tick while it holds the count unseen
pub const Beamed = struct { usize, f32 };
pub fn beam_sprites(out: []art.Sprite, r: *const Robots, i: usize, tick: u32) Beamed {
    const ph = phase(r, i) orelse return .{ 0, 0 };
    if (ph == .blink or (r.lost[i] > 0 and tick % 2 == 1)) return .{ 0, 0 };
    const line = r.beam_line(i);
    const feet = line[0];
    const lens = lens_at(r, i);
    const lift = feet[1] - lens[1];
    const reach = distance(feet, r.beam[i]);
    const far = distance(feet, line[1]);
    const end_h = if (reach < 1) chest else lift + (chest - lift) * far / reach;
    const on_end = [2]f32{ r.beam[i][0], r.beam[i][1] - chest };
    // past the player the ray goes on to its end, or down to where it meets the ground
    const lands = if (end_h < 0) lift * reach / (lift - chest) / far else 1;
    const past = [2]f32{
        feet[0] + (line[1][0] - feet[0]) * lands,
        feet[1] + (line[1][1] - feet[1]) * lands - @max(0, end_h),
    };
    var k: u32 = 0;
    var n = run(out, lens, on_end, ph, r.count[i], tick, &k);
    if (ph == .burst) n += run(out[n..], on_end, past, ph, r.count[i], tick, &k);
    return .{ n, @max(feet[1], r.beam[i][1]) + 1 };
}

// the layers of a phase: colors (chunk.colors) at minor offsets. a red laser: 1 px dashes,
// 1 px solid, then 3 px thick (roll now: told by its width), the burst white hot
const Layer = struct { color: usize, at: i32 };
const red = 0;
const wine = 1;
const snow = 2;
const ink = 3;
fn layers(ph: Phase) []const Layer {
    return switch (ph) {
        .sight, .focus => &.{ .{ .color = red, .at = 0 }, .{ .color = ink, .at = 1 } },
        .snow => &.{
            .{ .color = red, .at = -1 },
            .{ .color = red, .at = 0 },
            .{ .color = wine, .at = 1 },
            .{ .color = ink, .at = 2 },
        },
        .burst, .blink => &.{
            .{ .color = snow, .at = -1 },
            .{ .color = snow, .at = 0 },
            .{ .color = snow, .at = 1 },
            .{ .color = ink, .at = 2 },
        },
    };
}

// a dash pattern in the sight phase: chunk k on, marching toward the player
fn lit(ph: Phase, count: u8, tick: u32, k: u32) bool {
    if (ph != .sight) return true;
    const third = beam.focus / 3;
    if (count >= 2 * third) return true;
    const period: u32 = if (count < third) 2 else 3;
    const shift = tick / march_ticks % period;
    return (k % period + period - shift) % period < period - 1;
}

// chunks from `a` to `b` (world px), `k` counting chunks along the whole beam
fn run(out: []art.Sprite, a: [2]f32, b: [2]f32, ph: Phase, count: u8, tick: u32, k: *u32) usize {
    const d = [2]f32{ b[0] - a[0], b[1] - a[1] };
    const steep = @abs(d[1]) > @abs(d[0]);
    const major: usize = if (steep) 1 else 0;
    const minor = 1 - major;
    // walk the major axis forward
    const from, const to = if (d[major] >= 0) .{ a, b } else .{ b, a };
    const span = to[major] - from[major];
    if (span < 1) return 0;
    const slope = (to[minor] - from[minor]) / span;
    const chunks: u32 = @intFromFloat(@ceil(span / chunk.len));
    var n: usize = 0;
    for (0..chunks) |j| {
        defer k.* += 1;
        if (!lit(ph, count, tick, k.*)) continue;
        // the last chunk ends on the end, overlapping the one before
        const m0 = @min(@as(f32, @floatFromInt(j * chunk.len)), span - chunk.len + 1);
        const s0 = @round(from[minor] + slope * @max(m0, 0));
        const s1 = @round(from[minor] + slope * (@max(m0, 0) + chunk.len));
        const rise: i32 = @intFromFloat(s1 - s0);
        const r: u32 = @min(@abs(rise), chunk.len);
        const flip = rise < 0;
        const back: f32 = if (flip) @floatFromInt(chunk.offset(chunk.len - 1, r)) else 0;
        for (layers(ph)) |l| {
            if (n == out.len) return n;
            var at: [2]f32 = undefined;
            at[major] = @round(from[major] + @max(m0, 0));
            at[minor] = s0 + @as(f32, @floatFromInt(l.at));
            // flipped flat chunks hang from their far end, flipped steep ones from the left
            if (flip and !steep) at[minor] -= back;
            if (flip and steep) at[minor] -= chunk.len - 1;
            const cell = look.chunk_cell(l.color, r, steep, flip);
            out[n] = art.flat(art.sprite(at[0], at[1], cell, 1, 1));
            n += 1;
        }
    }
    return n;
}

// the lock from off screen: a blinking glint on the screen's edge toward its lens, null when
// the lens is on screen or there is no beam
pub fn marker(r: *const Robots, i: usize, cam: [2]f32, view: [2]f32, tick: u32) ?art.Sprite {
    const ph = phase(r, i) orelse return null;
    if (ph == .blink) return null;
    const lens = lens_at(r, i);
    const s = [2]f32{ lens[0] - cam[0], lens[1] - cam[1] };
    if (s[0] >= 0 and s[1] >= 0 and s[0] < view[0] and s[1] < view[1]) return null;
    const every: u32 = if (ph == .sight) 16 else 8;
    if (tick / every % 2 == 1 and ph != .burst) return null;
    const edge = 4;
    const x = std.math.clamp(s[0], edge, view[0] - edge);
    const y = std.math.clamp(s[1], edge, view[1] - edge);
    const c: C = switch (ph) {
        .sight, .focus => .red,
        else => .snow,
    };
    const o = particles.origin;
    return art.hud(@round(x - o[0]), @round(y - o[1]), particles.shape_cell(.plus, c, true));
}

// the lens lights the dusk while it counts (red, snow at the end), the burst flashes at
// the lens and where it ends (by night only: by day the dither reads as a halo)
const lens_glow = 0xff3828;
const snow_glow = 0xd8ecff;
const flash_glow = 0xf0f8ff;
const lens_radius = 14;
const snow_radius = 20;
const flash_radius = 32;
pub fn lights(out: []art.Light, r: *const Robots, i: usize, hour: f32) usize {
    const ph = phase(r, i) orelse return 0;
    if (ph == .blink) return 0;
    const lens = lens_at(r, i);
    const f = r.feet(i);
    const glow: u32 = switch (ph) {
        .sight, .focus => lens_glow,
        .snow => snow_glow,
        else => flash_glow,
    };
    const color = lighting.by_night(glow, hour);
    if (color == 0 or out.len == 0) return 0;
    const radius: f32 = switch (ph) {
        .sight, .focus => lens_radius,
        .snow => snow_radius,
        else => flash_radius,
    };
    out[0] = .{ .x = f[0], .y = f[1], .radius = radius, .color = color, .height = f[1] - lens[1] };
    if (ph != .burst or out.len < 2) return 1;
    const end = r.beam_line(i)[1];
    out[1] = .{ .x = end[0], .y = end[1], .radius = flash_radius, .color = color, .height = chest };
    return 2;
}

// what it sounds like this tick, `tick` the one its frame shows: events by its own sounds; the
// rangefinder beeps through the count (every 15 seen ticks, every 8 in the focus, pitched up
// with the count), the whine from the snow's second tick; its feet on each swing
pub const Heard = struct { s: sfx.Sfx, pitch: i8 = 0 };
pub fn sound(r: *const Robots, i: usize, e: ?robots_mod.Event, tick: u32) ?Heard {
    if (e) |ev| return .{
        .s = switch (ev) {
            .alert => .tripod_spot,
            .windup => .tripod_cock,
            .lunge => .tripod_stab,
            .plant => .tripod_plant,
            .burst => .tripod_crack,
            .lost => .tripod_lost,
            .cool => .tripod_cool,
            .fold => .tripod_fold,
            .wake => .tripod_wake,
            // a tripod has no blast
            .hiss, .bang, .vent, .ring => unreachable,
        },
    };
    const c = r.count[i];
    if (r.state[i] == .count and r.lost[i] == 0 and c > 0) {
        if (c == beam.snow + 1) return .{ .s = .tripod_whine };
        if (c >= beam.snow) return null;
        const every: u8 = if (c >= beam.focus) 8 else 15;
        if (c % every != 0) return null;
        const up: i32 = @divTrunc(@as(i32, c) * max_pitch, beam.count);
        return .{ .s = .tripod_tick, .pitch = @intCast(up) };
    }
    const leg = stepped(r, i, tick) orelse return null;
    return .{ .s = if (leg == 1) .tripod_step_b else .tripod_step };
}

// its feet from the middle of its base (the front, the back right, the back left: the walk's
// order), and the leg that lands this tick (the one that swung)
pub const feet_px = [3][2]f32{ .{ 0, 3 }, .{ 13, -3 }, .{ -13, -3 } };
pub fn stepped(r: *const Robots, i: usize, tick: u32) ?usize {
    if (!r.walked[i] or tick == 0) return null;
    const swing: u32 = if (r.state[i] == .chase) seek_swing else wander_swing;
    if (tick % swing != 0) return null;
    return (tick / swing + 2) % 3;
}
// the beep's pitch at the burst (1/sfx.pitch_unit of the speed: about 6 semitones up)
const max_pitch = 105;

fn distance(a: [2]f32, b: [2]f32) f32 {
    return @sqrt((a[0] - b[0]) * (a[0] - b[0]) + (a[1] - b[1]) * (a[1] - b[1]));
}
