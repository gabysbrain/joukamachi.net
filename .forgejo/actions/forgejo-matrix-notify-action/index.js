// Forgejo Actions: notify a Matrix room about a workflow run.
// No npm dependencies: reads inputs from INPUT_* env vars, uses global fetch.
'use strict';

const crypto = require('node:crypto');
const fs = require('node:fs');

const input = (name, def = '') => (process.env[`INPUT_${name.toUpperCase()}`] ?? def).trim();
const setOutput = (name, value) => {
  if (process.env.GITHUB_OUTPUT) fs.appendFileSync(process.env.GITHUB_OUTPUT, `${name}=${value}\n`);
};
const info = (msg) => console.log(msg);
const escapeHtml = (s) =>
  String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

const SYMBOLS = { success: '🟢', failure: '🔴' };

function parseNeeds(raw) {
  let parsed;
  try {
    parsed = JSON.parse(raw || '{}');
  } catch (e) {
    throw new Error(`'needs' input is not valid JSON: ${e.message}`);
  }
  // Each upstream job id maps to { result, outputs }.
  return Object.entries(parsed).map(([id, job]) => ({ id, result: job?.result ?? 'unknown' }));
}

function overallStatus(jobs) {
  // Mirror the original: fail only if something failed; skipped/cancelled don't count as failure.
  return jobs.some((j) => j.result === 'failure') ? 'Failed' : 'Succeeded';
}

function buildReactions(jobs) {
  const ignore = input('ignore_pattern');
  const summarise = input('summarise_success').toLowerCase() === 'true';
  const re = ignore ? new RegExp(ignore) : null;

  const reactions = [];
  const seen = new Map();
  let nSuccess = 0;

  for (const job of jobs) {
    if (job.result === 'success') {
      nSuccess++;
      if (summarise) continue;
    }
    if (re && re.test(job.id)) continue;

    const symbol = SYMBOLS[job.result] ?? '⚪';
    let reaction = `${symbol} ${job.id}`;
    // Matrix rejects duplicate reactions by the same user, so disambiguate repeats.
    const n = (seen.get(reaction) ?? 0) + 1;
    seen.set(reaction, n);
    if (n > 1) reaction = `${reaction} ${n}`;
    reactions.push(reaction);
  }

  if (summarise) reactions.push(`${SYMBOLS.success} ${nSuccess} succeeded`);
  return reactions;
}

function buildHtml(status, jobs) {
  const colour = status === 'Succeeded' ? '#00ff00' : '#ff0000';
  const repo = process.env.GITHUB_REPOSITORY ?? '';
  const server = (process.env.GITHUB_SERVER_URL ?? 'https://codeberg.org').replace(/\/$/, '');
  const runId = process.env.GITHUB_RUN_ID ?? '';
  const refName = process.env.GITHUB_REF_NAME ?? '';
  const workflowDescription = input('workflow_description');
  const desc = workflowDescription ? `(${escapeHtml(workflowDescription)}) ` : '';
  const timestamp = new Date().toISOString().slice(0, 16).replace('T', ' ');
  const buildUrl = `${server}/${repo}/actions/runs/${runId}`;

  const html =
    `Forgejo Actions build for ${escapeHtml(refName)} ${desc}` +
    `<font color="${colour}" data-mx-color="${colour}">${status}</font> ` +
    `at <a href="${escapeHtml(buildUrl)}">${timestamp}</a>`;
  const body =
    `Forgejo Actions build for ${refName} ${workflowDescription ? `(${workflowDescription}) ` : ''}` +
    `${status} at ${timestamp} - ${buildUrl}`;
  return { body, html };
}

async function matrixRequest(method, url, token, payload) {
  for (let attempt = 1; ; attempt++) {
    const res = await fetch(url, {
      method,
      headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
      body: payload === undefined ? undefined : JSON.stringify(payload),
    });
    const data = await res.json().catch(() => ({}));
    if (res.ok) return data;

    if (data.errcode === 'M_LIMIT_EXCEEDED' && attempt < 10) {
      const waitMs = Number(data.retry_after_ms) || attempt * attempt * 100;
      info(`Rate limited, waiting ${waitMs} ms (attempt ${attempt})`);
      await new Promise((r) => setTimeout(r, waitMs));
      continue;
    }
    throw new Error(`Matrix ${method} failed: HTTP ${res.status} ${JSON.stringify(data)}`);
  }
}

async function main() {
  const token = input('access_token');
  const roomId = input('room_id');
  const homeserver = input('homeserver', 'https://matrix.org').replace(/\/$/, '');
  if (!token || !roomId) throw new Error('access_token and room_id are required');

  const jobs = parseNeeds(input('needs'));
  const status = overallStatus(jobs);
  const reactions = buildReactions(jobs);
  const { body, html } = buildHtml(status, jobs);

  const base = `${homeserver}/_matrix/client/v3/rooms/${encodeURIComponent(roomId)}`;

  const msg = await matrixRequest(
    'PUT',
    `${base}/send/m.room.message/${crypto.randomUUID()}`,
    token,
    { msgtype: 'm.notice', body, format: 'org.matrix.custom.html', formatted_body: html },
  );
  const eventId = msg.event_id;
  setOutput('eventId', eventId);
  info(`Sent message ${eventId}`);

  for (const key of reactions) {
    await matrixRequest(
      'PUT',
      `${base}/send/m.reaction/${crypto.randomUUID()}`,
      token,
      { 'm.relates_to': { rel_type: 'm.annotation', event_id: eventId, key } },
    );
    info(`Sent reaction: ${key}`);
  }
}

main().catch((err) => {
  console.log(`::error::${err.message}`);
  process.exitCode = 1;
});
