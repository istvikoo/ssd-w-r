#include <stdint.h>

typedef struct {
    uint64_t unitsRead;     // 1 unit = 512 000 bytes (NVMe spec)
    uint64_t unitsWritten;
    uint8_t percentUsed;
} SSDStats;

/// Reads lifetime counters of the internal NVMe SSD. Returns 0 on success, an IOReturn code otherwise.
int readSSDStats(SSDStats *out);
