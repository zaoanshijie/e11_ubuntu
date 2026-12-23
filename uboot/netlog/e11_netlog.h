/*
 * E11 U-Boot console log mirror over UDP multicast.
 *
 * Every character written by U-Boot proper is also stored in an in-memory
 * ring buffer.  After the Ethernet device has been initialized, buffered
 * output is replayed and subsequent lines are sent to a fixed multicast
 * group / port (no ARP, no DHCP).  Disabled by default: compile with
 * E11_NETLOG=1 and set saved env e11netlog=1 to enable.
 *
 * SPDX-License-Identifier: GPL-2.0+
 */

#ifndef __E11_NETLOG_H
#define __E11_NETLOG_H

#if defined(CONFIG_E11_NETLOG) && !defined(CONFIG_SPL_BUILD)
void e11_netlog_putc(int c);
void e11_netlog_net_ready(void);
void e11_netlog_flush(void);
#else
static inline void e11_netlog_putc(int c) {}
static inline void e11_netlog_net_ready(void) {}
static inline void e11_netlog_flush(void) {}
#endif

#endif /* __E11_NETLOG_H */
