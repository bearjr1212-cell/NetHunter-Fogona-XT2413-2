#include <arpa/inet.h>
#include <errno.h>
#include <net/if.h>
#include <linux/if_packet.h>
#include <linux/if_ether.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

int main(void) {
    const char *ifname = "wlan0";
    unsigned char frame[] = {
        /* Minimal radiotap header: version 0, length 8, no present fields. */
        0x00, 0x00, 0x08, 0x00, 0x00, 0x00, 0x00, 0x00,
        /* 802.11 Probe Request, broadcast DA/BSSID, device SA. */
        0x40, 0x00, 0x00, 0x00,
        0xff, 0xff, 0xff, 0xff, 0xff, 0xff,
        0x74, 0x13, 0x6a, 0x4d, 0xce, 0x4c,
        0xff, 0xff, 0xff, 0xff, 0xff, 0xff,
        0x00, 0x00,
        /* Wildcard SSID + common supported rates. */
        0x00, 0x00,
        0x01, 0x08, 0x82, 0x84, 0x8b, 0x96, 0x0c, 0x12, 0x18, 0x24
    };
    struct sockaddr_ll sa;
    int fd;
    unsigned int idx = if_nametoindex(ifname);
    ssize_t n;
    if (!idx) { perror("if_nametoindex"); return 2; }
    fd = socket(AF_PACKET, SOCK_RAW, htons(ETH_P_ALL));
    if (fd < 0) { perror("socket(AF_PACKET)"); return 3; }
    memset(&sa, 0, sizeof(sa));
    sa.sll_family = AF_PACKET;
    sa.sll_protocol = htons(ETH_P_ALL);
    sa.sll_ifindex = (int)idx;
    sa.sll_halen = 6;
    memset(sa.sll_addr, 0xff, 6);
    n = sendto(fd, frame, sizeof(frame), 0, (struct sockaddr *)&sa, sizeof(sa));
    if (n < 0) { perror("sendto"); close(fd); return 4; }
    printf("sent %zd-byte radiotap + 802.11 wildcard probe request on %s\n", n, ifname);
    close(fd);
    return 0;
}
