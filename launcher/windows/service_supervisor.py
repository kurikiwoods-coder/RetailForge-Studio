import ctypes
import json
import os
import signal
import subprocess
import sys
import time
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


def supervise(port, data_dir, state_dir, instance):
    record = state_dir / "service.json"
    pending = state_dir / f"service-{instance}.tmp"
    starting = state_dir / "service-starting"
    shutdown = state_dir / f"stop-{instance}"
    command = [
        sys.executable, "-B", "-m", "apps.api", "serve",
        "--port", port, "--data-dir", str(data_dir),
    ]
    with subprocess.Popen(
        command, creationflags=subprocess.CREATE_NEW_PROCESS_GROUP,
        stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    ) as server:
        try:
            with pending.open("x", encoding="utf-8") as output:
                current_process = ctypes.WinDLL("kernel32").GetCurrentProcess
                current_process.restype = wintypes.HANDLE
                json.dump(
                    {
                        "supervisor": os.getpid(), "supervisorCreated": creation_time(current_process()),
                        "server": server.pid, "serverCreated": creation_time(server._handle),
                        "instance": instance, "port": int(port),
                    },
                    output,
                )
            pending.rename(record)
            starting.unlink()
            sent_shutdown = False
            while server.poll() is None:
                if not sent_shutdown and shutdown.is_file():
                    try:
                        server.send_signal(signal.CTRL_BREAK_EVENT)
                    except OSError:
                        if server.poll() is None:
                            time.sleep(0.2)
                            continue
                    sent_shutdown = True
                time.sleep(0.2)
            return server.returncode
        except BaseException:
            if server.poll() is None:
                try:
                    server.send_signal(signal.CTRL_BREAK_EVENT)
                except OSError:
                    raise
            raise
        finally:
            pending.unlink(missing_ok=True)


def main():
    mode, port, data, state, instance = sys.argv[1:]
    if mode == "supervise":
        return supervise(port, Path(data), Path(state), instance)
    startup = subprocess.STARTUPINFO()
    startup.dwFlags = subprocess.STARTF_USESHOWWINDOW
    startup.wShowWindow = subprocess.SW_HIDE
    try:
        subprocess.Popen(
            [sys.executable, "-B", __file__, "supervise", port, data, state, instance],
            creationflags=subprocess.CREATE_NEW_CONSOLE,
            startupinfo=startup,
        )
    except OSError:
        (Path(state) / "service-starting").unlink(missing_ok=True)
        raise
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
