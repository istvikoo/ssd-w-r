#include <stdint.h>

typedef struct {
    uint64_t unitsRead;     // 1 unit = 512 000 bytes (NVMe spec)
    uint64_t unitsWritten;
    uint64_t mediaErrors;
    uint8_t percentUsed;
    uint8_t criticalWarning; // bit field, 0 = no warnings (NVMe spec)
} SSDStats;

/// Reads lifetime counters of the internal NVMe SSD. Returns 0 on success, an IOReturn code otherwise.
int readSSDStats(SSDStats *out);
