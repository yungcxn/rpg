//! the rockets heard: each moment of a row at its own tick, the next one to strike hums alone

const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const Held = @import("engine:audio/Held.zig");
const audio_synth = @import("engine:audio/synth.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const vecmath = @import("engine:vecmath.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const back_fin = @import("../../../art/form/cyborg/rockets/back_fin.zig");
const fight_form_cyborg_rockets = @import("../../../fight/form/cyborg/rockets.zig");
const Player = @import("../../../Player.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");
const Rockets = @import("../Rockets.zig");

const Rocket = Rockets.Rocket;
const row_most = fight_form_cyborg_rockets.row_most;
const set = "cyborg_rockets_";

/// the whole set under the arm in his hand, whose blows it only follows
const own_gain = 0.39;
/// the held voice no arm has
pub const hum_voice = 3;
/// a full row shivers so long after its last fin is out, a foe comes apart so long after the bang
const full_after = back_fin.whole * Rockets.frame_ticks;
const apart_after = 3 * Rockets.frame_ticks;

// nobody there for a full row: after a while its tremble sinks to a rest of itself
const waits_ticks = 90;
const sinks_ticks = 60;
const waits_least = 0.25;
const shed_bend = -5;
// what of the nose's whistle is heard, the rest is 20 db under it
const loud_part = 0.6;

const Hold = struct { loop: recipe.Id, gain: [2]f32, bend: [2]f32 };
// louder and higher to the tick its nose tips over, then to its bang
const burns: Hold = .{
    .loop = arm_sound.id(set ++ "light_hold", 0, 0),
    .gain = .{ 0.6, 1.2 },
    .bend = .{ -2, 5 },
};
const dives: Hold = .{
    .loop = arm_sound.id(set ++ "over_hold", 0, 0),
    .gain = .{ 0.7, 1.4 },
    .bend = .{ 0, 8 },
};

// one by so many ticks: a flight's length is known only as it flies
const shares = blk: {
    var out: [Rockets.trail_most + 1]f32 = undefined;
    out[0] = 1;
    for (out[1..], 1..) |*share, ticks| share.* = 1 / @as(f32, ticks);
    break :blk out;
};
const ticks_per_frame = @as(f32, layout.ticks_per_second) / audio_synth.rate;

pub fn step(state: *const Rockets, scene: Scene) void {
    row(state, scene);
    for (&state.list) |*rocket| flight(scene, rocket);
    if (struck(state, scene.tick)) |rocket| bang(scene, rocket);
    if (next(state)) |rocket| {
        scene.sounds.held[hum_voice] = hum(scene, rocket);
    } else if (trembles(state, scene.tick)) |gain| {
        scene.sounds.held[hum_voice] = .{
            .loop = @backingInt(arm_sound.id(set ++ "full_hold", 0, 0)),
            .gain = loudness(scene.player, gain),
        };
    }
}

pub fn loudness(player: *const Player, share: f32) u8 {
    const own = own_gain * beside(player) * share;
    return @intFromFloat(@min(Mixer.full, own * arm_sound.set_gain));
}

// the softest arms of the twelve: a bang of any body stays under their blows too
fn beside(player: *const Player) f32 {
    return switch (player.arms.held) {
        .buster => if (player.gain == 0) 0.72 else 0.93,
        .punch => 0.93,
        .saber, .staff, .fangs, .iron, .wheel, .umbrella, .thrower, .pipe, .drill, .fork => 1,
    };
}

fn row(state: *const Rockets, scene: Scene) void {
    for (state.gone..state.fins) |seat| if (state.out[seat] == scene.tick) switch (seat) {
        inline 0...row_most - 1 => |own| {
            const name = "fin" ++ .{'1' + @as(u8, own)};
            from_him(scene, arm_sound.id(set ++ name, state.level, 0), 0);
        },
        else => unreachable,
    };
    if (state.full) |level| if (state.gone == 0 and scene.tick == state.full_at + full_after) {
        from_him(scene, arm_sound.id(set ++ "full", level, 0), 0);
    };
    const shed = state.shed orelse return;
    if (shed.tick != scene.tick) return;
    from_him(scene, arm_sound.id(set ++ "kick", shed.level, 0), Mixer.pitch_of(shed_bend));
}

// null: nothing trembles, or the first has left the row
fn trembles(state: *const Rockets, tick: u32) ?f32 {
    if (state.full == null or state.gone > 0 or tick < state.full_at + full_after) return null;
    const waited = tick - state.full_at;
    if (waited < waits_ticks) return 1;
    const sunk = @as(f32, @floatFromInt(@min(sinks_ticks, waited - waits_ticks))) / sinks_ticks;
    return 1 - (1 - waits_least) * sunk;
}

fn flight(scene: Scene, rocket: *const Rocket) void {
    const level = rocket.level;
    const off = arm_sound.pitch(rocket.nth);
    switch (rocket.phase) {
        .none => {},
        .hangs => if (scene.tick == rocket.born) {
            from_him(scene, arm_sound.id(set ++ "kick", level, 0), off);
        },
        .flies => {
            const age = scene.tick -% rocket.lit;
            if (age == 0) from(scene, rocket, arm_sound.id(set ++ "light", level, 0), off);
            if (age == rocket.climbs()) {
                const over = arm_sound.id(set ++ "over", level, 0);
                from(scene, rocket, over, fits(over, rocket.bang -% scene.tick));
            }
        },
        .spent => if (rocket.felled and scene.tick -% rocket.bang == apart_after) {
            from(scene, rocket, arm_sound.id(set ++ "burst", level, 0), 0);
        },
    }
}

// faster where the fall is short, so that its loud part is over by its bang
fn fits(sound: recipe.Id, ticks: u32) i8 {
    const long = @as(f32, @floatFromInt(audio_sfx.bank.clip(sound).len)) * ticks_per_frame;
    const speed = loud_part * long * shares[@min(ticks, shares.len - 1)];
    return @intFromFloat(@min(127, @max(0, speed - 1) * Mixer.pitch_unit));
}

// two in one tick are one bang, the last of a row before any other
fn struck(state: *const Rockets, tick: u32) ?*const Rocket {
    var loudest: ?*const Rocket = null;
    for (&state.list) |*rocket| {
        if (rocket.phase != .spent or rocket.bang != tick) continue;
        if (loudest == null or ends_row(rocket)) loudest = rocket;
    }
    return loudest;
}

// a row of one is no end of anything, unless its foe falls
fn ends_row(rocket: *const Rocket) bool {
    return rocket.last and (rocket.nth > 0 or rocket.felled);
}

fn bang(scene: Scene, rocket: *const Rocket) void {
    const turn = rocket.nth + @as(usize, rocket.volley);
    const level = rocket.level;
    const great = arm_sound.id(set ++ "bang_great", level, 0);
    const heavy = arm_sound.id(set ++ "bang2", level, turn);
    const plain = arm_sound.id(set ++ "bang", level, turn);
    const other = if (rocket.stood) heavy else plain;
    from(scene, rocket, if (ends_row(rocket)) great else other, arm_sound.pitch(turn));
}

// of all that burn the one whose bang comes first
fn next(state: *const Rockets) ?*const Rocket {
    var first: ?*const Rocket = null;
    for (&state.list) |*rocket| {
        if (rocket.phase != .flies) continue;
        if (first == null or rocket.bang < first.?.bang) first = rocket;
    }
    return first;
}

fn hum(scene: Scene, rocket: *const Rocket) Held.Want {
    const age = scene.tick -% rocket.lit;
    const climbs = rocket.climbs();
    const falls = age >= climbs;
    const hold: Hold = if (falls) dives else burns;
    const gone = if (falls) age - climbs else age;
    const long = if (falls) rocket.bang -% rocket.lit -% climbs else climbs;
    const share = @as(f32, @floatFromInt(gone)) * shares[@min(long, shares.len - 1)];
    const at = fixed.from_floats(.{ rocket.at[0], rocket.at[1] });
    return .{
        .loop = @backingInt(hold.loop),
        .gain = loudness(scene.player, near(scene, at) * between(hold.gain, share)),
        .pan = scene.pan_at(at[0]),
        .pitch = Mixer.pitch_of(between(hold.bend, share)),
        // each its own hum: the one after it starts anew
        .take = rocket.volley *% row_most +% rocket.nth,
    };
}

fn between(ends: [2]f32, share: f32) f32 {
    return ends[0] + (ends[1] - ends[0]) * share;
}

fn near(scene: Scene, at: @Vector(2, i32)) f32 {
    const away = vecmath.len(fixed.to_float(at - scene.player.feet_middle()));
    return @as(f32, @floatFromInt(audio_sfx.gain_of(away))) / Mixer.full;
}

fn from_him(scene: Scene, sound: recipe.Id, off: i8) void {
    scene.put(sound, loudness(scene.player, 1), 0, off);
}

fn from(scene: Scene, rocket: *const Rocket, sound: recipe.Id, off: i8) void {
    const at = fixed.from_floats(.{ rocket.at[0], rocket.at[1] });
    const gain = loudness(scene.player, near(scene, at));
    if (gain > 0) scene.play_pitched(sound, at[0], gain, off);
}
