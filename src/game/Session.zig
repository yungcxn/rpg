//! the running game a frame at a time: what the exe's loop calls (through the library in dev)

const std = @import("std");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineHost = @import("engine:Host.zig");
const engine_dev_capture = @import("engine:dev/capture.zig");
const engine_dev_golden = @import("engine:dev/golden.zig");
const engine_dump = @import("engine:dump.zig");
const engine_frame = @import("engine:frame.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const build_options = @import("build_options");
const sim = @import("sim.zig");
const View = @import("View.zig");
const Options = @import("Options.zig");
const dev_stress = @import("dev/stress.zig");
const overworld_terrain = @import("overworld/terrain.zig");
const view_world_lights = @import("view/world/lights.zig");
const world_ambience_tables = @import("world/ambience/tables.zig");

const Session = @This();

const golden_dirs: engine_dev_golden.Dirs = .{
    .images = "tests/golden/img",
    .frames = "tests/golden/frames",
};
const idle_ms = 1;

var sprite_buf: [engine_shaders_layout.max_sprites]engine_shaders_layout.Sprite = undefined;
var light_buf: [engine_shaders_layout.max_lights]engine_shaders_layout.Light = undefined;
var stress_buf: [engine_shaders_layout.max_sprites]engine_shaders_layout.Sprite = undefined;
var block_buf: [overworld_terrain.max_blocks]engine_shaders_layout.Sprite = undefined;
// the mix thread's mixer, copied out between two blocks to dump it, and back in to load
var mixer_copy: EngineAudioMixer = .{};

/// what F1, ctl dump and a reload keep (kb/design/code.txt state dump)
const Live =
    struct { game: *sim.Game, look: *View, remote: *sim.DevControl, mixer: *EngineAudioMixer };

game: sim.Game,
look: View = .{},
remote: sim.DevControl,
pad_reader: sim.input_pad.Reader = .{},
recording: ?sim.DevRecorder.ToFile = null,
blocks: []const engine_shaders_layout.Sprite,
assets: engine_dev_capture.Assets,
headless: bool,
write: engine_dev_golden.Write,
last: f64,
pending: f64 = 0,
debug_key_was: bool = false,
dump_keys_was: [2]bool = .{ false, false },
frame_clock: sim.dev_debug.Clock = .{},
frame_last: ?f64 = null,
reply_buf: [1024]u8 = undefined,

pub const Error = error{ BadGive, RecordFailed };

/// the renderer's atlases and tints from the game's art
pub fn renderer_config() engine_frame.Config {
    return .{ .atlases = atlases(), .tints = sim.art_base_sheet.tints };
}

fn atlases() engine_frame.Atlases {
    return .init(.{
        .sheet = sim.art_base_sheet.colors,
        .material = sim.art_base_sheet.material,
        .map = sim.overworld.baked.map_image(),
        .menu = sim.art_base_sheet.menu,
    });
}

pub const mixer_tables = world_ambience_tables.played;

/// a game started as the options say, in place (the recorder's writer points into it)
pub fn init(self: *Session, host: *EngineHost, options: *const Options) Error!void {
    const dev_start = build_options.dev and !options.bare;
    const fresh_atlases = atlases();
    self.* = .{
        .game = if (dev_start) sim.Game.init() else sim.Game.init_plain(),
        .remote = .{ .paused = options.paused },
        .blocks = overworld_terrain.terrain_blocks(&sim.overworld.baked, &block_buf),
        .assets = engine_dev_capture.assets(&fresh_atlases),
        .headless = options.headless,
        .write = write: {
            if (options.bless) break :write .bless;
            if (options.capture) break :write .capture;
            break :write .check;
        },
        .last = host.platform.seconds(),
    };
    if (build_options.dev) sim.dev_give.give(&self.game, options.give) catch |err| {
        std.log.err("--give {s}: {s} (items: {s}; cards: {s})", .{
            options.give, @errorName(err), sim.dev_give.item_names, sim.dev_give.card_names,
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
    if (self.recording) |*r| r.finish(&self.game.player, self.game.tick);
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

pub fn dump_size() usize {
    return engine_dump.size(Live);
}

/// the whole running state into `bytes` (exe memory), the mixer copied out between two blocks
pub fn keep(self: *Session, host: *EngineHost, bytes: *EngineHost.Bytes) error{OutOfMemory}!void {
    host.audio.snapshot(&mixer_copy);
    var writer: std.Io.Writer = .fixed(try bytes.fit(host.gpa, dump_size()));
    engine_dump.write(&writer, self.live()) catch unreachable;
    bytes.len = writer.buffered().len;
}

/// `bytes` back into the running state; the mixer goes on from it at the next block
pub fn put_back(
    self: *Session,
    host: *EngineHost,
    bytes: *const EngineHost.Bytes,
) engine_dump.Error!engine_dump.Report {
    const report = try engine_dump.read(bytes.buf[0..bytes.len], self.live());
    mixer_copy.tables = mixer_tables;
    host.audio.adopt(&mixer_copy);
    return report;
}

fn slot_keep(self: *Session, host: *EngineHost) []const u8 {
    const started = host.platform.seconds();
    self.keep(host, &host.slot) catch return "err dump: out of memory";
    const us = (host.platform.seconds() - started) * 1e6;
    const line = "ok dump bytes={d} us={d:.0}";
    return std.fmt.bufPrint(&self.reply_buf, line, .{ host.slot.len, us }) catch &self.reply_buf;
}

fn slot_put_back(self: *Session, host: *EngineHost) []const u8 {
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

fn remote_view(self: *const Session, view: [2]f32) sim.DevControl.View {
    return .{
        .cam = sim.overworld.camera(sim.view_camera.focus(&self.game.player, self.look), view),
        .size = view,
    };
}

/// one frame: keys, ctl lines, the ticks due, the scene and its render, probes
pub fn frame(self: *Session, host: *EngineHost) error{RenderFailed}!void {
    const platform = host.platform;
    const renderer = host.renderer;
    const view = renderer.view();
    const golden: engine_dev_golden.Setup = .{
        .view = view,
        .assets = self.assets,
        .dirs = golden_dirs,
    };
    self.dev_keys(host);
    if (host.ctl) |ctl| while (!self.remote.busy()) {
        const line = ctl.next() orelse break;
        if (std.mem.eql(u8, line, "replay")) {
            ctl.reply(if (self.headless)
                engine_dev_golden.replay(host.io, renderer, golden, &self.reply_buf)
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
    const measuring = self.remote.perf_left > 0;
    sim.systems_laps.set_on(self.remote.debug.on or self.remote.perf_on);
    sim.systems_laps.laps.begin();
    const due = if (measuring and platform.windowless())
        1
    else
        self.remote.due_ticks(&self.pending, now - self.last, platform.windowless());
    self.last = now;
    for (0..due) |_| {
        if (!measuring and !self.remote.may_tick()) {
            self.pending = 0;
            break;
        }
        const keys = sim.input_controls.sample(platform);
        const context = self.game.pad_context();
        const pads = self.pad_reader.sample(self.remote.pad orelse platform.pad(), context, keys);
        self.look.pad_glyphs = self.pad_reader.device == .pad;
        const actions = keys.unionWith(pads).unionWith(self.remote.actions());
        if (self.recording) |*recording| recording.tick(actions);
        self.game.step(actions);
        self.game.hear(host.audio);
        sim.systems_laps.lap(.ambience);
        if (self.remote.ticked()) if (host.ctl) |ctl| {
            const control_view = self.remote_view(view);
            ctl.reply(sim.DevControl.state_line(
                &self.game,
                &self.remote,
                control_view,
                &self.reply_buf,
            ));
        };
    }

    self.look.draw_t = if (self.remote.paused)
        1
    else
        @floatCast(self.pending / sim.DevControl.tick_seconds);
    self.look.world_t = if (self.game.worn.rewind.holding()) 0 else self.look.draw_t;
    if (self.frame_last) |previous| self.frame_clock.follow(@floatCast((now - previous) * 1000));
    self.frame_last = now;
    const frame_ms = self.frame_clock.frame_ms orelse 0;
    const shows_rate = !self.remote.paused and !platform.windowless() and frame_ms > 0;
    self.look.fps = if (shows_rate) 1000 / frame_ms else null;
    if (self.headless and self.remote.probe == null and !measuring) {
        if (due == 0) host.io.sleep(.fromMilliseconds(idle_ms), .awake) catch {};
        return;
    }
    try self.draw(host, view, golden, measuring);
}

fn dev_keys(self: *Session, host: *EngineHost) void {
    if (!build_options.dev) return;
    const platform = host.platform;
    const debug_key = platform.key_down(sim.input_controls.debug_key);
    if (debug_key and !self.debug_key_was) {
        self.remote.debug.press(platform.key_down(.left_shift) or platform.key_down(.right_shift));
    }
    self.debug_key_was = debug_key;
    const dump_keys = [2]bool{
        platform.key_down(sim.input_controls.dump_key),
        platform.key_down(sim.input_controls.restore_key),
    };
    if (dump_keys[0] and !self.dump_keys_was[0]) std.log.info("{s}", .{self.slot_keep(host)});
    if (dump_keys[1] and !self.dump_keys_was[1]) std.log.info("{s}", .{self.slot_put_back(host)});
    self.dump_keys_was = dump_keys;
}

fn draw(
    self: *Session,
    host: *EngineHost,
    view: [2]f32,
    golden: engine_dev_golden.Setup,
    measuring: bool,
) error{RenderFailed}!void {
    const renderer = host.renderer;
    if (self.remote.probe != null) renderer.request_probe();
    const cam = sim.view_scene.frame_cam(&self.game.player, &self.game.juice, self.look, view);
    const load = dev_stress.sprites(&stress_buf, self.remote.stress_load.sprites, cam, view);
    var sprites = sim.view_scene.sprites(
        &sprite_buf,
        &self.game,
        self.look,
        cam,
        view,
        self.blocks,
        load,
    );
    if (self.remote.debug.on) {
        sim.systems_laps.lap(.scene);
        const paused: sim.dev_debug.Clock = .{ .frame_ms = null };
        const clock = if (self.remote.paused) paused else self.frame_clock;
        const over = sprite_buf[sprites.len..];
        const layer = self.remote.debug.layer;
        const overlay_len = sim.dev_debug.overlay(
            over,
            &self.game,
            self.look,
            cam,
            view,
            layer,
            clock,
        );
        sprites = sprite_buf[0 .. sprites.len + overlay_len];
        sim.systems_laps.lap(.overlay);
    }
    const own = view_world_lights.lights(&light_buf, &self.game, self.look, cam, view);
    const more = dev_stress.lights(light_buf[own.len..], self.remote.stress_load.lights, cam, view);
    const lit = light_buf[0 .. own.len + more];
    const frame_out = sim.view_scene.frame(&self.game, cam, sprites, lit, self.remote.fx);
    sim.systems_laps.lap(.scene);
    renderer.render(frame_out) catch |err| {
        std.log.err("render: {s}", .{@errorName(err)});
        return error.RenderFailed;
    };
    sim.systems_laps.lap(.submit);
    sim.systems_laps.end_frame(renderer.gpu_frame_ms(), host.audio.take_mixed_ns());
    const ctl = host.ctl orelse return;
    if (measuring) {
        self.remote.perf_left -= 1;
        if (self.remote.perf_left == 0) ctl.reply(sim.systems_laps.line(&self.reply_buf));
    }
    const stats = renderer.take_probe() orelse return;
    const probe = self.remote.probe orelse sim.DevControl.Probe{};
    const stats_line = self.remote.probed(stats, renderer.gpu_frame_ms());
    switch (probe.then) {
        .stats => ctl.reply(stats_line),
        .shot => {
            engine_dev_golden.write_png(host.io, probe.arg(), renderer.last_frame()) catch |err| {
                std.log.err("shot {s}: {s}", .{ probe.arg(), @errorName(err) });
            };
            ctl.reply(stats_line);
        },
        .golden => ctl.reply(if (!self.headless)
            "ok golden skipped: golden frames are checked headless only"
        else
            engine_dev_golden.check(
                host.io,
                probe.arg(),
                renderer.last_frame(),
                frame_out,
                golden,
                self.write,
                &self.reply_buf,
            )),
    }
}
