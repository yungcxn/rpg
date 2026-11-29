// sound out: alsa, stereo, loaded at run time (no headers, no link dependency). a thread mixes and
// writes small chunks; the game queues sounds lock free from its own thread. without alsa
// (or without a sound device) the game stays silent.
const std = @import("std");
const Mixer = @import("Mixer.zig");
const synth = @import("synth.zig");

const Audio = @This();

const chunk_frames = 256;
const latency_us = 40_000;
const queue_len = 32;
// gain of a sound played as rendered
pub const full_gain = Mixer.full;
// pan of a sound: -`side` hard left, 0 middle, `side` hard right
pub const side = Mixer.side;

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
head: std.atomic.Value(u32) = .init(0),
tail: std.atomic.Value(u32) = .init(0),
mixer: Mixer = .{},

// opens the default device and starts mixing; leaves `self` silent on any failure. `self`
// must not move afterwards (the thread holds it)
pub fn start(self: *Audio) void {
    self.* = .{};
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

// queues a sound (static samples at `synth.rate`) at a volume (`full_gain` = as rendered)
// and a pan; dropped when the queue is full or the sound is off
pub fn play(self: *Audio, samples: []const i16, gain: u8, pan: i8) void {
    if (self.thread == null) return;
    const h = self.head.load(.monotonic);
    if (h -% self.tail.load(.acquire) == queue_len) return;
    self.queue[h % queue_len] = samples;
    self.queue_gain[h % queue_len] = gain;
    self.queue_pan[h % queue_len] = pan;
    self.head.store(h +% 1, .release);
}

fn run(self: *Audio) void {
    var buf: [chunk_frames * Mixer.channels]i16 = undefined;
    while (!self.quit.load(.acquire)) {
        var t = self.tail.load(.monotonic);
        const h = self.head.load(.acquire);
        while (t != h) : (t +%= 1) {
            const i = t % queue_len;
            self.mixer.play(self.queue[i], self.queue_gain[i], self.queue_pan[i]);
        }
        self.tail.store(t, .release);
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
    for (0..100) |_| a.play(&beep, Mixer.full, 0);
    a.stop();
}
