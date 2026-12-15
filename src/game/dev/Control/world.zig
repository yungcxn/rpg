//! ctl commands that set the world: tp, clock, weather, cloud, stress, fx

const std = @import("std");
const Game = @import("../../Game.zig");
const world_weather = @import("../../world/weather.zig");
const WorldClouds = @import("../../world/Clouds.zig");

const Control = @import("../Control.zig");
const view_scene = @import("../../view/scene.zig");
const overworld = @import("../../overworld.zig");

pub fn cmd_tp(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    const x = std.fmt.parseInt(i32, args.next() orelse "", 10) catch return "err bad x";
    const y = std.fmt.parseInt(i32, args.next() orelse "", 10) catch return "err bad y";
    game.teleport(x, y);
    return "ok";
}

pub fn cmd_clock(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    const hour = std.fmt.parseFloat(f32, args.next() orelse "") catch return "err bad hour";
    game.set_hour(hour);
    return "ok";
}

pub fn cmd_weather(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    const name = args.next() orelse "";
    if (Control.eql(name, "auto")) {
        game.weather_forced = null;
        return "ok";
    }
    const kind = std.meta.stringToEnum(world_weather.Kind, name) orelse
        return "err weather clear rain storm fog windy auto";
    const strength = std.fmt.parseFloat(f32, args.next() orelse "1") catch
        return "err bad strength";
    game.weather_forced = .{ .kind = kind, .strength = std.math.clamp(strength, 0, 1) };
    return "ok";
}

pub fn cmd_cloud(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = command_name;
    _ = view;
    _ = buf;
    const kind = std.meta.stringToEnum(WorldClouds.Kind, args.next() orelse "") orelse
        return "err bad cloud kind";
    const tile_x = std.fmt.parseInt(i32, args.next() orelse "", 10) catch return "err bad tx";
    const tile_y = std.fmt.parseInt(i32, args.next() orelse "", 10) catch return "err bad ty";
    const amount = std.fmt.parseInt(u4, args.next() orelse "15", 10) catch
        return "err bad amount";
    const mid = [2]f32{ @floatFromInt(tile_x * 16 + 8), @floatFromInt(tile_y * 16 + 8) };
    game.clouds.add(&overworld.baked.cover, kind, mid, amount);
    return "ok";
}

pub fn cmd_stress(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = command_name;
    _ = game;
    _ = view;
    _ = buf;
    const sprites = std.fmt.parseInt(u32, args.next() orelse "", 10) catch
        return "err bad sprite count";
    const lights = std.fmt.parseInt(u32, args.next() orelse "0", 10) catch
        return "err bad light count";
    control.stress_load = .{ .sprites = sprites, .lights = lights };
    return "ok";
}

pub fn cmd_fx(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = command_name;
    _ = game;
    _ = view;
    _ = buf;
    const what = args.next() orelse "";
    const state_word = args.next() orelse "";
    const on = Control.eql(state_word, "on");
    if (!on and !Control.eql(state_word, "off")) return "err fx needs on or off";
    inline for (comptime std.meta.fieldNames(view_scene.Fx)) |name| if (Control.eql(what, name)) {
        @field(control.fx, name) = on;
        return "ok";
    };
    return "err fx shadows normals sun clouds wind impact";
}
