#include "MemoryProbe.h"

#include <libproc.h>
#include <mach/mach.h>
#include <mach/vm_statistics.h>
#include <string.h>
#include <sys/resource.h>
#include <sys/sysctl.h>

int qp_physical_footprint(int pid, uint64_t *out_bytes) {
    if (out_bytes == NULL || pid <= 0) {
        return -1;
    }

    struct rusage_info_v0 info;
    memset(&info, 0, sizeof(info));
    if (proc_pid_rusage(pid, RUSAGE_INFO_V0, (rusage_info_t *)&info) != 0) {
        return -1;
    }

    *out_bytes = info.ri_phys_footprint;
    return 0;
}

int qp_memory_counts(uint64_t *used_out, uint64_t *total_out) {
    if (used_out == NULL || total_out == NULL) {
        return -1;
    }

    mach_port_t host = mach_host_self();
    vm_size_t page_size = 0;
    kern_return_t page_result = host_page_size(host, &page_size);

    vm_statistics64_data_t stats;
    memset(&stats, 0, sizeof(stats));
    mach_msg_type_number_t count = HOST_VM_INFO64_COUNT;
    kern_return_t stats_result = host_statistics64(
        host,
        HOST_VM_INFO64,
        (host_info64_t)&stats,
        &count
    );
    mach_port_deallocate(mach_task_self(), host);

    if (page_result != KERN_SUCCESS || stats_result != KERN_SUCCESS || page_size == 0) {
        return -1;
    }

    // App memory is internal pages minus reclaimable ones, plus wired and
    // compressed memory. This is a readout only.
    uint64_t internal_pages = stats.internal_page_count;
    uint64_t reclaimable_pages = stats.purgeable_count;
    uint64_t pages = (uint64_t)stats.wire_count + (uint64_t)stats.compressor_page_count;
    if (internal_pages > reclaimable_pages) {
        pages += internal_pages - reclaimable_pages;
    }
    *used_out = pages * (uint64_t)page_size;

    uint64_t total = 0;
    size_t length = sizeof(total);
    int name[2] = { CTL_HW, HW_MEMSIZE };
    if (sysctl(name, 2, &total, &length, NULL, 0) != 0 || total == 0) {
        return -1;
    }
    *total_out = total;
    return 0;
}

int qp_pressure_level(void) {
    int32_t level = 0;
    size_t size = sizeof(level);
    if (sysctlbyname("kern.memorystatus_vm_pressure_level", &level, &size, NULL, 0) != 0) {
        return -1;
    }
    return (int)level;
}
