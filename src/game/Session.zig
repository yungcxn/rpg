//! the running game a frame at a time: what the exe's loop calls (through the library in dev)

const std = @import("std");
const engine = @import("engine");
const build_options = @import("build_options");
const sim = @import("sim.zig");
const View = @import("View.zig");
const Options = @import("Options.zig");
const stress = @import("dev/stress.zig");
const terrain = @import("world/overworld/terrain.zig");
const lights = @import("view/world/lights.zig");
const tables = @import("audio/tables.zig");

const Session = @This();

const golden_dirs: engine.golden.Dirs = .{
    .images = "tests/golden/img",
    .frames = "tests/golden/frames",
};
const idle_ms = 1;

var sprite_buf: [engine.layout.max_sprites]engine.layout.Sprite = undefined;
var light_buf: [engine.layout.max_lights]engine.layout.Light = undefined;
var stress_buf: [engine.layout.max_sprites]engine.layout.Sprite = undefined;
var block_buf: [terrain.max_blocks]engine.layout.Sprite = undefined;
// the mix thread's mixer, copied out between two blocks to dump it, and back in to load
var mixer_copy: engine.Mixer = .{};

/// what F1, ctl dump and a reload keep (kb/design/dev.txt state dump)
const Live = struct { game: *sim.Game, look: *View, remote: *sim.Control, mixer: *engine.Mixer };

game: sim.Game,
look: View = .{},
remote: sim.Control,
pad_reader: sim.pad.Reader = .{},
recording: ?sim.Recorder.ToFile = null,
blocks: []const engine.layout.Sprite,
assets: engine.capture.Assets,
headless: bool,
write: engine.golden.Write,
last: f64,
pending: f64 = 0,
debug_key_was: bool = false,
dump_keys_was: [2]bool = .{ false, false },
frame_clock: sim.debug.Clock = .{},
frame_last: ?f64 = null,
reply_buf: [1024]u8 = undefined,

pub const Error = error{ BadGive, RecordFailed };

/// the renderer's atlases and tints from the game's art
pub fn renderer_config() engine.frame.Config {
    return .{ .atlases = atlases(), .tints = sim.art_sheet.tints };
}

fn atlases() engine.frame.Atlases {
    return .init(.{
        .sheet = sim.art_sheet.colors,
        .material = sim.art_sheet.material,
        .map = sim.overworld.baked.map_image(),
        .menu = sim.art_sheet.menu,
    });
}

pub const mixer_tables = tables.played;

/// a game started as the options say, in place (the recorder's writer points into it)
pub fn init(s: *Session, host: *engine.Host, opts: *const Options) Error!void {
    const dev_start = build_options.dev and !opts.bare;
    const fresh_atlases = atlases();
    s.* = .{
        .game = if (dev_start) sim.Game.init() else sim.Game.init_plain(),
        .remote = .{ .paused = opts.paused },
        .blocks = terrain.terrain_blocks(&sim.overworld.baked, &block_buf),
        .assets = engine.capture.assets(&fresh_atlases),
        .headless = opts.headless,
        .write = write: {
            if (opts.bless) break :write .bless;
            if (opts.capture) break :write .capture;
            break :write .check;
        },
        .last = host.platform.seconds(),
    };
    if (build_options.dev) sim.give.give(&s.game, opts.give) catch |err| {
        std.log.err("--give {s}: {s} (items: {s}; cards: {s})", .{
            opts.give, @errorName(err), sim.give.item_names, sim.give.card_names,
        });
        return error.BadGive;
    };
    if (build_options.dev and opts.record.len > 0) {
        const file = std.Io.Dir.cwd().createFile(host.io, opts.record, .{}) catch |err| {
            std.log.err("--record {s}: {s}", .{ opts.record, @errorName(err) });
            return error.RecordFailed;
        };
        s.recording = .{ .io = host.io, .file = file };
        s.recording.?.start();
    }
}

/// the recording closed with the game's end state
pub fn finish(s: *Session) void {
    if (s.recording) |*r| r.finish(&s.game);
    s.recording = null;
}

pub fn quit(s: *const Session) bool {
    return s.remote.quit or s.game.windows.quit;
}

fn live(s: *Session) Live {
    return .{ .game = &s.game, .look = &s.look, .remote = &s.remote, .mixer = &mixer_copy };
}

pub fn dump_size() usize {
    return engine.dump.size(Live);
}

/// the whole running state into `bytes` (exe memory), the mixer copied out between two blocks
pub fn keep(s: *Session, host: *engine.Host, bytes: *engine.Host.Bytes) error{OutOfMemory}!void {
    host.audio.snapshot(&mixer_copy);
    var w: std.Io.Writer = .fixed(try bytes.fit(host.gpa, dump_size()));
    engine.dump.write(&w, s.live()) catch unreachable;
    bytes.len = w.buffered().len;
}

/// `bytes` back into the running state; the mixer goes on from it at the next block
pub fn put_back(
    s: *Session,
    host: *engine.Host,
    bytes: *const engine.Host.Bytes,
) engine.dump.Error!engine.dump.Report {
    const report = try engine.dump.read(bytes.buf[0..bytes.len], s.live());
    mixer_copy.tables = mixer_tables;
    host.audio.adopt(&mixer_copy);
    return report;
}

fn slot_keep(s: *Session, host: *engine.Host) []const u8 {
    const started = host.platform.seconds();
    s.keep(host, &host.slot) catch return "err dump: out of memory";
    const us = (host.platform.seconds() - started) * 1e6;
    const line = "ok dump bytes={d} us={d:.0}";
    return std.fmt.bufPrint(&s.reply_buf, line, .{ host.slot.len, us }) catch &s.reply_buf;
}

fn slot_put_back(s: *Session, host: *engine.Host) []const u8 {
    if (host.slot.len == 0) return "err restore: no dump yet";
    const started = host.platform.seconds();
    const report = s.put_back(host, &host.slot) catch |err| {
        return std.fmt.bufPrint(&s.reply_buf, "err restore: {s}", .{@errorName(err)}) catch
            &s.reply_buf;
    };
    const us = (host.platform.seconds() - started) * 1e6;
    const line = "ok restore us={d:.0} added={d} gone={d} retyped={d}";
    return std.fmt.bufPrint(&s.reply_buf, line, .{
        us, report.added, report.gone, report.retyped,
    }) catch &s.reply_buf;
}

fn remote_view(s: *const Session, view: [2]f32) sim.Control.View {
    return .{ .cam = sim.overworld.camera(sim.scene.focus(&s.game, s.look), view), .size = view };
}

/// one frame: keys, ctl lines, the ticks due, the scene and its render, probes
pub fn frame(s: *Session, host: *engine.Host) error{RenderFailed}!void {
    const platform = host.platform;
    const renderer = host.renderer;
    const view = renderer.view();
    const golden: engine.golden.Setup = .{ .view = view, .assets = s.assets, .dirs = golden_dirs };
    s.dev_keys(host);
    if (host.ctl) |c| while (!s.remote.busy()) {
        const line = c.next() orelse break;
        if (std.mem.eql(u8, line, "replay")) {
            c.reply(if (s.headless)
                engine.golden.replay(host.io, renderer, golden, &s.reply_buf)
            else
                "ok replay skipped: golden frames are checked headless only");
            continue;
        }
        if (std.mem.eql(u8, line, "dump")) {
            c.reply(s.slot_keep(host));
            continue;
        }
        if (std.mem.eql(u8, line, "restore")) {
            c.reply(s.slot_put_back(host));
            continue;
        }
        if (std.mem.eql(u8, line, "reload")) {
            host.reload_asked = true;
            return;
        }
        const v = s.remote_view(view);
        if (s.recording) |*r| r.command(line);
        if (s.remote.command(line, &s.game, v, &s.reply_buf)) |reply| c.reply(reply);
    };

    const now = platform.seconds();
    const measuring = s.remote.perf_left > 0;
    sim.laps.set_on(s.remote.debug.on or s.remote.perf_on);
    sim.laps.laps.begin();
    const due = if (measuring and platform.windowless())
        1
    else
        s.remote.due_ticks(&s.pending, now - s.last, platform.windowless());
    s.last = now;
    for (0..due) |_| {
        if (!measuring and !s.remote.may_tick()) {
            s.pending = 0;
            break;
        }
        const keys = sim.controls.sample(platform);
        const ctx = s.game.pad_context();
        const pads = s.pad_reader.sample(s.remote.pad orelse platform.pad(), ctx, keys);
        s.look.pad_glyphs = s.pad_reader.device == .pad;
        const actions = keys.unionWith(pads).unionWith(s.remote.actions());
        if (s.recording) |*r| r.tick(actions);
        s.game.step(actions);
        s.game.hear(host.audio);
        sim.laps.lap(.ambience);
        if (s.remote.ticked()) if (host.ctl) |c| {
            const v = s.remote_view(view);
            c.reply(sim.Control.state_line(&s.game, &s.remote, v, &s.reply_buf));
        };
    }

    s.look.draw_t = if (s.remote.paused) 1 else @floatCast(s.pending / sim.Control.tick_seconds);
    s.look.world_t = if (s.game.worn.rewind.holding()) 0 else s.look.draw_t;
    if (s.frame_last) |l| s.frame_clock.follow(@floatCast((now - l) * 1000));
    s.frame_last = now;
    const frame_ms = s.frame_clock.frame_ms orelse 0;
    const shows_rate = !s.remote.paused and !platform.windowless() and frame_ms > 0;
    s.look.fps = if (shows_rate) 1000 / frame_ms else null;
    if (s.headless and s.remote.probe == null and !measuring) {
        if (due == 0) host.io.sleep(.fromMilliseconds(idle_ms), .awake) catch {};
        return;
    }
    try s.draw(host, view, golden, measuring);
}

fn dev_keys(s: *Session, host: *engine.Host) void {
    if (!build_options.dev) return;
    const platform = host.platform;
    const debug_key = platform.key_down(sim.controls.debug_key);
    if (debug_key and !s.debug_key_was) {
        s.remote.debug.press(platform.key_down(.left_shift) or platform.key_down(.right_shift));
    }
    s.debug_key_was = debug_key;
    const dump_keys = [2]bool{
        platform.key_down(sim.controls.dump_key),
        platform.key_down(sim.controls.restore_key),
    };
    if (dump_keys[0] and !s.dump_keys_was[0]) std.log.info("{s}", .{s.slot_keep(host)});
    if (dump_keys[1] and !s.dump_keys_was[1]) std.log.info("{s}", .{s.slot_put_back(host)});
    s.dump_keys_was = dump_keys;
}

fn draw(
    s: *Session,
    host: *engine.Host,
    view: [2]f32,
    golden: engine.golden.Setup,
    measuring: bool,
) error{RenderFailed}!void {
    const renderer = host.renderer;
    if (s.remote.probe != null) renderer.request_probe();
    const cam = sim.scene.frame_cam(&s.game, s.look, view);
    const load = stress.sprites(&stress_buf, s.remote.stress.sprites, cam, view);
    var sprites = sim.scene.sprites(&sprite_buf, &s.game, s.look, cam, view, s.blocks, load);
    if (s.remote.debug.on) {
        sim.laps.lap(.scene);
        const paused: sim.debug.Clock = .{ .frame_ms = null };
        const clock = if (s.remote.paused) paused else s.frame_clock;
        const over = sprite_buf[sprites.len..];
        const layer = s.remote.debug.layer;
        const n = sim.debug.overlay(over, &s.game, s.look, cam, view, layer, clock);
        sprites = sprite_buf[0 .. sprites.len + n];
        sim.laps.lap(.overlay);
    }
    const own = lights.lights(&light_buf, &s.game, s.look, cam, view);
    const more = stress.lights(light_buf[own.len..], s.remote.stress.lights, cam, view);
    const lit = light_buf[0 .. own.len + more];
    const frame_out = sim.scene.frame(&s.game, cam, sprites, lit, s.remote.fx);
    sim.laps.lap(.scene);
    renderer.render(frame_out) catch |err| {
        std.log.err("render: {s}", .{@errorName(err)});
        return error.RenderFailed;
    };
    sim.laps.lap(.submit);
    sim.laps.end_frame(renderer.gpu_frame_ms(), host.audio.take_mixed_ns());
    const ctl = host.ctl orelse return;
    if (measuring) {
        s.remote.perf_left -= 1;
        if (s.remote.perf_left == 0) ctl.reply(sim.laps.line(&s.reply_buf));
    }
    const stats = renderer.take_probe() orelse return;
    const probe = s.remote.probe orelse sim.Control.Probe{};
    const stats_line = s.remote.probed(stats, renderer.gpu_frame_ms());
    switch (probe.then) {
        .stats => ctl.reply(stats_line),
        .shot => {
            engine.golden.write_png(host.io, probe.arg(), renderer.last_frame()) catch |err| {
                std.log.err("shot {s}: {s}", .{ probe.arg(), @errorName(err) });
            };
            ctl.reply(stats_line);
        },
        .golden => ctl.reply(if (!s.headless)
            "ok golden skipped: golden frames are checked headless only"
        else
            engine.golden.check(
                host.io,
                probe.arg(),
                renderer.last_frame(),
                frame_out,
                golden,
                s.write,
                &s.reply_buf,
            )),
    }
}
