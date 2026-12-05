#!/usr/bin/env python3
import json
import subprocess
import sys

# Core block devices from my array layout
DEVICES = [
    "sda",
    "sdb",
    "sdc",
    "sdd",
    "sde",
    "sdf",
    "sdg",
    "sdh",
    "sdi",
    "nvme0n1",
    "nvme1n1",
]

print(
    f"{'Device':<12} {'Model':<22} {'Health':<8} {'Temp':<6} {'Bad Sectors / Wear Metrics'}"
)
print("-" * 80)

for dev in DEVICES:
    dev_path = f"/dev/{dev}"
    try:
        # Request full output in JSON format
        result = subprocess.run(
            ["sudo", "smartctl", "-a", "-j", dev_path],
            capture_output=True,
            text=True,
            check=True,
        )
        data = json.loads(result.stdout)
    except subprocess.CalledProcessError as e:
        try:
            data = json.loads(e.output)
        except Exception:
            print(f"{dev_path:<12} Error querying device.")
            continue
    except Exception:
        print(f"{dev_path:<12} Error parsing JSON.")
        continue

    # Parse model name
    model = data.get("model_name", "Unknown")
    if len(model) > 20:
        model = model[:19] + "…"

    # Health check
    health_obj = data.get("smart_status", {})
    health = "PASSED" if health_obj.get("passed") else "FAILED"

    # Dynamic Parser depending on NVMe vs SATA
    temp = "N/A"
    extra_metrics = ""

    if "nvme" in dev:
        nvme_smart = data.get("nvme_smart_health_information_log", {})
        if "temperature" in nvme_smart:
            temp = f"{nvme_smart['temperature']}°C"

        wear = nvme_smart.get("percentage_used", "N/A")
        extra_metrics = f"Wear: {wear}%"
    else:
        # Use top-level parsed temperature object to avoid raw 48-bit packed fields apparently?
        temp_obj = data.get("temperature", {})
        if "current" in temp_obj:
            temp = f"{temp_obj['current']}°C"

        # Grab raw sector reallocations and current pendings
        ata_table = data.get("ata_smart_attributes", {}).get("table", [])
        reallocated_sectors = 0
        current_pending = 0

        for attr in ata_table:
            attr_id = attr.get("id")
            if attr_id == 5:
                reallocated_sectors = attr.get("raw", {}).get("value", 0)
            elif attr_id == 197:
                current_pending = attr.get("raw", {}).get("value", 0)

        extra_metrics = (
            f"Reallocated: {reallocated_sectors} | Pending: {current_pending}"
        )

    print(f"{dev_path:<12} {model:<22} {health:<8} {temp:<6} {extra_metrics}")
