#include "smart.h"
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOCFPlugIn.h>
#include <IOKit/IOKitLib.h>
#include <IOKit/storage/nvme/NVMeSMARTLibExternal.h>

// shortcut: reads only the first SMART-capable NVMe drive, iterate over services to support several
int readSSDStats(SSDStats *out) {
    const void *key = CFSTR(kIOPropertyNVMeSMARTCapableKey), *value = kCFBooleanTrue;
    CFDictionaryRef props = CFDictionaryCreate(NULL, &key, &value, 1,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CFMutableDictionaryRef match = CFDictionaryCreateMutable(NULL, 0,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CFDictionarySetValue(match, CFSTR(kIOPropertyMatchKey), props);
    CFRelease(props);

    io_service_t service = IOServiceGetMatchingService(kIOMainPortDefault, match); // consumes match
    if (!service) return kIOReturnNoDevice;

    IOCFPlugInInterface **plugin = NULL;
    SInt32 score;
    IOReturn err = IOCreatePlugInInterfaceForService(service, kIONVMeSMARTUserClientTypeID,
        kIOCFPlugInInterfaceID, &plugin, &score);
    IOObjectRelease(service);
    if (err) return err;
    if (!plugin) return kIOReturnError;

    IONVMeSMARTInterface **smart = NULL;
    HRESULT hr = (*plugin)->QueryInterface(plugin,
        CFUUIDGetUUIDBytes(kIONVMeSMARTInterfaceID), (LPVOID *)&smart);
    if (hr || !smart) {
        IODestroyPlugInInterface(plugin);
        return kIOReturnUnsupported;
    }

    NVMeSMARTData data = {0};
    err = (*smart)->SMARTReadData(smart, &data);
    (*smart)->Release(smart);
    IODestroyPlugInInterface(plugin);
    if (err) return err;

    out->unitsRead = data.DATA_UNITS_READ[0];
    out->unitsWritten = data.DATA_UNITS_WRITTEN[0];
    out->mediaErrors = data.MEDIA_ERRORS[0];
    out->percentUsed = data.PERCENTAGE_USED;
    out->criticalWarning = data.CRITICAL_WARNING;
    return 0;
}
