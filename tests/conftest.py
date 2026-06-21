"""pytest 公共 fixture：启动/复用后端，提供 requests 客户端。"""

from __future__ import annotations

import os
import shutil
import subprocess
import time
import urllib.error
import urllib.request
from typing import Generator

import pytest
import requests

SEED_STUDENT_ID = 1000
DEFAULT_BASE_URL = "http://localhost:8080"
SERVER_START_TIMEOUT = 180


def _wait_for_server(base_url: str, timeout: int) -> None:
    health_url = f"{base_url.rstrip('/')}/getStudent?studentId={SEED_STUDENT_ID}"
    deadline = time.time() + timeout
    while time.time() < deadline:
        try:
            with urllib.request.urlopen(health_url, timeout=3) as resp:
                if resp.status == 200:
                    return
        except (urllib.error.URLError, OSError, TimeoutError):
            time.sleep(1)
    raise RuntimeError(f"Backend not ready at {base_url} within {timeout}s")


def _resolve_mvn() -> str:
    if os.name == "nt":
        for candidate in ("mvn.cmd", "mvn"):
            if shutil.which(candidate):
                return candidate
    return shutil.which("mvn") or "mvn"


def _stop_process(proc: subprocess.Popen) -> None:
    if proc.poll() is not None:
        return
    proc.terminate()
    try:
        proc.wait(timeout=20)
    except subprocess.TimeoutExpired:
        proc.kill()
        proc.wait(timeout=10)


@pytest.fixture(scope="session")
def base_url() -> Generator[str, None, None]:
    """若已设置 API_BASE_URL 则复用；否则自动 mvn spring-boot:run -Dspring-boot.run.profiles=test。"""
    configured = os.environ.get("API_BASE_URL", DEFAULT_BASE_URL).rstrip("/")
    if os.environ.get("API_BASE_URL"):
        _wait_for_server(configured, 30)
        yield configured
        return

    project_root = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    proc = subprocess.Popen(
        [
            _resolve_mvn(),
            "spring-boot:run",
            "-Dspring-boot.run.profiles=test",
            "-DskipTests",
            "-q",
        ],
        cwd=project_root,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.STDOUT,
    )
    try:
        _wait_for_server(configured, SERVER_START_TIMEOUT)
        yield configured
    finally:
        _stop_process(proc)


@pytest.fixture(scope="session")
def session(base_url: str) -> requests.Session:
    client = requests.Session()
    client.headers.update({"Accept": "application/json"})
    client.base_url = base_url  # type: ignore[attr-defined]
    return client


@pytest.fixture
def api(session: requests.Session):
    """封装 requests，路径相对 base_url。"""

    class ApiClient:
        def request(self, method: str, path: str, **kwargs) -> requests.Response:
            url = f"{session.base_url}{path}"  # type: ignore[attr-defined]
            return session.request(method, url, timeout=kwargs.pop("timeout", 15), **kwargs)

        def get(self, path: str, **kwargs) -> requests.Response:
            return self.request("GET", path, **kwargs)

        def post(self, path: str, **kwargs) -> requests.Response:
            return self.request("POST", path, **kwargs)

        def put(self, path: str, **kwargs) -> requests.Response:
            return self.request("PUT", path, **kwargs)

        def delete(self, path: str, **kwargs) -> requests.Response:
            return self.request("DELETE", path, **kwargs)

    return ApiClient()
