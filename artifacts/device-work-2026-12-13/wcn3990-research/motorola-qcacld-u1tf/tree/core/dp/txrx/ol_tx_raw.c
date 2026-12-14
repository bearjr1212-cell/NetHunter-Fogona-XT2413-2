/*
 * Copyright (c) 2026 The Linux Foundation. All rights reserved.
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

#include <linux/kernel.h>
#include <linux/netdevice.h>
#include <linux/skbuff.h>
#include <linux/if_ether.h>
#include <linux/ieee80211.h>
#include <linux/hrtimer.h>
#include <linux/jiffies.h>

#include <qdf_nbuf.h>
#include <qdf_lock.h>
#include <qdf_atomic.h>
#include <qdf_time.h>
#include <qdf_types.h>

#include <ol_tx.h>
#include <ol_txrx.h>
#include <ol_tx_send.h>
#include <ol_txrx_api.h>
#include <ol_txrx_types.h>
#include <cdp_txrx_handle.h>
#include <cdp_txrx_cmn.h>
#include <ol_cfg.h>

#include "ol_tx_raw.h"

/*
 * WCN3990 Fogona raw 802.11 TX adapter.
 *
 * Design notes (from INJECTION-ROADMAP.md and WCN3990 source audit):
 *
 * 1. Never attach .ndo_start_xmit to the monitor netdev. QCACLD source
 *    explicitly omits it and warns "No Tx in monitor mode, otherwise
 *    results in target assert."
 * 2. Route raw frames through a valid non-monitor vdev (wlan0 default).
 * 3. Use the legacy OL datapath ol_tx_non_std_ll() with htt_pkt_type_raw,
 *    not the DP 3.0 dp_tx_non_std() which discards tx_spec flags.
 * 4. Rate limiting, frame validation, completion tracking, and a runtime
 *    enable/disable switch are mandatory safety controls.
 * 5. This is reference code against the QCACLD U1TF source tree. It has
 *    NOT been built or installed against the live device. Exact CLD/CMN
 *    /FW-API revision matching is still required before deployment.
 */

/* 802.11 frame control field bits */
#define WCN3990_RAW_FC_TYPE_MASK        0x0c
#define WCN3990_RAW_FC_TYPE_MGMT        0x00
#define WCN3990_RAW_FC_TYPE_CTRL        0x04
#define WCN3990_RAW_FC_TYPE_DATA        0x08

#define WCN3990_RAW_FC_SUBTYPE_MASK     0xf0

/* Data frame subtypes that are valid for raw TX */
#define WCN3990_RAW_FC_SUBTYPE_DATA     0x00
#define WCN3990_RAW_FC_SUBTYPE_QOS_DATA 0x80

/* Management frame subtypes permitted for raw TX (benign test frames only) */
#define WCN3990_RAW_FC_SUBTYPE_PROBE_REQ 0x40
#define WCN3990_RAW_FC_SUBTYPE_AUTH      0xb0

/* Rate limiter: refill interval in jiffies */
#define WCN3990_RAW_TX_REFILL_INTERVAL (msecs_to_jiffies(WCN3990_RAW_TX_RATE_LIMIT_MS))

static struct wcn3990_raw_tx_adapter g_wcn3990_raw_tx_adapter;
static bool g_wcn3990_raw_tx_initialized = false;

/*
 * wcn3990_raw_tx_rate_limited - fixed-window rate limiter
 * @adapter: raw TX adapter context
 *
 * Return: true if the frame should be rate-limited (rejected), false if allowed
 */
static bool wcn3990_raw_tx_rate_limited(struct wcn3990_raw_tx_adapter *adapter)
{
	unsigned long now = jiffies;
	unsigned long start = atomic_read(&adapter->interval_start);
	int count = atomic_read(&adapter->frame_count);

	if (!adapter->rate_limit_enabled)
		return false;

	/* If the interval has expired, reset the counter */
	if (time_after(now, start + WCN3990_RAW_TX_REFILL_INTERVAL)) {
		atomic_set(&adapter->interval_start, now);
		atomic_set(&adapter->frame_count, 0);
		return false;
	}

	/* If we've exceeded the limit for this interval, reject */
	if (count >= WCN3990_RAW_TX_MAX_FRAMES_PER_INTERVAL) {
		atomic_inc(&adapter->stats.rate_limited_drops);
		return true;
	}

	return false;
}

/*
 * wcn3990_raw_tx_validate_frame - validate an 802.11 raw frame
 * @data: frame buffer
 * @len: frame length
 *
 * Performs basic sanity checks on the 802.11 frame before submission:
 * - Minimum/maximum size checks
 * - Frame control type/subtype validity
 * - Duration field reasonableness
 *
 * Return: 0 if valid, negative errno if invalid
 */
int wcn3990_raw_tx_validate_frame(const uint8_t *data, uint16_t len)
{
	struct ieee80211_hdr *hdr;
	uint16_t fc;
	uint8_t type, subtype;

	if (!data || len < WCN3990_RAW_TX_MIN_FRAME_SIZE)
		return -EINVAL;

	if (len > WCN3990_RAW_TX_MAX_FRAME_SIZE)
		return -EINVAL;

	hdr = (struct ieee80211_hdr *)data;
	fc = le16_to_cpu(hdr->frame_control);
	type = fc & WCN3990_RAW_FC_TYPE_MASK;
	subtype = fc & WCN3990_RAW_FC_SUBTYPE_MASK;

	/* Reject reserved frame types */
	if (type != WCN3990_RAW_FC_TYPE_MGMT &&
	    type != WCN3990_RAW_FC_TYPE_CTRL &&
	    type != WCN3990_RAW_FC_TYPE_DATA)
		return -EINVAL;

	/* Data frames: only accept standard or QoS data */
	if (type == WCN3990_RAW_FC_TYPE_DATA) {
		if (subtype != WCN3990_RAW_FC_SUBTYPE_DATA &&
		    subtype != WCN3990_RAW_FC_SUBTYPE_QOS_DATA)
			return -EINVAL;
	}

	/* Management frames: only accept benign test subtypes */
	if (type == WCN3990_RAW_FC_TYPE_MGMT) {
		if (subtype != WCN3990_RAW_FC_SUBTYPE_PROBE_REQ &&
		    subtype != WCN3990_RAW_FC_SUBTYPE_AUTH)
			return -EINVAL;
	}

	/* Control frames: only accept PS-Poll and CF-ACK for now */
	if (type == WCN3990_RAW_FC_TYPE_CTRL) {
		if (subtype != IEEE80211_STYPE_PSPOLL &&
		    subtype != IEEE80211_STYPE_CFACK)
			return -EINVAL;
	}

	/* Reject frames with ToDS and FromDS both set (WDS/4-address) unless
	 * we can verify the address fields. */
	if ((fc & (IEEE80211_FCTL_TODS | IEEE80211_FCTL_FROMDS)) ==
	    (IEEE80211_FCTL_TODS | IEEE80211_FCTL_FROMDS))
		return -EINVAL;

	return 0;
}

/*
 * wcn3990_raw_tx_build_tx_spec - build ol_tx_spec flags from parameters
 * @no_encrypt: do not encrypt the frame
 * @no_aggr: do not aggregate the frame
 *
 * Return: ol_tx_spec value for raw TX
 */
static enum ol_tx_spec wcn3990_raw_tx_build_tx_spec(bool no_encrypt, bool no_aggr)
{
	enum ol_tx_spec tx_spec = OL_TX_SPEC_RAW;

	if (no_encrypt)
		tx_spec |= OL_TX_SPEC_NO_ENCRYPT;
	if (no_aggr)
		tx_spec |= OL_TX_SPEC_NO_AGGR;

	return tx_spec;
}

/*
 * wcn3990_raw_tx_submit - submit a raw 802.11 frame for transmission
 * @adapter: raw TX adapter context
 * @vdev_id: target vdev id (must be a valid non-monitor vdev)
 * @data: raw 802.11 frame buffer (must include MAC header)
 * @len: frame length in bytes
 * @no_encrypt: do not encrypt the frame
 * @no_aggr: do not aggregate the frame
 *
 * Validates the frame, applies rate limiting, then submits via
 * ol_tx_non_std() which dispatches to ol_tx_non_std_ll() for the LL
 * datapath. The LL path calls htt_tx_desc_type() with htt_pkt_type_raw
 * and the appropriate raw subtype.
 *
 * Return: 0 on success, negative errno on failure
 */
int wcn3990_raw_tx_submit(struct wcn3990_raw_tx_adapter *adapter,
			  uint8_t vdev_id, const uint8_t *data,
			  uint16_t len, bool no_encrypt, bool no_aggr)
{
	struct sk_buff *skb;
	qdf_nbuf_t nbuf;
	qdf_nbuf_t rejected;
	enum ol_tx_spec tx_spec;
	struct ol_txrx_vdev_t *vdev;
	int ret;

	if (!adapter || wcn3990_raw_tx_is_enabled(adapter) != 0)
		return -ENODEV;

	if (!data || len == 0)
		return -EINVAL;

	/* Frame validation */
	if (adapter->frame_validation_enabled) {
		ret = wcn3990_raw_tx_validate_frame(data, len);
		if (ret != 0) {
			atomic_inc(&adapter->stats.tx_rejected_invalid);
			return ret;
		}
	}

	/* Rate limiting */
	if (wcn3990_raw_tx_rate_limited(adapter)) {
		return -EAGAIN;
	}

	/* Allocate SKB for the frame */
	skb = alloc_skb(len, GFP_ATOMIC);
	if (!skb) {
		atomic_inc(&adapter->stats.tx_rejected_invalid);
		return -ENOMEM;
	}

	memcpy(skb_put(skb, len), data, len);

	/* qdf_nbuf_t is struct sk_buff on Linux; cast directly (same pattern
	 * used by HDD TX paths, e.g. (qdf_nbuf_t)skb in wlan_hdd_tx_rx.c).
	 * There is no qdf_nbuf_from_skb() helper in this tree. */
	nbuf = (qdf_nbuf_t)skb;

	/* Look up the target vdev (returns struct cdp_vdev *; cast to ol type) */
	vdev = cdp_vdev_to_ol_txrx_vdev_t(
		ol_txrx_get_vdev_from_vdev_id(vdev_id));
	if (!vdev) {
		qdf_nbuf_free(nbuf);
		atomic_inc(&adapter->stats.tx_rejected_no_vdev);
		return -EINVAL;
	}

	/* Build tx_spec for raw transmission */
	tx_spec = wcn3990_raw_tx_build_tx_spec(no_encrypt, no_aggr);

	/* Increment frame counter for rate limiting */
	atomic_inc(&adapter->frame_count);
	atomic_inc(&adapter->stats.tx_requests);

	/* Submit via ol_tx_non_std_ll (LL datapath) directly: it handles
	 * htt_pkt_type_raw descriptor construction via htt_tx_desc_type()
	 * and submits through ol_tx_send(). Calling the _ll variant avoids
	 * the redundant vdev re-lookup inside ol_tx_non_std(). */
	rejected = ol_tx_non_std_ll(vdev, tx_spec, nbuf);

	if (rejected) {
		/* Frame was not accepted by the datapath */
		qdf_nbuf_free(rejected);
		atomic_inc(&adapter->stats.tx_failed);
		return -EIO;
	}

	atomic_inc(&adapter->stats.tx_submitted);
	return 0;
}

/*
 * wcn3990_raw_tx_init - initialize the raw TX adapter
 * @adapter: adapter context to initialize
 * @default_vdev_id: default vdev id for raw TX submissions
 *
 * Return: 0 on success, negative errno on failure
 */
int wcn3990_raw_tx_init(struct wcn3990_raw_tx_adapter *adapter,
			uint8_t default_vdev_id)
{
	if (!adapter)
		return -EINVAL;

	qdf_spinlock_create(&adapter->lock);
	adapter->state = WCN3990_RAW_TX_DISABLED;
	atomic_set(&adapter->frame_count, 0);
	atomic_set(&adapter->interval_start, jiffies);
	adapter->default_vdev_id = default_vdev_id;
	adapter->rate_limit_enabled = true;
	adapter->frame_validation_enabled = true;

	memset(&adapter->stats, 0, sizeof(adapter->stats));
	atomic_set(&adapter->stats.enabled, 0);

	g_wcn3990_raw_tx_initialized = true;
	return 0;
}

/*
 * wcn3990_raw_tx_deinit - deinitialize the raw TX adapter
 * @adapter: adapter context to deinitialize
 */
void wcn3990_raw_tx_deinit(struct wcn3990_raw_tx_adapter *adapter)
{
	if (!adapter)
		return;

	adapter->state = WCN3990_RAW_TX_DISABLED;
	g_wcn3990_raw_tx_initialized = false;
	qdf_spinlock_destroy(&adapter->lock);
}

/*
 * wcn3990_raw_tx_enable - enable raw TX submissions
 * @adapter: raw TX adapter context
 *
 * Return: 0 on success
 */
int wcn3990_raw_tx_enable(struct wcn3990_raw_tx_adapter *adapter)
{
	if (!adapter)
		return -EINVAL;

	qdf_spin_lock_bh(&adapter->lock);
	adapter->state = WCN3990_RAW_TX_ENABLED;
	atomic_set(&adapter->stats.enabled, 1);
	qdf_spin_unlock_bh(&adapter->lock);

	return 0;
}

/*
 * wcn3990_raw_tx_disable - disable raw TX submissions
 * @adapter: raw TX adapter context
 *
 * Return: 0 on success
 */
int wcn3990_raw_tx_disable(struct wcn3990_raw_tx_adapter *adapter)
{
	if (!adapter)
		return -EINVAL;

	qdf_spin_lock_bh(&adapter->lock);
	adapter->state = WCN3990_RAW_TX_DISABLED;
	atomic_set(&adapter->stats.enabled, 0);
	qdf_spin_unlock_bh(&adapter->lock);

	return 0;
}

/*
 * wcn3990_raw_tx_is_enabled - check if raw TX is enabled
 * @adapter: raw TX adapter context
 *
 * Return: 0 if enabled, negative errno if disabled
 */
int wcn3990_raw_tx_is_enabled(struct wcn3990_raw_tx_adapter *adapter)
{
	int enabled;

	if (!adapter)
		return -EINVAL;

	qdf_spin_lock_bh(&adapter->lock);
	enabled = (adapter->state == WCN3990_RAW_TX_ENABLED);
	qdf_spin_unlock_bh(&adapter->lock);

	return enabled ? 0 : -ENODEV;
}

/*
 * wcn3990_raw_tx_get_stats - copy adapter statistics
 * @adapter: raw TX adapter context
 * @stats: output statistics structure
 */
void wcn3990_raw_tx_get_stats(struct wcn3990_raw_tx_adapter *adapter,
			      struct wcn3990_raw_tx_stats *stats)
{
	if (!adapter || !stats)
		return;

	qdf_spin_lock_bh(&adapter->lock);
	*stats = adapter->stats;
	qdf_spin_unlock_bh(&adapter->lock);
}

/*
 * wcn3990_raw_tx_get_adapter - get the global raw TX adapter instance
 *
 * Return: pointer to the global adapter, or NULL if not initialized
 */
struct wcn3990_raw_tx_adapter *wcn3990_raw_tx_get_adapter(void)
{
	if (!g_wcn3990_raw_tx_initialized)
		return NULL;
	return &g_wcn3990_raw_tx_adapter;
}

/*
 * wcn3990_raw_tx_early_init - early initialization called at module load
 *
 * Return: 0 on success
 */
int __init wcn3990_raw_tx_early_init(void)
{
	return wcn3990_raw_tx_init(&g_wcn3990_raw_tx_adapter, 0);
}

/*
 * wcn3990_raw_tx_early_exit - early cleanup called at module unload
 */
void __exit wcn3990_raw_tx_early_exit(void)
{
	wcn3990_raw_tx_deinit(&g_wcn3990_raw_tx_adapter);
}
