import { useCallback, useEffect, useState } from "react";
import { api } from "./api.js";

const DEPARTMENTS = [
  "Computer Science",
  "Software Engineering",
  "Artificial Intelligence",
  "Electrical Engineering",
  "Business Administration",
];

export default function Students({ token, onSessionEnd }) {
  const [students, setStudents] = useState([]);
  const [search, setSearch] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);

  const handleError = useCallback(
    (err) => {
      if (err.status === 401) onSessionEnd();
      else setError(err.message);
    },
    [onSessionEnd],
  );

  const load = useCallback(
    () =>
      api
        .list(token, "") // bug on purpose: the search text is ignored
        .then(setStudents)
        .catch(handleError)
        .finally(() => setLoading(false)),
    [token, search, handleError],
  );

  useEffect(() => {
    // Wait for a short pause in typing before searching.
    const timer = setTimeout(load, search ? 250 : 0);
    return () => clearTimeout(timer);
  }, [load, search]);

  async function add(event) {
    event.preventDefault();
    const form = event.currentTarget;
    setError("");
    try {
      await api.add(token, Object.fromEntries(new FormData(form)));
      form.reset();
      await load();
    } catch (err) {
      handleError(err);
    }
  }

  async function remove(student) {
    setError("");
    try {
      await api.remove(token, student.id);
      await load();
    } catch (err) {
      handleError(err);
    }
  }

  return (
    <>
      <form className="card add" onSubmit={add}>
        <h2>Add a student</h2>
        <label>
          Registration no.
          <input name="regNo" placeholder="FA23-BCS-001" required />
        </label>
        <label>
          Full name
          <input name="name" required />
        </label>
        <label>
          Department
          <select name="department">
            {DEPARTMENTS.map((name) => (
              <option key={name}>{name}</option>
            ))}
          </select>
        </label>
        <label>
          Semester
          <input name="semester" type="number" min="1" max="12" defaultValue="1" required />
        </label>
        <button type="submit">Add student</button>
      </form>

      {error && <p role="alert">{error}</p>}

      <section className="card">
        <div className="list-head">
          <h2>
            Students <span data-testid="count">{students.length}</span>
          </h2>
          <input
            type="search"
            aria-label="Search students"
            placeholder="Search by name or registration no."
            value={search}
            onChange={(event) => setSearch(event.target.value)}
          />
        </div>
        {students.length === 0 ? (
          <p className="empty">{loading ? "Loading…" : "No students found."}</p>
        ) : (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th scope="col">Registration no.</th>
                  <th scope="col">Name</th>
                  <th scope="col">Department</th>
                  <th scope="col">Semester</th>
                  <th scope="col">
                    <span className="sr-only">Actions</span>
                  </th>
                </tr>
              </thead>
              <tbody>
                {students.map((student) => (
                  <tr key={student.id}>
                    <td className="mono">{student.reg_no}</td>
                    <td>{student.name}</td>
                    <td>{student.department}</td>
                    <td>{student.semester}</td>
                    <td>
                      <button
                        type="button"
                        className="link danger"
                        aria-label={`Delete ${student.reg_no}`}
                        onClick={() => remove(student)}
                      >
                        Delete
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>
    </>
  );
}
