"""Reserve a loopback port and an unused macOS test app identifier together."""
from http.server import ThreadingHTTPServer
from pathlib import Path


def unused_container(port):
    path = Path.home() / "Library/Containers" / f"dev.artery.bloodhosttests.p{port}"
    try:
        path.lstat()
    except FileNotFoundError:
        return path
    raise FileExistsError("Test container already exists")


def fixture_server(handler):
    # macOS can keep a sandbox after its test profile has been removed.
    # Leave the old directory alone even when the OS reuses its port.
    for _ in range(32):
        server = ThreadingHTTPServer(("127.0.0.1", 0), handler)
        try:
            unused_container(server.server_port)
        except FileExistsError:
            server.server_close()
            continue
        except OSError:
            server.server_close()
            raise
        return server
    raise RuntimeError("Could not reserve a fresh test container")
