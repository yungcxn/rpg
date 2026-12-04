// the world's own sounds, decided per tick and deterministic (a hash of the tick, no rng
// state). beds that never loop under everything (`engine.bed`): air that swells with the
// one wind's gusts (`engine.wind.blow`, what the grass sways in), a whistle in the strongest,
// leaves rustling in grains near the crowns (swelling the tick a crown tips and sheds),
// water by the pond, the night insects, wind moaning at the cliffs, the hum of old
// machines by the relics, rain, and five live crickets at night, each at its own pace
// (faster when warm), hushing near the moving player and after a twig snaps. live calls
// (`calls.zig`) start at random ticks (poisson): birds by habitat, thick at dawn, thin at
// midday, some answered from the other side; at night owl pairs, a far fox, a nightjar
// over the field, steps and twigs in the forest; trunks creak in the gusts, bubbles rise
// at the pond. far calls sound duller and wetter.
// baked one shots, each a little off in pitch and loudness: cicadas in summer choruses,
// water lapping and frogs at the pond, the cable's hum and sparks, a woodpecker, creaks and
// ticks of old metal. the room (echo) follows the place.
const std = @import("std");
const engine = @import("engine");
const wind = engine.wind;
const call = engine.call;
const air = @import("air.zig");
const calls = @import("calls.zig");
const particles = @import("particles.zig");
const sfx = @import("sfx.zig");
const weather = @import("weather.zig");
const world = @import("world.zig");

const ticks_per_second = 60;
const water_every = 2;
const buzz_ticks = 24;
const spark_every = 3;
// cicadas sing in choruses, not as a drone: each window of `chorus_ticks` holds a chorus
// by chance (`chorus_percent`), a chorus is a few calls back to back, then quiet
const chorus_ticks = 30 * ticks_per_second;
const chorus_percent = 45;
// a call lasts up to 2.5 s
const call_gap_ticks = 160;
const most_calls = 5;

// how far sources are heard: px for water and the cable, tiles for places
const water_heard = 96.0;
const buzz_heard = 96.0;
const woodpecker_heard = 9;
const relic_heard = 6;
// live calls: tiles the forest's and the pond's callers are heard from, the gain (of 255)
// of the nearest call (the beds stay the floor, calls rise a few lu over it) and a far
// call this much quieter on top of sounding duller and wetter
const forest_callers_heard = 16;
const pond_callers_heard = 14;
const near_loud = 150;
const far_quiet = 65;
const day_salt = 200;
const night_salt = 300;
// bubbles within this many px of the water, how often, how far at the edge of hearing
const bubbles_heard = 56.0;
const bubbles_per_minute = 9;
const bubbles_far = 160.0;
// twigs: tiles into the forest heard, one in `twig_percent` of the slots, the crickets
// hushed this many ticks after; trunks creak once the leaves rustle (`calm_blow`), up to
// this often
const twig_heard = 8;
const twig_slot = 40 * ticks_per_second;
const twig_percent = 55;
const twig_hush = 45;
const twig_far = 70;
const creak_heard = 7;
const creaks_per_minute = 9;
const creak_far = 40;
// the wind's beds: a windy spell's full gust, the whistle from, the leaves still below and
// at their full rate from; a crown tipping right by the listener swells the rustle to
// `tip_drive` of its rate
const gust_full = 2.0;
const whistle_from = 0.9;
const calm_blow = 0.25;
const rustle_full = 1.5;
const tip_swell = 1.5;
const tip_drive = 0.6;
// crickets sit anew every epoch; the nearest share of them hush near a moving player
const cricket_epoch = 90 * ticks_per_second;
const cricket_salt = 60;
const cricket_near = 0.35;
const frog_every = 2;
const woodpecker_every = 14;
const ping_every = 6;
const creak_every = 14;

pub const far = world.far;
// rain this strong hushes birds, cicadas and crickets and brings out the frogs
const quiet_in_rain = 0.3;
const drip_every = 1;
const near_strike = 0.6;
const fog_muffle = 0.4;
// one shots wander this far in pitch (1/`sfx.pitch_unit` of the speed) and down in gain
const pitch_jitter = 6;
const gain_jitter = 0.25;

pub const Bed = enum {
    air,
    whistle,
    rustle,
    water,
    insects,
    cliff,
    hum,
    rain,
    cricket_a,
    cricket_b,
    cricket_c,
    cricket_d,
    cricket_e,
};
pub const Levels = std.enums.EnumArray(Bed, engine.Audio.Level);

fn cricket(hz: u16, syllables: u8, on: u8, every: u8, pace: i8, level: u8) engine.Audio.Bed {
    return .{ .cricket = .{
        .hz = hz,
        .syllables = syllables,
        .on_ms = on,
        .every_ms = every,
        .pace = pace,
        .level = level,
    } };
}
pub const Room = engine.Audio.Room;
const crickets = [_]Bed{ .cricket_a, .cricket_b, .cricket_c, .cricket_d, .cricket_e };

// what each bed sounds like (`engine.bed`, `engine.Mixer.Bed`); levels set per tick by
// `sounds`. crickets: field crickets, carrier near 5 khz, three or four syllables of about
// 20 ms a chirp, about 30 a second (Thorson, Weber, Huber 1982)
pub const beds = std.enums.EnumArray(Bed, engine.Audio.Bed).init(.{
    .air = .{ .noise = .{
        .freq = 380,
        .q = 0.6,
        .low = true,
        .swell = 0.85,
        .sweep = 0.5,
        .driven = true,
        .level = 0.35,
    } },
    .whistle = .{ .noise = .{
        .freq = 1400,
        .q = 16,
        .swell = 1,
        .sweep = 0.25,
        .driven = true,
        .width = 0.4,
        .level = 0.25,
    } },
    .rustle = .{ .rustle = .{ .most = 260, .level = 130 } },
    .water = .{ .noise = .{
        .freq = 650,
        .q = 1.2,
        .swell_hz = 0.4,
        .swell = 0.6,
        .flutter_hz = 5,
        .flutter = 0.35,
        .level = 0.4,
    } },
    .insects = .{ .noise = .{
        .freq = 4600,
        .q = 14,
        .swell_hz = 0.08,
        .swell = 0.8,
        .flutter_hz = 24,
        .flutter = 0.9,
        .level = 0.3,
    } },
    .cliff = .{ .noise = .{
        .freq = 900,
        .q = 7,
        .swell = 0.8,
        .sweep = 0.35,
        .driven = true,
        .level = 0.9,
    } },
    .hum = .{
        .noise = .{ .freq = 110, .q = 2, .swell_hz = 0.07, .swell = 0.6, .width = 0.3, .level = 1 },
    },
    .rain = .{ .noise = .{ .freq = 5000, .q = 0.5, .swell_hz = 0.3, .swell = 0.3, .level = 0.06 } },
    .cricket_a = cricket(4550, 4, 20, 36, -20, 18),
    .cricket_b = cricket(4700, 3, 19, 34, 12, 16),
    .cricket_c = cricket(4850, 4, 21, 37, 0, 17),
    .cricket_d = cricket(4950, 4, 19, 35, -8, 15),
    .cricket_e = cricket(5100, 3, 20, 33, 22, 16),
});
// tiles a bed is heard from its place
const water_bed_heard = 7;
const cliff_heard = 6;
const hum_heard = 5;

// the echo by place: the open field (the old console room), the forest close and damped,
// a slap off the cliff faces, long ringing metal by the relics
const meadow_room: Room = .{};
const forest_room: Room = .{ .delay_ms = 45, .feedback = 0.3, .wet = 0.25, .damp = 0.75 };
const cliff_room: Room = .{ .delay_ms = 150, .feedback = 0.3, .wet = 0.35, .damp = 0.45 };
const relic_room: Room = .{ .delay_ms = 190, .feedback = 0.5, .wet = 0.35, .damp = 0.25 };
const forest_room_heard = 5;
const cliff_room_heard = 4;
const relic_room_heard = 4;

fn gain_of(share: f32) u8 {
    return @intFromFloat(@round(std.math.clamp(share, 0, 1) * sfx.full));
}

pub const Where = struct {
    tick: u32,
    hour: f32,
    // world px from the listener to the nearest pond water and live cable end, if any
    water: ?[2]f32 = null,
    buzz: ?[2]f32 = null,
    // tiles to each place, and the side the forest lies on
    near: world.Near = @splat(far),
    forest_pan: i8 = 0,
    weather: weather.State = .{},
    // the player's feet in world px; standing still (crickets near a moving player hush)
    at: [2]f32,
    still: bool = true,
    // the crowns around and the ones the wind just tipped (`air.spawn`)
    crowns: air.Crowns = .{},
    // a bang near a short while ago (a banger, Game.scared): the day's birds keep quiet
    scared: bool = false,
    // ticks since the wolf howled (`long_ago` and over: not lately)
    howled: u8 = long_ago,
};
pub const long_ago = std.math.maxInt(u8);
// a far fox answers a howl at night, one howl in `fox_odds`, this many ticks after it (the
// howl is 56 ticks long), from this far
const fox_odds = 3;
const fox_wait = [2]u32{ 90, 190 };
const fox_far = [2]u32{ 200, 240 };

// the howl's tick answered by a far fox, and when: null for no answer
pub fn fox_answer(howl_tick: u32) ?u32 {
    const v = hash(howl_tick, fox_salt);
    if (v % fox_odds != 0) return null;
    return fox_wait[0] + (v >> 8) % (fox_wait[1] - fox_wait[0] + 1);
}
const fox_salt = 25;

// the live calls of a tick
pub const Calls = struct {
    items: [most_calls_a_tick]call.Event = undefined,
    len: u8 = 0,

    pub fn slice(c: *const Calls) []const call.Event {
        return c.items[0..c.len];
    }
};
const most_calls_a_tick = 4;

pub const Heard = struct {
    set: sfx.Set = .empty,
    gain: sfx.Gains = .initFill(sfx.full),
    pan: sfx.Pans = .initFill(0),
    pitch: sfx.Pitches = .initFill(0),
    beds: Levels = .initFill(.{}),
    room: Room = .{},
    calls: Calls = .{},
    tick: u32 = 0,

    // a one shot, a little off in pitch and loudness each time
    fn add(h: *Heard, s: sfx.Sfx, gain: u8, pan: i8) void {
        h.add_pitched(s, gain, pan, 0);
    }

    fn add_pitched(h: *Heard, s: sfx.Sfx, gain: u8, pan: i8, pitch: i32) void {
        const v = mix(h.tick, @as(u32, @backingInt(s)) + 100);
        const off: i32 = @as(i32, @intCast(v % (2 * pitch_jitter + 1))) - pitch_jitter;
        const down = @as(f32, @floatFromInt(v >> 8 & 255)) / 255 * gain_jitter;
        const g = gain_of(@as(f32, @floatFromInt(gain)) / sfx.full * (1 - down));
        h.put(s, g, pan, @intCast(std.math.clamp(pitch + off, -127, 127)));
    }

    fn put(h: *Heard, s: sfx.Sfx, gain: u8, pan: i8, pitch: i8) void {
        h.set.insert(s);
        h.gain.set(s, gain);
        h.pan.set(s, pan);
        h.pitch.set(s, pitch);
    }

    // a source at offset d from the listener, heard up to `reach` px
    fn add_at(h: *Heard, s: sfx.Sfx, d: [2]f32, reach: f32) void {
        h.add(s, falloff(@sqrt(d[0] * d[0] + d[1] * d[1]), reach), sfx.pan_of(d[0]));
    }

    fn bed(h: *Heard, b: Bed, share: f32, pan: i8) void {
        h.beds.set(b, .{ .gain = gain_of(share), .pan = pan });
    }

    // a live call from `far` (0 near .. 255 far): quieter, duller and wetter the farther
    fn call_from(h: *Heard, c: *const call.Call, seed: u32, pan: i8, away: u8, answers: u8) void {
        if (h.calls.len == most_calls_a_tick) return;
        const gain: u8 = @intCast(near_loud - @as(u32, away) * far_quiet / 255);
        h.calls.items[h.calls.len] =
            .{ .call = c, .seed = seed, .gain = gain, .pan = pan, .far = away, .answers = answers };
        h.calls.len += 1;
    }
};

// a side for a sound without a place (a bird somewhere around), fixed per hash
fn scatter(v: u32) i8 {
    const spread: i32 = @intFromFloat(sfx.widest * sfx.side);
    return @intCast(@as(i32, @intCast(v % @as(u32, @intCast(2 * spread + 1)))) - spread);
}

fn within(d: ?[2]f32, reach: f32) ?[2]f32 {
    const v = d orelse return null;
    return if (v[0] * v[0] + v[1] * v[1] < reach * reach) v else null;
}

// louder the nearer: full at 0, falling off squared, silent at `reach`
fn falloff(d: f32, reach: f32) u8 {
    const near = std.math.clamp(1 - d / reach, 0, 1);
    return @intFromFloat(@round(near * near * sfx.full));
}

// `falloff` as a share 0..1, by tiles to a place
fn closeness(tiles: u8, reach: f32) f32 {
    return @as(f32, @floatFromInt(falloff(@floatFromInt(tiles), reach))) / sfx.full;
}

// a live call's name (its declaration in calls.zig), for the listen tool's notes
pub fn call_name(c: *const call.Call) []const u8 {
    inline for (@typeInfo(calls).@"struct".decl_names) |name| {
        const d = &@field(calls, name);
        if (@TypeOf(d.*) == call.Call and d == c) return name;
    }
    return "?";
}

fn mix(v0: u32, salt: u32) u32 {
    var v = v0 *% 0x9E3779B1 +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    return v ^ v >> 12;
}

// `mix` finished with a full avalanche (lowbias32): rare draws (a few in 10^4) on `mix`
// alone bunch up for some salts
fn hash(v0: u32, salt: u32) u32 {
    var v = mix(v0, salt);
    v = (v ^ v >> 16) *% 0x7FEB352D;
    v = (v ^ v >> 15) *% 0x846CA68B;
    return v ^ v >> 16;
}

fn chance(tick: u32, salt: u32, every_seconds: u32) bool {
    return mix(tick, salt) % (every_seconds * ticks_per_second) == 0;
}

// true at random ticks, `per_minute` a minute on average (poisson: gaps of any length)
fn poisson(tick: u32, salt: u32, per_minute: f32) bool {
    const p = per_minute / (60 * ticks_per_second);
    return @as(f32, @floatFromInt(hash(tick, salt))) < p * 4294967296.0;
}

// ticks since the last event of a slotted kind (one at most per `slot` ticks, in `percent`
// of the slots, at a hashed tick in it), if it fell in this slot or the one before
fn since_slotted(tick: u32, salt: u32, slot: u32, percent: u32) ?u32 {
    const now = tick / slot;
    for ([2]u32{ now, now -% 1 }) |k| {
        if (k > now) continue;
        const v = hash(k, salt);
        if (v % 100 >= percent) continue;
        const at = k * slot + (v >> 8) % slot;
        if (at <= tick) return tick - at;
    }
    return null;
}

// the snapped cable's frayed end crackles this tick (the game throws its sparks then too)
pub fn cable_spark(tick: u32) bool {
    return chance(tick, 4, spark_every);
}

// the cicada call starting this tick, if any: higurashi at dawn and dusk, min-min or the
// sizzling abura through the warm day, none at night
fn cicada(tick: u32, hour: f32) ?sfx.Sfx {
    const dawn = hour >= 4.5 and hour < 6;
    const dusk = hour >= 16.5 and hour < 19;
    const warm = hour >= 8 and hour < 16.5;
    if (!dawn and !dusk and !warm) return null;
    const v = mix(tick / chorus_ticks, 5);
    if (v % 100 >= chorus_percent) return null;
    const count = 2 + (v >> 8) % (most_calls - 1);
    const start = (v >> 12) % (chorus_ticks - most_calls * call_gap_ticks);
    const off = tick % chorus_ticks;
    if (off < start or (off - start) % call_gap_ticks != 0) return null;
    if ((off - start) / call_gap_ticks >= count) return null;
    if (!warm) return .higurashi;
    return if (v >> 20 & 1 == 0) .cicada else .cicada_abura;
}

// 0..1: how much of the night it is (in at dusk, out before dawn)
fn nightness(hour: f32) f32 {
    if (hour >= 21 or hour < 4) return 1;
    if (hour >= 19.5) return (hour - 19.5) / 1.5;
    if (hour < 5) return 5 - hour;
    return 0;
}

// the room blended by how close the forest, the cliffs and the relics are; the open
// field takes the rest
fn room_of(near: world.Near) Room {
    const parts = [_]struct { Room, f32 }{
        .{ forest_room, closeness(near[@backingInt(world.Place.forest)], forest_room_heard) },
        .{ cliff_room, closeness(near[@backingInt(world.Place.cliff)], cliff_room_heard) },
        .{ relic_room, closeness(near[@backingInt(world.Place.relic)], relic_room_heard) },
    };
    var sum: f32 = 0;
    for (parts) |p| sum += p[1];
    const scale = if (sum > 1) 1 / sum else 1;
    const open = 1 - @min(sum, 1);
    var r: Room = .{
        .delay_ms = meadow_room.delay_ms * open,
        .feedback = meadow_room.feedback * open,
        .wet = meadow_room.wet * open,
        .damp = meadow_room.damp * open,
    };
    for (parts) |p| {
        const k = p[1] * scale;
        r.delay_ms += p[0].delay_ms * k;
        r.feedback += p[0].feedback * k;
        r.wet += p[0].wet * k;
        r.damp += p[0].damp * k;
    }
    return r;
}

// the wind's beds follow how hard it blows here (`blow`, 0 still .. `gust_full` a windy
// spell's full gust): the air swells and brightens, the whistle sings over `whistle_from`,
// the cliffs moan; the rest by place, hour and rain. the air and the cliffs swell by the
// root of the blow, so a calm day's breeze is heard and a windy spell's lulls stay windy
fn set_beds(out: *Heard, w: Where, blow: f32) void {
    const rain = w.weather.rain();
    const near = w.near;
    const water = closeness(near[@backingInt(world.Place.water)], water_bed_heard);
    const cliff = closeness(near[@backingInt(world.Place.cliff)], cliff_heard);
    const relic = closeness(near[@backingInt(world.Place.relic)], hum_heard);
    const water_pan = if (w.water) |d| sfx.pan_of(d[0]) else 0;
    const dry = 1 - std.math.clamp(rain / quiet_in_rain, 0, 1);
    const drive = wind_drive(blow);
    const whistle = (blow - whistle_from) / (gust_full - whistle_from);
    out.beds.set(.air, .{ .gain = sfx.full, .drive = drive });
    out.beds.set(.whistle, .{ .gain = sfx.full, .drive = gain_of(whistle) });
    out.beds.set(.rustle, rustle(w.crowns, blow));
    out.bed(.water, water, water_pan);
    out.bed(.insects, nightness(w.hour) * dry * 0.6, 0);
    out.beds.set(.cliff, .{ .gain = gain_of(cliff), .drive = drive });
    out.bed(.hum, relic * 0.8, 0);
    out.bed(.rain, rain, 0);
}

fn wind_drive(blow: f32) u8 {
    return gain_of(@sqrt(@min(blow, gust_full) / gust_full));
}

// leaves rustle near crowns (as loud as there are crowns around, from their side), in grains
// at a rate growing with the wind squared from `calm_blow` (none in still air) to
// `rustle_full`, swelling at once when the wind tips crowns: the tick they shed their leaves
fn rustle(c: air.Crowns, blow: f32) engine.Audio.Level {
    const wind_share = std.math.clamp((blow - calm_blow) / (rustle_full - calm_blow), 0, 1);
    const swell = @min(1, c.tipped * tip_swell) * tip_drive;
    return .{
        .gain = gain_of(c.around),
        .pan = @intFromFloat(std.math.clamp(c.side, -1, 1) * sfx.widest * sfx.side),
        .drive = gain_of(wind_share * wind_share + swell),
    };
}

// the air in celsius: warmest mid afternoon, coolest before dawn, rain cools it
fn warmth(hour: f32, rain: f32) f32 {
    return 21 + 6 * @cos(std.math.tau * (hour - 15) / 24) - 3 * rain;
}

// chirps a minute at a warmth (Dolbear's law, 1897, in celsius: n = 7.2 t - 32)
fn dolbear(celsius: f32) u8 {
    return @intFromFloat(std.math.clamp(7.2 * celsius - 32, 0, 255));
}

// the five crickets: each sits at its own spot (drawn anew every `cricket_epoch`), the near
// ones louder; near ones hush while the player moves, all of them after a twig snaps
fn set_crickets(out: *Heard, w: Where, snapped: bool) void {
    const rain = w.weather.rain();
    const dry = 1 - std.math.clamp(rain / quiet_in_rain, 0, 1);
    const pond = closeness(w.near[@backingInt(world.Place.water)], water_bed_heard);
    const sing = nightness(w.hour) * dry * (1 - 0.5 * pond);
    const drive = dolbear(warmth(w.hour, rain));
    const epoch = w.tick / cricket_epoch;
    for (crickets, 0..) |c, i| {
        const v = hash(epoch, @intCast(cricket_salt + i));
        const away: f32 = @as(f32, @floatFromInt(v % 100)) / 100;
        const hushed = snapped or (away < cricket_near and !w.still);
        const share = if (hushed) 0 else sing * (1 - 0.55 * away);
        out.beds.set(c, .{ .gain = gain_of(share), .pan = scatter(v >> 8), .drive = drive });
    }
}

// birds sing most at dawn and again toward evening, little at midday, not at night: a
// factor on every day caller's rate, knots every half hour from 4:00
fn chorus(hour: f32) f32 {
    const from = 4.0;
    const knots = [_]f32{
        0,   0.15, 0.8, 1.9, 2.4, 2.4, 2.0, 1.6, 1.3, 1.1, 1.0, 1.0, 0.9, 0.7, 0.55, 0.5, 0.5,
        0.5, 0.5,  0.5, 0.6, 0.8, 0.9, 1.0, 1.1, 1.2, 1.3, 1.3, 1.3, 1.1, 0.7, 0.3,  0.1, 0,
    };
    const at = (hour - from) * 2;
    if (at < 0 or at >= knots.len - 1) return 0;
    const i: usize = @intFromFloat(at);
    const t = at - @as(f32, @floatFromInt(i));
    return knots[i] + (knots[i + 1] - knots[i]) * t;
}

const Habitat = enum { field, forest, pond, any };

// a kind of caller: where, how often (a minute at a habitat weight and chorus of 1), how far
// (0..255), how often answered (percent) and by how many answers at most
const Caller = struct {
    call: *const call.Call,
    habitat: Habitat,
    per_minute: f32,
    far: [2]u8,
    answered: u8 = 0,
    answers: u8 = 1,
    // sings through the midday lull (larks, yellowhammers in the summer heat), one song
    // flight a `steady_slot` at most, so the field is seldom long without one
    steady: bool = false,
};
const steady_slot = 30 * ticks_per_second;

const day_callers = [_]Caller{
    .{
        .call = &calls.lark,
        .habitat = .field,
        .per_minute = 1.8,
        .far = .{ 110, 200 },
        .steady = true,
    },
    .{
        .call = &calls.yellowhammer,
        .habitat = .field,
        .per_minute = 1.6,
        .far = .{ 80, 190 },
        .steady = true,
    },
    .{ .call = &calls.pipit, .habitat = .field, .per_minute = 1.2, .far = .{ 80, 200 } },
    .{ .call = &calls.quail, .habitat = .field, .per_minute = 0.8, .far = .{ 70, 190 } },
    .{
        .call = &calls.wren,
        .habitat = .forest,
        .per_minute = 2.4,
        .far = .{ 70, 180 },
        .answered = 45,
    },
    .{ .call = &calls.chaffinch, .habitat = .forest, .per_minute = 2.0, .far = .{ 70, 200 } },
    .{
        .call = &calls.great_tit,
        .habitat = .forest,
        .per_minute = 1.8,
        .far = .{ 70, 200 },
        .answered = 30,
    },
    .{ .call = &calls.blackbird, .habitat = .forest, .per_minute = 1.4, .far = .{ 60, 200 } },
    .{ .call = &calls.pigeon, .habitat = .forest, .per_minute = 1.2, .far = .{ 60, 200 } },
    .{
        .call = &calls.reed_warbler,
        .habitat = .pond,
        .per_minute = 2.6,
        .far = .{ 70, 170 },
        .steady = true,
    },
    .{
        .call = &calls.coot,
        .habitat = .pond,
        .per_minute = 1.6,
        .far = .{ 70, 180 },
        .answered = 35,
    },
    .{
        .call = &calls.crow,
        .habitat = .any,
        .per_minute = 1.0,
        .far = .{ 90, 230 },
        .answered = 50,
        .answers = 2,
    },
};

// the night's callers, from 20:30 to 4:30
const night_callers = [_]Caller{
    .{
        .call = &calls.owl,
        .habitat = .forest,
        .per_minute = 0.9,
        .far = .{ 70, 190 },
        .answered = 40,
    },
    .{
        .call = &calls.ke_wick,
        .habitat = .forest,
        .per_minute = 0.7,
        .far = .{ 80, 200 },
        .answered = 85,
        .answers = 3,
    },
    .{
        .call = &calls.fox,
        .habitat = .any,
        .per_minute = 0.3,
        .far = .{ 170, 240 },
        .answered = 25,
    },
    .{ .call = &calls.nightjar, .habitat = .field, .per_minute = 1.0, .far = .{ 110, 200 } },
    .{ .call = &calls.steps, .habitat = .forest, .per_minute = 1.0, .far = .{ 90, 170 } },
    .{ .call = &calls.quail, .habitat = .field, .per_minute = 0.6, .far = .{ 90, 200 } },
    // reed warblers sing on into the night, coots call out in the dark
    .{ .call = &calls.reed_warbler, .habitat = .pond, .per_minute = 0.8, .far = .{ 60, 170 } },
    .{ .call = &calls.coot, .habitat = .pond, .per_minute = 0.5, .far = .{ 60, 180 } },
};

// how much of each habitat is around the listener, 0..1
fn habitats(w: Where) std.enums.EnumArray(Habitat, f32) {
    const forest = closeness(w.near[@backingInt(world.Place.forest)], forest_callers_heard);
    const pond = closeness(w.near[@backingInt(world.Place.water)], pond_callers_heard);
    return .init(.{ .field = 1 - @max(forest, pond), .forest = forest, .pond = pond, .any = 1 });
}

// forest sounds come from the forest's side, a little spread; the rest from anywhere
fn side_of(habitat: Habitat, w: Where, v: u32) i8 {
    if (habitat != .forest or w.forest_pan == 0) return scatter(v);
    const off: i32 = @as(i32, @intCast(v % 41)) - 20;
    return @intCast(std.math.clamp(@as(i32, w.forest_pan) + off, -sfx.side, sfx.side));
}

fn callers(out: *Heard, w: Where, list: []const Caller, rate: f32, salt: u32) void {
    const around = habitats(w);
    // each place draws its own schedule
    const here = hash(@bitCast(w.near), salt);
    for (list, 0..) |c, i| {
        const k: u32 = here +% @as(u32, @intCast(i));
        const busy = if (c.steady and rate > 0) @max(rate, 1) else rate;
        const per_minute = c.per_minute * busy * around.get(c.habitat);
        const slots_a_minute = 60.0 * ticks_per_second / @as(f32, steady_slot);
        const percent: u32 = @intFromFloat(@min(100, per_minute / slots_a_minute * 100));
        const starts = if (c.steady)
            since_slotted(w.tick, k, steady_slot, percent) == 0
        else
            poisson(w.tick, k, per_minute);
        if (!starts) continue;
        const v = hash(w.tick, k +% 1000);
        const away: u8 = @intCast(c.far[0] + (v >> 8) % (@as(u32, c.far[1] - c.far[0]) + 1));
        const more: u8 = @intCast((v >> 20) % c.answers);
        const answers: u8 = if (v % 100 < c.answered) 1 + more else 0;
        const side = side_of(c.habitat, w, v >> 4);
        out.call_from(c.call, hash(w.tick, k +% 2000), side, away, answers);
    }
}

pub fn sounds(w: Where) Heard {
    var out: Heard = .{ .tick = w.tick };
    const night = w.hour >= 21 or w.hour < 4.5;
    const evening_on = w.hour >= 18.5 or w.hour < 5;
    const rain = w.weather.rain();
    const windy = w.weather.of(.windy);
    const around = scatter(mix(w.tick, 10));
    // birds, cicadas and crickets keep quiet in the rain, frogs come out
    const hushed = rain >= quiet_in_rain;
    if (!hushed and !w.scared) callers(&out, w, &day_callers, chorus(w.hour), day_salt);
    if (!hushed and (night or w.hour >= 20.5)) callers(&out, w, &night_callers, 1, night_salt);
    if (!hushed) if (cicada(w.tick, w.hour)) |c|
        out.add(c, sfx.full, scatter(mix(w.tick / chorus_ticks, 9)));
    if (within(w.water, water_heard)) |d| {
        if (chance(w.tick, 3, water_every)) out.add_at(.water, d, water_heard);
        const frogs = evening_on or hushed;
        const every: u32 = if (hushed) 1 else frog_every;
        if (frogs and chance(w.tick, 6, every))
            out.add_at(if (w.tick / 11 % 3 == 0) .frog_b else .frog, d, water_heard);
    }
    // bubbles rise close to the shore, now and then a little run of them
    if (within(w.water, bubbles_heard)) |d| if (poisson(w.tick, 17, bubbles_per_minute)) {
        const away = @sqrt(d[0] * d[0] + d[1] * d[1]) / bubbles_heard * bubbles_far;
        out.call_from(&calls.bubbles, hash(w.tick, 18), sfx.pan_of(d[0]), @intFromFloat(away), 0);
    };
    // a live cable hums steadily (no wander: a hum holds), now and then the frayed end
    // sparks
    if (within(w.buzz, buzz_heard)) |d| {
        if (w.tick % buzz_ticks == 0) {
            const g = falloff(@sqrt(d[0] * d[0] + d[1] * d[1]), buzz_heard);
            out.put(.buzz, g, sfx.pan_of(d[0]), 0);
        }
        if (cable_spark(w.tick)) out.add_at(.spark, d, buzz_heard);
    }
    const forest_tiles = w.near[@backingInt(world.Place.forest)];
    const forest: f32 = @floatFromInt(forest_tiles);
    if (w.hour >= 7 and w.hour < 17 and !hushed and forest_tiles < woodpecker_heard and
        chance(w.tick, 7, woodpecker_every))
        out.add(.woodpecker, falloff(forest, woodpecker_heard), w.forest_pan);
    // a twig snaps in the dark forest now and then: the crickets hush, back one by one
    const depth: u32 = @min(forest_tiles, twig_heard);
    const snap = if (night and depth < twig_heard)
        since_slotted(w.tick, 19, twig_slot, twig_percent)
    else
        null;
    if (snap == 0) {
        const away: u8 = @intCast(twig_far + depth * 12);
        const side = side_of(.forest, w, hash(w.tick, 24));
        out.call_from(&calls.twig, hash(w.tick, 20), side, away, 0);
    }
    // the wolf's howl hushes the crickets as a snapped twig does; at night a fox may answer
    const howling = w.howled < long_ago;
    if (!hushed) set_crickets(&out, w, howling or if (snap) |s| s < twig_hush else false);
    const answer = if (night and !hushed and howling) fox_answer(w.tick -% w.howled) else null;
    if (answer) |wait| if (wait == w.howled) {
        const v = hash(w.tick, fox_salt + 1);
        const away: u8 = @intCast(fox_far[0] + v % (fox_far[1] - fox_far[0] + 1));
        out.call_from(&calls.fox, hash(w.tick, fox_salt + 2), scatter(v >> 8), away, 0);
    };
    // the one wind the grass sways in, stronger in a windy spell; trunks creak in its gusts
    const blow = @abs(wind.blow(w.tick, w.at[0], w.at[1], w.weather.gusts()));
    const gusting = (@min(1, blow) - calm_blow) / (1 - calm_blow);
    if (forest_tiles < creak_heard and blow > calm_blow and
        poisson(w.tick, 21, creaks_per_minute * gusting))
    {
        const away: u8 = @intCast(creak_far + @as(u32, forest_tiles) * 16);
        const side = side_of(.forest, w, hash(w.tick, 23));
        out.call_from(&calls.trunk, hash(w.tick, 22), side, away, 0);
    }
    // old metal ticks as it cools and creaks, more in the wind
    const relic_tiles = w.near[@backingInt(world.Place.relic)];
    if (relic_tiles < relic_heard) {
        const g = falloff(@floatFromInt(relic_tiles), relic_heard);
        if (chance(w.tick, 13, ping_every)) out.add(.ping, g, scatter(mix(w.tick, 14)));
        const creaks: u32 = if (windy > 0.3) creak_every / 2 else creak_every;
        if (chance(w.tick, 15, creaks)) out.add(.creak, g, scatter(mix(w.tick, 16)));
    }
    if (rain > quiet_in_rain and chance(w.tick, 11, drip_every))
        out.add(.drip, gain_of(rain), around);
    if (weather.thunder(w.weather, w.tick)) |near| {
        const s: sfx.Sfx = if (near > near_strike) .thunder_near else .thunder;
        out.add(s, gain_of(0.5 + near * 0.5), scatter(mix(w.tick, 12)));
    }
    set_beds(&out, w, blow);
    out.room = room_of(w.near);
    // fog muffles the world (the player's own sounds are not ambience)
    const fog = w.weather.of(.fog);
    if (fog > 0) {
        const keep = 1 - fog_muffle * fog;
        var it = out.set.iterator();
        while (it.next()) |s| out.gain.set(s, muffled(out.gain.get(s), keep));
        for (&out.beds.values) |*l| l.gain = muffled(l.gain, keep);
        for (out.calls.items[0..out.calls.len]) |*c| c.gain = muffled(c.gain, keep);
    }
    return out;
}

fn muffled(gain: u8, by: f32) u8 {
    return @intFromFloat(@as(f32, @floatFromInt(gain)) * by);
}

test {
    _ = calls;
}

fn heard(from: u32, ticks: u32, where: Where) std.enums.EnumArray(sfx.Sfx, u32) {
    var n = std.enums.EnumArray(sfx.Sfx, u32).initFill(0);
    var w = where;
    for (from..from + ticks) |t| {
        w.tick = @intCast(t);
        var it = sounds(w).set.iterator();
        while (it.next()) |s| n.getPtr(s).* += 1;
    }
    return n;
}

const all_calls = [_]*const call.Call{
    &calls.lark,      &calls.yellowhammer, &calls.wren,         &calls.chaffinch, &calls.great_tit,
    &calls.blackbird, &calls.pigeon,       &calls.reed_warbler, &calls.coot,      &calls.crow,
    &calls.owl,       &calls.ke_wick,      &calls.fox,          &calls.nightjar,  &calls.steps,
    &calls.twig,      &calls.trunk,        &calls.bubbles,      &calls.pipit,     &calls.quail,
};
const Counts = [all_calls.len]u32;

fn index_of(c: *const call.Call) usize {
    for (all_calls, 0..) |a, i| if (a == c) return i;
    unreachable;
}

// how many of each live call start over `ticks`
fn called(from: u32, ticks: u32, where: Where) Counts {
    var n: Counts = @splat(0);
    var w = where;
    for (from..from + ticks) |t| {
        w.tick = @intCast(t);
        const h = sounds(w);
        for (h.calls.slice()) |e| n[index_of(e.call)] += 1;
    }
    return n;
}

fn total(n: Counts, of: []const *const call.Call) u32 {
    var s: u32 = 0;
    for (of) |c| s += n[index_of(c)];
    return s;
}

const day_birds = [_]*const call.Call{
    &calls.lark,      &calls.yellowhammer, &calls.wren,         &calls.chaffinch, &calls.great_tit,
    &calls.blackbird, &calls.pigeon,       &calls.reed_warbler, &calls.coot,      &calls.crow,
};
const night_calls = [_]*const call.Call{ &calls.owl, &calls.ke_wick, &calls.fox, &calls.nightjar };

test "birds by day, the night's callers and crickets at night, water only near water" {
    const t = std.testing;
    const ten = 10 * 60 * ticks_per_second;
    const noon = called(0, ten, .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } });
    try t.expect(total(noon, &day_birds) >= 5);
    try t.expectEqual(@as(u32, 0), total(noon, &night_calls));
    try t.expectEqual(@as(u32, 0), heard(0, ten, .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } })
        .get(.water));
    const dark: Where = .{ .tick = 0, .hour = 23, .water = .{ 0, 0 }, .at = .{ 0, 0 } };
    const night = called(0, ten, dark);
    try t.expectEqual(@as(u32, 0), total(night, &day_birds));
    try t.expect(heard(0, 60 * ticks_per_second, dark).get(.water) >= 10);
    for (crickets) |c| try t.expect(bed_gain(sounds(dark), c) > 0);
    var day = dark;
    day.hour = 12;
    for (crickets) |c| try t.expectEqual(@as(u8, 0), bed_gain(sounds(day), c));
}

test "species by place: lark over the field, wren in the forest, reed bird at the pond" {
    const t = std.testing;
    const ten = 10 * 60 * ticks_per_second;
    const field = called(0, ten, .{ .tick = 0, .hour = 9, .at = .{ 0, 0 } });
    try t.expect(field[index_of(&calls.lark)] >= 3 and field[index_of(&calls.yellowhammer)] >= 2);
    try t.expectEqual(@as(u32, 0), field[index_of(&calls.wren)] + field[index_of(&calls.coot)]);
    const woods = called(0, ten, at_hour(9, near_to(.forest, 0)));
    const forest_birds = [_]*const call.Call{
        &calls.wren, &calls.chaffinch, &calls.great_tit, &calls.blackbird, &calls.pigeon,
    };
    for (forest_birds) |b| try t.expect(woods[index_of(b)] >= 2);
    const strays = woods[index_of(&calls.lark)] + woods[index_of(&calls.reed_warbler)];
    try t.expectEqual(@as(u32, 0), strays);
    const pond = called(0, ten, at_hour(9, near_to(.water, 0)));
    try t.expect(pond[index_of(&calls.reed_warbler)] >= 4 and pond[index_of(&calls.coot)] >= 2);
    try t.expectEqual(@as(u32, 0), pond[index_of(&calls.lark)]);
    for ([_]Counts{ field, woods, pond }) |n| try t.expect(n[index_of(&calls.crow)] >= 1);
}

test "a dawn chorus, a midday lull" {
    const t = std.testing;
    const ten = 10 * 60 * ticks_per_second;
    const at = struct {
        fn birds(hour: f32) u32 {
            const w = at_hour(hour, near_to(.forest, 3));
            return total(called(0, ten, w), &day_birds);
        }
    }.birds;
    const dawn = at(6);
    const morning = at(9);
    const noon = at(13);
    try t.expect(dawn > 2 * morning and morning > noon + noon / 3);
    try t.expectEqual(@as(u32, 0), at(3));
}

test "callers start at random ticks: gaps short and long (poisson), some answered" {
    const t = std.testing;
    const w: Where = .{ .tick = 0, .hour = 9, .near = near_to(.forest, 0), .at = .{ 0, 0 } };
    var last: ?u32 = null;
    var shortest: u32 = std.math.maxInt(u32);
    var longest: u32 = 0;
    var spans: u32 = 0;
    var gaps: u32 = 0;
    var answered: u32 = 0;
    var x = w;
    for (0..60 * 60 * ticks_per_second) |i| {
        x.tick = @intCast(i);
        for (sounds(x).calls.slice()) |e| {
            if (e.call != &calls.wren) continue;
            answered += @intFromBool(e.answers > 0);
            if (last) |l| {
                shortest = @min(shortest, x.tick - l);
                longest = @max(longest, x.tick - l);
                spans += x.tick - l;
                gaps += 1;
            }
            last = x.tick;
        }
    }
    const mean = spans / gaps;
    try t.expect(gaps >= 30 and shortest < mean / 4 and longest > 2 * mean);
    try t.expect(answered > gaps / 5 and answered < gaps * 3 / 4);
}

test "the night: owl pairs and steps by the forest, a nightjar over the field, a far fox" {
    const t = std.testing;
    const half_hour = 30 * 60 * ticks_per_second;
    const woods = called(0, half_hour, .{
        .tick = 0,
        .hour = 23,
        .near = near_to(.forest, 1),
        .at = .{ 0, 0 },
    });
    try t.expect(woods[index_of(&calls.owl)] >= 4 and woods[index_of(&calls.ke_wick)] >= 4);
    try t.expect(woods[index_of(&calls.steps)] >= 4 and woods[index_of(&calls.twig)] >= 4);
    const field = called(0, half_hour, .{ .tick = 0, .hour = 23, .at = .{ 0, 0 } });
    const nightjar = index_of(&calls.nightjar);
    try t.expect(field[nightjar] >= 4 and woods[nightjar] * 3 < field[nightjar]);
    try t.expectEqual(@as(u32, 0), total(field, &.{ &calls.owl, &calls.ke_wick, &calls.steps }));
    // the fox is rare and always far
    const fox = woods[index_of(&calls.fox)] + field[index_of(&calls.fox)];
    try t.expect(fox >= 2 and fox <= 30);
    var x: Where = .{ .tick = 0, .hour = 1, .at = .{ 0, 0 } };
    for (0..half_hour) |i| {
        x.tick = @intCast(i);
        for (sounds(x).calls.slice()) |e| if (e.call == &calls.fox) try t.expect(e.far >= 170);
    }
}

test "crickets: faster when warm, near ones hush for a moving player, all after a snap" {
    const t = std.testing;
    try t.expect(dolbear(warmth(20, 0)) > dolbear(warmth(3, 0)));
    try t.expect(dolbear(warmth(23, 1)) < dolbear(warmth(23, 0)));
    try t.expectEqual(@as(u8, 112), dolbear(20));
    const still: Where = .{ .tick = 0, .hour = 23, .at = .{ 0, 0 } };
    var moving = still;
    moving.still = false;
    var quiet_still: u32 = 0;
    var quiet_moving: u32 = 0;
    for (0..20) |k| {
        var a = still;
        a.tick = @intCast(k * cricket_epoch);
        var b = moving;
        b.tick = a.tick;
        for (crickets) |c| {
            quiet_still += @intFromBool(bed_gain(sounds(a), c) == 0);
            quiet_moving += @intFromBool(bed_gain(sounds(b), c) == 0);
        }
    }
    try t.expectEqual(@as(u32, 0), quiet_still);
    try t.expect(quiet_moving > 10 and quiet_moving < 80);
    // by the forest: a twig snaps, every cricket hushes for a moment
    var woods = still;
    woods.near = near_to(.forest, 1);
    var snaps: u32 = 0;
    for (0..30 * 60 * ticks_per_second) |i| {
        woods.tick = @intCast(i);
        const h = sounds(woods);
        const snap = for (h.calls.slice()) |e| {
            if (e.call == &calls.twig) break true;
        } else false;
        if (!snap) continue;
        snaps += 1;
        for (crickets) |c| try t.expectEqual(@as(u8, 0), bed_gain(h, c));
        woods.tick += twig_hush;
        for (crickets) |c| try t.expect(bed_gain(sounds(woods), c) > 0);
    }
    try t.expect(snaps >= 4);
}

test "trunks creak only in the gusts, bubbles only close to the water" {
    const t = std.testing;
    var w: Where = .{ .tick = 0, .hour = 14, .near = near_to(.forest, 1), .at = .{ 300, 200 } };
    var creaks: u32 = 0;
    for (0..30 * 60 * ticks_per_second) |i| {
        w.tick = @intCast(i);
        for (sounds(w).calls.slice()) |e| if (e.call == &calls.trunk) {
            creaks += 1;
            try t.expect(@abs(wind.blow(w.tick, w.at[0], w.at[1], 1)) > calm_blow);
        };
    }
    // a calm day near the forest: about 0.7 a minute
    try t.expect(creaks >= 10 and creaks <= 40);
    const ten = 10 * 60 * ticks_per_second;
    const shore = called(0, ten, .{ .tick = 0, .hour = 12, .water = .{ 20, 0 }, .at = .{ 0, 0 } });
    try t.expect(shore[index_of(&calls.bubbles)] >= 30);
    const off = called(0, ten, .{ .tick = 0, .hour = 12, .water = .{ 80, 0 }, .at = .{ 0, 0 } });
    try t.expectEqual(@as(u32, 0), off[index_of(&calls.bubbles)]);
}

test "far calls are quieter: the gain falls with how far" {
    var h: Heard = .{};
    h.call_from(&calls.crow, 1, 0, 0, 0);
    h.call_from(&calls.crow, 1, 0, 255, 0);
    try std.testing.expectEqual(@as(u8, near_loud), h.calls.items[0].gain);
    try std.testing.expectEqual(@as(u8, near_loud - far_quiet), h.calls.items[1].gain);
}

// a minute of ambience mixed as the game hears it
fn render(gpa: std.mem.Allocator, where: Where, seconds: u32) ![]i16 {
    const Mixer = engine.Mixer;
    const frames = engine.synth.rate / ticks_per_second;
    const out = try gpa.alloc(i16, seconds * ticks_per_second * frames * Mixer.channels);
    var m: Mixer = .{};
    m.set_beds(&beds.values);
    var w = where;
    for (0..seconds * ticks_per_second) |i| {
        w.tick = @intCast(i);
        const h = sounds(w);
        var it = h.set.iterator();
        while (it.next()) |s|
            m.play(sfx.samples.get(s), h.gain.get(s), h.pan.get(s), h.pitch.get(s));
        m.set_levels(&h.beds.values);
        m.set_room(h.room);
        for (h.calls.slice()) |e| m.play_call(e);
        m.mix(out[i * frames * Mixer.channels ..][0 .. frames * Mixer.channels]);
    }
    return out;
}

test "a minute of night and day never repeats: no two 5 s windows alike, no clicks" {
    const t = std.testing;
    const Meter = engine.Meter;
    var woods = at_hour(23, near_to(.forest, 1));
    woods.forest_pan = -100;
    var shore = at_hour(12, near_to(.water, 0));
    shore.water = .{ 24, 0 };
    var gusty = at_hour(10, near_to(.forest, 1));
    gusty.weather = .{ .kind = .windy, .strength = 1 };
    gusty.crowns = .{ .around = 1, .side = -0.6 };
    const scenes = [_]Where{
        at_hour(23, @splat(far)),
        woods,
        at_hour(5.5, near_to(.forest, 2)),
        shore,
        gusty,
    };
    for (scenes) |w| {
        const pcm = try render(t.allocator, w, 60);
        defer t.allocator.free(pcm);
        try t.expect(try Meter.likeness(t.allocator, pcm, engine.synth.rate, 2, 5000) < 0.9);
        try t.expectEqual(@as(u64, 0), Meter.measure(pcm, engine.synth.rate, 2).clicks);
    }
}

fn near_to(p: world.Place, tiles: u8) world.Near {
    var n: world.Near = @splat(far);
    n[@backingInt(p)] = tiles;
    return n;
}

fn at_hour(hour: f32, near: world.Near) Where {
    return .{ .tick = 0, .hour = hour, .near = near, .at = @splat(0) };
}

fn bed_gain(h: Heard, b: Bed) u8 {
    return h.beds.get(b).gain;
}

test "beds: air always, swelling with the gusts; the rest by place, night and rain" {
    const t = std.testing;
    var lo: u8 = 255;
    var hi: u8 = 0;
    for (0..60 * ticks_per_second) |i| {
        const h = sounds(.{ .tick = @intCast(i), .hour = 12, .at = .{ 400, 300 } });
        try t.expect(bed_gain(h, .air) > 0);
        lo = @min(lo, h.beds.get(.air).drive);
        hi = @max(hi, h.beds.get(.air).drive);
        for ([_]Bed{ .rustle, .water, .insects, .cliff, .hum, .rain }) |b|
            try t.expectEqual(@as(u8, 0), bed_gain(h, b));
    }
    try t.expect(hi > lo + 60);
    const noon: Where = .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } };
    var w = noon;
    w.crowns = .{ .around = 0.5 };
    try t.expect(bed_gain(sounds(w), .rustle) > 0);
    w.near = near_to(.water, 0);
    w.water = .{ -40, 0 };
    const pond = sounds(w);
    try t.expect(bed_gain(pond, .water) > 200 and pond.beds.get(.water).pan < 0);
    w.near = near_to(.cliff, 2);
    try t.expect(bed_gain(sounds(w), .cliff) > 0);
    w.near = near_to(.relic, 1);
    try t.expect(bed_gain(sounds(w), .hum) > 0);
    var dark = noon;
    dark.hour = 23;
    try t.expect(bed_gain(sounds(dark), .insects) > 100);
    dark.weather = .{ .kind = .rain, .strength = 1 };
    try t.expectEqual(@as(u8, 0), bed_gain(sounds(dark), .insects));
    try t.expectEqual(@as(u8, 255), bed_gain(sounds(dark), .rain));
}

test "the room follows the place: long by the relics, short and damped in the forest" {
    const t = std.testing;
    const open = room_of(@splat(far));
    try t.expectEqual(meadow_room.delay_ms, open.delay_ms);
    const relic = room_of(near_to(.relic, 0));
    try t.expect(relic.delay_ms > open.delay_ms and relic.feedback > open.feedback);
    const woods = room_of(near_to(.forest, 0));
    try t.expect(woods.delay_ms < open.delay_ms and woods.damp > open.damp);
    const between = room_of(near_to(.relic, 2));
    try t.expect(between.delay_ms > open.delay_ms and between.delay_ms < relic.delay_ms);
}

test "one shots wander a little in pitch and loudness" {
    const t = std.testing;
    var pitches = std.AutoHashMapUnmanaged(i8, void).empty;
    defer pitches.deinit(t.allocator);
    var gains = std.AutoHashMapUnmanaged(u8, void).empty;
    defer gains.deinit(t.allocator);
    for (0..5 * 60 * ticks_per_second) |i| {
        const h = sounds(.{ .tick = @intCast(i), .hour = 23, .water = .{ 0, 0 }, .at = .{ 0, 0 } });
        if (!h.set.contains(.water)) continue;
        const p = h.pitch.get(.water);
        try t.expect(@abs(p) <= pitch_jitter);
        try pitches.put(t.allocator, p, {});
        try gains.put(t.allocator, h.gain.get(.water), {});
    }
    try t.expect(pitches.count() >= 8 and gains.count() >= 8);
}

test "cicadas sing in choruses by day, never as a drone, the higurashi at dusk" {
    const t = std.testing;
    const ten_minutes = 10 * 60 * ticks_per_second;
    var noon_calls: u32 = 0;
    var longest_quiet: u32 = 0;
    var last: u32 = 0;
    for (0..ten_minutes) |i| {
        const tick: u32 = @intCast(i);
        const c = cicada(tick, 12) orelse continue;
        try t.expect(c == .cicada or c == .cicada_abura);
        noon_calls += 1;
        longest_quiet = @max(longest_quiet, tick - last);
        last = tick;
    }
    try t.expect(noon_calls >= 20 and noon_calls <= 10 * 20 * most_calls);
    // quiet stretches of at least half a minute between choruses
    try t.expect(longest_quiet >= chorus_ticks);
    var dusk: u32 = 0;
    for (0..ten_minutes) |i| {
        const c = cicada(@intCast(i), 18) orelse continue;
        try t.expectEqual(sfx.Sfx.higurashi, c);
        dusk += 1;
    }
    try t.expect(dusk > 0);
    for (0..ten_minutes) |i| try t.expectEqual(@as(?sfx.Sfx, null), cicada(@intCast(i), 23));
}

test "cicada calls never overlap each other" {
    var last: ?u32 = null;
    for (0..20 * 60 * ticks_per_second) |i| {
        const tick: u32 = @intCast(i);
        if (cicada(tick, 12) == null) continue;
        if (last) |l| try std.testing.expect(tick - l >= call_gap_ticks);
        last = tick;
    }
}

test "a cicada call ends before the next one of its chorus starts" {
    const synth = @import("engine").synth;
    for ([_]sfx.Sfx{ .cicada, .cicada_abura, .higurashi }) |s| {
        try std.testing.expect(sfx.samples.get(s).len * ticks_per_second <
            call_gap_ticks * synth.rate);
    }
}

test "places: frogs and water louder nearer the pond, woodpecker by day" {
    const t = std.testing;
    const minutes = 5 * 60 * ticks_per_second;
    const pond: Where = .{ .tick = 0, .hour = 22, .water = .{ 16, 0 }, .at = .{ 0, 0 } };
    const pond_night = heard(0, minutes, pond);
    try t.expect(pond_night.get(.frog) + pond_night.get(.frog_b) >= 30);
    var pond_day = pond;
    pond_day.hour = 12;
    const pond_noon = heard(0, minutes, pond_day);
    try t.expectEqual(@as(u32, 0), pond_noon.get(.frog) + pond_noon.get(.frog_b));
    const dry = heard(0, minutes, .{ .tick = 0, .hour = 22, .at = .{ 0, 0 } });
    try t.expectEqual(@as(u32, 0), dry.get(.frog) + dry.get(.water));
    const woods: Where = .{ .tick = 0, .hour = 10, .near = near_to(.forest, 2), .at = .{ 0, 0 } };
    const woods_day = heard(0, minutes, woods);
    try t.expect(woods_day.get(.woodpecker) >= 5);
    var woods_late = woods;
    woods_late.hour = 23;
    try t.expectEqual(@as(u32, 0), heard(0, minutes, woods_late).get(.woodpecker));
}

test "falloff: full at the source, quieter away, silent at the reach" {
    const t = std.testing;
    try t.expectEqual(@as(u8, sfx.full), falloff(0, 6));
    try t.expect(falloff(2, 6) < sfx.full and falloff(2, 6) > falloff(4, 6));
    try t.expectEqual(@as(u8, 0), falloff(6, 6));
    try t.expectEqual(@as(u8, 0), falloff(9, 6));
}

test "sounds from a place come from its side, louder nearer" {
    const t = std.testing;
    var left: ?Heard = null;
    var right: ?Heard = null;
    for (0..10 * 60 * ticks_per_second) |i| {
        const tick: u32 = @intCast(i);
        const far_left: [2]f32 = .{ -60, 0 };
        const l = sounds(.{ .tick = tick, .hour = 22, .water = far_left, .at = .{ 0, 0 } });
        if (l.set.contains(.water)) left = l;
        const near_right: [2]f32 = .{ 20, 10 };
        const r = sounds(.{ .tick = tick, .hour = 22, .water = near_right, .at = .{ 0, 0 } });
        if (r.set.contains(.water)) right = r;
    }
    try t.expect(left.?.pan.get(.water) < 0 and right.?.pan.get(.water) > 0);
    try t.expect(left.?.gain.get(.water) < right.?.gain.get(.water));
}

test "a bang near: the day's birds keep quiet, the other sounds go on" {
    const t = std.testing;
    const ten = 10 * 60 * ticks_per_second;
    const noon: Where = .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } };
    var scared = noon;
    scared.scared = true;
    try t.expect(total(called(0, ten, noon), &day_birds) >= 5);
    try t.expectEqual(@as(u32, 0), total(called(0, ten, scared), &day_birds));
    const cicadas = heard(0, ten, scared);
    try t.expect(cicadas.get(.cicada) + cicadas.get(.cicada_abura) > 0);
}

test "weather: rain hushes the birds and hisses, storms thunder, fog muffles" {
    const t = std.testing;
    const minute = 60 * ticks_per_second;
    const noon: Where = .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } };
    var wet = noon;
    wet.weather = .{ .kind = .rain, .strength = 1 };
    const rainy = heard(0, minute, wet);
    const hushed = rainy.get(.cicada) + rainy.get(.cicada_abura);
    try t.expectEqual(@as(u32, 0), hushed + total(called(0, minute, wet), &day_birds));
    try t.expect(rainy.get(.drip) >= 20);
    var stormy = noon;
    stormy.weather = .{ .kind = .storm, .strength = 1 };
    const s = heard(0, 3 * minute, stormy);
    try t.expect(s.get(.thunder) + s.get(.thunder_near) >= 6);
    var foggy = noon;
    foggy.weather = .{ .kind = .fog, .strength = 1 };
    for (0..minute) |i| {
        foggy.tick = @intCast(i);
        const h = sounds(foggy);
        var it = h.set.iterator();
        while (it.next()) |x| try t.expect(h.gain.get(x) < sfx.full);
        for (h.calls.slice()) |e| try t.expect(e.gain < sfx.full);
        try t.expect(bed_gain(h, .air) <= gain_of(1 - fog_muffle));
    }
}

test "the wind's beds follow the one wind: the whistle only in strong gusts, more when windy" {
    const t = std.testing;
    var calm = at_hour(12, near_to(.cliff, 1));
    calm.at = .{ 736, 432 };
    var windy = calm;
    windy.weather = .{ .kind = .windy, .strength = 1 };
    var whistles = [2]u32{ 0, 0 };
    for ([_]Where{ calm, windy }, &whistles) |w0, *n| {
        var w = w0;
        for (0..10 * 60 * ticks_per_second) |i| {
            w.tick = @intCast(i);
            const h = sounds(w);
            const blow = @abs(wind.blow(w.tick, w.at[0], w.at[1], w.weather.gusts()));
            try t.expectEqual(wind_drive(blow), h.beds.get(.air).drive);
            try t.expectEqual(h.beds.get(.air).drive, h.beds.get(.cliff).drive);
            const sings = h.beds.get(.whistle).drive > 0;
            if (blow <= whistle_from) try t.expect(!sings);
            n.* += @intFromBool(sings);
        }
    }
    try t.expect(whistles[0] > 0 and whistles[1] > 4 * whistles[0]);
}

fn crown_leaves(kinds: []const particles.Kind) u32 {
    var n: u32 = 0;
    for (kinds) |k| n += @intFromBool(switch (k) {
        .leaf_lime, .leaf_sand, .leaf_orange, .leaf_rust => true,
        else => false,
    });
    return n;
}

test "leaves rustle only near crowns, never in still air, swelling the tick a crown sheds" {
    const t = std.testing;
    var still = at_hour(12, @splat(far));
    still.crowns = .{ .around = 1 };
    var bare = still;
    bare.crowns = .{};
    for (0..10 * 60 * ticks_per_second) |i| {
        still.tick = @intCast(i);
        bare.tick = still.tick;
        try t.expectEqual(@as(u8, 0), bed_gain(sounds(bare), .rustle));
        const blow = @abs(wind.blow(still.tick, still.at[0], still.at[1], 1));
        if (blow < calm_blow) try t.expectEqual(@as(u8, 0), sounds(still).beds.get(.rustle).drive);
    }
    // under the lone tree and by the west forest, calm and windy: each tick the air lets
    // leaves go, the same tick the rustle swells (one wind, one walk over the crowns)
    for ([_][2]f32{ .{ 46, 27 }, .{ 6, 30 } }) |tile| for ([_]f32{ 0, 1 }) |windy| {
        var p: particles.Pool = .{};
        var w = at_hour(12, @splat(far));
        w.at = .{ tile[0] * 16, tile[1] * 16 };
        w.weather = .{ .kind = .windy, .strength = windy };
        var shed: u32 = 0;
        for (0..60 * ticks_per_second) |i| {
            w.tick = @intCast(i);
            p.seed(w.tick);
            p.step();
            const kept = p.n;
            const now: air.Now = .{ .tick = w.tick, .at = w.at, .hour = 12, .weather = w.weather };
            w.crowns = air.spawn(&p, &world.overworld, now);
            if (crown_leaves(p.kind[kept..p.n]) == 0) continue;
            shed += 1;
            var wind_alone = w;
            wind_alone.crowns.tipped = 0;
            const swelled = sounds(w).beds.get(.rustle).drive;
            const steady = sounds(wind_alone).beds.get(.rustle).drive;
            try t.expect(swelled > steady or steady == sfx.full);
        }
        try t.expect(shed >= 2);
    };
}
