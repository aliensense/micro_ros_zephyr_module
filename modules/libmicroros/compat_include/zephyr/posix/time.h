/*
 * Compatibility header for pinned micro-ROS sources.
 *
 * rcutils' time_unix.c includes <zephyr/posix/time.h> on Zephyr >= 3.1;
 * Zephyr 4.2 removed that header, and the replacement
 * (<zephyr/posix/posix_time.h>) keys its content on POSIX option
 * macros that require the Zephyr POSIX subsystem. libmicroros does
 * not need that subsystem — only clock_gettime() and the CLOCK_* ids
 * — so this header declares them directly and the application links
 * an implementation backed by its own time layer. The CLOCK_* values
 * match the toolchain newlib definitions so either declaration order
 * is consistent. This directory is on the include path of the
 * libmicroros cross-build only (libmicroros.mk).
 */
#ifndef MICROROS_COMPAT_ZEPHYR_POSIX_TIME_H_
#define MICROROS_COMPAT_ZEPHYR_POSIX_TIME_H_

#include <time.h>
#include <sys/types.h>

#ifndef CLOCK_REALTIME
#define CLOCK_REALTIME ((clockid_t) 1)
#endif

#ifndef CLOCK_MONOTONIC
#define CLOCK_MONOTONIC ((clockid_t) 4)
#endif

#ifdef __cplusplus
extern "C" {
#endif

int clock_gettime(clockid_t clock_id, struct timespec *ts);
int clock_settime(clockid_t clock_id, const struct timespec *ts);

#ifdef __cplusplus
}
#endif

#endif /* MICROROS_COMPAT_ZEPHYR_POSIX_TIME_H_ */
