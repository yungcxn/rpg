//! ctl commands that set the world: tp, clock, weather, cloud, stress, fx

const std = @import("std");
const Game = @import("../../Game.zig");
const weather = @import("../../world/weather.zig");
const Clouds = @import("../../world/Clouds.zig");

const Control = @import("../Control.zig");
const scene = @import("../../view/scene.zig");
const overworld = @import("../../world/overworld.zig");

pub fn cmd_tp(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    const x = std.fmt.parseInt(i32, it.next() orelse "", 10) catch return "err bad x";
    const y = std.fmt.parseInt(i32, it.next() orelse "", 10) catch return "err bad y";
    game.teleport(x, y);
    return "ok";
}

pub fn cmd_clock(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    const h = std.fmt.parseFloat(f32, it.next() orelse "") catch return "err bad hour";
    game.set_hour(h);
    return "ok";
}

pub fn cmd_weather(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    const name = it.next() orelse "";
    if (Control.eql(name, "auto")) {
        game.weather_forced = null;
        return "ok";
    }
    const kind = std.meta.stringToEnum(weather.Kind, name) orelse
        return "err weather clear rain storm fog windy auto";
    const s = std.fmt.parseFloat(f32, it.next() orelse "1") catch
        return "err bad strength";
    game.weather_forced = .{ .kind = kind, .strength = std.math.clamp(s, 0, 1) };
    return "ok";
}

pub fn cmd_cloud(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = v;
    _ = buf;
    const kind = std.meta.stringToEnum(Clouds.Kind, it.next() orelse "") orelse
        return "err bad cloud kind";
    const tx = std.fmt.parseInt(i32, it.next() orelse "", 10) catch return "err bad tx";
    const ty = std.fmt.parseInt(i32, it.next() orelse "", 10) catch return "err bad ty";
    const amount = std.fmt.parseInt(u4, it.next() orelse "15", 10) catch
        return "err bad amount";
    const mid = [2]f32{ @floatFromInt(tx * 16 + 8), @floatFromInt(ty * 16 + 8) };
    game.clouds.add(&overworld.baked.cover, kind, mid, amount);
    return "ok";
}

pub fn cmd_stress(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    _ = game;
    _ = v;
    _ = buf;
    const sprites = std.fmt.parseInt(u32, it.next() orelse "", 10) catch
        return "err bad sprite count";
    const lights = std.fmt.parseInt(u32, it.next() orelse "0", 10) catch
        return "err bad light count";
    control.stress = .{ .sprites = sprites, .lights = lights };
    return "ok";
}

pub fn cmd_fx(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    _ = game;
    _ = v;
    _ = buf;
    const what = it.next() orelse "";
    const state_word = it.next() orelse "";
    const on = Control.eql(state_word, "on");
    if (!on and !Control.eql(state_word, "off")) return "err fx needs on or off";
    inline for (comptime std.meta.fieldNames(scene.Fx)) |name| if (Control.eql(what, name)) {
        @field(control.fx, name) = on;
        return "ok";
    };
    return "err fx shadows normals sun clouds wind impact";
}
