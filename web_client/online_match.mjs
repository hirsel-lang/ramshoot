const GRANT_REVISION = 16;
const CARRIER_WEBTRANSPORT = 2;
const MATCH_MTU = 1200;
const RECEIVE_LIMIT = 64;
const RETRY_MS = 200;
const JOIN_TIMEOUT_MS = 10_000;

const encode = new TextEncoder();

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

async function lobby(path, signal, body) {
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
  if (!response.ok) throw new Error(`Lobby refused the request (HTTP ${response.status})`);
  return JSON.parse(await response.text(), (key, value, context) =>
    key === 'match_id' && typeof value === 'number' ? BigInt(context.source) : value,
  );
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

function grantTicket(reply, matchId, playerId, playerName) {
  if (reply.revision !== GRANT_REVISION || reply.carrier !== CARRIER_WEBTRANSPORT
      || reply.match_id !== matchId || reply.squad_id !== 0
      || reply.player_id !== playerId || reply.name !== playerName
      || !Number.isSafeInteger(reply.issued_ms) || !Number.isSafeInteger(reply.expires_ms)
      || !(reply.expires_ms > reply.issued_ms) || Date.now() >= reply.expires_ms
      || typeof reply.epoch !== 'string' || !/^[0-9]+$/.test(reply.epoch)
      || typeof reply.reservation !== 'string' || !/^[1-9][0-9]*$/.test(reply.reservation)) {
    throw new Error('Lobby returned a grant for a different seat or an expired grant');
  }
  return {
    match_id: matchId,
    squad_id: 0n,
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

export async function openOnlineMatch({
  binding, resources, video, limits, parentSignal, playerName, certificateHashes, nowNs, onLost,
}) {
  if (!globalThis.WebTransport) throw new Error('This browser does not support WebTransport');
  const carrier = new AbortController();
  const signal = AbortSignal.any([parentSignal, carrier.signal]);
  const joining = AbortSignal.any([signal, AbortSignal.timeout(JOIN_TIMEOUT_MS)]);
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
    const listed = (await lobby('/api/v1/servers', joining)).servers?.[0];
    if (typeof listed?.match_id !== 'bigint' || !listed.wt_url) {
      throw new Error('The match lobby has no online browser endpoint');
    }
    const endpoint = matchUrl(listed.wt_url, listed.match_id);
    const playerId = crypto.randomUUID();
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

    seat = await waitForReady(binding.reservePacketSeat(signal, async (seed, mintSignal) => {
      const reply = await lobby('/api/v1/tickets', mintSignal, {
        match_id: JSON.rawJSON(String(listed.match_id)),
        player_id: playerId,
        name: playerName,
        revision: GRANT_REVISION,
        carrier: CARRIER_WEBTRANSPORT,
        recipient_hex: seed.toHex(),
      });
      ticket = grantTicket(reply, listed.match_id, playerId, playerName);
      if (matchUrl(reply.wt_url, listed.match_id) !== endpoint) {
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
      machine, admission, send, close, stats,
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
