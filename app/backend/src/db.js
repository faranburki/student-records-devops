import pg from "pg";

// Any fixed number works. It stops two backend pods creating the table at the same time.
const SCHEMA_LOCK = 57057;

const SCHEMA = `
  CREATE TABLE IF NOT EXISTS students (
    id          SERIAL PRIMARY KEY,
    reg_no      TEXT NOT NULL UNIQUE,
    name        TEXT NOT NULL,
    department  TEXT NOT NULL,
    semester    INTEGER NOT NULL CHECK (semester BETWEEN 1 AND 12),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
  )`;

const COLUMNS = "id, reg_no, name, department, semester, created_at";

export function createDb(config) {
  const pool = new pg.Pool({ ...config, max: 5, connectionTimeoutMillis: 3000 });
  // Without this handler a dropped idle connection would crash the process.
  pool.on("error", (error) => console.error("Database connection lost:", error.message));

  return {
    async init() {
      const client = await pool.connect();
      try {
        await client.query("SELECT pg_advisory_lock($1)", [SCHEMA_LOCK]);
        await client.query(SCHEMA);
        await client.query("SELECT pg_advisory_unlock($1)", [SCHEMA_LOCK]);
      } finally {
        client.release();
      }
    },

    async ping() {
      await pool.query("SELECT 1");
    },

    async listStudents(search) {
      const { rows } = await pool.query(
        `SELECT ${COLUMNS} FROM students
         WHERE $1 = '' OR name ILIKE '%' || $1 || '%' OR reg_no ILIKE '%' || $1 || '%'
         ORDER BY reg_no`,
        [search],
      );
      return rows;
    },

    async addStudent({ regNo, name, department, semester }) {
      const { rows } = await pool.query(
        `INSERT INTO students (reg_no, name, department, semester)
         VALUES ($1, $2, $3, $4) RETURNING ${COLUMNS}`,
        [regNo, name, department, semester],
      );
      return rows[0];
    },

    async deleteStudent(id) {
      const { rowCount } = await pool.query("DELETE FROM students WHERE id = $1", [id]);
      return rowCount > 0;
    },

    async close() {
      await pool.end();
    },
  };
}
