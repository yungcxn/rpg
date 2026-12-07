//! the build: engine, sim and game modules, shaders, baked assets, tests and tool steps

const std = @import("std");

const build_spirv = @import("tools/build_spirv.zig");
const cdep_transl = @import("tools/cdep_transl.zig");
const blade_pack = @import("src/game/art/blade_pack.zig");
const CDependency = cdep_transl.CDependency;

const name: []const u8 = "rpg";

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const palette = b.createModule(.{ .root_source_file = b.path("src/game/art/palette.zig") });
    // the drawn pngs plus the art derived from them (tools/afterimages.zig): every step reads these
    const afterimages_mod = b.createModule(.{
        .root_source_file = b.path("tools/afterimages.zig"),
        .target = b.graph.host,
        .optimize = .fast,
        .imports = &.{.{ .name = "palette", .module = palette }},
    });
    const afterimages = b.addRunArtifact(b.addExecutable(.{
        .name = "afterimages",
        .root_module = afterimages_mod,
    }));
    for ([_][]const u8{ "sheet", "normals", "elevation" }) |drawn| {
        afterimages.addFileArg(b.path(b.fmt("assets/{s}.png", .{drawn})));
    }
    const sheet_png = afterimages.addOutputFileArg("sheet.png");
    const normals_png = afterimages.addOutputFileArg("normals.png");
    const elevation_png = afterimages.addOutputFileArg("elevation.png");
    // the blade overlay cell's room: the game's sword overlay and the blade pack share it
    const blade_room = b.createModule(.{
        .root_source_file = b.path("src/game/art/blade_room.zig"),
    });
    const normals = b.createModule(.{
        .root_source_file = b.path("src/engine/renderers/vk/spirv/normals.zig"),
    });
    const tool_imports = [_]std.Build.Module.Import{
        .{ .name = "palette", .module = palette },
        .{ .name = "normals", .module = normals },
    };

    const sheet_tool_mod = b.createModule(.{
        .root_source_file = b.path("tools/sheet.zig"),
        .target = b.graph.host,
        .optimize = .fast,
        .imports = &tool_imports,
    });
    const sheet_tool = b.addExecutable(.{ .name = "sheet", .root_module = sheet_tool_mod });
    const run_sheet = b.addRunArtifact(sheet_tool);
    run_sheet.addFileArg(sheet_png);
    run_sheet.addFileArg(normals_png);
    run_sheet.addFileArg(elevation_png);
    const sheet_bin = run_sheet.addOutputFileArg("colors.bin");
    const material_bin = run_sheet.addOutputFileArg("material.bin");

    const menu_tool_mod = b.createModule(.{
        .root_source_file = b.path("tools/menu.zig"),
        .target = b.graph.host,
        .optimize = .fast,
        .imports = &tool_imports,
    });
    const menu_png = b.path("assets/menu.png");
    const menu_tool = b.addExecutable(.{ .name = "menu", .root_module = menu_tool_mod });
    const run_menu = b.addRunArtifact(menu_tool);
    run_menu.addFileArg(menu_png);
    const menu_bin = run_menu.addOutputFileArg("menu.bin");

    // comptime data as blobs (tools/blob.zig): a host tool writes, the game reads with readInt
    const blob = b.createModule(.{ .root_source_file = b.path("tools/blob.zig") });
    const blob_tests_mod = b.createModule(.{
        .root_source_file = b.path("tools/blob.zig"),
        .target = b.graph.host,
        .optimize = optimize,
    });
    const ink_layout = b.createModule(.{
        .root_source_file = b.path("src/game/art/ink.zig"),
        .imports = &.{.{ .name = "blob", .module = blob }},
    });
    const ink_tool_mod = b.createModule(.{
        .root_source_file = b.path("tools/ink.zig"),
        .target = b.graph.host,
        .optimize = .debug,
        .imports = &.{
            .{ .name = "blob", .module = blob },
            .{ .name = "ink_layout", .module = ink_layout },
        },
    });
    const ink_tool = b.addExecutable(.{ .name = "ink", .root_module = ink_tool_mod });
    const run_ink = b.addRunArtifact(ink_tool);
    run_ink.addFileArg(sheet_bin);
    const ink_bin = run_ink.addOutputFileArg("ink.bin");

    const engine = b.createModule(.{
        .root_source_file = b.path("src/engine/root.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    // the synth and the codec are their own modules: the build's sound baker (tools/sfx.zig)
    // uses them too
    const synth = b.createModule(.{ .root_source_file = b.path("src/engine/audio/synth.zig") });
    engine.addImport("synth", synth);
    const adpcm = b.createModule(.{ .root_source_file = b.path("src/engine/audio/adpcm.zig") });
    engine.addImport("adpcm", adpcm);
    const sounds = b.createModule(.{
        .root_source_file = b.path("src/game/audio/sounds.zig"),
        .imports = &.{.{ .name = "synth", .module = synth }},
    });
    const sfx_tool_mod = b.createModule(.{
        .root_source_file = b.path("tools/sfx.zig"),
        .target = b.graph.host,
        .optimize = .debug,
        .imports = &.{
            .{ .name = "synth", .module = synth },
            .{ .name = "sounds", .module = sounds },
            .{ .name = "adpcm", .module = adpcm },
        },
    });
    const sfx_tool = b.addExecutable(.{ .name = "sfx", .root_module = sfx_tool_mod });
    const run_sfx = b.addRunArtifact(sfx_tool);
    const sfx_adpcm = run_sfx.addOutputFileArg("sfx.adpcm");
    cdep_transl.add_cdep(b, engine, CDependency{
        .path = "cdeps/vk_glfw.h",
        .import_name = "c_vk_glfw",
        .libs_to_link = &.{ "vulkan", "glfw" },
        .link_libc = true,
    }, target, optimize);
    build_spirv.build(b, engine, optimize);

    // the skill tree's node spots: this tool parses menu_spots.txt, the game embeds its blob
    const spots_layout = b.createModule(.{
        .root_source_file = b.path("src/game/player/tree/spots.zig"),
        .imports = &.{.{ .name = "blob", .module = blob }},
    });
    const spots_tool_mod = b.createModule(.{
        .root_source_file = b.path("tools/spots.zig"),
        .target = b.graph.host,
        .optimize = .debug,
        .imports = &.{
            .{ .name = "blob", .module = blob },
            .{ .name = "spots_layout", .module = spots_layout },
        },
    });
    const spots_tool = b.addExecutable(.{ .name = "spots", .root_module = spots_tool_mod });
    const run_spots = b.addRunArtifact(spots_tool);
    run_spots.addFileArg(b.path("assets/menu_spots.txt"));
    const spots_bin = run_spots.addOutputFileArg("spots.bin");

    // the overworld: map.zig runs natively in this tool, the game embeds its blob
    const engine_host = b.createModule(.{
        .root_source_file = b.path("src/engine/root.zig"),
        .target = b.graph.host,
        .optimize = .debug,
        .imports = &.{
            .{ .name = "synth", .module = synth },
            .{ .name = "adpcm", .module = adpcm },
        },
    });
    const sim_host = b.createModule(.{
        .root_source_file = b.path("src/game/sim.zig"),
        .imports = &.{
            .{ .name = "engine", .module = engine_host },
            .{ .name = "palette", .module = palette },
            .{ .name = "blade_room", .module = blade_room },
            .{ .name = "sounds", .module = sounds },
            .{ .name = "blob", .module = blob },
        },
    });
    sim_host.addAnonymousImport("sheet", .{ .root_source_file = sheet_bin });
    sim_host.addAnonymousImport("material", .{ .root_source_file = material_bin });
    sim_host.addAnonymousImport("menu", .{ .root_source_file = menu_bin });
    sim_host.addAnonymousImport("ink", .{ .root_source_file = ink_bin });
    // items.zig reaches sfx.zig (FormId: player/Player/Form.zig, kit.zig): it embeds the sounds
    sim_host.addAnonymousImport("sfx_adpcm", .{ .root_source_file = sfx_adpcm });
    const world_tool_mod = b.createModule(.{
        .root_source_file = b.path("tools/world.zig"),
        .target = b.graph.host,
        .optimize = .debug,
        .imports = &.{
            .{ .name = "blob", .module = blob },
            .{ .name = "sim", .module = sim_host },
        },
    });
    const world_tool = b.addExecutable(.{ .name = "world", .root_module = world_tool_mod });
    const run_world = b.addRunArtifact(world_tool);
    const overworld_bin = run_world.addOutputFileArg("overworld.bin");

    // the game binary roots at main.zig, the headless tests at sim.zig (sim, no window)
    const game_imports = [_]std.Build.Module.Import{
        .{ .name = "engine", .module = engine },
        .{ .name = "palette", .module = palette },
        .{ .name = "blade_room", .module = blade_room },
        .{ .name = "sounds", .module = sounds },
    };
    const game = b.createModule(.{
        .root_source_file = b.path("src/game/main.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &game_imports,
    });
    game.addAnonymousImport("sheet", .{ .root_source_file = sheet_bin });
    game.addAnonymousImport("menu", .{ .root_source_file = menu_bin });
    game.addAnonymousImport("spots", .{ .root_source_file = spots_bin });
    // golden frames are png files (tools/png.zig, also the sheet and px tools' codec)
    const png = b.createModule(.{ .root_source_file = b.path("tools/png.zig") });
    game.addImport("png", png);
    game.addAnonymousImport("material", .{ .root_source_file = material_bin });
    game.addAnonymousImport("sfx_adpcm", .{ .root_source_file = sfx_adpcm });
    game.addImport("blob", blob);
    game.addAnonymousImport("ink", .{ .root_source_file = ink_bin });
    game.addAnonymousImport("overworld", .{ .root_source_file = overworld_bin });
    const sim = b.createModule(.{
        .root_source_file = b.path("src/game/sim.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &game_imports,
    });
    sim.addAnonymousImport("sheet", .{ .root_source_file = sheet_bin });
    sim.addAnonymousImport("menu", .{ .root_source_file = menu_bin });
    sim.addAnonymousImport("spots", .{ .root_source_file = spots_bin });
    sim.addAnonymousImport("material", .{ .root_source_file = material_bin });
    sim.addAnonymousImport("sfx_adpcm", .{ .root_source_file = sfx_adpcm });
    sim.addImport("blob", blob);
    sim.addAnonymousImport("ink", .{ .root_source_file = ink_bin });
    sim.addAnonymousImport("overworld", .{ .root_source_file = overworld_bin });

    const exe = b.addExecutable(.{ .name = name, .root_module = game });
    // the game binary lands in the repo root as ./rpg, not in zig-out/bin
    const root_dir: std.Build.InstallDir = .{ .custom = ".." };
    b.getInstallStep().dependOn(&b.addInstallArtifact(exe, .{
        .dest_dir = .{ .override = root_dir },
    }).step);

    const run_exe = b.addRunArtifact(exe);
    run_exe.addPassthruArgs();
    const run_step = b.step("run", "Run the application");
    run_step.dependOn(&run_exe.step);

    const exe_check = b.addExecutable(.{ .name = name, .root_module = game });
    const check = b.step("check", "Compile-check the application");
    check.dependOn(&exe_check.step);

    // one test artifact per area, run in parallel
    const tool_tests_mod = b.createModule(.{
        .root_source_file = b.path("tools/sheet.zig"),
        .target = b.graph.host,
        .optimize = optimize,
        .imports = &tool_imports,
    });
    tool_tests_mod.addAnonymousImport("sheet_png", .{ .root_source_file = sheet_png });
    menu_tool_mod.addAnonymousImport("menu_png", .{ .root_source_file = menu_png });
    menu_tool_mod.addAnonymousImport("sheet_png", .{ .root_source_file = sheet_png });
    // the art libs (tools/art.zig) the blade pack and the agent's tools share
    const art_imports = [_]std.Build.Module.Import{
        .{ .name = "png", .module = png },
        .{ .name = "palette", .module = palette },
        .{ .name = "blade_room", .module = blade_room },
    };
    const art = b.createModule(.{
        .root_source_file = b.path("tools/art.zig"),
        .imports = &art_imports,
    });
    const art_tests_mod = b.createModule(.{
        .root_source_file = b.path("tools/art.zig"),
        .target = b.graph.host,
        .optimize = optimize,
        .imports = &art_imports,
    });
    const scenario_tests_mod = b.createModule(.{
        .root_source_file = b.path("tests/root.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "sim", .module = sim },
            .{ .name = "engine", .module = engine },
            .{ .name = "art", .module = art },
        },
    });
    // -Dbless: the scenario tests rewrite their golden files instead of checking them
    const test_options = b.addOptions();
    const bless = b.option(bool, "bless", "Rewrite tests/golden from this run") orelse false;
    test_options.addOption(bool, "bless", bless);
    test_options.addOptionPathUntracked("golden_dir", b.path("tests/golden"));
    scenario_tests_mod.addOptions("test_options", test_options);
    // today's ambience as wav clips to listen to: zig build listen [-- <dir>] (tests/listen.zig)
    const listen_mod = b.createModule(.{
        .root_source_file = b.path("tests/listen.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "sim", .module = sim },
            .{ .name = "engine", .module = engine },
        },
    });
    const listen = b.addExecutable(.{ .name = "listen", .root_module = listen_mod });
    b.installArtifact(listen);
    const run_listen = b.addRunArtifact(listen);
    run_listen.setCwd(b.path("."));
    run_listen.addPassthruArgs();
    run_listen.has_side_effects = true;
    b.step("listen", "Ambience clips as wav, see tests/listen.zig").dependOn(&run_listen.step);
    // the blade specs (assets/blades) packed under the sheet (kb/blade-atlas.txt): the sheet
    // tool appends the png, the game reads where each frame went
    const bladepack_mod = b.createModule(.{
        .root_source_file = b.path("tools/bladepack.zig"),
        .target = b.graph.host,
        .optimize = .ReleaseFast,
        .imports = &.{
            .{ .name = "art", .module = art },
            .{ .name = "blob", .module = blob },
            .{ .name = "blade_room", .module = blade_room },
            .{ .name = "png", .module = png },
        },
    });
    bladepack_mod.addImport("blade_pack", b.createModule(.{
        .root_source_file = b.path("src/game/art/blade_pack.zig"),
        .imports = &.{.{ .name = "blob", .module = blob }},
    }));
    const run_pack = b.addRunArtifact(b.addExecutable(.{
        .name = "bladepack",
        .root_module = bladepack_mod,
    }));
    run_pack.addFileArg(sheet_png);
    const pack_png = run_pack.addOutputFileArg("blades.png");
    const pack_bin = run_pack.addOutputFileArg("blade_pack.bin");
    for (blade_pack.names) |spec| for (blade_pack.facings) |facing| {
        run_pack.addFileArg(b.path(b.fmt("assets/blades/{s}_{s}.txt", .{ spec, facing })));
    };
    run_sheet.addFileArg(pack_png);
    for ([_]*std.Build.Module{ sim_host, game, sim }) |m| {
        m.addAnonymousImport("blade_pack", .{ .root_source_file = pack_bin });
    }
    // the pixel art tool: zig build px -- <cmd> (agent/tools/px.zig)
    const px_mod = b.createModule(.{
        .root_source_file = b.path("agent/tools/px.zig"),
        .target = b.graph.host,
        .optimize = .ReleaseFast,
        .imports = &.{
            .{ .name = "png", .module = png },
            .{ .name = "palette", .module = palette },
            .{ .name = "art", .module = art },
        },
    });
    px_mod.addAnonymousImport("sheet_png", .{ .root_source_file = sheet_png });
    // the beam chunks px beam writes and the game strings (one definition)
    px_mod.addAnonymousImport("chunk", .{ .root_source_file = b.path("src/game/art/chunk.zig") });
    const px = b.addExecutable(.{ .name = "px", .root_module = px_mod });
    // installed so zig build install compiles it: a tool only run on demand broke unseen
    b.installArtifact(px);
    const run_px = b.addRunArtifact(px);
    run_px.setCwd(b.path("."));
    run_px.addPassthruArgs();
    run_px.has_side_effects = true;
    b.step("px", "Pixel art tool, see agent/tools/px.zig").dependOn(&run_px.step);

    // merges a lane's worktree into this checkout: zig build lane -- <status|merge> <worktree>
    const lane_mod = b.createModule(.{
        .root_source_file = b.path("agent/tools/lane.zig"),
        .target = b.graph.host,
        .optimize = .ReleaseFast,
        .imports = &.{
            .{ .name = "png", .module = png },
            .{ .name = "art", .module = art },
        },
    });
    const lane = b.addExecutable(.{ .name = "lane", .root_module = lane_mod });
    b.installArtifact(lane);
    const run_lane = b.addRunArtifact(lane);
    run_lane.setCwd(b.path("."));
    run_lane.addPassthruArgs();
    run_lane.has_side_effects = true;
    b.step("lane", "Lane merge tool, see agent/tools/lane.zig").dependOn(&run_lane.step);

    // flower patches and plant cells as px grids: zig build flora -- <cmd> (agent/tools/flora.zig)
    const flora_mod = b.createModule(.{
        .root_source_file = b.path("agent/tools/flora.zig"),
        .target = b.graph.host,
        .optimize = .ReleaseFast,
        .imports = &.{.{ .name = "art", .module = art }},
    });
    const flora = b.addExecutable(.{ .name = "flora", .root_module = flora_mod });
    b.installArtifact(flora);
    const run_flora = b.addRunArtifact(flora);
    run_flora.setCwd(b.path("."));
    run_flora.addPassthruArgs();
    b.step("flora", "Flora grids, see agent/tools/flora.zig").dependOn(&run_flora.step);

    // how loud a raw recording is: zig build loud -- <file.raw> <rate> <channels> [secs]
    const meter = b.createModule(.{ .root_source_file = b.path("src/engine/audio/meter.zig") });
    const loud_mod = b.createModule(.{
        .root_source_file = b.path("agent/tools/loud.zig"),
        .target = b.graph.host,
        .optimize = .ReleaseFast,
        .imports = &.{.{ .name = "meter", .module = meter }},
    });
    const loud = b.addExecutable(.{ .name = "loud", .root_module = loud_mod });
    b.installArtifact(loud);
    const run_loud = b.addRunArtifact(loud);
    run_loud.setCwd(b.path("."));
    run_loud.addPassthruArgs();
    const loud_step = b.step("loud", "Loudness of a raw recording, see agent/tools/loud.zig");
    loud_step.dependOn(&run_loud.step);

    // the gate runs test-quick; the full set (test-quick, the explorer shards, the exhaustive
    // walks optimized) runs in the commit hook through gate --full (the user 2026-12-07)
    const test_step = b.step("test", "Run all tests (the commit hook's gate --full)");
    const quick_step = b.step("test-quick", "The gate's tests: all but the exhaustive walks");
    test_step.dependOn(quick_step);
    const test_mods = [_]*std.Build.Module{
        engine,
        game,
        tool_tests_mod,
        menu_tool_mod,
        blob_tests_mod,
        ink_tool_mod,
        scenario_tests_mod,
        listen_mod,
        px_mod,
        art_tests_mod,
        b.createModule(.{
            .root_source_file = b.path("tools/afterimages.zig"),
            .target = b.graph.host,
            .optimize = optimize,
            .imports = &.{.{ .name = "palette", .module = palette }},
        }),
        flora_mod,
        loud_mod,
        lane_mod,
    };
    for (test_mods) |mod| {
        const t = b.addTest(.{ .root_module = mod });
        quick_step.dependOn(&b.addRunArtifact(t).step);
    }
    // exhaustive state exploration (tests/explore.zig): optimized, safety checks kept, in three
    // shards side by side: the two longest walks alone, the rest (they skip there) in the third
    const heavy_walks = [_][]const u8{ "player logic: ", "robot logic: " };
    for ([_]?[]const u8{ null, heavy_walks[0], heavy_walks[1] }) |walk| {
        const explore_options = b.addOptions();
        explore_options.addOption(bool, "heavy_apart", walk == null);
        const explore_mod = b.createModule(.{
            .root_source_file = b.path("tests/explore.zig"),
            .target = target,
            .optimize = .ReleaseSafe,
            .imports = &.{.{ .name = "sim", .module = sim }},
        });
        explore_mod.addOptions("explore_options", explore_options);
        const filters: []const []const u8 = if (walk) |w| &.{w} else &.{};
        const explore = b.addTest(.{ .root_module = explore_mod, .filters = filters });
        test_step.dependOn(&b.addRunArtifact(explore).step);
    }
    // the exhaustive walks (src/game/dev/exhaustive.zig, tests named "exhaustive: ") in release
    // safe beside the debug build: minutes in debug, seconds optimized; filtered, as llvm
    // crashes on some other sim test optimized (2026-12-07)
    const sim_safe = b.createModule(.{
        .root_source_file = b.path("src/game/sim.zig"),
        .target = target,
        .optimize = .ReleaseSafe,
    });
    for (sim.import_table.keys(), sim.import_table.values()) |key, module| {
        sim_safe.addImport(key, module);
    }
    const walks = b.addTest(.{ .root_module = sim_safe, .filters = &.{"exhaustive: "} });
    test_step.dependOn(&b.addRunArtifact(walks).step);
}
