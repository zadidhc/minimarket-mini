import { useEffect, useState } from 'react';
import App from './App';
import { clearSession, loadSession, saveSession, SESSION_EXPIRED_EVENT, type Session } from './auth/session';
import { LoginPage } from './components/auth/LoginPage';

/** Muestra el inicio de sesión mientras no haya una sesión válida; con sesión, muestra el catálogo. */
export default function Root() {
  const [session, setSession] = useState<Session | null>(() => loadSession());
  const [notice, setNotice] = useState('');
  const [welcome, setWelcome] = useState('');

  useEffect(() => {
    const expired = () => {
      setSession(null);
      setNotice('Tu sesión expiró. Vuelve a iniciar sesión.');
    };
    window.addEventListener(SESSION_EXPIRED_EVENT, expired);
    return () => window.removeEventListener(SESSION_EXPIRED_EVENT, expired);
  }, []);

  const login = (next: Session) => {
    saveSession(next);
    setNotice('');
    setWelcome(`¡Hola, ${next.user.fullName.split(' ')[0]}! Iniciaste sesión correctamente.`);
    setSession(next);
  };

  const logout = () => {
    const token = session?.token;
    clearSession();
    setSession(null);
    setNotice('Cerraste sesión correctamente.');
    if (token) {
      // El backend no guarda sesiones; la llamada solo deja constancia. Si falla, la sesión ya se descartó.
      fetch('/api/auth/logout', { method: 'POST', headers: { Authorization: `Bearer ${token}` } }).catch(() => {});
    }
  };

  return session ? <App user={session.user} onLogout={logout} welcome={welcome} /> : <LoginPage notice={notice} onLogin={login} />;
}
