#!/usr/bin/env python3
# Prints the keyboard backlight level whenever the hardware key changes it.
# Sleeps in poll() on brightness_hw_changed, so it costs nothing between key presses.
# Exits with 3 when the device has no such file.
import os
import select
import sys

base = "/sys/class/leds/" + sys.argv[1]
try:
    fd = os.open(base + "/brightness_hw_changed", os.O_RDONLY)
except OSError:
    sys.exit(3)


def read(f):
    return os.pread(f, 32, 0).decode().strip()


read(fd)  # arms the notification
poller = select.poll()
poller.register(fd, select.POLLPRI | select.POLLERR)

while True:
    poller.poll()
    read(fd)
    with open(base + "/brightness") as f:
        print(f.read().strip(), flush=True)
