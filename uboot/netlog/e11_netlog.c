/*
 * E11 U-Boot console log mirror over UDP multicast.
 *
 * - Fixed destination: 239.255.77.77:47777 (UDP), Ethernet 01:00:5e:7f:4d:4d.
 * - Disabled by default: enabled only when the saved U-Boot environment
 *   variable e11netlog is 1 / on / yes / y (set E11_NETLOG=1 at build time).
 * - No ARP / DHCP needed: multicast destination is sent directly.
 * - Logs printed before eth is up (banner, DRAM, relocation, MMC, ...) are
 *   kept in a 32 KiB ring buffer and replayed once the link is ready.
 * - Afterwards every '\n' triggers a flush of complete lines.
 * - SPL / DDR blob / BL31 output happens before U-Boot proper runs and is
 *   not covered by this logger.
 *
 * SPDX-License-Identifier: GPL-2.0+
 */

#include <common.h>
#include <command.h>
#include <net.h>
#include <e11_netlog.h>

#ifndef CONFIG_SPL_BUILD

#define E11_NETLOG_BUF_SIZE	32768	/* must be a power of two */
#define E11_NETLOG_CHUNK	1024	/* max UDP payload per packet */

/* 239.255.77.77 */
#define E11_NETLOG_MCAST_A	239
#define E11_NETLOG_MCAST_B	255
#define E11_NETLOG_MCAST_C	77
#define E11_NETLOG_MCAST_D	77
#define E11_NETLOG_PORT		47777

/* 192.0.2.1 (TEST-NET-1): only used as IP source field, no host needs it */
#define E11_NETLOG_SRC_IP	0xC0000201U

#define E11_NETLOG_MAGIC	0x4531314CU /* "E11L" */

struct e11_netlog_state {
	u32 magic;
	u32 head;
	u32 tail;
	u32 count;
	u32 dropped;
	u32 net_ready;
	u32 busy;
	u32 disabled;
	char buf[E11_NETLOG_BUF_SIZE];
};

/*
 * Keep this state in .data, not .bss: board_init_f (banner, DRAM size,
 * relocation offset) prints before relocation, and .data is copied with the
 * U-Boot image during relocation while .bss is cleared.
 */
static struct e11_netlog_state e11_log __attribute__((section(".data"))) = {
	.magic = E11_NETLOG_MAGIC,
};

/* IPv4 multicast 239.255.77.77 -> 01:00:5e:(b & 0x7f):c:d */
static const uchar e11_mcast_mac[6] = {
	0x01, 0x00, 0x5e,
	E11_NETLOG_MCAST_B & 0x7f,
	E11_NETLOG_MCAST_C,
	E11_NETLOG_MCAST_D,
};

static struct in_addr e11_mcast_ip(void)
{
	struct in_addr ip;

	ip.s_addr = htonl(((u32)E11_NETLOG_MCAST_A << 24) |
			  ((u32)E11_NETLOG_MCAST_B << 16) |
			  ((u32)E11_NETLOG_MCAST_C << 8) |
			  (u32)E11_NETLOG_MCAST_D);
	return ip;
}

static int e11_netlog_env_enabled(void)
{
	const char *v = env_get("e11netlog");

	if (!v)
		return 0;
	return !strcmp(v, "1") || !strcmp(v, "on") ||
	       !strcmp(v, "yes") || !strcmp(v, "y");
}

void e11_netlog_putc(int c)
{
	struct e11_netlog_state *l = &e11_log;

	if (l->magic != E11_NETLOG_MAGIC || l->busy)
		return;

	/* drop the oldest byte when the ring is full */
	if (l->count >= E11_NETLOG_BUF_SIZE) {
		l->tail = (l->tail + 1) & (E11_NETLOG_BUF_SIZE - 1);
		l->count--;
		l->dropped++;
	}

	l->buf[l->head] = (char)c;
	l->head = (l->head + 1) & (E11_NETLOG_BUF_SIZE - 1);
	l->count++;

	if (c == '\n' && l->net_ready)
		e11_netlog_flush();
}

void e11_netlog_flush(void)
{
	struct e11_netlog_state *l = &e11_log;
	struct in_addr dst = e11_mcast_ip();
	uchar *pkt;
	u32 n, i;

	if (l->magic != E11_NETLOG_MAGIC || !l->net_ready || l->busy)
		return;
	if (!l->count || !net_tx_packet)
		return;

	l->busy = 1;
	while (l->count) {
		n = l->count > E11_NETLOG_CHUNK ? E11_NETLOG_CHUNK : l->count;
		pkt = (uchar *)net_tx_packet + net_eth_hdr_size() +
		      IP_UDP_HDR_SIZE;
		for (i = 0; i < n; i++) {
			pkt[i] = (uchar)l->buf[l->tail];
			l->tail = (l->tail + 1) & (E11_NETLOG_BUF_SIZE - 1);
			l->count--;
		}
		/* multicast destination: sent directly, no ARP */
		net_send_udp_packet((uchar *)e11_mcast_mac, dst,
				    E11_NETLOG_PORT, E11_NETLOG_PORT, n);
	}
	l->busy = 0;
}

static void e11_netlog_init_and_flush(void)
{
	struct e11_netlog_state *l = &e11_log;
	static const u8 fallback_mac[6] = {
		0x02, 0xe1, 0x1b, 0x00, 0x00, 0x01
	};

	if (l->magic != E11_NETLOG_MAGIC || l->net_ready || l->disabled)
		return;

	if (!e11_netlog_env_enabled()) {
		l->disabled = 1;
		l->head = l->tail = l->count = 0;
		return;
	}

	net_init();
	net_ip.s_addr = htonl(E11_NETLOG_SRC_IP);
	if (!is_valid_ethaddr(net_ethaddr))
		memcpy(net_ethaddr, fallback_mac, 6);

	/*
	 * First call starts the MAC/PHY and waits for link (usually 1-3 s,
	 * can fail when no cable is attached).  On failure the buffered log
	 * is kept and "netlog flush" can retry later.
	 */
	if (eth_init() < 0)
		return;

	l->net_ready = 1;
	e11_netlog_flush();
}

void e11_netlog_net_ready(void)
{
	e11_netlog_init_and_flush();
}

static int do_netlog(cmd_tbl_t *cmdtp, int flag, int argc,
		     char * const argv[])
{
	struct e11_netlog_state *l = &e11_log;

	if (argc > 1 && !strcmp(argv[1], "flush")) {
		if (!l->net_ready)
			e11_netlog_init_and_flush();
		if (l->net_ready)
			e11_netlog_flush();
		if (!l->net_ready)
			printf("netlog: link not ready, %u bytes buffered\n",
			       l->count);
		return 0;
	}

	printf("netlog: %s (%s), %u bytes buffered, %u dropped, dst %u.%u.%u.%u:%u\n",
	       l->disabled ? "disabled" : (l->net_ready ? "ready" : "not ready"),
	       e11_netlog_env_enabled() ? "e11netlog=on" : "e11netlog=off",
	       l->count, l->dropped,
	       E11_NETLOG_MCAST_A, E11_NETLOG_MCAST_B,
	       E11_NETLOG_MCAST_C, E11_NETLOG_MCAST_D, E11_NETLOG_PORT);
	return 0;
}

U_BOOT_CMD(
	netlog, 2, 1, do_netlog,
	"E11 U-Boot log mirror over UDP multicast",
	"flush - send buffered log to 239.255.77.77:47777"
);

#endif /* !CONFIG_SPL_BUILD */
