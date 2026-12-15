// Observe the public prepare/dispatch methods without changing packet pacing.
// Only aggregate durations, packet counts, and public gateway ping are reported.
export function watchVoiceMetrics(voice, readQueue, report, {
  now = () => performance.now(), intervalMs = 10_000,
} = {}) {
  const originalPrepare = voice.prepareAudioPacket;
  const originalDispatch = voice.dispatchAudio;
  let preparedAt, count = 0, total = 0, maximum = 0;
  function prepare(...args) {
    const result = originalPrepare.apply(this, args);
    preparedAt = result === undefined ? undefined : now();
    return result;
  }
  function dispatch(...args) {
    const sent = originalDispatch.apply(this, args);
    if (sent && preparedAt !== undefined) {
      const elapsed = now() - preparedAt;
      count++;
      total += elapsed;
      maximum = Math.max(maximum, elapsed);
      preparedAt = undefined;
    }
    return sent;
  }
  voice.prepareAudioPacket = prepare;
  voice.dispatchAudio = dispatch;
  function sample() {
    const ping = voice.ping?.ws;
    report({ packets: count, dispatchMeanMs: count ? total / count : null,
      dispatchMaxMs: count ? maximum : null,
      gatewayPingMs: Number.isFinite(ping) ? ping : null, ...readQueue() });
    count = total = maximum = 0;
  }
  const timer = setInterval(sample, intervalMs);
  timer.unref();
  return { sample, stop() {
    clearInterval(timer);
    if (voice.prepareAudioPacket === prepare) voice.prepareAudioPacket = originalPrepare;
    if (voice.dispatchAudio === dispatch) voice.dispatchAudio = originalDispatch;
  } };
}
