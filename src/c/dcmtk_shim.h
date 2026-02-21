#ifndef DCMTK_SHIM_H
#define DCMTK_SHIM_H

#ifdef __cplusplus
extern "C" {
#endif

typedef struct DcmtkFileFormat DcmtkFileFormat;
typedef struct DcmtkDataset DcmtkDataset;

typedef enum {
    DCMTK_OK = 0,
    DCMTK_ERROR_LOAD_FAILED,
    DCMTK_ERROR_NULL_PTR,
    DCMTK_ERROR_TAG_NOT_FOUND,
    DCMTK_ERROR_IMAGE_INVALID,
    DCMTK_ERROR_JPEG_FAILED,
} DcmtkStatus;

const char *dcmtk_version_string(void);

DcmtkFileFormat *dcmtk_file_format_new(void);
void dcmtk_file_format_free(DcmtkFileFormat *ff);
DcmtkStatus dcmtk_file_format_load(DcmtkFileFormat *ff, const char *path);

DcmtkDataset *dcmtk_file_format_get_dataset(DcmtkFileFormat *ff);

DcmtkStatus dcmtk_dataset_get_string(DcmtkDataset *ds, unsigned short group,
                                      unsigned short element,
                                      const char **out_value);

DcmtkStatus dcmtk_file_format_write_jpeg(DcmtkFileFormat *ff, const char *path, int quality);

#ifdef __cplusplus
}
#endif

#endif /* DCMTK_SHIM_H */
