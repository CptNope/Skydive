#!/usr/bin/env python3
"""Fetch single export templates from Godot's 1.2 GB template archive.

Reads the ZIP directory with HTTP range requests, so only the files asked for are downloaded.
The default is the web template, about 10 MB.
Usage: fetch_templates.py <version> <destination folder> [file ...]
"""
import io
import os
import sys
import urllib.request
import zipfile

WANTED = ["web_nothreads_release.zip"]


class Remote(io.RawIOBase):
    def __init__(self, url):
        self.url, self.at = url, 0
        with self.get(0, 0) as reply:
            self.size = int(reply.headers["Content-Range"].split("/")[1])

    def get(self, first, last):
        request = urllib.request.Request(self.url, headers={"Range": f"bytes={first}-{last}"})
        reply = urllib.request.urlopen(request, timeout=120)
        if reply.status != 206:
            raise OSError("The server ignored the range request")
        return reply

    def seekable(self):
        return True

    def readable(self):
        return True

    def tell(self):
        return self.at

    def seek(self, offset, whence=0):
        self.at = offset + (0, self.at, self.size)[whence]
        return self.at

    def readinto(self, buffer):
        if self.at >= self.size or not len(buffer):
            return 0
        with self.get(self.at, min(self.at + len(buffer), self.size) - 1) as reply:
            data = reply.read()
        buffer[: len(data)] = data
        self.at += len(data)
        return len(data)


version, folder = sys.argv[1:3]
base = "https://github.com/godotengine/godot/releases/download"
url = f"{base}/{version}-stable/Godot_v{version}-stable_export_templates.tpz"
os.makedirs(folder, exist_ok=True)
with zipfile.ZipFile(io.BufferedReader(Remote(url), 4 << 20)) as archive:
    for name in (sys.argv[3:] or WANTED) + ["version.txt"]:
        with open(os.path.join(folder, name), "wb") as out:
            out.write(archive.read("templates/" + name))
print("Templates ready in", folder)
