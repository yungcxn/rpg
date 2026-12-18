//! vulkan setup up to the device: instance, surface, physical device, debug messenger

const std = @import("std");
const builtin = @import("builtin");
const c = @import("c_vk_glfw");
const vk_result = @import("engine:Renderer/vk_result.zig");
const QueueFamilyIds = @import("engine:Renderer/QueueFamilyIds.zig");
const SwapChain = @import("engine:Renderer/SwapChain.zig");
const Platform = @import("engine:Platform.zig");

// FIXME perf: the user 2026-12-18: validation only in a zig debug build that is also a dev build
//   (-Ddev); off in a -Ddev=false debug build and for ctl perf timing runs (kb/perf.txt: validation
//   off when timing; debug submit is 5x release against 2.7x elsewhere: the layer's interception)
//   fix: builtin.mode == .debug and build_options.dev, and a timing switch (RPG_NO_VALIDATION read
//   like RPG_OFFSCREEN in main.zig, passed into Renderer init) that agent/tool/perf.zig sets for
//   its debug runs; record the decision in kb/design/dev.txt
//   gain: debug perf numbers measure the game, not the layer; re-bless test/perf/baseline.txt
const enable_validation_layers: bool = builtin.mode == .debug;
const Name = [*c]const u8;
const macos = builtin.os.tag == .macos;
const portability = if (macos) [_]Name{"VK_KHR_portability_subset"} else [_]Name{};
const extensions =
    (if (enable_validation_layers) [_]Name{c.VK_EXT_DEBUG_UTILS_EXTENSION_NAME} else [_]Name{}) ++
    (if (macos) [_]Name{c.VK_KHR_PORTABILITY_ENUMERATION_EXTENSION_NAME} else [_]Name{});
const device_extensions = portability ++ [_]Name{c.VK_KHR_SWAPCHAIN_EXTENSION_NAME};
const offscreen_device_extensions = portability;

fn device_exts(mode: Platform.Mode) []const Name {
    return if (mode == .offscreen) &offscreen_device_extensions else &device_extensions;
}

platform: *const Platform,
vk_instance: c.VkInstance,
debug_messenger: c.VkDebugUtilsMessengerEXT = null,
surface: c.VkSurfaceKHR,
phys_device: c.VkPhysicalDevice,
family_ids: QueueFamilyIds,
device: c.VkDevice,

pub fn init(
    alloc: std.mem.Allocator,
    platform: *const Platform,
    appname: [:0]const u8,
) vk_result.Error!@This() {
    var self: @This() = undefined;
    self.platform = platform;
    self.vk_instance = try init_vk_instance(alloc, appname, platform.mode);

    self.debug_messenger = if (comptime enable_validation_layers)
        try debug.init_debug_messenger(self.vk_instance)
    else
        null;

    self.surface = try init_surface(self.vk_instance, platform);
    const physdevices = try alloc_physdevice_slice(alloc, self.vk_instance);
    defer alloc.free(physdevices);

    const family_lists = try QueueFamilyIds.alloc_qf_slice(alloc, physdevices, self.surface);
    defer alloc.free(family_lists);

    const picked = try pick_device(alloc, physdevices, family_lists, self.surface, platform.mode);
    self.phys_device = physdevices[picked];
    self.family_ids = family_lists[picked];
    self.device = try init_device(self.phys_device, self.family_ids, platform.mode);

    return self;
}

pub fn deinit(self: *@This()) void {
    if (comptime enable_validation_layers) {
        debug.deinit_debug_utils_messenger_ext(
            self.vk_instance,
            self.debug_messenger,
            null,
        );
    }

    c.vkDestroyDevice(self.device, null);
    if (self.surface != null) c.vkDestroySurfaceKHR(self.vk_instance, self.surface, null);
    c.vkDestroyInstance(self.vk_instance, null);
}

fn supports_dev_extensions(
    alloc: std.mem.Allocator,
    physdevice: c.VkPhysicalDevice,
    mode: Platform.Mode,
) vk_result.Error!bool {
    var extension_count: u32 = 0;
    try vk_result.require_success(
        c.vkEnumerateDeviceExtensionProperties(physdevice, null, &extension_count, null),
    );

    const supported_exts = alloc.alloc(c.VkExtensionProperties, extension_count) catch
        return vk_result.Error.ErrorOutOfHostMemory;
    defer alloc.free(supported_exts);

    try vk_result.require_success(
        c.vkEnumerateDeviceExtensionProperties(
            physdevice,
            null,
            &extension_count,
            supported_exts.ptr,
        ),
    );

    for (device_exts(mode)) |wanted| {
        const wanted_name = std.mem.sliceTo(wanted, 0);
        const is_supported = for (supported_exts) |supported| {
            const name = std.mem.sliceTo(&supported.extensionName, 0);
            if (std.mem.eql(u8, name, wanted_name)) break true;
        } else false;
        if (!is_supported) return false;
    }
    return true;
}

fn alloc_physdevice_slice(
    alloc: std.mem.Allocator,
    instance: c.VkInstance,
) vk_result.Error![]c.VkPhysicalDevice {
    var device_count: u32 = 0;
    try vk_result.require_success(c.vkEnumeratePhysicalDevices(instance, &device_count, null));
    const physdevices = alloc.alloc(c.VkPhysicalDevice, device_count) catch
        return vk_result.Error.ErrorOutOfHostMemory;
    try vk_result.require_success(
        c.vkEnumeratePhysicalDevices(instance, &device_count, physdevices.ptr),
    );
    return physdevices;
}

fn instance_extensions(
    alloc: std.mem.Allocator,
    mode: Platform.Mode,
) vk_result.Error![][*c]const u8 {
    const headless_exts = [_][*c]const u8{
        c.VK_KHR_SURFACE_EXTENSION_NAME,
        c.VK_EXT_HEADLESS_SURFACE_EXTENSION_NAME,
    };
    var count: u32 = 0;
    const glfw_exts: []const [*c]const u8 = switch (mode) {
        .offscreen => &.{},
        .headless_surface => &headless_exts,
        .window => c.glfwGetRequiredInstanceExtensions(&count)[0..count],
    };

    const all_exts: [][*c]const u8 = alloc.alloc(
        [*c]const u8,
        glfw_exts.len + extensions.len,
    ) catch return vk_result.Error.ErrorOutOfHostMemory;

    @memcpy(all_exts[0..glfw_exts.len], glfw_exts);
    @memcpy(all_exts[glfw_exts.len..], &extensions);

    return all_exts;
}

// the window's surface, a headless one, or none offscreen
fn init_surface(
    vk_instance: c.VkInstance,
    platform: *const Platform,
) vk_result.Error!c.VkSurfaceKHR {
    var surface: c.VkSurfaceKHR = null;
    switch (platform.mode) {
        .offscreen => {},
        .window => try vk_result.require_success(
            c.glfwCreateWindowSurface(vk_instance, platform.window, null, &surface),
        ),
        .headless_surface => {
            const create: c.PFN_vkCreateHeadlessSurfaceEXT = @ptrCast(
                c.vkGetInstanceProcAddr(vk_instance, "vkCreateHeadlessSurfaceEXT"),
            );
            const info: c.VkHeadlessSurfaceCreateInfoEXT = .{
                .sType = c.VK_STRUCTURE_TYPE_HEADLESS_SURFACE_CREATE_INFO_EXT,
            };
            const made = create orelse return vk_result.Error.ErrorExtensionNotPresent;
            try vk_result.require_success(made(vk_instance, &info, null, &surface));
        },
    }
    return surface;
}

fn init_device(
    physdevice: c.VkPhysicalDevice,
    family_ids: QueueFamilyIds,
    mode: Platform.Mode,
) vk_result.Error!c.VkDevice {
    const enabled_extensions = device_exts(mode);
    const priority: f32 = 1.0;
    var ids: [2]u32 = undefined;
    const unique = try family_ids.unique(&ids);
    var queue_infos: [2]c.VkDeviceQueueCreateInfo = undefined;
    for (queue_infos[0..unique.len], unique) |*info, family_index| info.* = .{
        .sType = c.VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO,
        .queueFamilyIndex = family_index,
        .queueCount = 1,
        .pQueuePriorities = &priority,
    };

    const features = c.VkPhysicalDeviceFeatures{
        .samplerAnisotropy = c.VK_TRUE,
        .shaderInt16 = c.VK_TRUE,
    };
    var vk12 = c.VkPhysicalDeviceVulkan12Features{
        .sType = c.VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_2_FEATURES,
        .descriptorIndexing = c.VK_TRUE,
        .shaderSampledImageArrayNonUniformIndexing = c.VK_TRUE,
        .descriptorBindingVariableDescriptorCount = c.VK_TRUE,
        .runtimeDescriptorArray = c.VK_TRUE,
        .bufferDeviceAddress = c.VK_TRUE,
        .shaderInt8 = c.VK_TRUE,
    };
    var vk13 = c.VkPhysicalDeviceVulkan13Features{
        .sType = c.VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_3_FEATURES,
        .pNext = &vk12,
        .synchronization2 = c.VK_TRUE,
        .dynamicRendering = c.VK_TRUE,
    };
    const create_info = c.VkDeviceCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO,
        .pNext = &vk13,
        .queueCreateInfoCount = @intCast(unique.len),
        .pQueueCreateInfos = &queue_infos,
        .enabledExtensionCount = @intCast(enabled_extensions.len),
        .ppEnabledExtensionNames = enabled_extensions.ptr,
        .pEnabledFeatures = &features,
    };

    var device: c.VkDevice = undefined;
    try vk_result.require_success(c.vkCreateDevice(physdevice, &create_info, null, &device));
    return device;
}

fn init_vk_instance(
    alloc: std.mem.Allocator,
    appname: [:0]const u8,
    mode: Platform.Mode,
) vk_result.Error!c.VkInstance {
    if (enable_validation_layers) {
        const supported: bool = debug.check_validation_layer_support(
            alloc,
        ) catch @panic("validation layers in debug not available.");

        if (!supported) @panic("validation layers in debug not available.");
    }

    const app_info: c.VkApplicationInfo = .{
        .sType = c.VK_STRUCTURE_TYPE_APPLICATION_INFO,
        .pApplicationName = appname.ptr,
        .apiVersion = c.VK_API_VERSION_1_3,
    };

    const required_extensions = instance_extensions(
        alloc,
        mode,
    ) catch return vk_result.Error.ErrorOutOfHostMemory;
    defer alloc.free(required_extensions);

    var create_info: c.VkInstanceCreateInfo = .{
        .sType = c.VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO,
        .pApplicationInfo = &app_info,
        .enabledExtensionCount = @intCast(required_extensions.len),
        .ppEnabledExtensionNames = required_extensions.ptr,
    };

    var dbg_create_info: c.VkDebugUtilsMessengerCreateInfoEXT = undefined;

    if (enable_validation_layers) {
        create_info.enabledLayerCount = @intCast(debug.validation_layers.len);
        create_info.ppEnabledLayerNames = &debug.validation_layers;

        dbg_create_info = debug.get_debug_utils_messenger_create_info();
        create_info.pNext = &dbg_create_info;
    }

    if (builtin.os.tag == .macos) {
        create_info.flags |= c.VK_INSTANCE_CREATE_ENUMERATE_PORTABILITY_BIT_KHR;
    }

    var instance: c.VkInstance = undefined;
    try vk_result.require_success(c.vkCreateInstance(&create_info, null, &instance));

    return instance;
}

// the best ranked device (discrete first) with the extensions, both queues and, where a surface
// exists, an adequate swap chain
fn pick_device(
    alloc: std.mem.Allocator,
    physdevices: []c.VkPhysicalDevice,
    family_lists: []QueueFamilyIds,
    surface: c.VkSurfaceKHR,
    mode: Platform.Mode,
) vk_result.Error!usize {
    var best: ?usize = null;
    var best_rank: u32 = std.math.maxInt(u32);
    for (physdevices, family_lists, 0..) |candidate, family_ids, i| {
        if (!family_ids.complete()) continue;
        if (!try supports_dev_extensions(alloc, candidate, mode)) continue;
        if (surface != null) {
            var support = try SwapChain.SupportDetails.init(alloc, candidate, surface);
            defer support.deinit(alloc);
            if (!support.adequate()) continue;
        }

        var props: c.VkPhysicalDeviceProperties = undefined;
        c.vkGetPhysicalDeviceProperties(candidate, &props);
        const rank = device_rank(props.deviceType);
        if (rank < best_rank) {
            best = i;
            best_rank = rank;
        }
    }
    return best orelse vk_result.Error.Unhandled;
}

fn device_rank(device_type: c.VkPhysicalDeviceType) u32 {
    return switch (device_type) {
        c.VK_PHYSICAL_DEVICE_TYPE_DISCRETE_GPU => 0,
        c.VK_PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU => 1,
        c.VK_PHYSICAL_DEVICE_TYPE_VIRTUAL_GPU => 2,
        c.VK_PHYSICAL_DEVICE_TYPE_CPU => 3,
        else => 4,
    };
}

const debug = struct {
    const validation_layers = [_][*c]const u8{
        "VK_LAYER_KHRONOS_validation",
    };

    fn init_debug_messenger(instance: c.VkInstance) vk_result.Error!c.VkDebugUtilsMessengerEXT {
        var debug_messenger: c.VkDebugUtilsMessengerEXT = undefined;

        var dbg_create_info: c.VkDebugUtilsMessengerCreateInfoEXT =
            get_debug_utils_messenger_create_info();

        try vk_result.require_success(create_debug_utils_messenger_ext(
            instance,
            &dbg_create_info,
            null,
            &debug_messenger,
        ));

        return debug_messenger;
    }

    fn deinit_debug_utils_messenger_ext(
        instance: c.VkInstance,
        debug_messenger: c.VkDebugUtilsMessengerEXT,
        p_allocator: ?*c.VkAllocationCallbacks,
    ) void {
        const proc = c.vkGetInstanceProcAddr(instance, "vkDestroyDebugUtilsMessengerEXT");
        const destroy: c.PFN_vkDestroyDebugUtilsMessengerEXT = @ptrCast(proc);
        if (destroy) |destroy_fn| destroy_fn(instance, debug_messenger, p_allocator);
    }

    fn check_validation_layer_support(
        alloc: std.mem.Allocator,
    ) vk_result.Error!bool {
        var layers: c_uint = undefined;
        _ = c.vkEnumerateInstanceLayerProperties(&layers, null);

        const available_layers: []c.VkLayerProperties = alloc.alloc(
            c.VkLayerProperties,
            layers,
        ) catch return vk_result.Error.ErrorOutOfHostMemory;
        defer alloc.free(available_layers);

        _ = c.vkEnumerateInstanceLayerProperties(&layers, available_layers.ptr);

        for (validation_layers) |layer_name| {
            const wanted_name = std.mem.sliceTo(layer_name, 0);
            const layer_found = for (available_layers) |layer_properties| {
                const name = std.mem.sliceTo(&layer_properties.layerName, 0);
                if (std.mem.eql(u8, name, wanted_name)) break true;
            } else false;
            if (!layer_found) return false;
        }
        return true;
    }

    fn get_debug_utils_messenger_create_info() c.VkDebugUtilsMessengerCreateInfoEXT {
        return c.VkDebugUtilsMessengerCreateInfoEXT{
            .sType = c.VK_STRUCTURE_TYPE_DEBUG_UTILS_MESSENGER_CREATE_INFO_EXT,
            .messageSeverity = c.VK_DEBUG_UTILS_MESSAGE_SEVERITY_VERBOSE_BIT_EXT |
                c.VK_DEBUG_UTILS_MESSAGE_SEVERITY_WARNING_BIT_EXT |
                c.VK_DEBUG_UTILS_MESSAGE_SEVERITY_ERROR_BIT_EXT,
            .messageType = c.VK_DEBUG_UTILS_MESSAGE_TYPE_GENERAL_BIT_EXT |
                c.VK_DEBUG_UTILS_MESSAGE_TYPE_VALIDATION_BIT_EXT |
                c.VK_DEBUG_UTILS_MESSAGE_TYPE_PERFORMANCE_BIT_EXT,
            .pfnUserCallback = &debug_callback,
            .pUserData = null,
        };
    }

    fn create_debug_utils_messenger_ext(
        instance: c.VkInstance,
        p_create_info: *c.VkDebugUtilsMessengerCreateInfoEXT,
        p_allocator: ?*c.VkAllocationCallbacks,
        p_debug_messenger: *c.VkDebugUtilsMessengerEXT,
    ) c.VkResult {
        const proc = c.vkGetInstanceProcAddr(instance, "vkCreateDebugUtilsMessengerEXT");
        const create: c.PFN_vkCreateDebugUtilsMessengerEXT = @ptrCast(proc);
        const create_fn = create orelse return c.VK_ERROR_EXTENSION_NOT_PRESENT;
        return create_fn(instance, p_create_info, p_allocator, p_debug_messenger);
    }

    fn debug_callback(
        message_severity: c.VkDebugUtilsMessageSeverityFlagBitsEXT,
        message_type: c.VkDebugUtilsMessageTypeFlagsEXT,
        pCallbackData: [*c]const c.VkDebugUtilsMessengerCallbackDataEXT,
        pUserData: ?*anyopaque,
    ) callconv(.c) c.VkBool32 {
        _ = .{ message_severity, message_type, pUserData };
        const id: [*:0]const u8 = pCallbackData.*.pMessageIdName orelse "";
        std.log.debug("[VALIDATE] {s} {s}", .{ id, pCallbackData.*.pMessage });
        return c.VK_FALSE;
    }
};
