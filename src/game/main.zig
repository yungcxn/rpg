//! the game binary: window, loop, input sampling and the control socket

const std = @import("std");
const stress = @import("dev/stress.zig");
const engine = @import("engine");
const sim = @import("sim.zig");
const terrain = @import("world/overworld/terrain.zig");
const View = @import("View.zig");
const overworld = @import("world/overworld.zig");
const beds = @import("audio/ambience/beds.zig");
const lights = @import("view/world/lights.zig");

const Options = struct {
    ctl: []const u8 = "",
    title: []const u8 = "RPG",
    width: u32 = 1280,
    height: u32 = 720,
    record: []const u8 = "",
    headless: bool = false,
    bless: bool = false,
    capture: bool = false,
    paused: bool = false,
    quiet_window: bool = false,
};
const usage = "usage: rpg [--ctl <socket path>] [--title <window title>] [--width <px>] " ++
    "[--height <px>] [--record <scenario path>] [--headless] [--bless] [--capture] [--paused] " ++
    "[--quiet-window]";
const golden_dirs: engine.golden.Dirs = .{
    .images = "tests/golden/img",
    .frames = "tests/golden/frames",
};
const idle_ms = 1;

var sprite_buf: [engine.layout.max_sprites]engine.layout.Sprite = undefined;
var light_buf: [engine.layout.max_lights]engine.layout.Light = undefined;
var stress_buf: [engine.layout.max_sprites]engine.layout.Sprite = undefined;
var block_buf: [terrain.max_blocks]engine.layout.Sprite = undefined;

// what F1 and the ctl `dump` keep in ram (kb/design/dev.txt state dump): one slot
const Live = struct { game: *sim.Game, look: *View, remote: *sim.Control };
var dump_buf: [engine.dump.size(Live)]u8 = undefined;

fn remote_view(game: *const sim.Game, look: View, view: [2]f32) sim.Control.View {
    return .{ .cam = overworld.camera(sim.scene.focus(game, look), view), .view = view };
}

// the one ram slot of F1, F2 and ctl dump and restore; the replies say size and time
const Slot = struct {
    live: Live,
    platform: *const engine.Platform,
    len: usize = 0,

    fn keep(slot: *Slot, reply: []u8) []const u8 {
        const started = slot.platform.seconds();
        var w: std.Io.Writer = .fixed(&dump_buf);
        engine.dump.write(&w, slot.live) catch unreachable;
        slot.len = w.buffered().len;
        const us = (slot.platform.seconds() - started) * 1e6;
        const line = "ok dump bytes={d} us={d:.0}";
        return std.fmt.bufPrint(reply, line, .{ slot.len, us }) catch reply;
    }

    fn put_back(slot: *const Slot, reply: []u8) []const u8 {
        if (slot.len == 0) return "err restore: no dump yet";
        const started = slot.platform.seconds();
        const report = engine.dump.read(dump_buf[0..slot.len], slot.live) catch |err| {
            return std.fmt.bufPrint(reply, "err restore: {s}", .{@errorName(err)}) catch reply;
        };
        const us = (slot.platform.seconds() - started) * 1e6;
        return std.fmt.bufPrint(reply, "ok restore us={d:.0} added={d} gone={d} retyped={d}", .{
            us, report.added, report.gone, report.retyped,
        }) catch reply;
    }
};

fn crash(err: anyerror) noreturn {
    std.log.err("Crashed: {s}", .{@errorName(err)});
    std.process.exit(1);
}

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();

    const argv = try init.minimal.args.toSlice(arena);
    const opts = engine.args.parse(Options, argv[1..]) catch |err| {
        std.log.err("{s}; {s}", .{ @errorName(err), usage });
        std.process.exit(2);
    };

    const map = sim.overworld.baked.map_image();
    var platform = engine.Platform.init(.{
        .title = try arena.dupeSentinel(u8, opts.title, 0),
        .io = init.io,
        .size = .{ opts.width, opts.height },
        .headless = opts.headless,
        .offscreen = init.environ_map.get("RPG_OFFSCREEN") != null,
        .quiet = opts.quiet_window,
    }) catch |err| crash(err);
    defer platform.deinit();
    const atlases: engine.frame.Atlases = .init(.{
        .sheet = sim.art_sheet.colors,
        .material = sim.art_sheet.material,
        .map = map,
        .menu = sim.art_sheet.menu,
    });
    var renderer = engine.Renderer.init(.{
        .atlases = atlases,
        .tints = sim.art_sheet.tints,
    }, &platform) catch |err| crash(err);
    const assets = engine.capture.assets(&atlases);
    const write: engine.golden.Write =
        if (opts.bless) .bless else if (opts.capture) .capture else .check;

    var audio: engine.Audio = .{};
    audio.start(&beds.beds.values, sim.sfx.volume);
    defer audio.stop();

    var ctl: ?engine.Ctl = null;
    if (opts.ctl.len > 0) {
        const path = try arena.dupeSentinel(u8, opts.ctl, 0);
        ctl = engine.Ctl.init(path) catch |err| crash(err);
    }
    defer if (ctl) |*c| c.deinit();

    var game = sim.Game.init();
    var look: View = .{};
    var recording: ?sim.Recorder.ToFile = null;
    if (opts.record.len > 0) {
        const file = std.Io.Dir.cwd().createFile(init.io, opts.record, .{}) catch |err| crash(err);
        recording = .{ .io = init.io, .file = file };
        recording.?.start();
    }
    defer if (recording) |*r| r.finish(&game);
    const blocks = terrain.terrain_blocks(&sim.overworld.baked, &block_buf);
    var remote: sim.Control = .{ .paused = opts.paused };
    var pad_reader: sim.pad.Reader = .{};
    var reply_buf: [1024]u8 = undefined;
    var last = platform.seconds();
    var pending: f64 = 0;
    var debug_key_was = false;
    var dump_keys_was: [2]bool = .{ false, false };
    var slot: Slot = .{
        .live = .{ .game = &game, .look = &look, .remote = &remote },
        .platform = &platform,
    };
    var frame_clock: sim.debug.Clock = .{};
    var frame_last: ?f64 = null;

    while (!platform.poll() and !remote.quit and !game.windows.quit) {
        const view = renderer.view();
        const golden: engine.golden.Setup = .{
            .view = view,
            .assets = assets,
            .dirs = golden_dirs,
        };
        const debug_key = platform.key_down(sim.controls.debug_key);
        if (debug_key and !debug_key_was) {
            remote.debug.press(platform.key_down(.left_shift) or platform.key_down(.right_shift));
        }
        debug_key_was = debug_key;
        const dump_keys = [2]bool{
            platform.key_down(sim.controls.dump_key),
            platform.key_down(sim.controls.restore_key),
        };
        if (dump_keys[0] and !dump_keys_was[0]) std.log.info("{s}", .{slot.keep(&reply_buf)});
        if (dump_keys[1] and !dump_keys_was[1]) std.log.info("{s}", .{slot.put_back(&reply_buf)});
        dump_keys_was = dump_keys;
        if (ctl) |*c| while (!remote.busy()) {
            const line = c.next() orelse break;
            if (std.mem.eql(u8, line, "replay")) {
                c.reply(if (opts.headless)
                    engine.golden.replay(init.io, &renderer, golden, &reply_buf)
                else
                    "ok replay skipped: golden frames are checked headless only");
                continue;
            }
            if (std.mem.eql(u8, line, "dump")) {
                c.reply(slot.keep(&reply_buf));
                continue;
            }
            if (std.mem.eql(u8, line, "restore")) {
                c.reply(slot.put_back(&reply_buf));
                continue;
            }
            const v = remote_view(&game, look, view);
            if (recording) |*r| r.command(line);
            if (remote.command(line, &game, v, &reply_buf)) |reply| c.reply(reply);
        };

        const now = platform.seconds();
        const measuring = remote.perf_left > 0;
        sim.laps.set_on(remote.debug.on or remote.perf_on);
        sim.laps.laps.begin();
        const due = if (measuring and platform.windowless())
            1
        else
            remote.due_ticks(&pending, now - last, platform.windowless());
        last = now;
        for (0..due) |_| {
            if (!measuring and !remote.may_tick()) {
                pending = 0;
                break;
            }
            const keys = sim.controls.sample(&platform);
            const ctx = game.pad_context();
            const pads = pad_reader.sample(remote.pad orelse platform.pad(), ctx, keys);
            look.pad_glyphs = pad_reader.device == .pad;
            const actions = keys.unionWith(pads).unionWith(remote.actions());
            if (recording) |*r| r.tick(actions);
            game.step(actions);
            game.hear(&audio);
            sim.laps.lap(.ambience);
            if (remote.ticked()) if (ctl) |*c| {
                const v = remote_view(&game, look, view);
                c.reply(sim.Control.state_line(&game, &remote, v, &reply_buf));
            };
        }

        look.draw_t = if (remote.paused) 1 else @floatCast(pending / sim.Control.tick_seconds);
        look.world_t = if (game.worn.rewind.holding()) 0 else look.draw_t;
        if (frame_last) |l| frame_clock.follow(@floatCast((now - l) * 1000));
        frame_last = now;
        const frame_ms = frame_clock.frame_ms orelse 0;
        const shows_rate = !remote.paused and !platform.windowless() and frame_ms > 0;
        look.fps = if (shows_rate) 1000 / frame_ms else null;
        if (opts.headless and remote.probe == null and !measuring) {
            if (due == 0) init.io.sleep(.fromMilliseconds(idle_ms), .awake) catch {};
            continue;
        }
        if (remote.probe != null) renderer.request_probe();
        const cam = sim.scene.frame_cam(&game, look, view);
        const load = stress.sprites(&stress_buf, remote.stress.sprites, cam, view);
        var sprites = sim.scene.sprites(&sprite_buf, &game, look, cam, view, blocks, load);
        if (remote.debug.on) {
            sim.laps.lap(.scene);
            const paused: sim.debug.Clock = .{ .frame_ms = null };
            const clock = if (remote.paused) paused else frame_clock;
            const over = sprite_buf[sprites.len..];
            const n = sim.debug.overlay(over, &game, look, cam, view, remote.debug.layer, clock);
            sprites = sprite_buf[0 .. sprites.len + n];
            sim.laps.lap(.overlay);
        }
        const own = lights.lights(&light_buf, &game, look, cam, view);
        const more = stress.lights(light_buf[own.len..], remote.stress.lights, cam, view);
        const frame = sim.scene.frame(
            &game,
            cam,
            sprites,
            light_buf[0 .. own.len + more],
            remote.fx,
        );
        sim.laps.lap(.scene);
        renderer.render(frame) catch |err| crash(err);
        sim.laps.lap(.submit);
        sim.laps.end_frame(renderer.gpu_frame_ms());
        if (measuring) {
            remote.perf_left -= 1;
            if (remote.perf_left == 0) if (ctl) |*c| c.reply(sim.laps.line(&reply_buf));
        }
        if (renderer.take_probe()) |stats| if (ctl) |*c| {
            const probe = remote.probe orelse sim.Control.Probe{};
            const stats_line = remote.probed(stats, renderer.gpu_frame_ms());
            switch (probe.then) {
                .stats => c.reply(stats_line),
                .shot => {
                    const pixels = renderer.last_frame();
                    engine.golden.write_png(init.io, probe.arg(), pixels) catch |err| {
                        std.log.err("shot {s}: {s}", .{ probe.arg(), @errorName(err) });
                    };
                    c.reply(stats_line);
                },
                .golden => {
                    if (!opts.headless) {
                        c.reply("ok golden skipped: golden frames are checked headless only");
                        continue;
                    }
                    c.reply(engine.golden.check(
                        init.io,
                        probe.arg(),
                        renderer.last_frame(),
                        frame,
                        golden,
                        write,
                        &reply_buf,
                    ));
                },
            }
        };
    }

    try renderer.deinit();
}

test {
    _ = sim;
    _ = engine.golden;
}

test "every src/game file's tests are compiled" {
    try engine.test_reach.check(@import("builtin").test_functions, "src/game", &.{});
}
