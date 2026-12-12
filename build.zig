//! the build: engine, sim and game modules, shaders, baked assets, tests and tool steps

const std = @import("std");

const shaders = @import("tools/shaders.zig");
const blade_pack = @import("src/game/art/base/blade_pack.zig");

// FIXME: one 430 line build fn: split it into a few fns by area (art bakes, blobs, engine and
// game modules, tool steps, tests) that return their outputs, so a step is found by name
const name: []const u8 = "rpg";

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const palette = b.createModule(.{
        .root_source_file = b.path("src/game/art/base/palette.zig"),
    });
    // the png codec (golden frames, the sheet, every art tool), its own module so the game
    // imports it without the palette; tools/image.zig adds gif, files and palette lookups
    const png = b.createModule(.{ .root_source_file = b.path("tools/image/png.zig") });
    const image = b.createModule(.{
        .root_source_file = b.path("tools/image.zig"),
        .imports = &.{
            .{ .name = "png", .module = png },
            .{ .name = "palette", .module = palette },
        },
    });
    // the blade overlay cell's room: the game's sword overlay and the blade pack share it
    const blade_room = b.createModule(.{
        .root_source_file = b.path("src/game/art/base/blade_room.zig"),
    });
    const blob = b.createModule(.{ .root_source_file = b.path("tools/blob.zig") });
    // the blade pack's names and layout (its blob is embedded lazily, so the bakes import it too)
    const blade_pack_layout = b.createModule(.{
        .root_source_file = b.path("src/game/art/base/blade_pack.zig"),
        .imports = &.{
            .{ .name = "blob", .module = blob },
            .{ .name = "blade_room", .module = blade_room },
        },
    });
    // the art libs (tools/art.zig) the build's bakes and the agent's tools share
    const art_imports = [_]std.Build.Module.Import{
        .{ .name = "png", .module = png },
        .{ .name = "image", .module = image },
        .{ .name = "palette", .module = palette },
        .{ .name = "blade_room", .module = blade_room },
    };
    const art = b.createModule(.{
        .root_source_file = b.path("tools/art.zig"),
        .imports = &art_imports,
    });
    // the beam chunk cells the derive step draws (src/game/art/base/chunk.zig, also the game's)
    const chunk = b.createModule(.{ .root_source_file = b.path("src/game/art/base/chunk.zig") });
    const derive_imports = [_]std.Build.Module.Import{
        .{ .name = "blob", .module = blob },
        .{ .name = "blade_room", .module = blade_room },
        .{ .name = "blade_pack", .module = blade_pack_layout },
        .{ .name = "png", .module = png },
        .{ .name = "image", .module = image },
        .{ .name = "palette", .module = palette },
        .{ .name = "art", .module = art },
        .{ .name = "chunk", .module = chunk },
        .{ .name = "stamps", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/base/stamps.zig"),
        }) },
        .{ .name = "dither", .module = b.createModule(.{
            .root_source_file = b.path("src/engine/Renderer/shaders/dither.zig"),
        }) },
        .{ .name = "cyborg_band", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/forms/cyborg_band.zig"),
        }) },
        .{ .name = "card_rows", .module = b.createModule(.{
            .root_source_file = b.path("src/game/art/menu/card_rows.zig"),
        }) },
        .{ .name = "cards", .module = b.createModule(.{
            .root_source_file = b.path("src/game/cards.zig"),
        }) },
    };
    // the drawn pngs plus the art derived from them, from code and from the blade specs
    // (tools/derive.zig): every step reads these
    const derive = b.addRunArtifact(b.addExecutable(.{
        .name = "derive",
        .root_module = b.createModule(.{
            .root_source_file = b.path("tools/derive.zig"),
            .target = b.graph.host,
            .optimize = .fast,
            .imports = &derive_imports,
        }),
    }));
    for ([_][]const u8{ "sheet", "normals", "elevation", "menu" }) |drawn| {
        derive.addFileArg(b.path(b.fmt("assets/{s}.png", .{drawn})));
    }
    derive.addFileArg(b.path("assets/derived.txt"));
    const sheet_png = derive.addOutputFileArg("sheet.png");
    const normals_png = derive.addOutputFileArg("normals.png");
    const elevation_png = derive.addOutputFileArg("elevation.png");
    const menu_png = derive.addOutputFileArg("menu.png");
    const pack_bin = derive.addOutputFileArg("blade_pack.bin");
    for (blade_pack.specs) |spec| for (blade_pack.facings) |facing| {
        derive.addFileArg(b.path(b.fmt("assets/blades/{s}_{s}.txt", .{ spec.file, facing })));
    };
    const normals = b.createModule(.{
        .root_source_file = b.path("src/engine/Renderer/shaders/normals.zig"),
    });
    const gpu_layout = b.createModule(.{
        .root_source_file = b.path("src/engine/Renderer/shaders/layout.zig"),
    });
    const bake_imports = [_]std.Build.Module.Import{
        .{ .name = "png", .module = png },
        .{ .name = "image", .module = image },
        .{ .name = "art", .module = art },
        .{ .name = "palette", .module = palette },
        .{ .name = "normals", .module = normals },
        .{ .name = "layout", .module = gpu_layout },
    };

    const sheet_tool_mod = b.createModule(.{
        .root_source_file = b.path("tools/sheet.zig"),
        .target = b.graph.host,
        .optimize = .fast,
        .imports = &bake_imports,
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
        .imports = &bake_imports,
    });
    const menu_tool = b.addExecutable(.{ .name = "menu", .root_module = menu_tool_mod });
    const run_menu = b.addRunArtifact(menu_tool);
    run_menu.addFileArg(menu_png);
    const menu_bin = run_menu.addOutputFileArg("menu.bin");

    // comptime data as blobs (tools/blob.zig, the module above): a host tool writes, the game reads
    // FIXME: test modules are made two ways: a twin module (sheet, art, blob, derive at line
    // ~399) or the exe's own module (menu, ink, px, loud, listen: test only imports like
    // menu_png land in the exe module): one rule, e.g. a test_twin helper
    const blob_tests_mod = b.createModule(.{
        .root_source_file = b.path("tools/blob.zig"),
        .target = b.graph.host,
        .optimize = optimize,
    });
    const ink_tool_mod = b.createModule(.{
        .root_source_file = b.path("tools/ink.zig"),
        .target = b.graph.host,
        .optimize = .fast,
        .imports = &.{
            .{ .name = "blob", .module = blob },
            .{ .name = "png", .module = png },
            .{ .name = "art", .module = art },
            .{ .name = "art_ink", .module = b.createModule(.{
                .root_source_file = b.path("src/game/art/base/ink.zig"),
                .imports = &.{.{ .name = "blob", .module = blob }},
            }) },
        },
    });
    const ink_tool = b.addExecutable(.{ .name = "ink", .root_module = ink_tool_mod });
    const run_ink = b.addRunArtifact(ink_tool);
    run_ink.addFileArg(sheet_png);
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
    const recipes = b.createModule(.{
        .root_source_file = b.path("src/game/audio/recipes.zig"),
        .imports = &.{.{ .name = "synth", .module = synth }},
    });
    const sfx_tool_mod = b.createModule(.{
        .root_source_file = b.path("tools/sfx.zig"),
        .target = b.graph.host,
        .optimize = .debug,
        .imports = &.{
            .{ .name = "synth", .module = synth },
            .{ .name = "recipes", .module = recipes },
            .{ .name = "adpcm", .module = adpcm },
        },
    });
    const sfx_tool = b.addExecutable(.{ .name = "sfx", .root_module = sfx_tool_mod });
    const run_sfx = b.addRunArtifact(sfx_tool);
    const sfx_adpcm = run_sfx.addOutputFileArg("sfx.adpcm");
    // vulkan and glfw's C headers as the engine's c_vk_glfw import
    const vk_glfw = b.addTranslateC(.{
        .root_source_file = b.path("cdeps/vk_glfw.h"),
        .target = target,
        .optimize = optimize,
    });
    vk_glfw.linkSystemLibrary("vulkan", .{ .needed = true });
    vk_glfw.linkSystemLibrary("glfw", .{ .needed = true });
    engine.addImport("c_vk_glfw", vk_glfw.createModule());
    shaders.build(b, engine, optimize);

    // the skill tree's node spots: this tool parses menu_spots.txt, the game embeds its blob
    const spots_layout = b.createModule(.{
        .root_source_file = b.path("src/game/skilltree/spots.zig"),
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
    // FIXME: the overworld tool roots a whole second sim (sim.zig, every system) only to reach
    // world/overworld, so it must be handed blobs the map never reads: at least sfx_adpcm (the
    // comment below: sim's items.zig reaches sfx). An overworld module rooted at
    // world/overworld.zig with only what the map imports (art and its sheet blobs, engine_host)
    // drops them
    // the dev start: every item, enhancer, heart and form from the first tick; on unless a player
    // release turns it off (kb/design/dev.txt player region)
    const dev_flags = b.addOptions();
    const dev_start = b.option(bool, "dev-start", "Start with everything (default on)") orelse true;
    dev_flags.addOption(bool, "dev_start", dev_start);
    const dev_options = dev_flags.createModule();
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
            .{ .name = "build_options", .module = dev_options },
            .{ .name = "engine", .module = engine_host },
            .{ .name = "palette", .module = palette },
            .{ .name = "blade_room", .module = blade_room },
            .{ .name = "recipes", .module = recipes },
            .{ .name = "blob", .module = blob },
        },
    });
    sim_host.addAnonymousImport("sheet", .{ .root_source_file = sheet_bin });
    sim_host.addAnonymousImport("material", .{ .root_source_file = material_bin });
    sim_host.addAnonymousImport("menu", .{ .root_source_file = menu_bin });
    sim_host.addAnonymousImport("ink", .{ .root_source_file = ink_bin });
    // items.zig reaches sfx.zig (FormId: player/Form.zig, kit.zig): it embeds the sounds
    sim_host.addAnonymousImport("sfx_adpcm", .{ .root_source_file = sfx_adpcm });
    const world_tool_mod = b.createModule(.{
        .root_source_file = b.path("tools/overworld.zig"),
        .target = b.graph.host,
        .optimize = .debug,
        .imports = &.{
            .{ .name = "blob", .module = blob },
            .{ .name = "sim", .module = sim_host },
        },
    });
    const world_tool = b.addExecutable(.{ .name = "overworld", .root_module = world_tool_mod });
    const run_world = b.addRunArtifact(world_tool);
    const overworld_bin = run_world.addOutputFileArg("overworld.bin");

    // the game binary roots at main.zig, the headless tests at sim.zig (sim, no window)
    const game_imports = [_]std.Build.Module.Import{
        .{ .name = "engine", .module = engine },
        .{ .name = "build_options", .module = dev_options },
        .{ .name = "palette", .module = palette },
        .{ .name = "blade_room", .module = blade_room },
        .{ .name = "recipes", .module = recipes },
    };
    // FIXME: game and sim list the same eight blob imports line for line, sim_host five of
    // them, and blade_pack comes later in its own loop (line ~330): one table of (name, file)
    // applied in one loop to each module that embeds the blobs
    const game = b.createModule(.{
        .root_source_file = b.path("src/game/main.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &game_imports,
    });
    game.addAnonymousImport("sheet", .{ .root_source_file = sheet_bin });
    game.addAnonymousImport("menu", .{ .root_source_file = menu_bin });
    game.addAnonymousImport("spots", .{ .root_source_file = spots_bin });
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
        .imports = &bake_imports,
    });
    tool_tests_mod.addAnonymousImport("sheet_png", .{ .root_source_file = sheet_png });
    menu_tool_mod.addAnonymousImport("menu_png", .{ .root_source_file = menu_png });
    menu_tool_mod.addAnonymousImport("sheet_png", .{ .root_source_file = sheet_png });
    const art_tests_mod = b.createModule(.{
        .root_source_file = b.path("tools/art.zig"),
        .target = b.graph.host,
        .optimize = optimize,
        .imports = &art_imports,
    });
    // -Dbless: the scenario and grade tests rewrite their golden files and floors instead
    const test_options = b.addOptions();
    const bless = b.option(bool, "bless", "Rewrite tests/golden from this run") orelse false;
    test_options.addOption(bool, "bless", bless);
    test_options.addOptionPathUntracked("golden_dir", b.path("tests/golden"));
    test_options.addOptionPathUntracked("grades_dir", b.path("tests/grades"));
    // the headless scenario runner (tests/runner.zig): the scenario tests and zig build listen
    const runner = b.createModule(.{
        .root_source_file = b.path("tests/runner.zig"),
        .imports = &.{
            .{ .name = "sim", .module = sim },
            .{ .name = "engine", .module = engine },
        },
    });
    const test_options_mod = test_options.createModule();
    runner.addImport("test_options", test_options_mod);
    // today's ambience as wav clips to listen to: zig build listen [-- <dir>] (tools/listen.zig)
    const listen_mod = b.createModule(.{
        .root_source_file = b.path("tools/listen.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "sim", .module = sim },
            .{ .name = "engine", .module = engine },
            .{ .name = "runner", .module = runner },
        },
    });
    const scenario_tests_mod = b.createModule(.{
        .root_source_file = b.path("tests/root.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "sim", .module = sim },
            .{ .name = "engine", .module = engine },
            .{ .name = "art", .module = art },
            .{ .name = "runner", .module = runner },
            .{ .name = "listen", .module = listen_mod },
        },
    });
    scenario_tests_mod.addImport("test_options", test_options_mod);
    tool_step(b, "listen", listen_mod, "Ambience clips as wav, see tools/listen.zig");
    // where each blade frame went in the pack (tools/derive/blade_pack.zig, kb/blade-atlas.txt)
    for ([_]*std.Build.Module{ sim_host, game, sim }) |m| {
        m.addAnonymousImport("blade_pack", .{ .root_source_file = pack_bin });
    }
    // the pixel art tool: zig build px -- <cmd> (agent/tools/px.zig)
    // FIXME: two spellings of one mode: .fast and .debug above, .ReleaseFast and .ReleaseSafe
    // here and below are deprecated aliases (std/lang.zig: gone after 0.18): .fast and .safe
    const px_mod = b.createModule(.{
        .root_source_file = b.path("agent/tools/px.zig"),
        .target = b.graph.host,
        .optimize = .ReleaseFast,
        .imports = &.{
            .{ .name = "png", .module = png },
            .{ .name = "image", .module = image },
            .{ .name = "palette", .module = palette },
            .{ .name = "art", .module = art },
            .{ .name = "blade_room", .module = blade_room },
            .{ .name = "vecmath", .module = b.createModule(.{
                .root_source_file = b.path("src/engine/vecmath.zig"),
            }) },
        },
    });
    px_mod.addAnonymousImport("sheet_png", .{ .root_source_file = sheet_png });
    tool_step(b, "px", px_mod, "Pixel art tool, see agent/tools/px.zig");

    // how loud a raw recording is: zig build loud -- <file.raw> <rate> <channels> [secs]
    const meter = b.createModule(.{ .root_source_file = b.path("src/engine/dev/Meter.zig") });
    const loud_mod = b.createModule(.{
        .root_source_file = b.path("agent/tools/sound/loud.zig"),
        .target = b.graph.host,
        .optimize = .ReleaseFast,
        .imports = &.{.{ .name = "meter", .module = meter }},
    });
    tool_step(b, "loud", loud_mod, "Loudness of a raw recording, see agent/tools/sound/loud.zig");

    // the gate runs test-quick; the full set (test-quick, the walk shards, the exhaustive
    // walks optimized) runs in the commit hook through gate --full (the user 2026-12-07)
    const test_step = b.step("test", "Run all tests (the commit hook's gate --full)");
    const quick_step = b.step("test-quick", "The gate's tests: all but the exhaustive walks");
    test_step.dependOn(quick_step);
    const test_mods = [_]*std.Build.Module{
        engine,
        game,
        b.createModule(.{
            .root_source_file = b.path("tools/image/png.zig"),
            .target = b.graph.host,
            .optimize = optimize,
        }),
        b.createModule(.{
            .root_source_file = b.path("tools/image.zig"),
            .target = b.graph.host,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "png", .module = png },
                .{ .name = "palette", .module = palette },
            },
        }),
        tool_tests_mod,
        menu_tool_mod,
        blob_tests_mod,
        ink_tool_mod,
        scenario_tests_mod,
        listen_mod,
        px_mod,
        art_tests_mod,
        b.createModule(.{
            .root_source_file = b.path("tools/derive.zig"),
            .target = b.graph.host,
            .optimize = optimize,
            .imports = &derive_imports,
        }),
        loud_mod,
    };
    for (test_mods) |mod| {
        const t = b.addTest(.{ .root_module = mod });
        quick_step.dependOn(&b.addRunArtifact(t).step);
    }
    // the exhaustive walks (tests/walks.zig): optimized, safety checks kept, in three shards
    // side by side: the two longest walks alone, the rest (they skip there) in the third
    const heavy_walks = [_][]const u8{ "player logic: ", "mob logic: " };
    for ([_]?[]const u8{ null, heavy_walks[0], heavy_walks[1] }) |walk| {
        const walk_options = b.addOptions();
        walk_options.addOption(bool, "skip_heavy", walk == null);
        const walks_mod = b.createModule(.{
            .root_source_file = b.path("tests/walks.zig"),
            .target = target,
            .optimize = .ReleaseSafe,
            .imports = &.{
                .{ .name = "sim", .module = sim },
                .{ .name = "engine", .module = engine },
            },
        });
        walks_mod.addOptions("walk_options", walk_options);
        const filters: []const []const u8 = if (walk) |w| &.{w} else &.{};
        const walk_tests = b.addTest(.{ .root_module = walks_mod, .filters = filters });
        test_step.dependOn(&b.addRunArtifact(walk_tests).step);
    }
    // the exhaustive walks (src/engine/dev/exhaustive.zig, tests named "exhaustive: ") in release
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

// an on demand tool: installed so zig build install compiles it (a tool only run on demand broke
// unseen), run from the repo root with the args after --
fn tool_step(b: *std.Build, tool: []const u8, root: *std.Build.Module, help: []const u8) void {
    const exe = b.addExecutable(.{ .name = tool, .root_module = root });
    b.installArtifact(exe);
    const run = b.addRunArtifact(exe);
    run.setCwd(b.path("."));
    run.addPassthruArgs();
    run.has_side_effects = true;
    b.step(tool, help).dependOn(&run.step);
}
