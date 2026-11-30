const std = @import("std");
const engine = @import("engine");
const palette = @import("palette");
const sim = @import("sim.zig");
const art = sim.art;
const world = sim.world;
const Game = sim.Game;
const scene = sim.scene;
const input = sim.input;
const control = sim.control;
const R = engine.Renderer;

const Options = struct {
    ctl: []const u8 = "",
    // the window title (test runs use their own, so window rules can keep them out of the way)
    title: []const u8 = "RPG",
    // window size at start (a window manager may change it; test runs on a hidden workspace
    // never get resized)
    width: u32 = 1280,
    height: u32 = 720,
};
const usage = "usage: rpg [--ctl <socket path>] [--title <window title>] [--width <px>] " ++
    "[--height <px>]";

const tick_seconds = 1.0 / @as(f64, Game.ticks_per_second);
const max_catchup_ticks = 5;

var sprite_buf: [R.max_sprites]art.Sprite = undefined;
var light_buf: [R.max_lights]art.Light = undefined;
var block_buf: [world.max_blocks]art.Sprite = undefined;

fn remote_view(game: *const Game, view: [2]f32) control.View {
    return .{ .cam = scene.camera(scene.focus(game), view), .view = view };
}

// a frame of bgra rows as a binary ppm (p6, rgb)
fn write_ppm(io: std.Io, path: []const u8, f: R.Frame_pixels) !void {
    const file = try std.Io.Dir.cwd().createFile(io, path, .{});
    defer file.close(io);
    var buf: [64 * 1024]u8 = undefined;
    var w = file.writer(io, &buf);
    try w.interface.print("P6\n{d} {d}\n255\n", .{ f.w, f.h });
    var i: usize = 0;
    while (i + 4 <= f.bgra.len) : (i += 4) {
        try w.interface.writeAll(&.{ f.bgra[i + 2], f.bgra[i + 1], f.bgra[i] });
    }
    try w.interface.flush();
}

fn crash(err: anyerror) noreturn {
    std.log.err("Crashed: {s}", .{@errorName(err)});
    std.process.exit(1);
}

pub fn main(init: std.process.Init) !void {
    engine.env.init(init.environ_map);
    engine.io.init(init.io);
    const arena = init.arena.allocator();

    const argv = try init.minimal.args.toSlice(arena);
    const opts = engine.args.parse(Options, argv[1..]) catch |err| {
        std.log.err("{s}; {s}", .{ @errorName(err), usage });
        std.process.exit(2);
    };

    var renderer = R.init(.{
        .title = try arena.dupeSentinel(u8, opts.title, 0),
        .window = .{ opts.width, opts.height },
        .sheet = art.sheet,
        .material = art.material,
        .map = world.overworld.map_image(),
    }) catch |err| crash(err);

    var audio: engine.Audio = .{};
    audio.start(&sim.ambience.beds.values);
    defer audio.stop();

    var ctl: ?engine.Ctl = null;
    if (opts.ctl.len > 0) {
        const path = try arena.dupeSentinel(u8, opts.ctl, 0);
        ctl = engine.Ctl.init(path) catch |err| crash(err);
    }
    defer if (ctl) |*c| c.deinit();

    var game = Game.init(&world.overworld);
    const blocks = world.terrain_blocks(&world.overworld, &block_buf);
    var remote: control.Control = .{};
    var reply_buf: [512]u8 = undefined;
    var last = renderer.seconds();
    var pending: f64 = 0;

    while (!renderer.poll() and !remote.quit and !renderer.key_down(.escape)) {
        const view = renderer.view();
        if (ctl) |*c| while (!remote.busy()) {
            const line = c.next() orelse break;
            const v = remote_view(&game, view);
            if (remote.command(line, &game, v, &reply_buf)) |reply| c.reply(reply);
        };

        const now = renderer.seconds();
        pending = @min(pending + now - last, max_catchup_ticks * tick_seconds);
        last = now;
        while (pending >= tick_seconds) : (pending -= tick_seconds) {
            if (!remote.may_tick()) {
                pending = 0;
                break;
            }
            game.step(input.sample(&renderer).unionWith(remote.actions()));
            var it = game.sounds.iterator();
            while (it.next()) |s| {
                const sample = sim.sfx.samples.get(s);
                audio.play(sample, game.gain.get(s), game.pan.get(s), game.pitch.get(s));
            }
            audio.set_beds(&game.beds.values);
            audio.set_room(game.room);
            if (remote.ticked()) if (ctl) |*c| {
                c.reply(control.state(&game, &remote, remote_view(&game, view), &reply_buf));
            };
        }

        // paused (scripted runs) shows the exact state; running blends toward the next tick
        game.draw_t = if (remote.paused) 1 else @floatCast(pending / tick_seconds);
        if (remote.probe_pending) renderer.request_probe();
        const still = scene.camera(scene.focus(&game), view);
        const jolt = scene.shake(&game);
        const cam: [2]f32 = .{ still[0] + jolt[0], still[1] + jolt[1] };
        const wx = game.weather();
        const day = .{ sim.lighting.ambient(game.hour()), sim.lighting.sun(game.hour()) };
        const lit = sim.weather.light(wx, game.tick, day[0], day[1]);
        _ = renderer.render(.{
            .cam = cam,
            .time = game.tick,
            .palette = &palette.rgb,
            .ramps = &art.ramps,
            .glow = art.glow_mask,
            .warm = &art.warm,
            .clear_color = @backingInt(palette.Color.ink),
            .sprites = scene.sprites(&sprite_buf, &game, cam, view, blocks, remote.stress),
            .ambient = lit.sky,
            .sun = if (remote.fx.sun) lit.sun else .{ 0, 0, 0 },
            .sun_shadow = sim.lighting.sun_shadow(game.hour()),
            .lights = scene.lights(&light_buf, &game, cam, view, remote.stress),
            .shadows = remote.fx.shadows,
            .normals = remote.fx.normals,
            .clouds = remote.fx.clouds,
            .wind = remote.fx.wind,
            .impact = remote.fx.impact and game.impact > 0,
            .fog = wx.of(.fog),
            .gust = 1 + wx.of(.windy),
        }) catch |err| crash(err);
        if (renderer.take_probe()) |stats| if (ctl) |*c| {
            if (remote.shot_len > 0) {
                const path = remote.shot_path[0..remote.shot_len];
                remote.shot_len = 0;
                write_ppm(init.io, path, renderer.last_frame()) catch |err| {
                    std.log.err("shot {s}: {s}", .{ path, @errorName(err) });
                };
            }
            c.reply(remote.probed(stats, renderer.gpu_frame_ms()));
        };
    }

    try renderer.deinit();
}

test {
    _ = sim;
}
