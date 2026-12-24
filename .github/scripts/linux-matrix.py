"""Select native Linux packages for the fork's GitHub Actions workflow."""

import json
import sys

images = {
    "ubuntu22.04": "ubuntu:22.04",
    "ubuntu24.04": "ubuntu:24.04",
    "ubuntu26.04": "ubuntu:26.04",
    "ubuntu26.10": "ubuntu:26.10",
    "debian12": "debian:12",
    "debian13": "debian:13",
    "fedora45": "fedora:45",
    "tumbleweed": "registry.opensuse.org/opensuse/tumbleweed:latest",
}

target = sys.argv[1]
include = []
for distro, image in images.items():
    if target == "routine":
        if distro != "ubuntu26.04":
            continue
    elif target not in ("all", "linux", "native", distro):
        continue
    arches = ["amd64"]
    if target != "routine" and distro != "ubuntu22.04":
        arches.append("arm64")
    for arch in arches:
        include.append(dict(distro=distro, image=image, arch=arch))

if not include:
    sys.exit(f"Unknown package target: {target}")
print("matrix=" + json.dumps({"include": include}))
# The release manifest must contain one file per native package,
# two AppImages for Linux and two additional DMGs for the full set.
extra = {"linux": 2, "all": 4}
print(f"count={len(include) + extra.get(target, 0)}")
