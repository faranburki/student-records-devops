export class ApiError extends Error {
  constructor(message, status) {
    super(message);
    this.status = status;
  }
}

async function send(path, { token, method = "GET", body } = {}) {
  const headers = {};
  if (token) headers.Authorization = `Bearer ${token}`;
  if (body) headers["Content-Type"] = "application/json";

  let response;
  try {
    response = await fetch(`/api${path}`, { method, headers, body: body && JSON.stringify(body) });
  } catch {
    throw new ApiError("Cannot reach the server", 0);
  }
  if (response.status === 204) return null;

  const data = await response.json().catch(() => ({}));
  if (!response.ok) throw new ApiError(data.error ?? "Something went wrong", response.status);
  return data;
}

export const api = {
  login: (username, password) => send("/login", { method: "POST", body: { username, password } }),
  list: (token, search) => send(`/students?search=${encodeURIComponent(search)}`, { token }),
  add: (token, student) => send("/students", { token, method: "POST", body: student }),
  remove: (token, id) => send(`/students/${id}`, { token, method: "DELETE" }),
};
