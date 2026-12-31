"""Contrats HTTP du démonstrateur FastCGI, sans dépendance Python externe."""

import os
import unittest
from http.client import HTTPConnection
from http.cookies import SimpleCookie

PORT = int(os.environ["WCL_PORT"])


class WclTests(unittest.TestCase):
    def request(self, path, cookie=None, body=None, content_type=None):
        headers = {"Host": "tests.local"}
        if cookie:
            headers["Cookie"] = cookie
        if content_type:
            headers["Content-Type"] = content_type
        conn = HTTPConnection("127.0.0.1", PORT, timeout=10)
        try:
            conn.request("GET" if body is None else "POST", path, body, headers)
            response = conn.getresponse()
            data = response.read()
            self.assertEqual(response.status, 200)
            self.assertNotIn(b"Wcl debugger", data[:512])
            return response.headers, data
        finally:
            conn.close()

    def visit(self, expected, cookie=None):
        headers, body = self.request("/session.wcl", cookie)
        self.assertEqual(body.strip(), str(expected).encode())
        session = SimpleCookie(headers["Set-Cookie"])["WCL_SESSION"]
        self.assertRegex(session.value, r"^[0-9]{26}$")
        self.assertEqual(session["path"], "/")
        self.assertTrue(session["httponly"])
        self.assertEqual(session["samesite"], "Lax")
        return "WCL_SESSION=" + session.value

    def test_session_persistence(self):
        session = self.visit(1)
        self.assertEqual(self.visit(2, session), session)
        self.assertEqual(self.visit(3, session), session)

    def test_session_isolation(self):
        first, second = self.visit(1), self.visit(1)
        self.assertNotEqual(first, second)
        self.assertEqual(self.visit(2, first), first)
        self.assertEqual(self.visit(2, second), second)

    def test_session_destroy(self):
        session = self.visit(1)
        _, body = self.request("/session.wcl?action=destroy", session)
        self.assertEqual(body.strip(), b"closed")
        self.visit(1, session)

    def test_multiple_cookies(self):
        session = self.visit(1)
        self.assertEqual(self.visit(2, "theme=dark; " + session + "; lang=fr"), session)

    def test_application_cookie(self):
        headers, body = self.request("/cookie.wcl")
        self.assertEqual(body.strip(), b"default")
        theme = SimpleCookie(headers["Set-Cookie"])["theme"]
        self.assertEqual(theme.value, "dark")
        self.assertEqual(theme["path"], "/")
        self.assertEqual(self.request("/cookie.wcl", "theme=" + theme.value)[1].strip(), b"dark")
        self.assertEqual(self.request("/cookie.wcl")[1].strip(), b"default")

    def test_file_roundtrip(self):
        boundary = "WclTestBoundary42"
        for size in (0, 1, 256, 8191, 8192, 8193, 65536, 131073):
            with self.subTest(size=size):
                payload = (bytes(range(256)) * (size // 256 + 1))[:size]
                form = (f'--{boundary}\r\nContent-Disposition: form-data; name="file"; '
                        'filename="sample.bin"\r\nContent-Type: application/octet-stream\r\n\r\n')
                body = form.encode() + payload + f"\r\n--{boundary}--\r\n".encode()
                headers, data = self.request("/file.wcl", body=body,
                    content_type="multipart/form-data; boundary=" + boundary)
                self.assertEqual(headers["Content-Type"], "application/octet-stream")
                self.assertEqual(headers["Content-Disposition"], "attachment; filename=demo.bin")
                self.assertEqual(headers["X-File-Size"], str(size))
                self.assertEqual(len(data), size)
                self.assertTrue(data == payload, "Contenu binaire différent")


if __name__ == "__main__":
    unittest.main(verbosity=2)
