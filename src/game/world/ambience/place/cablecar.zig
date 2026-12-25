//! the cable car heard off its own way: the rope tells first

const Mixer = @import("engine:audio/Mixer.zig");
const Rng = @import("engine:Rng.zig");
const vecmath = @import("engine:vecmath.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const recipe = @import("recipe");
const Heard = @import("../Heard.zig");
const Where = @import("../Where.zig");

const cabin_reach = 460.0;
const rests_a_minute = 7.0;

const Salt = enum(u32) { rest = 0x7c1, pitch };

pub fn sounds(out: *Heard, where: Where, blow: f32) void {
    const car = where.iron.car orelse return;
    const in_wind = @min(1, blow / 0.8);
    const rests = car.pace == 0 and
        Rng.poisson(where.tick, @backingInt(Salt.rest), rests_a_minute * in_wind);
    out.levels.set(.rope_run, .{
        .gain = if (car.pace > 0) Mixer.falloff(vecmath.len(car.cabin), cabin_reach) else 0,
        .pan = audio_sfx.pan_of(car.cabin[0]),
        .drive = Mixer.gain_of(car.pace),
    });
    if (car.has.contains(.pillar)) put(out, where, .rope_pillar, car.cabin, 0.4 + 0.6 * car.pace);
    if (car.has.contains(.stops)) put(out, where, .rope_settle, car.cabin, 0.35);
    if (car.has.contains(.leaves) or rests) {
        put(out, where, .rope_groan, car.cabin, if (rests) 0.45 else 0.9);
    }
}

fn put(out: *Heard, where: Where, id: recipe.Id, off: [2]f32, share: f32) void {
    const near = @as(f32, @floatFromInt(Mixer.falloff(vecmath.len(off), cabin_reach))) /
        Mixer.full;
    const bits = Rng.hash(where.tick, @backingInt(Salt.pitch) +% @backingInt(id));
    const pitch: i8 = @intCast(@as(i32, @intCast(bits % 21)) - 10);
    out.shots.put(id, Mixer.gain_of(near * share), audio_sfx.pan_of(off[0]), pitch);
}
