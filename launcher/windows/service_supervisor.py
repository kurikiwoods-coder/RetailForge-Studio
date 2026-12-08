import ctypes
import json
import msvcrt
import os
import signal
import subprocess
import sys
import threading
from ctypes import wintypes
from pathlib import Path


def creation_time(process_handle):
    created = wintypes.FILETIME()
    exited = wintypes.FILETIME()
    kernel = wintypes.FILETIME()
    user = wintypes.FILETIME()
    native = ctypes.WinDLL("kernel32", use_last_error=True)
    if not native.GetProcessTimes(
        wintypes.HANDLE(process_handle), ctypes.byref(created), ctypes.byref(exited),
        ctypes.byref(kernel), ctypes.byref(user),
    ):
        raise ctypes.WinError(ctypes.get_last_error())
    return (created.dwHighDateTime << 32) | created.dwLowDateTime


def watch_shutdown(shutdown, finished, initial_handler):
    while not finished.wait(0.2):
        if shutdown.is_file() and signal.getsignal(signal.SIGBREAK) != initial_handler:
            signal.raise_signal(signal.SIGBREAK)
            return


def serve(port, data_dir, state_dir, instance):
    record = state_dir / "service.json"
    pending = state_dir / f"service-{instance}.tmp"
    starting = state_dir / "service-starting"
    shutdown = state_dir / f"stop-{instance}"
    lease_path = state_dir / "service.lease"
    with lease_path.open("r+b") as lease:
        try:
            msvcrt.locking(lease.fileno(), msvcrt.LK_LOCK, 1)
        except OSError:
            return 1
        try:
            try:
                with starting.open("rb") as reservation:
                    if reservation.read(33) != instance.encode("ascii"):
                        return 1
            except FileNotFoundError:
                return 1
            with pending.open("x", encoding="utf-8") as output:
                current_process = ctypes.WinDLL("kernel32").GetCurrentProcess
                current_process.restype = wintypes.HANDLE
                json.dump(
                    {
                        "server": os.getpid(), "serverCreated": creation_time(current_process()),
                        "instance": instance, "port": int(port), "mode": "worker",
                    },
                    output,
                )
            pending.rename(record)
            starting.unlink()

            from apps.api.__main__ import main as application_main

            initial_handler = lambda *_: None
            signal.signal(signal.SIGBREAK, initial_handler)
            finished = threading.Event()
            monitor = threading.Thread(
                target=watch_shutdown, args=(shutdown, finished, initial_handler), daemon=True,
            )
            monitor.start()
            try:
                sys.argv = [
                    "apps.api", "serve", "--port", port, "--data-dir", str(data_dir),
                ]
                return application_main()
            finally:
                finished.set()
                monitor.join()
        finally:
            pending.unlink(missing_ok=True)
            msvcrt.locking(lease.fileno(), msvcrt.LK_UNLCK, 1)


def main():
    mode, port, data, state, instance = sys.argv[1:]
    if mode == "serve":
        return serve(port, Path(data), Path(state), instance)
    if mode != "start":
        return 1
    startup = subprocess.STARTUPINFO()
    startup.dwFlags = subprocess.STARTF_USESHOWWINDOW
    startup.wShowWindow = subprocess.SW_HIDE
    subprocess.Popen(
        [sys.executable, "-B", __file__, "serve", port, data, state, instance],
        creationflags=subprocess.CREATE_NEW_CONSOLE,
        startupinfo=startup,
        stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
