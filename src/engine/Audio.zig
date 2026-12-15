//! sound out through alsa loaded at run time, or into a file: a mix thread fed lock free

const std = @import("std");
const AudioMixer = @import("engine:audio/Mixer.zig");
const audio_makers_call = @import("engine:audio/makers/call.zig");
const perf = @import("engine:perf.zig");
const audio_synth = @import("engine:audio/synth.zig");
const audio_makers_bed = @import("engine:audio/makers/bed.zig");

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

const Played = struct { sound: u16, gain: u8, pan: i8, pitch: i8 };

// what the game thread asks the mix thread between two blocks: the mixer copied out, or taken in
const Trade = enum(u8) { none, copy_out, take_in };

lib: ?std.DynLib = null,
api: Api = undefined,
pcm: ?*Pcm = null,
thread: ?std.Thread = null,
quit: std.atomic.Value(bool) = .init(false),
played: Ring(Played, queue_len) = .{},
calls: Ring(audio_makers_call.Event, call_queue_len) = .{},
bed_level: [audio_makers_bed.max]std.atomic.Value(u32) = @splat(.init(0)),
room: std.atomic.Value(u32) = .init(pack_room(.{})),
mixer: AudioMixer = .{},
trade: std.atomic.Value(Trade) = .init(.none),
trade_slot: ?*AudioMixer = null,
// the mix thread runs: false once it returns (stopped, or the device lost)
mixing: std.atomic.Value(bool) = .init(false),
// the mix thread's time since a frame last took it (the frame's audio lap)
mixed_ns: std.atomic.Value(u64) = .init(0),
// where the mix goes instead of the device: raw s16 stereo at synth.rate, written at the pace a
// device would take it (ctl's test games: the desktop never hears them)
sink: ?Sink = null,

const Sink = struct { io: std.Io, file: std.Io.File, started_ns: u64, frames: u64 = 0 };

/// sound_file: the mix goes there instead of the device ("" plays it)
pub fn start(self: *Audio, tables: AudioMixer.Tables, io: std.Io, sound_file: []const u8) void {
    self.* = .{ .mixer = .init(tables) };
    if (sound_file.len > 0) return self.start_sink(io, sound_file);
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
    const stereo = AudioMixer.channels;
    if (self.api.set_params(pcm.?, fmt, access, stereo, audio_synth.rate, 1, latency_us) < 0) {
        std.log.info(
            "audio: device refused 16 bit stereo at {d} hz, sound off",
            .{audio_synth.rate},
        );
        _ = self.api.close(pcm.?);
        return lib.close();
    }
    self.lib = lib;
    self.pcm = pcm;
    std.log.info("audio: on, alsa default, {d} hz stereo", .{audio_synth.rate});
    self.spawn();
}

fn start_sink(self: *Audio, io: std.Io, path: []const u8) void {
    const file = std.Io.Dir.cwd().createFile(io, path, .{}) catch |err| {
        std.log.info("audio: {s} ({s}), sound off", .{ path, @errorName(err) });
        return;
    };
    self.sink = .{ .io = io, .file = file, .started_ns = perf.now() };
    std.log.info("audio: into {s}, raw s16 stereo {d} hz, none on the device", .{
        path,
        audio_synth.rate,
    });
    self.spawn();
}

fn spawn(self: *Audio) void {
    self.mixing.store(true, .release);
    self.thread = std.Thread.spawn(.{}, run, .{self}) catch {
        self.mixing.store(false, .release);
        self.stop();
        return;
    };
}

pub fn stop(self: *Audio) void {
    self.quit.store(true, .release);
    if (self.thread) |thread| thread.join();
    self.thread = null;
    if (self.sink) |s| s.file.close(s.io);
    self.sink = null;
    if (self.pcm) |pcm| _ = self.api.close(pcm);
    self.pcm = null;
    if (self.lib) |*lib| lib.close();
    self.lib = null;
}

/// the mix thread's time since the last call, for the frame's laps
pub fn take_mixed_ns(self: *Audio) u64 {
    return self.mixed_ns.swap(0, .monotonic);
}

pub fn play(self: *Audio, sound: u16, gain: u8, pan: i8, pitch: i8) void {
    if (self.thread == null) return;
    self.played.push(.{ .sound = sound, .gain = gain, .pan = pan, .pitch = pitch });
}

/// the mixer as it plays now into `out`, copied between two blocks (a state dump)
pub fn snapshot(self: *Audio, out: *AudioMixer) void {
    self.trade_with(out, .copy_out);
}

/// the mix goes on from `in` at the next block (a state load)
pub fn adopt(self: *Audio, in: *AudioMixer) void {
    self.trade_with(in, .take_in);
}

// waits at most a block for the mix thread; with none running the copy is direct
fn trade_with(self: *Audio, slot: *AudioMixer, ask: Trade) void {
    if (self.mixing.load(.acquire)) {
        self.trade_slot = slot;
        self.trade.store(ask, .release);
        while (self.trade.load(.acquire) != .none and self.mixing.load(.acquire)) {
            std.Thread.yield() catch {};
        }
        if (self.trade.load(.acquire) == .none) return;
        self.trade.store(.none, .release);
    }
    switch (ask) {
        .none => {},
        .copy_out => slot.* = self.mixer,
        .take_in => self.mixer = slot.*,
    }
}

pub fn play_call(self: *Audio, e: audio_makers_call.Event) void {
    if (self.thread == null) return;
    self.calls.push(e);
}

pub fn set_levels(self: *Audio, levels: *const [audio_makers_bed.max]AudioMixer.Level) void {
    for (levels, &self.bed_level) |l, *a| a.store(pack_level(l), .monotonic);
}

fn pack_level(l: AudioMixer.Level) u32 {
    return @as(u32, l.gain) | @as(u32, @as(u8, @bitCast(l.pan))) << 8 | @as(u32, l.drive) << 16;
}

pub fn set_room(self: *Audio, r: AudioMixer.Room) void {
    self.room.store(pack_room(r), .monotonic);
}

fn byte(share: f32) u32 {
    return @intFromFloat(@round(std.math.clamp(share, 0, 1) * 255));
}

fn share_of(packed_byte: u32) f32 {
    return @as(f32, @floatFromInt(packed_byte & 0xff)) / 255;
}

fn pack_room(r: AudioMixer.Room) u32 {
    const delay: u32 = @intFromFloat(@round(std.math.clamp(r.delay_ms / delay_step_ms, 0, 255)));
    return delay | byte(r.feedback) << 8 | byte(r.wet) << 16 | byte(r.damp) << 24;
}

fn unpack_room(v: u32) AudioMixer.Room {
    return .{
        .delay_ms = @floatFromInt((v & 0xff) * delay_step_ms),
        .feedback = share_of(v >> 8),
        .wet = share_of(v >> 16),
        .damp = share_of(v >> 24),
    };
}

// a block into the file, then the wait until a device would want the next; false: lost
fn sink_write(s: *Sink, buf: []const i16) bool {
    s.file.writeStreamingAll(s.io, std.mem.sliceAsBytes(buf)) catch {
        std.log.info("audio: sound file lost, sound off", .{});
        return false;
    };
    s.frames += buf.len / AudioMixer.channels;
    const due = s.started_ns + s.frames * std.time.ns_per_s / audio_synth.rate;
    const now = perf.now();
    if (due > now) s.io.sleep(.fromNanoseconds(due - now), .awake) catch {};
    return true;
}

fn run(self: *Audio) void {
    defer self.mixing.store(false, .release);
    var buf: [audio_synth.block_frames * AudioMixer.channels]i16 = undefined;
    while (!self.quit.load(.acquire)) {
        const ask = self.trade.load(.acquire);
        switch (ask) {
            .none => {},
            .copy_out => self.trade_slot.?.* = self.mixer,
            .take_in => self.mixer = self.trade_slot.?.*,
        }
        if (ask != .none) self.trade.store(.none, .release);
        while (self.played.pop()) |p| self.mixer.play(p.sound, p.gain, p.pan, p.pitch);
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
        _ = self.mixed_ns.fetchAdd(perf.now() - started, .monotonic);
        if (self.sink) |*s| {
            if (!sink_write(s, &buf)) return;
            continue;
        }
        const pcm = self.pcm.?;
        const wrote = self.api.writei(pcm, &buf, audio_synth.block_frames);
        if (wrote < 0 and self.api.recover(pcm, @intCast(wrote), 1) < 0) {
            std.log.info("audio: device lost, sound off", .{});
            return;
        }
    }
}

test "a silent audio drops sounds without blocking" {
    var a: Audio = .{};
    for (0..100) |_| a.play(0, AudioMixer.full, 0, 0);
    a.stop();
}

test "with no mix thread a snapshot and an adopt copy the mixer directly" {
    var a: Audio = .{};
    a.mixer.volume = 0.25;
    var copy: AudioMixer = .{};
    a.snapshot(&copy);
    try std.testing.expectEqual(@as(f32, 0.25), copy.volume);
    copy.volume = 0.5;
    a.adopt(&copy);
    try std.testing.expectEqual(@as(f32, 0.5), a.mixer.volume);
}

test "the room survives its packing within a step" {
    const t = std.testing;
    const r: AudioMixer.Room = .{ .delay_ms = 170, .feedback = 0.5, .wet = 0.35, .damp = 0.3 };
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
