import json
import os
from pathlib import Path
import shutil
import subprocess
import sys


def simulator():
    listed = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "--json"]))["devices"]
    phone = next(device["udid"] for system, devices in listed.items() if ".iOS-" in system
                 for device in devices if device["name"].startswith("iPhone"))
    subprocess.run(["xcrun", "simctl", "bootstatus", phone, "-b"], check=True)
    return phone


def main():
    os.chdir(Path(__file__).resolve().parents[1])
    device = sys.argv[1] if len(sys.argv) > 1 else simulator()
    subprocess.run(["cargo", "build", "--manifest-path", "rust/Cargo.toml", "--example", "computer", "--locked"], check=True)
    target = Path(os.environ.get("CARGO_TARGET_DIR", "rust/target"))
    executable = "computer.exe" if os.name == "nt" else "computer"
    with subprocess.Popen([target / "debug/examples" / executable], stdout=subprocess.PIPE, text=True) as computer:
        try:
            port = int(computer.stdout.readline())
            return subprocess.call([shutil.which("flutter"), "test", "--no-pub", "integration_test/phone_test.dart",
                                    "-d", device, f"--dart-define=COMPUTER_PORT={port}"])
        finally:
            computer.terminate()


if __name__ == "__main__":
    sys.exit(main())
