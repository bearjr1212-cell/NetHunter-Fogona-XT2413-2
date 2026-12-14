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

#ifndef _OL_TX_RAW__H_
#define _OL_TX_RAW__H_

#include <qdf_nbuf.h>
#include <qdf_lock.h>
#include <qdf_atomic.h>
#include <qdf_time.h>
#include <cdp_txrx_cmn.h>
#include <cdp_txrx_handle.h>

/*
 * WCN3990 Fogona raw 802.11 TX adapter.
 *
 * Provides a firmware-supported raw data-frame TX path through the
 * legacy OL datapath (ol_tx_non_std_ll -> htt_tx_desc_type with
 * htt_pkt_type_raw). Frames are routed via a valid non-monitor vdev
 * (e.g. wlan0), never through the monitor netdev directly, per the
 * QCACLD source warning that TX in global monitor mode can assert
 * the target.
 */

/* Raw TX adapter state */
enum wcn3990_raw_tx_state {
	WCN3990_RAW_TX_DISABLED = 0,
	WCN3990_RAW_TX_ENABLED  = 1,
};

/* Rate limiting: max frames per rate-limit interval */
#define WCN3990_RAW_TX_MAX_FRAMES_PER_INTERVAL   50
/* Rate limit interval in milliseconds */
#define WCN3990_RAW_TX_RATE_LIMIT_MS             1000
/* Maximum raw frame size (802.11 header + payload, no FCS) */
#define WCN3990_RAW_TX_MAX_FRAME_SIZE            2346
/* Minimum raw frame size (802.11 header only) */
#define WCN3990_RAW_TX_MIN_FRAME_SIZE            24

struct wcn3990_raw_tx_stats {
	qdf_atomic_t enabled;
	qdf_atomic_t tx_requests;
	qdf_atomic_t tx_rejected_invalid;
	qdf_atomic_t tx_rejected_rate;
	qdf_atomic_t tx_rejected_no_vdev;
	qdf_atomic_t tx_submitted;
	qdf_atomic_t tx_completed;
	qdf_atomic_t tx_failed;
	qdf_atomic_t rate_limited_drops;
};

/* Per-adapter context */
struct wcn3990_raw_tx_adapter {
	enum wcn3990_raw_tx_state state;
	struct qdf_lock lock;
	qdf_atomic_t frame_count;
	qdf_atomic_t interval_start;
	struct wcn3990_raw_tx_stats stats;
	uint8_t default_vdev_id;
	bool rate_limit_enabled;
	bool frame_validation_enabled;
};

/* Public API */

int wcn3990_raw_tx_init(struct wcn3990_raw_tx_adapter *adapter,
			uint8_t default_vdev_id);

void wcn3990_raw_tx_deinit(struct wcn3990_raw_tx_adapter *adapter);

int wcn3990_raw_tx_enable(struct wcn3990_raw_tx_adapter *adapter);

int wcn3990_raw_tx_disable(struct wcn3990_raw_tx_adapter *adapter);

int wcn3990_raw_tx_is_enabled(struct wcn3990_raw_tx_adapter *adapter);

/*
 * wcn3990_raw_tx_get_adapter - get the global raw TX adapter instance
 *
 * Return: pointer to the global adapter, or NULL if not initialized
 */
struct wcn3990_raw_tx_adapter *wcn3990_raw_tx_get_adapter(void);

/*
 * wcn3990_raw_tx_early_init - initialize the global raw TX adapter
 * (default vdev 0). Called lazily by the HDD debugfs init path.
 *
 * Return: 0 on success
 */
int wcn3990_raw_tx_early_init(void);

/* wcn3990_raw_tx_early_exit - deinitialize the global raw TX adapter */
void wcn3990_raw_tx_early_exit(void);

/*
 * wcn3990_raw_tx_submit - submit a raw 802.11 frame for transmission
 * @adapter: raw TX adapter context
 * @vdev_id: target vdev id (must be a valid non-monitor vdev)
 * @data: raw 802.11 frame buffer (must include MAC header)
 * @len: frame length in bytes
 * @no_encrypt: do not encrypt the frame
 * @no_aggr: do not aggregate the frame
 *
 * Return: 0 on success, negative errno on failure
 */
int wcn3990_raw_tx_submit(struct wcn3990_raw_tx_adapter *adapter,
			  uint8_t vdev_id, const uint8_t *data,
			  uint16_t len, bool no_encrypt, bool no_aggr);

/*
 * wcn3990_raw_tx_get_stats - copy adapter statistics
 */
void wcn3990_raw_tx_get_stats(struct wcn3990_raw_tx_adapter *adapter,
			      struct wcn3990_raw_tx_stats *stats);

/*
 * wcn3990_raw_tx_validate_frame - validate an 802.11 raw frame
 * @data: frame buffer
 * @len: frame length
 *
 * Return: 0 if valid, negative errno if invalid
 */
int wcn3990_raw_tx_validate_frame(const uint8_t *data, uint16_t len);

#endif /* _OL_TX_RAW__H_ */
