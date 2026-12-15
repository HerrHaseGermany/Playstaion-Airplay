import test from 'node:test';
import assert from 'node:assert/strict';
import { watchVoiceMetrics } from './voice-metrics.mjs';

test('metrics preserve packet identity and sending while measuring dispatch delay', () => {
  let time = 10, prepared, sent;
  const packet = Buffer.from('encoded audio');
  const voice = { ping: { ws: 25 },
    prepareAudioPacket(value) { assert.equal(this, voice); prepared = value; return value; },
    dispatchAudio() { assert.equal(this, voice); sent = prepared; prepared = undefined; return Boolean(sent); },
  };
  const originalPrepare = voice.prepareAudioPacket, originalDispatch = voice.dispatchAudio;
  const results = [];
  const metrics = watchVoiceMetrics(voice, () => ({ pendingPCMBytes: 0 }), value => results.push(value), { now: () => time });
  try {
    assert.equal(voice.prepareAudioPacket(packet), packet);
    time = 30;
    assert.equal(voice.dispatchAudio(), true);
    assert.equal(sent, packet);
    assert.equal(voice.dispatchAudio(), false);
    metrics.sample();
    assert.deepEqual(results[0], { packets: 1, dispatchMeanMs: 20, dispatchMaxMs: 20, gatewayPingMs: 25, pendingPCMBytes: 0 });
    metrics.sample();
    assert.equal(results[1].packets, 0);
    assert.equal(results[1].dispatchMaxMs, null);
  } finally { metrics.stop(); }
  assert.equal(voice.prepareAudioPacket, originalPrepare);
  assert.equal(voice.dispatchAudio, originalDispatch);
});

test('unprepared or disconnected packets are not reported as sent', () => {
  const voice = { prepareAudioPacket() {}, dispatchAudio() { return false; }, ping: {} };
  let result;
  const metrics = watchVoiceMetrics(voice, () => ({}), value => { result = value; });
  try {
    voice.prepareAudioPacket(Buffer.alloc(1));
    voice.dispatchAudio();
    metrics.sample();
    assert.equal(result.packets, 0);
    assert.equal(result.gatewayPingMs, null);
  } finally { metrics.stop(); }
});
