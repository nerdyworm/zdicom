#include "dcmtk_shim.h"

#include "dcmtk/config/osconfig.h"
#include "dcmtk/dcmdata/dctk.h"
#include "dcmtk/dcmimgle/dcmimage.h"

#include <cstdio>
#include <jpeglib.h>

extern "C" {

const char *dcmtk_version_string(void) {
    return OFFIS_DCMTK_VERSION_STRING;
}

DcmtkFileFormat *dcmtk_file_format_new(void) {
    return reinterpret_cast<DcmtkFileFormat *>(new DcmFileFormat());
}

void dcmtk_file_format_free(DcmtkFileFormat *ff) {
    delete reinterpret_cast<DcmFileFormat *>(ff);
}

DcmtkStatus dcmtk_file_format_load(DcmtkFileFormat *ff, const char *path) {
    if (!ff) return DCMTK_ERROR_NULL_PTR;
    auto *real = reinterpret_cast<DcmFileFormat *>(ff);
    OFCondition cond = real->loadFile(path);
    return cond.good() ? DCMTK_OK : DCMTK_ERROR_LOAD_FAILED;
}

DcmtkDataset *dcmtk_file_format_get_dataset(DcmtkFileFormat *ff) {
    if (!ff) return nullptr;
    auto *real = reinterpret_cast<DcmFileFormat *>(ff);
    return reinterpret_cast<DcmtkDataset *>(real->getDataset());
}

DcmtkStatus dcmtk_dataset_get_string(DcmtkDataset *ds, unsigned short group,
                                      unsigned short element,
                                      const char **out_value) {
    if (!ds || !out_value) return DCMTK_ERROR_NULL_PTR;
    auto *real = reinterpret_cast<DcmDataset *>(ds);
    OFString value;
    OFCondition cond = real->findAndGetOFString(DcmTagKey(group, element), value);
    if (cond.bad()) return DCMTK_ERROR_TAG_NOT_FOUND;
    // Return pointer into DCMTK's internal buffer — valid while dataset lives.
    const char *str = nullptr;
    cond = real->findAndGetString(DcmTagKey(group, element), str);
    if (cond.bad() || !str) return DCMTK_ERROR_TAG_NOT_FOUND;
    *out_value = str;
    return DCMTK_OK;
}

DcmtkStatus dcmtk_file_format_write_jpeg(DcmtkFileFormat *ff, const char *path, int quality) {
    if (!ff || !path) return DCMTK_ERROR_NULL_PTR;

    auto *real = reinterpret_cast<DcmFileFormat *>(ff);
    DicomImage image(real, EXS_Unknown);
    if (image.getStatus() != EIS_Normal)
        return DCMTK_ERROR_IMAGE_INVALID;

    const unsigned long width = image.getWidth();
    const unsigned long height = image.getHeight();
    const bool mono = image.isMonochrome();
    const int components = mono ? 1 : 3;
    const J_COLOR_SPACE colorSpace = mono ? JCS_GRAYSCALE : JCS_RGB;

    const void *pixelData = image.getOutputData(8 /* bits */);
    if (!pixelData)
        return DCMTK_ERROR_IMAGE_INVALID;

    FILE *fp = std::fopen(path, "wb");
    if (!fp) return DCMTK_ERROR_JPEG_FAILED;

    struct jpeg_compress_struct cinfo;
    struct jpeg_error_mgr jerr;
    cinfo.err = jpeg_std_error(&jerr);
    jpeg_create_compress(&cinfo);
    jpeg_stdio_dest(&cinfo, fp);

    cinfo.image_width = static_cast<JDIMENSION>(width);
    cinfo.image_height = static_cast<JDIMENSION>(height);
    cinfo.input_components = components;
    cinfo.in_color_space = colorSpace;
    jpeg_set_defaults(&cinfo);
    jpeg_set_quality(&cinfo, quality, TRUE);

    jpeg_start_compress(&cinfo, TRUE);
    const JDIMENSION row_stride = static_cast<JDIMENSION>(width * components);
    const auto *raw = static_cast<const unsigned char *>(pixelData);
    while (cinfo.next_scanline < cinfo.image_height) {
        const unsigned char *row = raw + cinfo.next_scanline * row_stride;
        auto *row_ptr = const_cast<unsigned char *>(row);
        jpeg_write_scanlines(&cinfo, &row_ptr, 1);
    }

    jpeg_finish_compress(&cinfo);
    jpeg_destroy_compress(&cinfo);
    std::fclose(fp);
    return DCMTK_OK;
}

} // extern "C"
