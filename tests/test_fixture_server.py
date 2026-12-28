import tempfile
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

from detached_webkit import Fixture
from fixture_server import fixture_server, unused_container


class TestDetachedConnection(unittest.TestCase):
    def test_reset_before_request_closes_idle_socket(self):
        request = object.__new__(Fixture)
        request.close_connection = False
        request.raw_requestline = b"GET /previous HTTP/1.1\r\n"
        request.rfile = Mock()
        request.rfile.readline.side_effect = ConnectionResetError
        request.handle_one_request()
        self.assertTrue(request.close_connection)

    def test_reset_during_request_still_surfaces(self):
        request = object.__new__(Fixture)
        request.rfile = Mock()
        request.rfile.readline.return_value = b"GET /now HTTP/1.1\r\n"
        request.parse_request = Mock(side_effect=ConnectionResetError)
        with self.assertRaises(ConnectionResetError):
            request.handle_one_request()


class TestFixtureServer(unittest.TestCase):
    def test_skip_old_profiles_and_dangling_links(self):
        with tempfile.TemporaryDirectory() as folder, patch("fixture_server.Path.home", return_value=Path(folder)):
            old = unused_container(50001)
            old.mkdir(parents=True)
            marker = old / "profile"
            marker.write_text("untouched")
            link = unused_container(50002)
            link.symlink_to(old / "missing")
            servers = [Mock(server_port=port) for port in (50001, 50002, 50003)]
            with patch("fixture_server.ThreadingHTTPServer", side_effect=servers):
                self.assertIs(fixture_server(None), servers[-1])
            for server in servers[:2]:
                server.server_close.assert_called_once_with()
            servers[-1].server_close.assert_not_called()
            self.assertEqual(marker.read_text(), "untouched")
            self.assertTrue(link.is_symlink())

    def test_refuse_when_all_identifiers_were_used(self):
        with patch("fixture_server.ThreadingHTTPServer") as factory, \
                patch("fixture_server.unused_container", side_effect=FileExistsError):
            with self.assertRaises(RuntimeError):
                fixture_server(None)
            self.assertEqual(factory.call_count, 32)
            self.assertEqual(factory.return_value.server_close.call_count, 32)


if __name__ == "__main__":
    unittest.main()
