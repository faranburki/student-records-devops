import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { beforeEach, describe, test } from "node:test";
import request from "supertest";
import { createApp } from "../src/app.js";

const ADMIN = { username: "admin", password: randomUUID() };
const STUDENT = { regNo: "FA23-BCS-001", name: "Ali Khan", department: "Computer Science", semester: 7 };

function fakeDb() {
  const students = [];
  return {
    online: true,
    async ping() {
      if (!this.online) throw new Error("offline");
    },
    async listStudents(search) {
      if (!this.online) throw new Error("offline");
      return students.filter((s) => s.name.toLowerCase().includes(search.toLowerCase()));
    },
    async addStudent(student) {
      if (students.some((s) => s.reg_no === student.regNo)) {
        throw Object.assign(new Error("duplicate"), { code: "23505" });
      }
      const row = { ...student, id: students.length + 1, reg_no: student.regNo };
      students.push(row);
      return row;
    },
    async deleteStudent(id) {
      const index = students.findIndex((s) => s.id === id);
      if (index < 0) return false;
      students.splice(index, 1);
      return true;
    },
  };
}

let app;
let db;
let auth;

beforeEach(async () => {
  db = fakeDb();
  app = createApp({
    db,
    jwtSecret: randomUUID(),
    adminUser: ADMIN.username,
    adminPassword: ADMIN.password,
    loginLimit: 3,
  });
  const res = await request(app).post("/api/login").send(ADMIN);
  auth = { Authorization: `Bearer ${res.body.token}` };
});

describe("health", () => {
  test("is ok when the database answers", async () => {
    await request(app).get("/api/live").expect(200);
    await request(app).get("/api/health").expect(200, { status: "ok", database: "connected" });
  });

  test("is 503 when the database is down, but the process is still live", async () => {
    db.online = false;
    await request(app).get("/api/health").expect(503);
    await request(app).get("/api/live").expect(200);
  });
});

describe("login", () => {
  test("rejects a wrong password", async () => {
    await request(app).post("/api/login").send({ ...ADMIN, password: "wrong" }).expect(401);
  });

  test("blocks repeated attempts", async () => {
    await request(app).post("/api/login").send({}).expect(401);
    await request(app).post("/api/login").send({}).expect(401);
    await request(app).post("/api/login").send(ADMIN).expect(429);
  });

  test("protects the student list", async () => {
    await request(app).get("/api/students").expect(401);
    await request(app).get("/api/students").set("Authorization", "Bearer nonsense").expect(401);
  });
});

describe("students", () => {
  test("adds, lists, searches and deletes a student", async () => {
    const created = await request(app).post("/api/students").set(auth).send(STUDENT).expect(201);
    const found = await request(app).get("/api/students?search=ali").set(auth).expect(200);
    assert.equal(found.body.length, 1);
    const none = await request(app).get("/api/students?search=zzz").set(auth).expect(200);
    assert.equal(none.body.length, 0);
    await request(app).delete(`/api/students/${created.body.id}`).set(auth).expect(204);
    await request(app).delete(`/api/students/${created.body.id}`).set(auth).expect(404);
    await request(app).delete("/api/students/abc").set(auth).expect(400);
  });

  test("rejects a duplicate registration number", async () => {
    await request(app).post("/api/students").set(auth).send(STUDENT).expect(201);
    await request(app).post("/api/students").set(auth).send(STUDENT).expect(409);
  });

  for (const [field, value] of [["regNo", "123"], ["name", "A"], ["department", ""], ["semester", 13]]) {
    test(`rejects a bad ${field}`, async () => {
      await request(app).post("/api/students").set(auth).send({ ...STUDENT, [field]: value }).expect(400);
    });
  }
});

describe("errors and metrics", () => {
  test("hides internal errors", async (t) => {
    t.mock.method(console, "error", () => {});
    db.online = false;
    await request(app).get("/api/students").set(auth).expect(500, { error: "Something went wrong" });
  });

  test("answers bad JSON and unknown pages", async () => {
    await request(app).post("/api/login").type("json").send("{bad").expect(400);
    await request(app).get("/nothing").expect(404);
  });

  test("exposes request count and response time", async () => {
    const res = await request(app).get("/metrics").expect(200);
    assert.match(res.text, /http_requests_total\{method="POST",route="\/api\/login",status="200"\} 1/);
    assert.match(res.text, /http_request_duration_seconds_bucket/);
  });
});
