"""接口测试辅助函数。"""

from __future__ import annotations

import time
from typing import Any


def assert_success(resp_json: dict[str, Any]) -> None:
    assert resp_json.get("code") == 1, resp_json
    assert resp_json.get("msg") == "success", resp_json


def student_payload(
    *,
    student_name: str,
    phone: str,
    gender: int = 0,
    birth_date: str = "2004-01-01",
    class_id: str = "101",
) -> dict[str, Any]:
    return {
        "studentName": student_name,
        "gender": gender,
        "birthDate": birth_date,
        "classId": class_id,
        "phone": phone,
    }


def unique_phone(prefix: str = "139") -> str:
    suffix = str(int(time.time() * 1000))[-8:]
    return f"{prefix}{suffix}"[:11]


def find_student_id_by_phone(api, phone: str, start: int = 1000, end: int = 5000) -> int:
    for student_id in range(start, end):
        resp = api.get("/getStudent", params={"studentId": student_id})
        data = resp.json().get("data")
        if data and data.get("phone") == phone:
            return student_id
    raise AssertionError(f"未找到手机号为 {phone} 的学生")


def add_student(api, payload: dict[str, Any]) -> int:
    resp = api.post("/add/info", json=payload)
    assert resp.status_code == 200
    assert_success(resp.json())
    return find_student_id_by_phone(api, payload["phone"])
