// sound out: alsa, stereo, loaded at run time (no headers, no link dependency). a thread mixes and
// writes small chunks; the game queues sounds lock free from its own thread and sets the
// beds' levels and the room through atomics. without alsa (or without a sound device) the
// game stays silent.
const std = @import("std");
const Mixer = @import("Mixer.zig");
const synth = @import("synth");
const bed = @import("bed.zig");

const Audio = @This();

const chunk_frames = 256;
const latency_us = 40_000;
const queue_len = 32;
const call_queue_len = 16;
// gain of a sound played as rendered
pub const full_gain = Mixer.full;
// pan of a sound: -`side` hard left, 0 middle, `side` hard right
pub const side = Mixer.side;
// pitch of a sound: playback speed (`pitch_unit` + pitch) / `pitch_unit`
pub const pitch_unit = Mixer.pitch_unit;
pub const Room = Mixer.Room;
pub const Level = Mixer.Level;
pub const Bed = Mixer.Bed;
pub const call = Mixer.call;
// the room travels packed: delay in `delay_step_ms`, the rest in 1/255
const delay_step_ms = 2;

// the few alsa calls used, as in alsa/pcm.h
const Pcm = opaque {};
const stream_playback = 0;
const format_s16_le = 2;
const access_rw_interleaved = 3;
const Api = struct {
    open: *const fn (*?*Pcm, [*:0]const u8, c_int, c_int) callconv(.c) c_int,
    set_params: *const fn (*Pcm, c_int, c_int, c_uint, c_uint, c_int, c_uint) callconv(.c) c_int,
    writei: *const fn (*Pcm, *const anyopaque, c_ulong) callconv(.c) c_long,
    recover: *const fn (*Pcm, c_int, c_int) callconv(.c) c_int,
    close: *const fn (*Pcm) callconv(.c) c_int,
};

lib: ?std.DynLib = null,
api: Api = undefined,
pcm: ?*Pcm = null,
thread: ?std.Thread = null,
quit: std.atomic.Value(bool) = .init(false),
// single producer (game), single consumer (mixer thread)
queue: [queue_len][]const i16 = undefined,
queue_gain: [queue_len]u8 = undefined,
queue_pan: [queue_len]i8 = undefined,
queue_pitch: [queue_len]i8 = undefined,
bed_level: [bed.max]std.atomic.Value(u32) = @splat(.init(0)),
room: std.atomic.Value(u32) = .init(pack_room(.{})),
head: std.atomic.Value(u32) = .init(0),
tail: std.atomic.Value(u32) = .init(0),
calls: [call_queue_len]call.Event = undefined,
call_head: std.atomic.Value(u32) = .init(0),
call_tail: std.atomic.Value(u32) = .init(0),
mixer: Mixer = .{},

// opens the default device and starts mixing; leaves `self` silent on any failure. `self`
// must not move afterwards (the thread holds it). `beds` stay alive while it plays
pub fn start(self: *Audio, beds: []const Bed) void {
    self.* = .{};
    self.mixer.set_beds(beds);
    var lib = std.DynLib.open("libasound.so.2") catch {
        std.log.info("audio: no libasound.so.2, sound off", .{});
        return;
    };
    self.api = .{
        .open = lib.lookup(@FieldType(Api, "open"), "snd_pcm_open") orelse return lib.close(),
        .set_params = lib.lookup(@FieldType(Api, "set_params"), "snd_pcm_set_params") orelse
            return lib.close(),
        .writei = lib.lookup(@FieldType(Api, "writei"), "snd_pcm_writei") orelse return lib.close(),
        .recover = lib.lookup(@FieldType(Api, "recover"), "snd_pcm_recover") orelse
            return lib.close(),
        .close = lib.lookup(@FieldType(Api, "close"), "snd_pcm_close") orelse return lib.close(),
    };
    var pcm: ?*Pcm = null;
    if (self.api.open(&pcm, "default", stream_playback, 0) < 0 or pcm == null) {
        std.log.info("audio: no sound device, sound off", .{});
        return lib.close();
    }
    const fmt = format_s16_le;
    const access = access_rw_interleaved;
    const stereo = Mixer.channels;
    if (self.api.set_params(pcm.?, fmt, access, stereo, synth.rate, 1, latency_us) < 0) {
        std.log.info("audio: device refused 16 bit stereo at {d} hz, sound off", .{synth.rate});
        _ = self.api.close(pcm.?);
        return lib.close();
    }
    self.lib = lib;
    self.pcm = pcm;
    std.log.info("audio: on, alsa default, {d} hz stereo", .{synth.rate});
    self.thread = std.Thread.spawn(.{}, run, .{self}) catch {
        self.stop();
        return;
    };
}

pub fn stop(self: *Audio) void {
    self.quit.store(true, .release);
    if (self.thread) |t| t.join();
    self.thread = null;
    if (self.pcm) |p| _ = self.api.close(p);
    self.pcm = null;
    if (self.lib) |*l| l.close();
    self.lib = null;
}

// queues a sound (static samples at `synth.rate`) at a volume (`full_gain` = as rendered),
// a pan and a pitch; dropped when the queue is full or the sound is off
pub fn play(self: *Audio, samples: []const i16, gain: u8, pan: i8, pitch: i8) void {
    if (self.thread == null) return;
    const h = self.head.load(.monotonic);
    if (h -% self.tail.load(.acquire) == queue_len) return;
    self.queue[h % queue_len] = samples;
    self.queue_gain[h % queue_len] = gain;
    self.queue_pan[h % queue_len] = pan;
    self.queue_pitch[h % queue_len] = pitch;
    self.head.store(h +% 1, .release);
}

// queues a live call; dropped when the queue is full or the sound is off
pub fn play_call(self: *Audio, e: call.Event) void {
    if (self.thread == null) return;
    const h = self.call_head.load(.monotonic);
    if (h -% self.call_tail.load(.acquire) == call_queue_len) return;
    self.calls[h % call_queue_len] = e;
    self.call_head.store(h +% 1, .release);
}

// the beds' targets, in the order of the specs given to `start`
pub fn set_levels(self: *Audio, levels: []const Level) void {
    for (levels, self.bed_level[0..levels.len]) |l, *a| a.store(pack_level(l), .monotonic);
}

fn pack_level(l: Level) u32 {
    return @as(u32, l.gain) | @as(u32, @as(u8, @bitCast(l.pan))) << 8 | @as(u32, l.drive) << 16;
}

pub fn set_room(self: *Audio, r: Room) void {
    self.room.store(pack_room(r), .monotonic);
}

fn byte(share: f32) u32 {
    return @intFromFloat(@round(std.math.clamp(share, 0, 1) * 255));
}

fn pack_room(r: Room) u32 {
    const delay: u32 = @intFromFloat(@round(std.math.clamp(r.delay_ms / delay_step_ms, 0, 255)));
    return delay | byte(r.feedback) << 8 | byte(r.wet) << 16 | byte(r.damp) << 24;
}

fn unpack_room(v: u32) Room {
    const share = struct {
        fn of(b: u32) f32 {
            return @as(f32, @floatFromInt(b & 0xff)) / 255;
        }
    }.of;
    return .{
        .delay_ms = @floatFromInt((v & 0xff) * delay_step_ms),
        .feedback = share(v >> 8),
        .wet = share(v >> 16),
        .damp = share(v >> 24),
    };
}

fn run(self: *Audio) void {
    var buf: [chunk_frames * Mixer.channels]i16 = undefined;
    while (!self.quit.load(.acquire)) {
        var t = self.tail.load(.monotonic);
        const h = self.head.load(.acquire);
        while (t != h) : (t +%= 1) {
            const i = t % queue_len;
            const m = &self.mixer;
            m.play(self.queue[i], self.queue_gain[i], self.queue_pan[i], self.queue_pitch[i]);
        }
        self.tail.store(t, .release);
        var c = self.call_tail.load(.monotonic);
        const ch = self.call_head.load(.acquire);
        while (c != ch) : (c +%= 1) self.mixer.play_call(self.calls[c % call_queue_len]);
        self.call_tail.store(c, .release);
        var levels: [bed.max]Level = undefined;
        for (&levels, &self.bed_level) |*l, *a| {
            const v = a.load(.monotonic);
            l.* = .{
                .gain = @truncate(v),
                .pan = @bitCast(@as(u8, @truncate(v >> 8))),
                .drive = @truncate(v >> 16),
            };
        }
        self.mixer.set_levels(&levels);
        self.mixer.room = unpack_room(self.room.load(.monotonic));
        self.mixer.mix(&buf);
        const pcm = self.pcm.?;
        const wrote = self.api.writei(pcm, &buf, chunk_frames);
        if (wrote < 0 and self.api.recover(pcm, @intCast(wrote), 1) < 0) {
            std.log.info("audio: device lost, sound off", .{});
            return;
        }
    }
}

test "a silent audio drops sounds without blocking" {
    var a: Audio = .{};
    const beep = [_]i16{ 1, 2, 3 };
    for (0..100) |_| a.play(&beep, Mixer.full, 0, 0);
    a.stop();
}

test "the room survives its packing within a step" {
    const t = std.testing;
    const r: Room = .{ .delay_ms = 170, .feedback = 0.5, .wet = 0.35, .damp = 0.3 };
    const back = unpack_room(pack_room(r));
    try t.expectApproxEqAbs(r.delay_ms, back.delay_ms, delay_step_ms);
    try t.expectApproxEqAbs(r.feedback, back.feedback, 0.01);
    try t.expectApproxEqAbs(r.wet, back.wet, 0.01);
    try t.expectApproxEqAbs(r.damp, back.damp, 0.01);
}
