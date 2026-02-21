const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const mod = b.addModule("zdicom", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
        .link_libcpp = true,
    });
    mod.addCSourceFile(.{
        .file = b.path("src/c/dcmtk_shim.cpp"),
        .flags = &.{"-std=c++17"},
    });
    mod.addIncludePath(b.path("src/c"));
    mod.addSystemIncludePath(.{ .cwd_relative = "/usr/include" });
    mod.linkSystemLibrary("dcmdata", .{});
    mod.linkSystemLibrary("dcmimgle", .{});
    mod.linkSystemLibrary("dcmimage", .{});
    mod.linkSystemLibrary("ofstd", .{});
    mod.linkSystemLibrary("oflog", .{});
    mod.linkSystemLibrary("oficonv", .{});
    mod.linkSystemLibrary("jpeg", .{});

    const exe = b.addExecutable(.{
        .name = "zdicom",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "zdicom", .module = mod },
            },
        }),
    });

    b.installArtifact(exe);

    const run_step = b.step("run", "Run the app");
    const run_cmd = b.addRunArtifact(exe);
    run_step.dependOn(&run_cmd.step);
    run_cmd.step.dependOn(b.getInstallStep());
    if (b.args) |args| {
        run_cmd.addArgs(args);
    }

    const mod_tests = b.addTest(.{
        .root_module = mod,
    });
    const run_mod_tests = b.addRunArtifact(mod_tests);

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_mod_tests.step);
}
