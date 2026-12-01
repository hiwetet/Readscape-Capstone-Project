const { test } = require('node:test');
const assert = require('node:assert/strict');
const bcrypt = require('bcrypt');
const { createApp } = require('../src/app');
test('login, authenticated profile, dashboard, logout and expired session', async () => {
  const user = { id: '1', name: 'Test Reader', username: 'reader', email: 'reader@example.test', password_hash: await bcrypt.hash('test-password', 4), role: 'user', is_suspended: false };
  const pool = { query: async (sql) => {
    if (sql.includes('readscape_user_books')) return { rows: [] };
    if (sql.includes('readscape_users')) return { rows: [user] };
    throw new Error('Unexpected query');
  } };
  const server = createApp(pool).listen(0, '127.0.0.1');
  await new Promise(resolve => server.once('listening', resolve));
  const url = 'http://127.0.0.1:' + server.address().port + '/api';
  try {
    const login = await fetch(url + '/auth/login', { method: 'POST', headers: {'Content-Type':'application/json'}, body: JSON.stringify({identifier:'reader', password:'test-password'}) });
    assert.equal(login.status, 200);
    const { token } = await login.json();
    assert.ok(token);
    const headers = { Authorization: 'Bearer ' + token };
    const me = await fetch(url + '/auth/me', {headers});
    assert.equal(me.status, 200);
    const dashboard = await fetch(url + '/dashboard', {headers});
    assert.equal(dashboard.status, 200);
    assert.deepEqual((await dashboard.json()).counts, {reading:0, finished:0, want:0});
    assert.equal((await fetch(url + '/auth/logout', {method:'POST',headers})).status,204);
    assert.equal((await fetch(url + '/dashboard', {headers})).status,401);
  } finally { await new Promise(resolve => server.close(resolve)); }
});
