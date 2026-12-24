import { useState } from "react";
import LoginForm from "./LoginForm.jsx";
import Students from "./Students.jsx";

const SESSION_KEY = "student-records-token";

export default function App() {
  const [token, setToken] = useState(() => sessionStorage.getItem(SESSION_KEY));

  function logIn(newToken) {
    sessionStorage.setItem(SESSION_KEY, newToken);
    setToken(newToken);
  }

  function logOut() {
    sessionStorage.removeItem(SESSION_KEY);
    setToken(null);
  }

  return (
    <>
      <header className="topbar">
        <h1>Student Records</h1>
        {token && (
          <button type="button" className="link" onClick={logOut}>
            Log out
          </button>
        )}
      </header>
      <main>
        {token ? <Students token={token} onSessionEnd={logOut} /> : <LoginForm onLogin={logIn} />}
      </main>
    </>
  );
}
