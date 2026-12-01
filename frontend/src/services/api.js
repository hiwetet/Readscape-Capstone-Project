const base = (import.meta.env.VITE_API_URL || '/api').replace(/\/$/, '');
export function clearLogin() {
  sessionStorage.removeItem('readscapeToken');
  window.dispatchEvent(new Event('readscape-auth-changed'));
}
export async function api(path, options = {}) {
  const token = sessionStorage.getItem('readscapeToken');
  let response;
  try {
    response = await fetch(`${base}${path}`, {
      ...options,
      headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}), ...options.headers }
    });
  } catch {
    throw new Error('Cannot reach Readscape. Check that the backend is running.');
  }
  const body = await response.text();
  let data = null;
  try { if (body) data = JSON.parse(body); } catch { /* proxy/server error, handled below */ }
  if (!response.ok) {
    if (response.status === 401 && token && sessionStorage.getItem('readscapeToken') === token && !path.startsWith('/auth/login') && !path.startsWith('/auth/register')) {
      clearLogin();
      window.location.replace('/login');
    }
    throw new Error(data?.error || data?.message || (response.status >= 500 ? 'Readscape backend is unavailable. Check the server and database.' : `Request failed (${response.status}).`));
  }
  if (response.status !== 204 && !data) throw new Error('The backend returned an unexpected response. Check the API server.');
  return data;
}
export function saveLogin(data) {
  if (typeof data?.token !== 'string' || !data.token.trim()) throw new Error('Login did not return a valid session.');
  sessionStorage.setItem('readscapeToken', data.token);
  window.dispatchEvent(new Event('readscape-auth-changed'));
}
