//! the black water of the pirate's own deeds: his change in and back, his dashes, all of it heard

/// the last change into him and the last one back: each goes on where it was when he walks off
into: Run = .{},
back: Run = .{},
/// a dash and the one before it, which still dries
skims: [2]Skim = @splat(.{}),
/// dashes so far: they come one right after another, so their sounds take turns
dashed: u8 = 0,

const Under = @This();

const std = @import("std");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const pirate_change = @import("../../../art/form/pirate/change.zig");
const skim = @import("../../../art/form/pirate/skim.zig");
const Road = @import("../../../art/form/pirate/water/Road.zig");
const player_form_pirate_under = @import("../../../player/form/pirate/under.zig");
const Player = @import("../../../Player.zig");
const Scene = @import("../../Scene.zig");
const FormStood = @import("../Stood.zig");

const frame_ticks = player_form_pirate_under.frame_ticks;

/// a cue on the strip's frames, from the start of its own way
pub const Cue = struct { frame: u16, sound: recipe.Id, jolt: u8 = 0 };

pub const into_cues = [_]Cue{
    .{ .frame = 2, .sound = .pirate_well },
    .{ .frame = 7, .sound = .pirate_falls },
    .{ .frame = 8, .sound = .pirate_plunge },
    .{ .frame = 11, .sound = .pirate_hand },
    .{ .frame = 15, .sound = .pirate_slips },
    .{ .frame = 19, .sound = .pirate_bubble },
    .{ .frame = 22, .sound = .pirate_hat },
    .{ .frame = 28, .sound = .pirate_rises_great },
    .{ .frame = 33, .sound = .pirate_boot1 },
    .{ .frame = 35, .sound = .pirate_boot2 },
    .{ .frame = 39, .sound = .pirate_drips },
    .{ .frame = 41, .sound = .pirate_drains },
};
pub const back_cues = [_]Cue{
    .{ .frame = 0, .sound = .pirate_brim },
    .{ .frame = 2, .sound = .pirate_wells },
    .{ .frame = 4, .sound = .pirate_sinks },
    .{ .frame = 14, .sound = .pirate_pulled },
    .{ .frame = 16, .sound = .pirate_spat, .jolt = 2 },
    .{ .frame = 19, .sound = .pirate_lands },
    .{ .frame = 20, .sound = .pirate_cough1 },
    .{ .frame = 23, .sound = .pirate_cough2 },
    .{ .frame = 25, .sound = .pirate_cough3 },
    .{ .frame = 27, .sound = .pirate_sheds },
};

/// the shut water is heard once it is over him
pub const shut_after = 3 * frame_ticks;

const Dash = struct { sink: [2]recipe.Id, glide: [2]recipe.Id, up: [2]recipe.Id };
const ahead: Dash = .{
    .sink = .{ .pirate_sink, .pirate_sink_b },
    .glide = .{ .pirate_glide, .pirate_glide_b },
    .up = .{ .pirate_up_great, .pirate_up_great_b },
};
const hopped: Dash = .{
    .sink = .{ .pirate_sink2, .pirate_sink2_b },
    .glide = .{ .pirate_glide2, .pirate_glide2_b },
    .up = .{ .pirate_up2, .pirate_up2_b },
};

/// all of him stands where the captain's own does, the shares within as picked
pub const set_gain = Mixer.gain_of(0.46);

pub const Run = struct {
    /// ticks since it began
    age: u16 = over,
    stood: FormStood = .{},
    dir: SheetStrip.Dir = .down,

    const over = std.math.maxInt(u16);

    /// the frame of the picked strip
    pub fn frame(run: *const Run) u32 {
        return run.age / frame_ticks;
    }
};

const Skim = struct {
    /// ticks since he pressed, and since he came to its end
    age: u16 = over,
    up: ?u16 = null,
    road: Road = .{ .from = .{ 0, 0 }, .way = .{ 1, 0 }, .whole = 1 },
    at: [2]f64 = .{ 0, 0 },
    ticks: u16 = 1,
    back: bool = false,
    take: u1 = 0,

    const over = std.math.maxInt(u16);

    pub fn is_seen(one: *const Skim) bool {
        const up = one.up orelse return one.age != over;
        return up < skim.gone_after * frame_ticks;
    }

    pub fn now(one: *const Skim) skim.Now {
        const share = @as(f64, @floatFromInt(one.age)) / @as(f64, @floatFromInt(one.ticks));
        return .{
            .frame = one.age / frame_ticks,
            .up = if (one.up) |up| up / frame_ticks else null,
            .share = @min(1, share),
            .at = one.at,
        };
    }

    fn says(one: *const Skim, scene: Scene, comptime what: std.meta.FieldEnum(Dash)) void {
        const dash = if (one.back) hopped else ahead;
        const sound = @field(dash, @tagName(what))[one.take];
        scene.play_pitched(sound, fixed.from_floats(.{
            @floatCast(one.at[0]), @floatCast(one.at[1]),
        })[0], set_gain, 0);
    }
};

pub fn reset(self: *Under) void {
    self.into.age = Run.over;
    self.back.age = Run.over;
    for (&self.skims) |*one| {
        one.age = Skim.over;
        one.up = null;
    }
    self.dashed = 0;
}

/// after the player's update, every tick
pub fn step(self: *Under, scene: Scene) void {
    self.changes(scene);
    self.dashes(scene);
}

/// px what he holds lies lower than in his hand: a pole twice as long as he is has to go under in
/// as many frames as he, and to come out
pub fn held_dips(self: *const Under, player: *const Player) f32 {
    if (player_form_pirate_under.skim_frame(player)) |frame| return switch (frame) {
        0 => 16,
        1 => 48,
        skim.way_frames => 32,
        skim.way_frames + 1 => 12,
        skim.way_frames + 2 => 0,
        else => 64,
    };
    if (player.form != .pirate) return 0;
    switch (player.mode) {
        .idle, .walk, .run => {},
        .roll, .attack, .morph, .swap => return 0,
    }
    // he rises with empty hands: what he holds follows out of the same water
    const last = pirate_change.into_frames * frame_ticks - 1;
    if (self.into.age < last) return 0;
    const frame = (self.into.age - last) / frame_ticks;
    return if (frame < follows.len) follows[frame] else 0;
}

const follows = [_]f32{ 48, 34, 20, 9, 3 };

fn changes(self: *Under, scene: Scene) void {
    const player = scene.player;
    const his = player_form_pirate_under.changes(player);
    const running = switch (player_form_pirate_under.way(player)) {
        .into => &self.into,
        .back => &self.back,
    };
    if (his) {
        const now: u16 = @intCast(player.mode_ticks -| 1);
        if (now == 0) running.* = .{ .stood = .here(scene), .dir = player.dir };
        running.age = now;
    }
    // what drips and dries goes on where he stood as he walks off
    for ([_]*Run{ &self.into, &self.back }) |run| {
        if (!(his and run == running)) run.age +|= 1;
        const cues: []const Cue = if (run == &self.into) &into_cues else &back_cues;
        for (cues) |cue| if (cue.frame * frame_ticks == run.age) say(scene, run, cue);
    }
}

fn say(scene: Scene, run: *const Run, cue: Cue) void {
    scene.play_pitched(cue.sound, fixed.from_px(run.stood.at)[0], set_gain, 0);
    scene.juice.shake = @max(scene.juice.shake, cue.jolt);
}

fn dashes(self: *Under, scene: Scene) void {
    const player = scene.player;
    const goes = player.form == .pirate and player.mode == .roll;
    if (goes and player.events.rolled) {
        self.skims[1] = self.skims[0];
        if (self.skims[1].up == null) self.skims[1].up = 0;
        self.skims[0] = begun(scene);
        self.skims[0].take = @truncate(self.dashed);
        self.dashed +%= 1;
        self.skims[0].says(scene, .sink);
    }
    for (&self.skims, 0..) |*one, i| {
        if (!one.is_seen()) continue;
        if (i == 0 and goes and one.age == shut_after) one.says(scene, .glide);
        one.age +|= 1;
        if (one.up) |*up| {
            up.* +|= 1;
            continue;
        }
        if (i > 0 or !goes) {
            one.up = 0;
            // one thrown out of it by a blow has no way up of his own
            const rises = player_form_pirate_under.skim_frame(player) != null;
            if (i == 0 and rises) one.says(scene, .up);
            continue;
        }
        goes_on(one, scene);
    }
}

fn begun(scene: Scene) Skim {
    const player = scene.player;
    const speed = fixed.to_float(player.roll_vel);
    const long = std.math.hypot(speed[0], speed[1]);
    const from = feet_of(scene);
    const way: [2]f64 = if (long > 0) .{ speed[0] / long, speed[1] / long } else .{ 1, 0 };
    return .{
        .age = 0,
        .road = .{
            .from = .{ from[0] - speed[0], from[1] - speed[1] },
            .way = way,
            .whole = long * @as(f64, @floatFromInt(player.rolling.ticks)),
        },
        .at = from,
        .ticks = player.rolling.ticks,
        .back = player_form_pirate_under.goes_back(player),
    };
}

fn goes_on(one: *Skim, scene: Scene) void {
    one.at = feet_of(scene);
    const road = &one.road;
    const off = [2]f64{ one.at[0] - road.from[0], one.at[1] - road.from[1] };
    const along: f32 = @floatCast(@max(0, off[0] * road.way[0] + off[1] * road.way[1]));
    const frame = @min(one.age / frame_ticks, Road.most_frames - 1);
    road.gone[frame] = along;
    road.count = @intCast(frame + 1);
}

fn feet_of(scene: Scene) [2]f64 {
    const at = FormStood.here(scene).at;
    return .{ @floatFromInt(at[0]), @floatFromInt(at[1]) };
}

test {
    _ = @import("test_under.zig");
}
