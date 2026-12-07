const std = @import("std");

//Zip constants
const EOCD_SIGNATURE = 0x06054b50;
const CD_SIGNATURE = 0x02014b50;
const EOCD_SIZE = 22;
const CD_HEADER_SIZE = 46;

const EOCD = struct {
    signature: u32,
    disk_num: u16,
    disk_start: u16,
    num_entries_disk: u16,
    num_entries_total: u16,
    cd_size: u32,
    cd_offset: u32,
    comment_length: u16,
};

const CentralDirectoryHeader = struct {
    signature: u32,
    version_made: u16,
    version_needed: u16,
    flags: u16,
    method: u16,
    mod_time: u16,
    mod_date: u16,
    crc32: u32,
    compressed_size: u32,
    uncompressed_size: u32,
    filename_len: u16,
    extra_len: u16,
    comment_len: u16,
    disk_start: u16,
    internal_attrs: u16,
    external_attrs: u32,
    local_header_offset: u32,
};

comptime {
    var eocd_wire: usize = 0;
    for (std.meta.fields(EOCD)) |f| eocd_wire += @sizeOf(f.type);
    if (eocd_wire != EOCD_SIZE)
        @compileError("EOCD field sizes do not sum to EOCD_SIZE");

    var cd_wire: usize = 0;
    for (std.meta.fields(CentralDirectoryHeader)) |f| cd_wire += @sizeOf(f.type);
    if (cd_wire != CD_HEADER_SIZE)
        @compileError("CentralDirectoryHeader field sizes do not sum to CD_HEADER_SIZE");
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    if (args.len != 2) {
        std.debug.print("Usage: {s} <archive.zip>\n", .{args[0]});
        return;
    }
    const file = try std.Io.Dir.cwd().openFile(init.io, args[1], .{});
    defer file.close(init.io);
    const file_size = (try file.stat(init.io)).size;

    // 1. Smart seek - read the last part of the file
    const search_len = @min(file_size, 65535 + EOCD_SIZE);
    const search_start_pos = file_size - search_len;
    const buffer = try allocator.alloc(u8, search_len);
    defer allocator.free(buffer);
    _ = try file.readPositionalAll(init.io, buffer, search_start_pos);

    // 2. Backward scan for EOCD signature
    
}