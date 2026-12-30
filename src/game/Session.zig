//! the running game a frame at a time: what the exe's loop calls (through the library in dev)

// QUESTION: like `sim.zig` this looks off here... suggest alternative, cleaner
//   alternatives to such a file

const std = @import("std");
const Mixer = @import("engine:audio/Mixer.zig");
const Ctl = @import("engine:Ctl.zig");
const Host = @import("engine:Host.zig");
const capture = @import("engine:dev/capture.zig");
const golden = @import("engine:dev/golden.zig");
const dump = @import("engine:dump.zig");
const draw = @import("engine:draw.zig");
const engine_pace = @import("engine:pace.zig");
const layout = @import("engine:shader/layout.zig");
const build_options = @import("build_options");
const sim = @import("sim.zig");
const GameView = @import("View.zig");
const Options = @import("Options.zig");
const stress = @import("dev/stress.zig");
const terrain = @import("overworld/terrain.zig");
const light = @import("view/world/light.zig");
const table = @import("world/ambience/table.zig");

const Session = @This();

const golden_dirs: golden.Dirs = .{
    .images = "test/golden/img",
    .frames = "test/golden/frame",
};
const idle_ms = 1;
// what a frame's calls take besides the scene's lists and layers
const calls_most = 256 * 1024;

comptime {
    std.debug.assert(sim.view_scene.stack_most + calls_most <= Host.stack_touched);
}

var sprite_buf: [layout.max_sprites]layout.Sprite = undefined;
var light_buf: [layout.max_lights]layout.Light = undefined;
var stress_buf: [layout.max_sprites]layout.Sprite = undefined;
var block_buf: [terrain.max_blocks]layout.Sprite = undefined;
// the mix thread's mixer, copied out between two blocks to dump it, and back in to load
var mixer_copy: Mixer = .{};

/// what F1, ctl dump and a reload keep (kb/design/code.txt state dump)
const Live =
    struct { game: *sim.Game, look: *GameView, remote: *sim.Control, mixer: *Mixer };

game: sim.Game,
look: GameView = .{},
remote: sim.Control,
pad_reader: sim.pad.Reader = .{},
recording: ?sim.Recorder.ToFile = null,
blocks: []const layout.Sprite,
assets: if (build_options.dev) capture.Assets else void,
headless: bool,
write: golden.Write,
last: f64,
pending: f64 = 0,
// the last step left the game's clock where it was (a hit stop, a menu, the rewind)
clock_held: bool = false,
debug_key_was: bool = false,
dump_keys_was: [2]bool = .{ false, false },
frame_time: engine_pace.FrameTime = .{},
frame_last: ?f64 = null,
reply_buf: [@max(1024, sim.lap.max_line)]u8 = undefined,

pub const Error = error{ BadGive, RecordFailed };

pub fn renderer_config() draw.Config {
    return .{
        .atlases = atlases(),
        .bodies = sim.base_sheet.bodies,
        .tints = sim.base_sheet.tints,
        .mix = sim.base_sheet.day_coat,
        .stiff = sim.base_sheet.stiff,
    };
}

fn atlases() draw.Atlases {
    return .init(.{
        .sheet = sim.base_sheet.colors,
        .material = sim.base_sheet.material,
        .map = sim.overworld.map_image(),
        .floor = sim.overworld.floor_image(),
        .menu = sim.base_sheet.menu,
    });
}

pub const mixer_tables = table.played;

/// in place: the recorder's writer points into it
pub fn init(self: *Session, host: *Host, options: *const Options) Error!void {
    // a page's first write faults: the frame's buffers are written whole once, here
    @memset(std.mem.asBytes(&sprite_buf), 0);
    @memset(std.mem.asBytes(&light_buf), 0);
    sim.view_scene.load();
    const dev_start = build_options.dev and !options.bare;
    self.* = .{
        .game = if (dev_start) sim.Game.init() else sim.Game.init_plain(),
        .remote = .{ .paused = options.paused },
        .blocks = terrain.terrain_blocks(&sim.overworld.built, &block_buf),
        .assets = if (build_options.dev) capture.assets(&renderer_config()) else {},
        .headless = options.headless,
        .write = write: {
            if (options.bless) break :write .bless;
            if (options.capture) break :write .capture;
            break :write .check;
        },
        .last = host.platform.seconds(),
    };
    if (build_options.dev) sim.give.named(&self.game, options.give) catch |err| {
        std.log.err("--give {s}: {s} (items: {s}; cards: {s})", .{
            options.give, @errorName(err), sim.give.item_names, sim.give.card_names,
        });
        return error.BadGive;
    };
    if (build_options.dev and options.record.len > 0) {
        const file = std.Io.Dir.cwd().createFile(host.io, options.record, .{}) catch |err| {
            std.log.err("--record {s}: {s}", .{ options.record, @errorName(err) });
            return error.RecordFailed;
        };
        self.recording = .{ .io = host.io, .file = file };
        self.recording.?.start();
    }
}

/// the recording closed with the game's end state
pub fn finish(self: *Session) void {
    if (build_options.dev) if (self.recording) |*r| r.finish(&self.game.player, self.game.tick);
    self.recording = null;
}

pub fn quit(self: *const Session) bool {
    return self.remote.quit or self.game.windows.quit;
}

fn live(self: *Session) Live {
    return .{
        .game = &self.game,
        .look = &self.look,
        .remote = &self.remote,
        .mixer = &mixer_copy,
    };
}

fn dump_size() usize {
    return dump.size(Live);
}

/// the whole running state into `bytes` (exe memory), the mixer copied out between two blocks
pub fn keep(self: *Session, host: *Host, bytes: *Host.Bytes) error{OutOfMemory}!void {
    host.audio.snapshot(&mixer_copy);
    var writer: std.Io.Writer = .fixed(try bytes.fit(host.gpa, dump_size()));
    dump.write(&writer, self.live()) catch unreachable;
    bytes.len = writer.buffered().len;
}

/// `bytes` back into the running state; the mixer goes on from it at the next block
pub fn put_back(
    self: *Session,
    host: *Host,
    bytes: *const Host.Bytes,
) dump.Error!dump.Report {
    const report = try dump.read(bytes.buf[0..bytes.len], self.live());
    mixer_copy.tables = mixer_tables;
    host.audio.adopt(&mixer_copy);
    return report;
}

fn slot_keep(self: *Session, host: *Host) []const u8 {
    const started = host.platform.seconds();
    self.keep(host, &host.slot) catch return "err dump: out of memory";
    const us = (host.platform.seconds() - started) * 1e6;
    const line = "ok dump bytes={d} us={d:.0}";
    return std.fmt.bufPrint(&self.reply_buf, line, .{ host.slot.len, us }) catch &self.reply_buf;
}

fn slot_put_back(self: *Session, host: *Host) []const u8 {
    if (host.slot.len == 0) return "err restore: no dump yet";
    const started = host.platform.seconds();
    const report = self.put_back(host, &host.slot) catch |err| {
        return std.fmt.bufPrint(&self.reply_buf, "err restore: {s}", .{@errorName(err)}) catch
            &self.reply_buf;
    };
    const us = (host.platform.seconds() - started) * 1e6;
    const line = "ok restore us={d:.0} added={d} gone={d} retyped={d}";
    return std.fmt.bufPrint(&self.reply_buf, line, .{
        us, report.added, report.gone, report.retyped,
    }) catch &self.reply_buf;
}

// a release has no ctl socket, so no ctl command compiles in (kb/design/code.txt dev mode)
inline fn dev_ctl(host: *const Host) ?*Ctl {
    return if (build_options.dev) host.ctl else null;
}

fn golden_setup(self: *const Session, view: [2]f32) golden.Setup {
    return .{ .view = view, .assets = self.assets, .dirs = golden_dirs };
}

// ticks to run now; a paused windowless run (headless, offscreen) runs a step's ticks at once
// (nothing watches the wall clock there), a tick a frame inside a perf window; otherwise real
// time decides
fn due_ticks(self: *Session, elapsed: f64, windowless: bool) u32 {
    if (build_options.dev and windowless) {
        if (self.remote.perf_left > 0) return 1;
        if (self.remote.paused) {
            self.pending = 0;
            const steps = self.remote.steps_left;
            return if (self.remote.perf_open) @min(steps, 1) else steps;
        }
    }
    return engine_pace.due_ticks(&self.pending, elapsed);
}

fn remote_view(self: *const Session, view: [2]f32) sim.Control.View {
    return .{
        .cam = sim.camera.corner(&self.game.player, self.look, view),
        .size = view,
    };
}

pub fn frame(self: *Session, host: *Host) error{RenderFailed}!void {
    const platform = host.platform;
    const renderer = host.renderer;
    const view = renderer.view();
    if (build_options.dev) self.dev_keys(host);
    if (dev_ctl(host)) |ctl| while (!self.remote.busy()) {
        const line = ctl.next() orelse break;
        if (std.mem.eql(u8, line, "replay")) {
            ctl.reply(if (self.headless)
                golden.replay(host.io, renderer, self.golden_setup(view), &self.reply_buf)
            else
                "ok replay skipped: golden frames are checked headless only");
            continue;
        }
        if (std.mem.eql(u8, line, "dump")) {
            ctl.reply(self.slot_keep(host));
            continue;
        }
        if (std.mem.eql(u8, line, "restore")) {
            ctl.reply(self.slot_put_back(host));
            continue;
        }
        if (std.mem.eql(u8, line, "reload")) {
            host.reload_asked = true;
            return;
        }
        const control_view = self.remote_view(view);
        if (self.recording) |*recording| recording.command(line);
        if (self.remote.command(line, &self.game, control_view, &self.reply_buf)) |reply| {
            ctl.reply(reply);
        }
    };

    const now = platform.seconds();
    sim.lap.set_on(build_options.dev and (self.remote.debug.on or self.remote.perf_on));
    sim.lap.begin();
    const due = self.due_ticks(now - self.last, platform.windowless());
    self.last = now;
    const perf_frames = build_options.dev and self.remote.perf_left > 0;
    var ticks_run: u32 = 0;
    for (0..due) |_| {
        if (build_options.dev and !perf_frames and !self.remote.may_tick()) {
            self.pending = 0;
            break;
        }
        ticks_run += 1;
        const keys = sim.input_control.sample(platform);
        const context = self.game.pad_context();
        const remote_pad = if (build_options.dev) self.remote.pad else null;
        const pads = self.pad_reader.sample(remote_pad orelse platform.pad(), context, keys);
        self.look.pad_glyphs = self.pad_reader.device == .pad;
        const no_actions: sim.input_control.Actions = .empty;
        const remote_actions = if (build_options.dev) self.remote.actions() else no_actions;
        const actions = keys.unionWith(pads).unionWith(remote_actions);
        if (build_options.dev) if (self.recording) |*recording| recording.tick(actions);
        const tick_was = self.game.tick;
        self.game.step(actions);
        self.clock_held = self.game.tick == tick_was;
        self.game.hear(host.audio);
        sim.lap.end(.ambience);
        if (build_options.dev and self.remote.ticked()) if (dev_ctl(host)) |ctl| {
            const control_view = self.remote_view(view);
            ctl.reply(sim.Control.state_line(
                &self.game,
                &self.remote,
                control_view,
                &self.reply_buf,
            ));
        };
    }

    const window_ticked = build_options.dev and self.remote.perf_open and ticks_run > 0;
    const measuring = perf_frames or window_ticked;
    const ticks_pending: f32 = @floatCast(self.pending / engine_pace.tick_seconds);
    const t: f32 = if (self.remote.paused) 1 else ticks_pending;
    self.look.blend(t, self.clock_held, self.game.worn.rewind.beat() == .trace);
    if (self.frame_last) |previous| self.frame_time.follow(@floatCast((now - previous) * 1000));
    self.frame_last = now;
    const frame_ms = self.frame_time.ms orelse 0;
    const shows_rate = !self.remote.paused and !platform.windowless() and frame_ms > 0;
    self.look.fps = if (shows_rate) 1000 / frame_ms else null;
    if (self.headless and self.remote.probe == null and !measuring) {
        if (due == 0) host.io.sleep(.fromMilliseconds(idle_ms), .awake) catch {};
        return;
    }
    try self.draw_frame(host, view, measuring);
}

fn dev_keys(self: *Session, host: *Host) void {
    const platform = host.platform;
    const debug_key = platform.key_down(sim.input_control.debug_key);
    if (debug_key and !self.debug_key_was) {
        self.remote.debug.press(platform.key_down(.left_shift) or platform.key_down(.right_shift));
    }
    self.debug_key_was = debug_key;
    const dump_keys = [2]bool{
        platform.key_down(sim.input_control.dump_key),
        platform.key_down(sim.input_control.restore_key),
    };
    if (dump_keys[0] and !self.dump_keys_was[0]) std.log.info("{s}", .{self.slot_keep(host)});
    if (dump_keys[1] and !self.dump_keys_was[1]) std.log.info("{s}", .{self.slot_put_back(host)});
    self.dump_keys_was = dump_keys;
}

fn draw_frame(
    self: *Session,
    host: *Host,
    view: [2]f32,
    measuring: bool,
) error{RenderFailed}!void {
    const renderer = host.renderer;
    if (build_options.dev and self.remote.probe != null) renderer.request_probe();
    const cam = sim.view_scene.frame_cam(&self.game.player, &self.game.juice, self.look, view);
    const load = if (build_options.dev)
        stress.sprites(&stress_buf, self.remote.stress_load.sprites, cam, view)
    else
        &.{};
    var sprites = sim.view_scene.sprites(
        &sprite_buf,
        &self.game,
        self.look,
        cam,
        view,
        self.blocks,
        load,
    );
    if (build_options.dev and self.remote.debug.on) {
        sim.lap.end(.scene);
        const paused: engine_pace.FrameTime = .{ .ms = null };
        const frame_time = if (self.remote.paused) paused else self.frame_time;
        const over = sprite_buf[sprites.len..];
        const layer = self.remote.debug.layer;
        const overlay_len = sim.debug.overlay(
            over,
            &self.game,
            self.look,
            cam,
            view,
            layer,
            frame_time,
        );
        sprites = sprite_buf[0 .. sprites.len + overlay_len];
        sim.lap.end(.overlay);
    }
    const own = light.lights(&light_buf, &self.game, self.look, cam, view);
    const more = if (build_options.dev)
        stress.lights(light_buf[own.len..], self.remote.stress_load.lights, cam, view)
    else
        0;
    const lit = light_buf[0 .. own.len + more];
    const frame_out = sim.view_scene.frame(&self.game, cam, sprites, lit, self.remote.fx);
    sim.lap.end(.scene);
    renderer.timing = build_options.dev and sim.lap.laps.on;
    renderer.render(frame_out) catch |err| {
        std.log.err("render: {s}", .{@errorName(err)});
        return error.RenderFailed;
    };
    if (build_options.dev) {
        sim.lap.render(renderer.take_submit_split());
        sim.lap.canary();
        // a frame between a window's steps ticks nothing: no frame of the run
        const kept = measuring or !self.remote.perf_open;
        sim.lap.end_frame(renderer.gpu_pass_ms(), host.audio.take_block_stats(), kept);
    }
    const ctl = dev_ctl(host) orelse return;
    if (self.remote.perf_left > 0) {
        self.remote.perf_left -= 1;
        if (self.remote.perf_left == 0) {
            sim.lap.end_run();
            ctl.reply(sim.lap.line(&self.reply_buf));
        }
    }
    const stats = renderer.take_probe() orelse return;
    const probe = self.remote.probe orelse sim.Control.Probe{};
    const stats_line = self.remote.probed(stats, renderer.gpu_frame_ms());
    switch (probe.then) {
        .stats => ctl.reply(stats_line),
        .shot => {
            golden.write_png(host.io, probe.arg(), renderer.last_frame()) catch |err| {
                std.log.err("shot {s}: {s}", .{ probe.arg(), @errorName(err) });
            };
            ctl.reply(stats_line);
        },
        .golden => ctl.reply(if (!self.headless)
            "ok golden skipped: golden frames are checked headless only"
        else
            golden.check(
                host.io,
                probe.arg(),
                renderer.last_frame(),
                frame_out,
                self.golden_setup(view),
                self.write,
                &self.reply_buf,
            )),
    }
}
