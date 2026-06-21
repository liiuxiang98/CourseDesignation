"""学生与成绩 REST API 接口自动化（pytest + requests）。"""

from __future__ import annotations

import pytest

from tests.api.helpers import (
    add_student,
    assert_success,
    find_student_id_by_phone,
    student_payload,
    unique_phone,
)
from tests.conftest import SEED_STUDENT_ID


class TestStudentApi:
    def test_add_student_success(self, api):
        body = student_payload(
            student_name="李四",
            gender=1,
            birth_date="2004-06-15",
            class_id="102",
            phone="13900139000",
        )
        resp = api.post("/add/info", json=body)
        assert resp.status_code == 200
        assert_success(resp.json())

    def test_get_student_success(self, api):
        resp = api.get("/getStudent", params={"studentId": SEED_STUDENT_ID})
        assert resp.status_code == 200
        body = resp.json()
        assert body["code"] == 1
        data = body["data"]
        assert data["studentId"] == SEED_STUDENT_ID
        assert data["studentName"] == "张三"
        assert data["gender"] == 0
        assert data["phone"] == "13800138000"

    def test_get_student_not_found(self, api):
        resp = api.get("/getStudent", params={"studentId": 9999})
        assert resp.status_code == 200
        body = resp.json()
        assert body["code"] == 1
        assert body["data"] is None

    def test_update_student_success(self, api):
        phone = unique_phone("138")
        student_id = add_student(api, student_payload(student_name="待更新", phone=phone))

        update_body = {
            "studentId": student_id,
            "studentName": "已更新",
            "gender": 0,
            "birthDate": "2004-01-01",
            "classId": "101",
            "phone": phone[:-1] + ("1" if phone[-1] == "0" else "0"),
        }
        resp = api.put("/updateStudent", json=update_body)
        assert resp.status_code == 200
        assert_success(resp.json())

        got = api.get("/getStudent", params={"studentId": student_id}).json()["data"]
        assert got["studentName"] == "已更新"
        assert got["phone"] == update_body["phone"]

    def test_delete_student_success(self, api):
        phone = unique_phone("137")
        student_id = add_student(api, student_payload(student_name="待删除", phone=phone))

        resp = api.delete("/delete", params={"studentId": student_id})
        assert resp.status_code == 200
        assert_success(resp.json())

        got = api.get("/getStudent", params={"studentId": student_id}).json()
        assert got["data"] is None

    def test_add_grade_success(self, api):
        phone = unique_phone("136")
        student_id = add_student(api, student_payload(student_name="录成绩", phone=phone))

        grade_body = {"studentId": student_id, "courseId": 3, "score": 85.50}
        resp = api.post("/add/grade", json=grade_body)
        assert resp.status_code == 200
        assert_success(resp.json())

        grades = api.get("/list/grade", params={"studentId": student_id}).json()["data"]
        assert len(grades) == 1
        assert grades[0]["courseName"] == "计算机基础"
        assert grades[0]["score"] == pytest.approx(85.50)

    def test_get_grade_by_student_id_success(self, api):
        resp = api.get("/list/grade", params={"studentId": SEED_STUDENT_ID})
        assert resp.status_code == 200
        body = resp.json()
        assert body["code"] == 1
        data = body["data"]
        assert len(data) == 2
        assert data[0]["courseName"] == "高等数学"
        assert data[0]["score"] == pytest.approx(88.50)
        assert data[1]["courseName"] == "大学英语"

    def test_get_grade_by_student_name_fuzzy(self, api):
        resp = api.get("/list/grade/name", params={"studentName": "张"})
        assert resp.status_code == 200
        body = resp.json()
        assert body["code"] == 1
        data = body["data"]
        assert len(data) >= 2
        assert data[0]["studentId"] == SEED_STUDENT_ID
        assert data[0]["courseId"] == 1

    def test_get_grade_chart_success(self, api):
        resp = api.get("/list/grade/chart", params={"studentId": SEED_STUDENT_ID})
        assert resp.status_code == 200
        body = resp.json()
        assert body["code"] == 1
        data = body["data"]
        assert len(data) == 2
        assert data[0]["studentName"] == "张三"
        assert data[0]["courseName"] == "高等数学"
        assert data[0]["score"] == pytest.approx(88.50)

    def test_student_full_flow(self, api):
        phone = unique_phone("137")
        add_body = student_payload(
            student_name="流程测试",
            birth_date="2003-03-03",
            class_id="201",
            phone=phone,
        )
        resp = api.post("/add/info", json=add_body)
        assert resp.status_code == 200
        assert_success(resp.json())

        student_id = find_student_id_by_phone(api, phone)

        got = api.get("/getStudent", params={"studentId": student_id}).json()["data"]
        assert got["studentName"] == "流程测试"

        update_phone = phone[:-1] + ("1" if phone[-1] == "0" else "0")
        update_body = {
            "studentId": student_id,
            "studentName": "流程测试-已修改",
            "gender": 0,
            "birthDate": "2003-03-03",
            "classId": "201",
            "phone": update_phone,
        }
        assert_success(api.put("/updateStudent", json=update_body).json())

        grade_body = {"studentId": student_id, "courseId": 1, "score": 95.00}
        assert_success(api.post("/add/grade", json=grade_body).json())

        chart = api.get("/list/grade/chart", params={"studentId": student_id}).json()["data"]
        assert chart[0]["studentName"] == "流程测试-已修改"
        assert chart[0]["score"] == pytest.approx(95.00)
