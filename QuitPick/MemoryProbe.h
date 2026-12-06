#ifndef QUITPICK_MEMORY_PROBE_H
#define QUITPICK_MEMORY_PROBE_H

#include <stdint.h>

/// Physical footprint of one process, the figure Activity Monitor calls Memory.
/// Returns 0 on success. Reads it through libproc, which does not need extra privileges.
int qp_physical_footprint(int pid, uint64_t *out_bytes);

/// Installed RAM and an Activity Monitor-style "memory used" total
/// (app memory + wired + compressed). Returns 0 on success.
int qp_memory_counts(uint64_t *used_out, uint64_t *total_out);

/// Raw `kern.memorystatus_vm_pressure_level`, or -1 if it cannot be read.
int qp_pressure_level(void);

#endif
