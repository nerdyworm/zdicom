const std = @import("std");
const c = @cImport(@cInclude("dcmtk_shim.h"));

pub const Status = enum(c_uint) {
    ok = c.DCMTK_OK,
    load_failed = c.DCMTK_ERROR_LOAD_FAILED,
    null_ptr = c.DCMTK_ERROR_NULL_PTR,
    tag_not_found = c.DCMTK_ERROR_TAG_NOT_FOUND,
    image_invalid = c.DCMTK_ERROR_IMAGE_INVALID,
    jpeg_failed = c.DCMTK_ERROR_JPEG_FAILED,
};

fn statusFromC(raw: c_uint) Status {
    return std.meta.intToEnum(Status, raw) catch .load_failed;
}

pub const Dataset = struct {
    handle: *c.DcmtkDataset,

    pub fn getString(self: Dataset, group: u16, element: u16) ![:0]const u8 {
        var ptr: [*c]const u8 = null;
        const rc = statusFromC(c.dcmtk_dataset_get_string(self.handle, group, element, &ptr));
        if (rc != .ok) return error.TagNotFound;
        return std.mem.sliceTo(ptr, 0);
    }
};

pub const FileFormat = struct {
    handle: *c.DcmtkFileFormat,

    pub fn init() !FileFormat {
        const h = c.dcmtk_file_format_new() orelse return error.OutOfMemory;
        return .{ .handle = h };
    }

    pub fn deinit(self: FileFormat) void {
        c.dcmtk_file_format_free(self.handle);
    }

    pub fn loadFile(self: FileFormat, path: [:0]const u8) !void {
        const rc = statusFromC(c.dcmtk_file_format_load(self.handle, path.ptr));
        if (rc != .ok) return error.LoadFailed;
    }

    pub fn getDataset(self: FileFormat) !Dataset {
        const h = c.dcmtk_file_format_get_dataset(self.handle) orelse return error.NullDataset;
        return .{ .handle = h };
    }

    pub fn writeJpeg(self: FileFormat, path: [:0]const u8, quality: u7) !void {
        const rc = statusFromC(c.dcmtk_file_format_write_jpeg(self.handle, path.ptr, @intCast(quality)));
        if (rc != .ok) return switch (rc) {
            .image_invalid => error.ImageInvalid,
            .jpeg_failed => error.JpegFailed,
            else => error.JpegFailed,
        };
    }
};

pub fn versionString() [:0]const u8 {
    return std.mem.sliceTo(c.dcmtk_version_string(), 0);
}

test "version string is not empty" {
    const ver = versionString();
    try std.testing.expect(ver.len > 0);
}
