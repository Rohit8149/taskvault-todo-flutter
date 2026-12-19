import assert from 'node:assert/strict';
import http from 'node:http';
import test, { after, before } from 'node:test';
import mongoose from 'mongoose';

process.env.NODE_ENV = 'test';
process.env.JWT_SECRET = 'test_only_jwt_secret_for_automated_suite';
const TEST_DB_URI =
  process.env.TEST_MONGODB_URI || 'mongodb://127.0.0.1:27017/getfly_personal_todo_test';

const { createApp } = await import('../src/app.js');
const { connectDB } = await import('../src/config/db.js');
const { User } = await import('../src/models/User.js');
const { Task } = await import('../src/models/Task.js');

let server;
let baseUrl;

async function api(path, { method = 'GET', token, body } = {}) {
  const headers = { 'Content-Type': 'application/json' };
  if (token) headers.Authorization = `Bearer ${token}`;

  const res = await fetch(`${baseUrl}${path}`, {
    method,
    headers,
    body: body !== undefined ? JSON.stringify(body) : undefined,
  });

  const data = await res.json().catch(() => null);
  return { status: res.status, data };
}

before(async () => {
  await connectDB(TEST_DB_URI);
  await Promise.all([User.deleteMany({}), Task.deleteMany({})]);

  const app = createApp();
  server = http.createServer(app);
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const addr = server.address();
  baseUrl = `http://127.0.0.1:${addr.port}`;
});

after(async () => {
  await Promise.all([User.deleteMany({}), Task.deleteMany({})]);
  await mongoose.disconnect();
  if (server) {
    await new Promise((resolve) => server.close(resolve));
  }
});

test('multi-user auth, task overview/filters, strict userId isolation, and profile security', async () => {
  // 1. Unauthenticated requests are blocked
  const unauthTasks = await api('/api/tasks');
  assert.equal(unauthTasks.status, 401);

  const unauthProfile = await api('/api/profile');
  assert.equal(unauthProfile.status, 401);

  // 2. Register User A & User B, reject duplicate email
  const regA = await api('/api/auth/register', {
    method: 'POST',
    body: { name: 'Alice Dev', email: 'alice@example.com', password: 'password123' },
  });
  assert.equal(regA.status, 201);
  assert.ok(regA.data.token);
  assert.equal(regA.data.user.passwordHash, undefined);

  const dupA = await api('/api/auth/register', {
    method: 'POST',
    body: { name: 'Alice Duplicate', email: 'ALICE@example.com', password: 'password123' },
  });
  assert.equal(dupA.status, 409);

  const regB = await api('/api/auth/register', {
    method: 'POST',
    body: { name: 'Bob Dev', email: 'bob@example.com', password: 'password456' },
  });
  assert.equal(regB.status, 201);
  const tokenA = regA.data.token;
  const tokenB = regB.data.token;
  const userAId = regA.data.user.id;
  const userBId = regB.data.user.id;

  // 3. Login validation
  const badLogin = await api('/api/auth/login', {
    method: 'POST',
    body: { email: 'alice@example.com', password: 'wrong' },
  });
  assert.equal(badLogin.status, 401);

  // 4. Create tasks for Alice (even attempting userId spoofing -> server enforces userAId)
  const pastDue = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString();
  const futureDue = new Date(Date.now() + 48 * 60 * 60 * 1000).toISOString();

  const createOverdue = await api('/api/tasks', {
    method: 'POST',
    token: tokenA,
    body: {
      userId: userBId, // Attempted spoof must be ignored
      title: 'Fix auth middleware',
      description: 'Verify JWT ownership rules',
      priority: 'high',
      category: 'Work',
      dueDate: pastDue,
      isPinned: true,
      subtasks: [{ title: 'Write unit tests', completed: false }],
    },
  });
  assert.equal(createOverdue.status, 201);
  assert.equal(createOverdue.data.task.userId, userAId);
  const taskA1 = createOverdue.data.task;

  const createUpcoming = await api('/api/tasks', {
    method: 'POST',
    token: tokenA,
    body: {
      title: 'Prepare release notes',
      description: 'Draft README screenshots',
      priority: 'medium',
      category: 'Docs',
      dueDate: futureDue,
    },
  });
  assert.equal(createUpcoming.status, 201);
  const taskA2 = createUpcoming.data.task;

  // 5. Toggle taskA2 complete then verify overview counts & filters
  const toggleComplete = await api(`/api/tasks/${taskA2.id}/toggle`, {
    method: 'PATCH',
    token: tokenA,
  });
  assert.equal(toggleComplete.status, 200);
  assert.equal(toggleComplete.data.task.status, 'completed');
  assert.equal(toggleComplete.data.counts.pending, 1);
  assert.equal(toggleComplete.data.counts.completed, 1);
  assert.equal(toggleComplete.data.counts.overdue, 1);
  assert.equal(toggleComplete.data.counts.upcoming, 0);

  // Reopen taskA2 and confirm upcoming count increments
  const reopen = await api(`/api/tasks/${taskA2.id}/toggle`, {
    method: 'PATCH',
    token: tokenA,
  });
  assert.equal(reopen.status, 200);
  assert.equal(reopen.data.task.status, 'pending');
  assert.equal(reopen.data.counts.upcoming, 1);

  // Filter & search checks for Alice
  const overdueList = await api('/api/tasks?overview=overdue', { token: tokenA });
  assert.equal(overdueList.status, 200);
  assert.equal(overdueList.data.tasks.length, 1);
  assert.equal(overdueList.data.tasks[0].id, taskA1.id);

  const searchList = await api('/api/tasks?search=middleware&priority=high', { token: tokenA });
  assert.equal(searchList.status, 200);
  assert.equal(searchList.data.tasks.length, 1);

  // Toggle subtask for Alice
  const subId = taskA1.subtasks[0].id;
  const subToggle = await api(`/api/tasks/${taskA1.id}/subtasks/${subId}/toggle`, {
    method: 'PATCH',
    token: tokenA,
  });
  assert.equal(subToggle.status, 200);
  assert.equal(subToggle.data.task.subtasks[0].completed, true);

  // 6. STRICT PRIVACY ISOLATION: User B cannot view, edit, toggle, or delete Alice's tasks
  const listB = await api('/api/tasks', { token: tokenB });
  assert.equal(listB.status, 200);
  assert.equal(listB.data.tasks.length, 0);
  assert.equal(listB.data.counts.total, 0);

  const statsB = await api('/api/tasks/stats', { token: tokenB });
  assert.equal(statsB.status, 200);
  assert.equal(statsB.data.counts.total, 0);

  const readCross = await api(`/api/tasks/${taskA1.id}`, { token: tokenB });
  assert.equal(readCross.status, 404);

  const putCross = await api(`/api/tasks/${taskA1.id}`, {
    method: 'PUT',
    token: tokenB,
    body: { title: 'Hacked title' },
  });
  assert.equal(putCross.status, 404);

  const patchCross = await api(`/api/tasks/${taskA1.id}`, {
    method: 'PATCH',
    token: tokenB,
    body: { status: 'completed' },
  });
  assert.equal(patchCross.status, 404);

  const toggleCross = await api(`/api/tasks/${taskA1.id}/toggle`, {
    method: 'PATCH',
    token: tokenB,
  });
  assert.equal(toggleCross.status, 404);

  const subCross = await api(`/api/tasks/${taskA1.id}/subtasks/${subId}/toggle`, {
    method: 'PATCH',
    token: tokenB,
  });
  assert.equal(subCross.status, 404);

  const deleteCross = await api(`/api/tasks/${taskA1.id}`, {
    method: 'DELETE',
    token: tokenB,
  });
  assert.equal(deleteCross.status, 404);

  // Verify Alice's task was completely untouched by Bob's attempts
  const verifyA = await api(`/api/tasks/${taskA1.id}`, { token: tokenA });
  assert.equal(verifyA.status, 200);
  assert.equal(verifyA.data.task.title, 'Fix auth middleware');
  assert.equal(verifyA.data.task.status, 'pending');

  // 7. Alice updates task, marks one complete, clears her completed tasks without affecting Bob
  const completeA2 = await api(`/api/tasks/${taskA2.id}/toggle`, {
    method: 'PATCH',
    token: tokenA,
  });
  assert.equal(completeA2.status, 200);

  const clearB = await api('/api/tasks/completed', { method: 'DELETE', token: tokenB });
  assert.equal(clearB.status, 200);
  assert.equal(clearB.data.deletedCount, 0);

  const clearA = await api('/api/tasks/completed', { method: 'DELETE', token: tokenA });
  assert.equal(clearA.status, 200);
  assert.equal(clearA.data.deletedCount, 1);

  // 8. Profile update & password change + tokenVersion revocation
  const profUpdate = await api('/api/profile', {
    method: 'PUT',
    token: tokenA,
    body: { name: 'Alice Senior', bio: 'Full-stack engineer', dailyGoal: 7 },
  });
  assert.equal(profUpdate.status, 200);
  assert.equal(profUpdate.data.user.name, 'Alice Senior');
  assert.equal(profUpdate.data.user.dailyGoal, 7);

  const wrongPw = await api('/api/profile/password', {
    method: 'PUT',
    token: tokenA,
    body: { currentPassword: 'wrongpassword', newPassword: 'newpassword123' },
  });
  assert.equal(wrongPw.status, 401);

  const goodPw = await api('/api/profile/password', {
    method: 'PUT',
    token: tokenA,
    body: { currentPassword: 'password123', newPassword: 'newpassword123' },
  });
  assert.equal(goodPw.status, 200);
  assert.ok(goodPw.data.token);

  // Old token is revoked immediately after password change
  const oldTokenUse = await api('/api/tasks', { token: tokenA });
  assert.equal(oldTokenUse.status, 401);

  // Fresh token works
  const newTokenUse = await api('/api/tasks', { token: goodPw.data.token });
  assert.equal(newTokenUse.status, 200);
  assert.equal(newTokenUse.data.tasks.length, 1);

  // Sign out all sessions revokes fresh token too
  const logoutAll = await api('/api/auth/logout-all', {
    method: 'POST',
    token: goodPw.data.token,
  });
  assert.equal(logoutAll.status, 200);

  const postLogoutAll = await api('/api/auth/me', { token: goodPw.data.token });
  assert.equal(postLogoutAll.status, 401);
});
