import bcrypt from "bcryptjs";
import express from "express";
import { rateLimit } from "express-rate-limit";
import helmet from "helmet";
import jwt from "jsonwebtoken";
import { createMetrics } from "./metrics.js";
import { validateStudent } from "./validate.js";

const UNIQUE_VIOLATION = "23505";

export function createApp({ db, jwtSecret, adminUser, adminPassword, loginLimit = 20 }) {
  const app = express();
  const metrics = createMetrics();
  const passwordHash = bcrypt.hashSync(adminPassword, 10);

  app.set("trust proxy", 1);
  app.use(helmet());
  app.use(metrics.middleware);
  app.use(express.json({ limit: "10kb" }));

  const loginLimiter = rateLimit({
    windowMs: 60_000,
    limit: loginLimit,
    standardHeaders: true,
    legacyHeaders: false,
    message: { error: "Too many login attempts. Try again in a minute." },
  });

  function requireLogin(req, res, next) {
    const token = (req.get("authorization") ?? "").replace(/^Bearer /, "");
    try {
      req.user = jwt.verify(token, jwtSecret, { algorithms: ["HS256"] });
      next();
    } catch {
      res.status(401).json({ error: "Please log in" });
    }
  }

  // Liveness: is the process answering? It must not depend on the database,
  // or Kubernetes would restart healthy backend pods when only the database is down.
  app.get("/api/live", (_req, res) => {
    res.json({ status: "ok" });
  });

  // Readiness: can this pod serve real requests right now?
  app.get("/api/health", async (_req, res) => {
    try {
      await db.ping();
      res.json({ status: "ok", database: "connected" });
    } catch {
      res.status(503).json({ status: "error", database: "unreachable" });
    }
  });

  app.get("/metrics", async (_req, res) => {
    res.type(metrics.register.contentType).send(await metrics.register.metrics());
  });

  app.post("/api/login", loginLimiter, async (req, res) => {
    const username = String(req.body?.username ?? "");
    const password = String(req.body?.password ?? "");
    const passwordOk = await bcrypt.compare(password, passwordHash);
    if (username !== adminUser || !passwordOk) {
      return res.status(401).json({ error: "Wrong username or password" });
    }
    const token = jwt.sign({ sub: username }, jwtSecret, { algorithm: "HS256", expiresIn: "8h" });
    return res.json({ token, username });
  });

  app.get("/api/students", requireLogin, async (req, res) => {
    const search = String(req.query.search ?? "").trim().slice(0, 80);
    res.json(await db.listStudents(search));
  });

  app.post("/api/students", requireLogin, async (req, res) => {
    const { student, error } = validateStudent(req.body);
    if (error) {
      return res.status(400).json({ error });
    }
    try {
      return res.status(201).json(await db.addStudent(student));
    } catch (err) {
      if (err.code === UNIQUE_VIOLATION) {
        return res.status(409).json({ error: `${student.regNo} is already in the list` });
      }
      throw err;
    }
  });

  app.delete("/api/students/:id", requireLogin, async (req, res) => {
    const id = Number(req.params.id);
    if (!Number.isInteger(id) || id < 1) {
      return res.status(400).json({ error: "Invalid student id" });
    }
    if (!(await db.deleteStudent(id))) {
      return res.status(404).json({ error: "Student not found" });
    }
    return res.status(204).end();
  });

  app.use((_req, res) => {
    res.status(404).json({ error: "Not found" });
  });

  app.use((err, _req, res, _next) => {
    if (err.status && err.status < 500) {
      return res.status(err.status).json({ error: "Bad request" });
    }
    console.error(err);
    return res.status(500).json({ error: "Something went wrong" });
  });

  return app;
}
