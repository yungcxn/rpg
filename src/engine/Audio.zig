//! sound out through alsa loaded at run time: a mixing thread fed lock free by the game

const std = @import("std");
const Mixer = @import("audio/Mixer.zig");
const call = @import("audio/makers/call.zig");
const adpcm = @import("adpcm");
const perf = @import("dev/perf.zig");
const synth = @import("synth");
const bed = @import("audio/makers/bed.zig");

const Audio = @This();

const latency_us = 40_000;
const queue_len = 32;
const call_queue_len = 16;
const delay_step_ms = 2;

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

const Played = struct { clip: adpcm.Clip, gain: u8, pan: i8, pitch: i8 };

lib: ?std.DynLib = null,
api: Api = undefined,
pcm: ?*Pcm = null,
thread: ?std.Thread = null,
quit: std.atomic.Value(bool) = .init(false),
played: Ring(Played, queue_len) = .{},
calls: Ring(call.Event, call_queue_len) = .{},
bed_level: [bed.max]std.atomic.Value(u32) = @splat(.init(0)),
room: std.atomic.Value(u32) = .init(pack_room(.{})),
mixer: Mixer = .{},

pub fn start(self: *Audio, beds: *const [bed.max]Mixer.Bed, volume: f32) void {
    self.* = .{};
    self.mixer.set_beds(beds);
    self.mixer.volume = volume;
    var lib = std.DynLib.open("libasound.so.2") catch {
        std.log.info("audio: no libasound.so.2, sound off", .{});
        return;
    };
    inline for (comptime std.meta.fieldNames(Api)) |name| {
        @field(self.api, name) = lib.lookup(@FieldType(Api, name), "snd_pcm_" ++ name) orelse
            return lib.close();
    }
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
    if (self.thread) |thread| thread.join();
    self.thread = null;
    if (self.pcm) |pcm| _ = self.api.close(pcm);
    self.pcm = null;
    if (self.lib) |*lib| lib.close();
    self.lib = null;
}

pub fn play(self: *Audio, clip: adpcm.Clip, gain: u8, pan: i8, pitch: i8) void {
    if (self.thread == null) return;
    self.played.push(.{ .clip = clip, .gain = gain, .pan = pan, .pitch = pitch });
}

pub fn play_call(self: *Audio, e: call.Event) void {
    if (self.thread == null) return;
    self.calls.push(e);
}

pub fn set_levels(self: *Audio, levels: *const [bed.max]Mixer.Level) void {
    for (levels, &self.bed_level) |l, *a| a.store(pack_level(l), .monotonic);
}

fn pack_level(l: Mixer.Level) u32 {
    return @as(u32, l.gain) | @as(u32, @as(u8, @bitCast(l.pan))) << 8 | @as(u32, l.drive) << 16;
}

pub fn set_room(self: *Audio, r: Mixer.Room) void {
    self.room.store(pack_room(r), .monotonic);
}

fn byte(share: f32) u32 {
    return @intFromFloat(@round(std.math.clamp(share, 0, 1) * 255));
}

fn share_of(packed_byte: u32) f32 {
    return @as(f32, @floatFromInt(packed_byte & 0xff)) / 255;
}

fn pack_room(r: Mixer.Room) u32 {
    const delay: u32 = @intFromFloat(@round(std.math.clamp(r.delay_ms / delay_step_ms, 0, 255)));
    return delay | byte(r.feedback) << 8 | byte(r.wet) << 16 | byte(r.damp) << 24;
}

fn unpack_room(v: u32) Mixer.Room {
    return .{
        .delay_ms = @floatFromInt((v & 0xff) * delay_step_ms),
        .feedback = share_of(v >> 8),
        .wet = share_of(v >> 16),
        .damp = share_of(v >> 24),
    };
}

fn run(self: *Audio) void {
    var buf: [Mixer.block_frames * Mixer.channels]i16 = undefined;
    while (!self.quit.load(.acquire)) {
        while (self.played.pop()) |p| self.mixer.play(p.clip, p.gain, p.pan, p.pitch);
        while (self.calls.pop()) |e| self.mixer.play_call(e);
        for (&self.mixer.bed_level, &self.bed_level) |*level, *packed_level| {
            const word = packed_level.load(.monotonic);
            level.* = .{
                .gain = @truncate(word),
                .pan = @bitCast(@as(u8, @truncate(word >> 8))),
                .drive = @truncate(word >> 16),
            };
        }
        self.mixer.room = unpack_room(self.room.load(.monotonic));
        const started = perf.now();
        self.mixer.mix(&buf);
        perf.add_mix(perf.now() - started);
        const pcm = self.pcm.?;
        const wrote = self.api.writei(pcm, &buf, Mixer.block_frames);
        if (wrote < 0 and self.api.recover(pcm, @intCast(wrote), 1) < 0) {
            std.log.info("audio: device lost, sound off", .{});
            return;
        }
    }
}

test "a silent audio drops sounds without blocking" {
    var a: Audio = .{};
    const beep: [adpcm.block_bytes]u8 = @splat(0);
    for (0..100) |_| a.play(.init(&beep, 3), Mixer.full, 0, 0);
    a.stop();
}

test "the room survives its packing within a step" {
    const t = std.testing;
    const r: Mixer.Room = .{ .delay_ms = 170, .feedback = 0.5, .wet = 0.35, .damp = 0.3 };
    const back = unpack_room(pack_room(r));
    try t.expectApproxEqAbs(r.delay_ms, back.delay_ms, delay_step_ms);
    try t.expectApproxEqAbs(r.feedback, back.feedback, 0.01);
    try t.expectApproxEqAbs(r.wet, back.wet, 0.01);
    try t.expectApproxEqAbs(r.damp, back.damp, 0.01);
}

// a lock free queue from the game thread to the mix thread; a push to a full one drops
fn Ring(comptime T: type, comptime len: u32) type {
    return struct {
        const Self = @This();

        items: [len]T = undefined,
        head: std.atomic.Value(u32) = .init(0),
        tail: std.atomic.Value(u32) = .init(0),

        /// the producer's side
        pub fn push(self: *Self, item: T) void {
            const h = self.head.load(.monotonic);
            if (h -% self.tail.load(.acquire) == len) return;
            self.items[h % len] = item;
            self.head.store(h +% 1, .release);
        }

        /// the consumer's side: the oldest item, null when empty
        pub fn pop(self: *Self) ?T {
            const t = self.tail.load(.monotonic);
            if (t == self.head.load(.acquire)) return null;
            const item = self.items[t % len];
            self.tail.store(t +% 1, .release);
            return item;
        }
    };
}

test "Ring: oldest first, a full one drops the push, the counters wrap" {
    var r: Ring(u8, 2) = .{};
    r.head = .init(std.math.maxInt(u32));
    r.tail = .init(std.math.maxInt(u32));
    r.push(1);
    r.push(2);
    r.push(3);
    try std.testing.expectEqual(1, r.pop());
    try std.testing.expectEqual(2, r.pop());
    try std.testing.expectEqual(null, r.pop());
}
