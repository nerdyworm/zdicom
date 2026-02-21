const std = @import("std");
const zdicom = @import("zdicom");

pub fn main() !void {
    var buf: [4096]u8 = undefined;
    var stdout_writer = std.fs.File.stdout().writer(&buf);
    const stdout = &stdout_writer.interface;

    try stdout.print("DCMTK version: {s}\n", .{zdicom.versionString()});

    var args = std.process.args();
    _ = args.next(); // skip program name
    const path = args.next() orelse {
        try stdout.print("Usage: zdicom <dicom-file>\n", .{});
        try stdout.flush();
        return;
    };

    const ff = try zdicom.FileFormat.init();
    defer ff.deinit();
    try ff.loadFile(path);

    const ds = try ff.getDataset();

    const fields = .{
        .{ "Patient Name", 0x0010, 0x0010 },
        .{ "Modality", 0x0008, 0x0060 },
        .{ "SOP Class UID", 0x0008, 0x0016 },
    };

    inline for (fields) |f| {
        const val = ds.getString(f[1], f[2]) catch "(not found)";
        try stdout.print("{s}: {s}\n", .{ f[0], val });
    }

    // Derive .jpg output path from input: "foo.dcm" → "foo.jpg"
    const stem = if (std.mem.lastIndexOfScalar(u8, path, '.')) |dot| path[0..dot] else path;
    var jpg_buf: [4096]u8 = undefined;
    const jpg_path = std.fmt.bufPrintZ(&jpg_buf, "{s}.jpg", .{stem}) catch {
        try stdout.print("Error: output path too long\n", .{});
        try stdout.flush();
        return;
    };

    ff.writeJpeg(jpg_path, 90) catch |err| {
        try stdout.print("JPEG export failed: {}\n", .{err});
        try stdout.flush();
        return;
    };
    try stdout.print("Wrote JPEG: {s}\n", .{jpg_path});

    try stdout.flush();
}
