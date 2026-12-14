/*
 * Copyright (c) 2017-2021 The Linux Foundation. All rights reserved.
 * Copyright (c) 2021 Qualcomm Innovation Center, Inc. All rights reserved.
 *
 * Permission to use, copy, modify, and/or distribute this software for
 * any purpose with or without fee is hereby granted, provided that the
 * above copyright notice and this permission notice appear in all
 * copies.
 *
 * THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL
 * WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED
 * WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE
 * AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL
 * DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR
 * PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER
 * TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR
 * PERFORMANCE OF THIS SOFTWARE.
 */

#include "wlan_hdd_includes.h"
#include <linux/netdevice.h>
#include <linux/skbuff.h>
#include <linux/etherdevice.h>
#include <linux/if_ether.h>
#include <linux/debugfs.h>
#include <linux/ctype.h>
#include <cds_sched.h>
#include <cds_utils.h>
#include "wlan_hdd_rx_monitor.h"
#include "ol_txrx.h"
#include "cdp_txrx_mon.h"
#include "ol_tx_raw.h"

void hdd_rx_monitor_callback(ol_osif_vdev_handle context,
				qdf_nbuf_t rxbuf,
				void *rx_status)
{
	struct hdd_adapter *adapter;
	int rxstat;
	struct sk_buff *skb;
	struct sk_buff *skb_next;
	unsigned int cpu_index;
	struct hdd_tx_rx_stats *stats;

	qdf_assert(context);
	qdf_assert(rxbuf);

	adapter = (struct hdd_adapter *)context;
	if (WLAN_HDD_ADAPTER_MAGIC != adapter->magic) {
		QDF_TRACE(QDF_MODULE_ID_HDD_DATA, QDF_TRACE_LEVEL_ERROR,
			"invalid adapter %pK", adapter);
		return;
	}

	cpu_index = wlan_hdd_get_cpu();
	stats = &adapter->hdd_stats.tx_rx_stats;

	/* walk the chain until all are processed */
	skb = (struct sk_buff *)rxbuf;
	while (skb) {
		skb_next = skb->next;
		skb->dev = adapter->dev;

		++stats->per_cpu[cpu_index].rx_packets;
		++adapter->stats.rx_packets;
		adapter->stats.rx_bytes += skb->len;

		/* Remove SKB from internal tracking table before submitting
		 * it to stack
		 */
		qdf_net_buf_debug_release_skb(skb);

		/*
		 * If this is not a last packet on the chain
		 * Just put packet into backlog queue, not scheduling RX sirq
		 */
		if (skb->next) {
			rxstat = netif_rx(skb);
		} else {
			/*
			 * This is the last packet on the chain
			 * Scheduling rx sirq
			 */
			rxstat = netif_rx_ni(skb);
		}

		if (NET_RX_SUCCESS == rxstat)
			++stats->per_cpu[cpu_index].rx_delivered;
		else
			++stats->per_cpu[cpu_index].rx_refused;

		skb = skb_next;
	}
}

void hdd_monitor_set_rx_monitor_cb(struct ol_txrx_ops *txrx,
				ol_txrx_rx_mon_fp rx_monitor_cb)
{
	txrx->rx.mon = rx_monitor_cb;
}

int hdd_enable_monitor_mode(struct net_device *dev)
{
	void *soc = cds_get_context(QDF_MODULE_ID_SOC);
	uint8_t vdev_id;

	hdd_enter_dev(dev);

	vdev_id = cdp_get_mon_vdev_from_pdev(soc, OL_TXRX_PDEV_ID);
	if (vdev_id < 0)
		return -EINVAL;

	return cdp_set_monitor_mode(soc, vdev_id, false);
}

int hdd_disable_monitor_mode(void)
{
	void *soc = cds_get_context(QDF_MODULE_ID_SOC);

	return cdp_reset_monitor_mode(soc, OL_TXRX_PDEV_ID, false);
}

static struct dentry *g_wcn3990_raw_tx_dentry;

/*
 * hdd_wcn3990_raw_tx_debugfs_write - debugfs write handler for raw TX
 *
 * Accepts a hex-encoded 802.11 frame and submits it through the
 * WCN3990 raw TX adapter. Format:
 *   <vdev_id_hex> <no_encrypt:0|1> <no_aggr:0|1> <hex_frame_bytes>
 *
 * Example: echo "00 0 1 aabbccdd..." > /sys/kernel/debug/wcn3990_raw_tx
 *
 * This is a debug/diagnostic interface only. Raw TX is gated behind the
 * runtime enable switch (wcn3990_raw_tx_enable) and rate limiting.
 */
static ssize_t hdd_wcn3990_raw_tx_debugfs_write(struct file *filp,
						const char __user *ubuf,
						size_t count, loff_t *ppos)
{
	struct wcn3990_raw_tx_adapter *adapter;
	char *buf, *cursor;
	uint8_t vdev_id = 0;
	bool no_encrypt = false;
	bool no_aggr = false;
	uint8_t frame[WCN3990_RAW_TX_MAX_FRAME_SIZE];
	uint16_t frame_len = 0;
	int ret;
	int i;

	adapter = wcn3990_raw_tx_get_adapter();
	if (!adapter || wcn3990_raw_tx_is_enabled(adapter) != 0)
		return -ENODEV;

	if (count == 0 || count > 4096)
		return -EINVAL;

	buf = kmalloc(count + 1, GFP_KERNEL);
	if (!buf)
		return -ENOMEM;

	if (copy_from_user(buf, ubuf, count)) {
		kfree(buf);
		return -EFAULT;
	}
	buf[count] = '\0';

	/* Parse: vdev_id no_encrypt no_aggr <hex bytes...> */
	cursor = strsep(&buf, " \t\n");
	if (!cursor || kstrtou8(cursor, 16, &vdev_id) != 0) {
		kfree(buf);
		return -EINVAL;
	}

	cursor = strsep(&buf, " \t\n");
	if (!cursor || kstrtobool(cursor, &no_encrypt) != 0) {
		kfree(buf);
		return -EINVAL;
	}

	cursor = strsep(&buf, " \t\n");
	if (!cursor || kstrtobool(cursor, &no_aggr) != 0) {
		kfree(buf);
		return -EINVAL;
	}

	/* Parse hex frame bytes */
	while ((cursor = strsep(&buf, " \t\n")) != NULL) {
		unsigned int byte;
		if (*cursor == '\0')
			continue;
		if (frame_len >= WCN3990_RAW_TX_MAX_FRAME_SIZE) {
			kfree(buf);
			return -EINVAL;
		}
		if (kstrtouint(cursor, 16, &byte) != 0) {
			kfree(buf);
			return -EINVAL;
		}
		frame[frame_len++] = (uint8_t)byte;
	}

	kfree(buf);

	ret = wcn3990_raw_tx_submit(adapter, vdev_id, frame, frame_len,
				    no_encrypt, no_aggr);
	if (ret != 0)
		return ret;

	return count;
}

static const struct file_operations hdd_wcn3990_raw_tx_fops = {
	.write = hdd_wcn3990_raw_tx_debugfs_write,
};

/*
 * hdd_wcn3990_raw_tx_init - initialize the WCN3990 raw TX subsystem
 *
 * Called during HDD driver initialization. Initializes the raw TX
 * adapter (opt-in is CONFIG_WCN3990_RAW_TX at build time; the debugfs
 * node is write-only, mode 0200), enables it, and creates the debugfs
 * entry.
 *
 * Return: 0 on success
 */
int hdd_wcn3990_raw_tx_init(void)
{
	struct wcn3990_raw_tx_adapter *adapter;
	int ret;

	adapter = wcn3990_raw_tx_get_adapter();
	if (!adapter) {
		ret = wcn3990_raw_tx_early_init();
		if (ret != 0)
			return ret;
		adapter = wcn3990_raw_tx_get_adapter();
		if (!adapter)
			return -ENODEV;
	}

	ret = wcn3990_raw_tx_enable(adapter);
	if (ret != 0)
		return ret;

	g_wcn3990_raw_tx_dentry = debugfs_create_file("wcn3990_raw_tx",
						      0200, NULL, NULL,
						      &hdd_wcn3990_raw_tx_fops);
	if (!g_wcn3990_raw_tx_dentry) {
		wcn3990_raw_tx_disable(adapter);
		return -ENOMEM;
	}

	return 0;
}

/*
 * hdd_wcn3990_raw_tx_exit - cleanup the WCN3990 raw TX subsystem
 */
void hdd_wcn3990_raw_tx_exit(void)
{
	struct wcn3990_raw_tx_adapter *adapter;

	adapter = wcn3990_raw_tx_get_adapter();
	if (!adapter)
		return;

	if (g_wcn3990_raw_tx_dentry) {
		debugfs_remove(g_wcn3990_raw_tx_dentry);
		g_wcn3990_raw_tx_dentry = NULL;
	}

	wcn3990_raw_tx_disable(adapter);
}
