///|
test "bench_transport_framing_chunked_32kb" (b : @bench.T) {
  let payload = Bytes::make(32768, b'a')
  let chunks : Array[Bytes] = []
  let mut i = 0
  while i < payload.length() {
    let end = if i + 64 < payload.length() { i + 64 } else { payload.length() }
    chunks.push(payload.exact_view(start=i, end~).to_owned())
    i = end
  }
  chunks.push(b"\n")
  b.bench(fn() {
    let mut state = @transport.framing_state(max_frame_bytes=65536) catch {
      _ => abort("unreachable")
    }
    for chunk in chunks {
      let step = @transport.framing_feed(state, chunk) catch {
        _ => abort("unreachable")
      }
      state = step.state
    }
    b.keep(state)
  })
}

///|
test "bench_transport_framing_100_frames" (b : @bench.T) {
  let buf = StringBuilder()
  for i = 0; i < 100; i = i + 1 {
    buf.write_string(
      "{\"jsonrpc\":\"2.0\",\"method\":\"session/update\",\"params\":{\"sessionId\":\"s1\",\"update\":{\"sessionUpdate\":\"agent_message_chunk\",\"content\":{\"type\":\"text\",\"text\":\"hello world\"}}}}\n",
    )
  }
  let bytes = @utf8.encode(buf.to_string())
  b.bench(fn() {
    let state = @transport.framing_state(max_frame_bytes=65536) catch {
      _ => abort("unreachable")
    }
    let step = @transport.framing_feed(state, bytes) catch {
      _ => abort("unreachable")
    }
    b.keep(step.frames.length())
  })
}

///|
test "bench_jsonrpc_encode_decode_100" (b : @bench.T) {
  let sample = "{\"jsonrpc\":\"2.0\",\"id\":42,\"method\":\"session/prompt\",\"params\":{\"sessionId\":\"sess-1\",\"prompt\":[{\"type\":\"text\",\"text\":\"hello world\"}]}}"
  let msg = @jsonrpc.jsonrpc_decode(sample) catch { _ => abort("unreachable") }
  b.bench(fn() {
    let mut total = 0
    for i = 0; i < 100; i = i + 1 {
      let encoded = @jsonrpc.jsonrpc_encode(msg) catch {
        _ => abort("unreachable")
      }
      let decoded = @jsonrpc.jsonrpc_decode(encoded) catch {
        _ => abort("unreachable")
      }
      match decoded {
        Request(r) => total = total + r.method_name.length()
        _ => ()
      }
    }
    b.keep(total)
  })
}

///|
test "bench_protocol_v1_session_update_roundtrip_100" (b : @bench.T) {
  let raw = "{\"sessionUpdate\":\"agent_message_chunk\",\"content\":{\"type\":\"text\",\"text\":\"The quick brown fox jumps over the lazy dog.\"}}"
  let json = @json.parse(raw) catch { _ => abort("unreachable") }
  b.bench(fn() {
    let mut count = 0
    for i = 0; i < 100; i = i + 1 {
      let parsed = @protocol.session_update_from_json(json) catch {
        _ => abort("unreachable")
      }
      let encoded = @protocol.session_update_to_json(parsed) catch {
        _ => abort("unreachable")
      }
      match encoded {
        Object(m) => count = count + m.length()
        _ => ()
      }
    }
    b.keep(count)
  })
}

///|
test "bench_experimental_v2_session_update_roundtrip_100" (b : @bench.T) {
  let raw = "{\"sessionUpdate\":\"agent_message_chunk\",\"messageId\":\"msg-1\",\"content\":{\"type\":\"text\",\"text\":\"The quick brown fox jumps over the lazy dog.\"}}"
  let json = @json.parse(raw) catch { _ => abort("unreachable") }
  b.bench(fn() {
    let mut count = 0
    for i = 0; i < 100; i = i + 1 {
      let parsed = @experimental.experimental_v2_decode_session_update(json) catch {
        _ => abort("unreachable")
      }
      let encoded = @experimental.experimental_v2_encode_session_update(parsed) catch {
        _ => abort("unreachable")
      }
      match encoded {
        Object(m) => count = count + m.length()
        _ => ()
      }
    }
    b.keep(count)
  })
}

///|
test "bench_experimental_v2_session_fold_500_chunks" (b : @bench.T) {
  let raw = "{\"sessionUpdate\":\"agent_message_chunk\",\"messageId\":\"msg-1\",\"content\":{\"type\":\"text\",\"text\":\"token \"}}"
  let json = @json.parse(raw) catch { _ => abort("unreachable") }
  let update = @experimental.experimental_v2_decode_session_update(json) catch {
    _ => abort("unreachable")
  }
  b.bench(fn() {
    let mut state = @experimental.experimental_v2_session_fold_new()
    for i = 0; i < 500; i = i + 1 {
      state = match
        @experimental.experimental_v2_session_fold_apply(state, update) {
        Ok(next) => next
        Err(_) => abort("unreachable")
      }
    }
    b.keep(state.agent_messages.length())
  })
}

///|
test "bench_experimental_v2_session_fold_apply_all_500_chunks" (b : @bench.T) {
  let raw = "{\"sessionUpdate\":\"agent_message_chunk\",\"messageId\":\"msg-1\",\"content\":{\"type\":\"text\",\"text\":\"token \"}}"
  let json = @json.parse(raw) catch { _ => abort("unreachable") }
  let update = @experimental.experimental_v2_decode_session_update(json) catch {
    _ => abort("unreachable")
  }
  let updates : Array[@experimental.ExperimentalV2SessionUpdate] = Array::make(
    500, update,
  )
  b.bench(fn() {
    let state = match
      @experimental.experimental_v2_session_fold_apply_all(
        @experimental.experimental_v2_session_fold_new(),
        updates,
      ) {
      Ok(next) => next
      Err(_) => abort("unreachable")
    }
    b.keep(state.agent_messages.length())
  })
}

///|
test "bench_protocol_v1_session_fold_500_chunks" (b : @bench.T) {
  let raw = "{\"sessionUpdate\":\"agent_message_chunk\",\"messageId\":\"msg-1\",\"content\":{\"type\":\"text\",\"text\":\"token \"}}"
  let json = @json.parse(raw) catch { _ => abort("unreachable") }
  let update = @protocol.session_update_from_json(json) catch {
    _ => abort("unreachable")
  }
  b.bench(fn() {
    let mut state = @protocol.session_update_fold(known_modes=[])
    for i = 0; i < 500; i = i + 1 {
      state = match @protocol.session_update_apply(state, update) {
        Ok(next) => next
        Err(_) => abort("unreachable")
      }
    }
    b.keep(state.agent_messages.length())
  })
}

///|
test "bench_protocol_v1_session_fold_apply_all_500_chunks" (b : @bench.T) {
  let raw = "{\"sessionUpdate\":\"agent_message_chunk\",\"messageId\":\"msg-1\",\"content\":{\"type\":\"text\",\"text\":\"token \"}}"
  let json = @json.parse(raw) catch { _ => abort("unreachable") }
  let update = @protocol.session_update_from_json(json) catch {
    _ => abort("unreachable")
  }
  let updates : Array[@protocol.SessionUpdate] = Array::make(500, update)
  b.bench(fn() {
    let state = match
      @protocol.session_update_apply_all(
        @protocol.session_update_fold(known_modes=[]),
        updates,
      ) {
      Ok(next) => next
      Err(_) => abort("unreachable")
    }
    b.keep(state.agent_messages.length())
  })
}
