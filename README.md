# zdicom

Experiment wrapping DCMTK in Zig via a small C shim. Reads DICOM tags and exports pixel data as JPEG.

## Usage

```
zig build run -- somefile.dcm
```

## Dependencies

- DCMTK
- libjpeg-turbo
