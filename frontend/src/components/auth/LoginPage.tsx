import { useRef, useState, type FormEvent } from 'react';
import type { Session } from '../../auth/session';

interface LoginPageProps {
  notice?: string;
  onLogin: (session: Session) => void;
}

export function LoginPage({ notice, onLogin }: LoginPageProps) {
  const [username, setUsername] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);
  const errorRef = useRef<HTMLDivElement>(null);

  const submit = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    if (!username.trim() || !password) {
      setError('Ingresa tu usuario y tu contraseña.');
      requestAnimationFrame(() => errorRef.current?.focus());
      return;
    }
    setLoading(true);
    setError('');
    try {
      const response = await fetch('/api/auth/login', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ username, password }),
      });
      const data = (await response.json().catch(() => ({}))) as Partial<Session> & { error?: string };
      if (!response.ok || !data.token || !data.user || !data.expiresAt) {
        throw new Error(data.error || `No se pudo iniciar sesión (HTTP ${response.status}).`);
      }
      onLogin({ token: data.token, expiresAt: data.expiresAt, user: data.user });
    } catch (e) {
      setPassword('');
      setError(e instanceof Error ? e.message : 'No se pudo iniciar sesión.');
      requestAnimationFrame(() => errorRef.current?.focus());
    } finally {
      setLoading(false);
    }
  };

  return (
    <main className="login-page">
      <form className="login-card" onSubmit={submit} noValidate aria-labelledby="login-title">
        <div className="brand login-brand">
          <span className="brand-mark" aria-hidden="true">▣</span> Minimarket
        </div>
        <h1 id="login-title">Iniciar sesión</h1>
        <p className="subtitle">Ingresa con tu usuario para administrar el catálogo de productos.</p>

        {notice && !error && (
          <div className="notice" role="status">
            <span>{notice}</span>
          </div>
        )}
        {error && (
          <div className="alert" role="alert" tabIndex={-1} ref={errorRef}>
            <span>{error}</span>
          </div>
        )}

        <div className="field">
          <label htmlFor="login-username">Usuario</label>
          <input
            id="login-username"
            name="username"
            autoComplete="username"
            autoCapitalize="none"
            spellCheck={false}
            maxLength={30}
            value={username}
            onChange={(e) => setUsername(e.target.value)}
            disabled={loading}
            autoFocus
          />
        </div>

        <div className="field">
          <label htmlFor="login-password">Contraseña</label>
          <div className="password-box">
            <input
              id="login-password"
              name="password"
              type={showPassword ? 'text' : 'password'}
              autoComplete="current-password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              disabled={loading}
            />
            <button
              type="button"
              className="btn-link password-toggle"
              onClick={() => setShowPassword((v) => !v)}
              aria-pressed={showPassword}
              aria-controls="login-password"
            >
              {showPassword ? 'Ocultar' : 'Mostrar'}
            </button>
          </div>
        </div>

        <button type="submit" className="primary login-submit" disabled={loading} aria-busy={loading}>
          {loading ? 'Ingresando…' : 'Ingresar'}
        </button>
      </form>
    </main>
  );
}
