const GRANT_REVISION = 16;
const CARRIER_WEBTRANSPORT = 2;
const MATCH_MTU = 1200;
const RECEIVE_LIMIT = 64;
const RETRY_MS = 200;
const JOIN_TIMEOUT_MS = 10_000;
const ROOM_START_MS = 30_000;
const SQUAD_POLL_MS = 1_000;
const INVITE_CODE = /^[A-Za-z0-9_-]{1,32}$/;
const MEMBER_TOKEN = /^[0-9a-f]{32}$/;
const WIDE_KEYS = new Set(['match_id', 'squad_id', 'target_match_id']);

const encode = new TextEncoder();

/// A room or squad code from a link or the code field, upper-cased, or null when it cannot be one.
export function inviteCode(raw) {
  const code = String(raw ?? '').trim();
  return INVITE_CODE.test(code) ? code.toUpperCase() : null;
}

function humans(row) {
  return row.humans ?? row.players ?? 0;
}

/// The server Quick Play joins: the open server with the most people, the official match on a tie.
export function quickPlayTarget(servers) {
  let best = null;
  for (const row of servers) {
    if (!(row.accepting || row.status === 'sleeping')) continue;
    if (!best || humans(row) > humans(best) || (humans(row) === humans(best) && !row.room && best.room)) {
      best = row;
    }
  }
  return best;
}

function sleep(ms, signal) {
  return new Promise((resolve, reject) => {
    const abort = () => {
      clearTimeout(timer);
      reject(signal.reason);
    };
    const timer = setTimeout(() => {
      signal.removeEventListener('abort', abort);
      resolve();
    }, ms);
    if (signal.aborted) abort();
    else signal.addEventListener('abort', abort, { once: true });
  });
}

function retryMs(data) {
  const ms = Number(data?.retry_ms);
  return Number.isFinite(ms) ? Math.min(Math.max(ms, 100), 1000) : 500;
}

function returned(outcome, label) {
  if (outcome.tag === 'Returned') return outcome.value;
  const causes = outcome.causes?.map(cause => `${cause.kind} at compute site ${cause.site}`);
  throw new Error(`${label}: ${outcome.error?.kind ?? causes?.join(', ') ?? outcome.tag}`);
}

function success(result) {
  if (result.tag === 'Ok') return result.value;
  throw new Error(String(result.value));
}

function bytes(hex, length) {
  if (typeof hex !== 'string' || hex.length !== length * 2 || !/^[0-9a-f]+$/.test(hex)) {
    throw new Error('Invalid lobby grant');
  }
  return Uint8Array.fromHex(hex);
}

async function request(path, signal, body) {
  const response = await fetch(path, {
    signal,
    cache: 'no-store',
    redirect: 'error',
    ...(body && {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    }),
  });
  const text = await response.text();
  let data = null;
  try {
    data = JSON.parse(text, (key, value, context) =>
      WIDE_KEYS.has(key) && typeof value === 'number' ? BigInt(context.source) : value,
    );
  } catch (error) {
    if (response.ok) throw error;
  }
  return { status: response.status, data };
}

function refused(status, data) {
  if (data?.error === 'RoomFull') return new Error('That server is full.');
  if (data?.error === 'NoCapacity' || data?.error === 'RoomOpenFailed') {
    return new Error('No server could start right now. Try again shortly.');
  }
  return new Error(`Lobby refused the request (HTTP ${status})`);
}

async function lobby(path, signal, body) {
  const { status, data } = await request(path, signal, body);
  if (status !== 200) throw refused(status, data);
  return data;
}

function serverNotFound() {
  return new Error('No server has this code.');
}

function matchUrl(raw, matchId) {
  const url = new URL(raw);
  const ids = url.searchParams.getAll('match_id');
  if (url.protocol !== 'https:' || url.username || url.password || url.hash
      || ids.length !== 1 || ids[0] !== String(matchId)) {
    throw new Error('Lobby returned an invalid WebTransport endpoint');
  }
  return url.href;
}

function grantTicket(reply, matchId, squadId, playerId, playerName) {
  if (reply.revision !== GRANT_REVISION || reply.carrier !== CARRIER_WEBTRANSPORT
      || reply.match_id !== matchId || reply.squad_id !== squadId
      || reply.player_id !== playerId || reply.name !== playerName
      || !Number.isSafeInteger(reply.issued_ms) || !Number.isSafeInteger(reply.expires_ms)
      || !(reply.expires_ms > reply.issued_ms) || Date.now() >= reply.expires_ms
      || typeof reply.epoch !== 'string' || !/^[0-9]+$/.test(reply.epoch)
      || typeof reply.reservation !== 'string' || !/^[1-9][0-9]*$/.test(reply.reservation)) {
    throw new Error('Lobby returned a grant for a different seat or an expired grant');
  }
  return {
    match_id: matchId,
    squad_id: squadId,
    player_id: playerId,
    name: playerName,
    issued_ms: BigInt(reply.issued_ms),
    expires_ms: BigInt(reply.expires_ms),
    context: {
      epoch: BigInt(reply.epoch),
      reservation: BigInt(reply.reservation),
      instance: Array.from(bytes(reply.instance_hex, 32)),
      carrier: CARRIER_WEBTRANSPORT,
    },
    mac: Array.from(bytes(reply.mac_hex, 32)),
  };
}

async function unwrapTraffic(seed, ticket, envelope, context, signal) {
  const signingKey = await crypto.subtle.importKey('raw', seed, { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  const label = encode.encode('ramshoot.v4.envelope');
  const macInput = new Uint8Array(label.length + 32);
  macInput.set(label);
  macInput.set(ticket.mac, label.length);
  const keyBytes = new Uint8Array(await crypto.subtle.sign('HMAC', signingKey, macInput));
  let plaintext;
  let confirmationInput;
  try {
    const key = await crypto.subtle.importKey('raw', keyBytes, 'AES-GCM', false, ['decrypt']);
    plaintext = new Uint8Array(await crypto.subtle.decrypt(
      { name: 'AES-GCM', iv: new Uint8Array(12), additionalData: context }, key, envelope,
    ));
    if (plaintext.length !== 64) throw new Error('Invalid traffic envelope');
    const confirmationLabel = encode.encode('ramshoot.v4.confirm');
    confirmationInput = new Uint8Array(confirmationLabel.length + plaintext.length);
    confirmationInput.set(confirmationLabel);
    confirmationInput.set(plaintext, confirmationLabel.length);
    const confirmation = new Uint8Array(await crypto.subtle.digest('SHA-256', confirmationInput));
    if (signal.aborted) {
      confirmation.fill(0);
      signal.throwIfAborted();
    }
    return { send: plaintext.slice(0, 32), receive: plaintext.slice(32), confirmation };
  } finally {
    keyBytes.fill(0);
    plaintext?.fill(0);
    confirmationInput?.fill(0);
  }
}

function waitForReady(ready, signal) {
  return new Promise((resolve, reject) => {
    const abort = () => reject(signal.reason);
    if (signal.aborted) abort();
    else signal.addEventListener('abort', abort, { once: true });
    ready.then(resolve, reject).finally(() => signal.removeEventListener('abort', abort));
  });
}

function grantFields(recipientHex) {
  return { revision: GRANT_REVISION, carrier: CARRIER_WEBTRANSPORT, recipient_hex: recipientHex };
}

function officialSeat(row, player) {
  if (!row.wt_url) throw new Error('The match lobby has no online browser endpoint');
  return {
    matchId: row.match_id,
    squadId: 0n,
    listedUrl: row.wt_url,
    invite: null,
    mint: (recipientHex, signal) => lobby('/api/v1/tickets', signal, {
      match_id: JSON.rawJSON(String(row.match_id)),
      player_id: player.id,
      name: player.name,
      ...grantFields(recipientHex),
    }),
  };
}

/// Joins a custom server by code: waits while it starts, then each join bound to its match
/// carries the recipient its seat ticket is sealed for.
async function roomSeat(code, player, signal, onStatus) {
  onStatus(`Starting server ${code}…`);
  const join = { room: code, player_id: player.id, name: player.name, class_id: 0, revision: GRANT_REVISION };
  const starting = AbortSignal.any([signal, AbortSignal.timeout(ROOM_START_MS)]);
  let bound;
  try {
    for (;;) {
      const { status, data } = await request('/api/v1/rooms', starting, join);
      if (status === 404) throw serverNotFound();
      if (status !== 202) throw refused(status, data);
      if (data?.state === 'bind' && typeof data.match_id === 'bigint') {
        bound = data;
        break;
      }
      await sleep(retryMs(data), starting);
    }
  } catch (error) {
    if (starting.aborted && !signal.aborted) throw new Error('The server did not start within 30 seconds.');
    throw error;
  }
  return {
    matchId: bound.match_id,
    squadId: 0n,
    listedUrl: undefined,
    invite: { room: typeof bound.room === 'string' ? bound.room : code },
    async mint(recipientHex, mintSignal) {
      const seat = { ...join, match_id: JSON.rawJSON(String(bound.match_id)), ...grantFields(recipientHex) };
      for (;;) {
        const { status, data } = await request('/api/v1/rooms', mintSignal, seat);
        if (status === 200) {
          if (!data?.ticket) throw new Error('The server seat has no ticket.');
          return data.ticket;
        }
        if (status === 404) throw serverNotFound();
        if (status !== 202) throw refused(status, data);
        if (data?.match_id !== bound.match_id) throw new Error('The server moved to another match while joining.');
        await sleep(retryMs(data), mintSignal);
      }
    },
  };
}

/// Joins a squad by its invite code and waits for its leader's deploy order; squads deploy to the
/// official match only.
async function squadSeat(code, player, signal, onStatus, enrolled) {
  onStatus(`Joining squad ${code}…`);
  const joined = await lobby('/api/v1/squads/join', signal, {
    player_id: player.id, name: player.name, class_id: 0, weapon_id: 0, invite_code: code,
  });
  if (typeof joined?.squad_id !== 'bigint' || typeof joined.invite_code !== 'string'
      || !inviteCode(joined.invite_code) || !MEMBER_TOKEN.test(joined.member_token ?? '')) {
    throw new Error('Invalid squad enrolment');
  }
  const squadId = joined.squad_id;
  const squad = joined.invite_code;
  const token = joined.member_token;
  const path = `/api/v1/squads/${encodeURIComponent(squad)}`;
  enrolled(() => {
    fetch(`${path}/leave`, {
      method: 'POST',
      keepalive: true,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ player_id: player.id, member_token: token }),
    }).catch(() => {});
  });
  let order = joined.deploy_order;
  while (!order) {
    onStatus(`In squad ${squad}. Waiting for the leader to deploy…`);
    await sleep(SQUAD_POLL_MS, signal);
    const roster = await lobby(path, signal);
    if (roster.squad_id !== squadId) throw new Error('The squad code now names a different squad.');
    if (!roster.members?.some(member => member.player_id === player.id)) {
      throw new Error('You are no longer in this squad.');
    }
    order = roster.deploy_order;
  }
  if (order.squad_id !== squadId || typeof order.match_id !== 'bigint') {
    throw new Error('Deploy order belongs to a different squad');
  }
  return {
    matchId: order.match_id,
    squadId,
    listedUrl: order.wt_url,
    invite: { squad },
    mint: (recipientHex, mintSignal) => lobby('/api/v1/tickets', mintSignal, {
      match_id: JSON.rawJSON(String(order.match_id)),
      squad_id: JSON.rawJSON(String(squadId)),
      player_id: player.id,
      member_token: token,
      ...grantFields(recipientHex),
    }),
  };
}

/// Where a join lands: `quick` (the Quick Play pick), `listed` (a server list row by match id),
/// `room` (a custom server code) or `squad` (a squad invite code).
async function seatPlan(target, player, signal, onStatus, enrolled) {
  if (target.kind === 'room') return roomSeat(target.code, player, signal, onStatus);
  if (target.kind === 'squad') return squadSeat(target.code, player, signal, onStatus, enrolled);
  const { servers = [] } = await lobby('/api/v1/servers', signal);
  const row = target.kind === 'listed'
    ? servers.find(server => server.match_id === target.matchId)
    : quickPlayTarget(servers) ?? servers[0];
  if (!row || typeof row.match_id !== 'bigint') throw new Error('That server is no longer listed.');
  if (row.room) return roomSeat(row.room, player, signal, onStatus);
  return officialSeat(row, player);
}

export async function openOnlineMatch({
  binding, resources, video, limits, parentSignal, playerName, certificateHashes, nowNs, onLost,
  target = { kind: 'quick' }, onStatus = () => {},
}) {
  if (!globalThis.WebTransport) throw new Error('This browser does not support WebTransport');
  const carrier = new AbortController();
  const signal = AbortSignal.any([parentSignal, carrier.signal]);
  let joining = signal;
  let leaveSquad;
  let invite = null;
  const call = binding.call.modules.client_render.entries;
  const stats = { sent: 0, received: 0, dropped: 0, maxDatagramSize: 0 };
  let transport, reader, writer, seat, machine, ticket, confirmation, acceptPacket;
  let joined = false;
  let inbound = [];

  function close(reason) {
    if (carrier.signal.aborted) return;
    parentSignal.removeEventListener('abort', abort);
    try {
      if (machine && !machine.retired) {
        machine.step.modules.client_render.entries.browser_client_release_packets(limits);
      }
    } finally {
      carrier.abort(reason);
      leaveSquad?.();
      seat?.close();
      reader?.cancel().catch(() => {});
      writer?.abort().catch(() => {});
      transport?.close();
      inbound = [];
    }
  }

  function abort() {
    close(parentSignal.reason);
  }

  function lost(error) {
    if (signal.aborted) return;
    close(error);
    if (joined) onLost(error);
  }

  function send(packet) {
    if (signal.aborted) return;
    if (transport.datagrams.maxDatagramSize < MATCH_MTU) {
      lost(new Error(`WebTransport path cannot carry ${MATCH_MTU}-byte match datagrams`));
      return;
    }
    if (packet.byteLength > MATCH_MTU) {
      lost(new Error('Match produced an oversized datagram'));
      return;
    }
    if (writer.desiredSize <= 0) {
      stats.dropped++;
      return;
    }
    stats.sent++;
    writer.write(packet).catch(lost);
  }

  async function receive() {
    while (!signal.aborted) {
      const { done, value } = await reader.read();
      if (signal.aborted) break;
      if (done) throw new Error('WebTransport datagram stream closed');
      if (value.byteLength === 0 || value.byteLength > MATCH_MTU) {
        stats.dropped++;
        continue;
      }
      stats.received++;
      if (acceptPacket) {
        acceptPacket(value);
      } else if (joined) {
        if (inbound.length === RECEIVE_LIMIT) {
          inbound.shift();
          stats.dropped++;
        }
        inbound.push(value);
      }
    }
  }

  function exchange(packet, accept) {
    joining.throwIfAborted();
    return new Promise((resolve, reject) => {
      function finish(fn, value) {
        acceptPacket = undefined;
        clearInterval(retry);
        joining.removeEventListener('abort', abortExchange);
        fn(value);
      }
      function abortExchange() {
        finish(reject, joining.reason);
      }
      const retry = setInterval(() => send(packet), RETRY_MS);
      joining.addEventListener('abort', abortExchange, { once: true });
      acceptPacket = value => {
        try {
          const result = success(accept(value));
          if (result.tag === 'Some') finish(resolve, result.value);
        } catch (error) {
          finish(reject, error);
        }
      };
      send(packet);
    });
  }

  parentSignal.throwIfAborted();
  parentSignal.addEventListener('abort', abort, { once: true });
  try {
    const player = { id: crypto.randomUUID(), name: playerName };
    const plan = await seatPlan(target, player, signal, onStatus, leave => { leaveSquad = leave; });
    invite = plan.invite;
    joining = AbortSignal.any([signal, AbortSignal.timeout(JOIN_TIMEOUT_MS)]);
    onStatus('Connecting to the online match…');
    let endpoint;
    seat = await waitForReady(binding.reservePacketSeat(signal, async (seed, mintSignal) => {
      const reply = await plan.mint(seed.toHex(), mintSignal);
      ticket = grantTicket(reply, plan.matchId, plan.squadId, player.id, playerName);
      endpoint = matchUrl(reply.wt_url, plan.matchId);
      if (plan.listedUrl && matchUrl(plan.listedUrl, plan.matchId) !== endpoint) {
        throw new Error('Lobby changed the WebTransport endpoint during admission');
      }
      const envelope = bytes(reply.grant_hex, 80);
      const context = returned(call.browser_ticket_context(ticket, limits), 'Ticket context');
      return {
        recipient: reply.instance_hex,
        expiresAt: reply.expires_ms,
        async unwrap(recipientSeed, claimSignal) {
          const opened = await unwrapTraffic(recipientSeed, ticket, envelope, context, claimSignal);
          confirmation = opened.confirmation;
          return { send: opened.send, receive: opened.receive };
        },
      };
    }), joining);
    transport = new WebTransport(endpoint, {
      requireUnreliable: true,
      ...(certificateHashes && { serverCertificateHashes: certificateHashes }),
    });
    transport.closed.then(() => lost(new Error('WebTransport session closed')), lost);
    await waitForReady(transport.ready, joining);
    stats.maxDatagramSize = transport.datagrams.maxDatagramSize;
    if (stats.maxDatagramSize < MATCH_MTU) {
      throw new Error(`WebTransport offers ${stats.maxDatagramSize} B per datagram, match requires ${MATCH_MTU} B`);
    }
    transport.datagrams.outgoingMaxAge = 150;
    reader = transport.datagrams.readable.getReader();
    writer = transport.datagrams.writable.getWriter();
    receive().catch(lost);
    machine = success(returned(
      await waitForReady(seat.open.modules.client_render.entries.browser_client_open_online(limits), joining),
      'Packet seat',
    ));
    joining.throwIfAborted();
    const nonce = crypto.getRandomValues(new BigUint64Array(1))[0];
    const challenge = returned(call.browser_challenge(nonce, limits), 'Challenge');
    const connect = await exchange(challenge, packet => returned(
      call.browser_connect_request(ticket, confirmation, nonce, packet, limits), 'Connect request',
    ));
    const step = machine.step.modules.client_render.entries;
    const admission = await exchange(connect, packet => returned(step.browser_client_admit_online(
      ticket, confirmation, nonce, packet, resources, video, nowNs(), limits,
    ), 'Connect response'));
    joining.throwIfAborted();
    joined = true;
    return {
      machine, admission, send, close, stats, invite,
      receive() {
        const packets = inbound;
        inbound = [];
        return packets;
      },
    };
  } catch (error) {
    close(error);
    throw error;
  } finally {
    confirmation?.fill(0);
    ticket = undefined;
  }
}
