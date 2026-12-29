import { useCallback, useRef, useState } from 'react';

function processSSELine(line, onText, onError) {
  if (!line.startsWith('data: ')) return false;
  const data = line.slice(6);
  if (data === '[DONE]') return true;
  try {
    const parsed = JSON.parse(data);
    if (parsed.text) onText(parsed.text);
    if (parsed.error) onError(parsed.error);
  } catch {
    /* malformed frame — ignore */
  }
  return false;
}

function drainSSEBuffer(buffer, onText, onError) {
  let remaining = buffer;
  let sepIndex;
  while ((sepIndex = remaining.indexOf('\n\n')) !== -1) {
    const frame = remaining.slice(0, sepIndex);
    remaining = remaining.slice(sepIndex + 2);
    for (const line of frame.split('\n')) {
      if (processSSELine(line, onText, onError)) {
        return { remaining, done: true };
      }
    }
  }
  return { remaining, done: false };
}

// Streams Server-Sent Events from the ai-service (/api/ai/*). This app has no
// auth, so there are no tokens to attach.
export function useAIStream() {
  const [text, setText] = useState('');
  const [isStreaming, setIsStreaming] = useState(false);
  const [error, setError] = useState(null);
  const abortRef = useRef(null);

  const stream = useCallback(async (endpoint, body) => {
    setText('');
    setError(null);
    setIsStreaming(true);

    const controller = new AbortController();
    abortRef.current = controller;
    const appendText = (chunk) => setText((prev) => prev + chunk);

    try {
      const res = await fetch(`/api/ai/${endpoint}`, {
        method: 'POST',
        signal: controller.signal,
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(body),
      });

      if (!res.ok || !res.body) {
        throw new Error(`Stream failed: HTTP ${res.status}`);
      }

      const reader = res.body.getReader();
      const decoder = new TextDecoder();
      let buffer = '';

      while (true) {
        const { done, value } = await reader.read();
        if (done) break;
        buffer += decoder.decode(value, { stream: true });
        const result = drainSSEBuffer(buffer, appendText, setError);
        buffer = result.remaining;
        if (result.done) return;
      }
    } catch (err) {
      if (err.name !== 'AbortError') setError(err.message);
    } finally {
      setIsStreaming(false);
    }
  }, []);

  const abort = useCallback(() => {
    abortRef.current?.abort();
    setIsStreaming(false);
  }, []);

  return { text, isStreaming, error, stream, abort };
}
