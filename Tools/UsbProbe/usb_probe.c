// usb_probe.c — talk to the "supercamera" USB endoscope (2CE3:3828) from a Mac, no iPhone needed.
//
//   brew install libusb
//   clang usb_probe.c -I$(brew --prefix libusb)/include/libusb-1.0 -L$(brew --prefix libusb)/lib -lusb-1.0 -o usb_probe
//   ./usb_probe frame.yuv        # prints device info, saves one raw 640x480 YUYV frame
//
// Protocol notes: Documentation/EndoscopeProtocol.md
#include <libusb.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

#define VID 0x2ce3
#define PID 0x3828
#define EP_IN 0x82
#define EP_OUT 0x02

static int send_cmd(libusb_device_handle *h, unsigned char id) {
    unsigned char pkt[5] = {0xCC, 0xBB, id, 0x00, 0x00};
    int n = 0;
    return libusb_bulk_transfer(h, EP_OUT, pkt, sizeof pkt, &n, 1000);
}

static void print_field(const char *label, const unsigned char *p) {
    printf("%-9s %.16s\n", label, p);
}

int main(int argc, char **argv) {
    const char *out_path = argc > 1 ? argv[1] : "frame.yuv";
    libusb_context *ctx;
    libusb_init(&ctx);

    libusb_device_handle *h = libusb_open_device_with_vid_pid(ctx, VID, PID);
    if (!h) { fprintf(stderr, "camera not found (is it plugged in?)\n"); return 1; }

    libusb_set_auto_detach_kernel_driver(h, 1);
    if (libusb_claim_interface(h, 1)) { fprintf(stderr, "couldn't claim interface 1\n"); return 1; }
    libusb_set_interface_alt_setting(h, 1, 1);   // alt 1 carries the two bulk endpoints

    unsigned char *buf = malloc(4 << 20);
    int n = 0;

    send_cmd(h, 0x06);                                    // stop, in case it's already streaming
    libusb_bulk_transfer(h, EP_IN, buf, 4 << 20, &n, 300); // drain whatever is in flight
    send_cmd(h, 0x01);                                    // device info
    for (int i = 0; i < 20; i++) {
        if (libusb_bulk_transfer(h, EP_IN, buf, 4 << 20, &n, 1000) == 0 &&
            n == 500 && buf[0] == 0xCC && buf[1] == 0xBB && buf[2] == 0x01) break;
        n = 0;
    }
    if (n != 500) { fprintf(stderr, "no device-info response\n"); return 1; }

    const unsigned char *p = buf + 6;
    print_field("vendor:", p + 0x01);
    print_field("product:", p + 0x11);
    print_field("firmware:", p + 0x21);
    int w = p[0x2E] | p[0x2F] << 8, ht = p[0x30] | p[0x31] << 8;
    printf("size:     %dx%d  (%d bytes/frame YUYV)\n", w, ht, w * ht * 2);

    send_cmd(h, 0x05);                                    // start streaming
    for (int i = 0; i < 100; i++) {
        if (libusb_bulk_transfer(h, EP_IN, buf, 4 << 20, &n, 2000)) continue;
        if (n == w * ht * 2 + 511) {                      // frame + 511-byte trailer
            FILE *f = fopen(out_path, "wb");
            fwrite(buf, 1, w * ht * 2, f);
            fclose(f);
            printf("saved %s (button flag in trailer: %d)\n", out_path, buf[w * ht * 2 + 7]);
            break;
        }
    }

    send_cmd(h, 0x06);
    libusb_release_interface(h, 1);
    libusb_close(h);
    libusb_exit(ctx);
    free(buf);
    return 0;
}
