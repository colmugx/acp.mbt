///|
/// Invariant 1 (Transport Framing — Chunk-Boundary Equivalence):
/// For any stream B = c1 || c2 and any max_frame_bytes > 0, feeding B in chunks
/// must agree with feeding B whole, including when CRLF is split at max_frame_bytes.
/// Previously violated by counterexample: max_frame_bytes=4, c1=b"abcd\r", c2=b"\n".
test "invariant_framing_split_crlf_at_exact_limit" {
  let whole_state = @transport.framing_state(max_frame_bytes=4)
  let whole = @transport.framing_feed(whole_state, b"abcd\r\n")
  assert_eq(whole.frames, ["abcd"])
  assert_eq(whole.state.pending, b"")

  let s0 = @transport.framing_state(max_frame_bytes=4)
  let s1 = @transport.framing_feed(s0, b"abcd\r")
  assert_eq(s1.frames, [])
  let s2 = @transport.framing_feed(s1.state, b"\n")
  assert_eq(s2.frames, whole.frames)
  assert_eq(s2.state.pending, whole.state.pending)
}

///|
/// Invariant 2 (Transport Framing — Bounded Pending & Non-LF Rejection):
/// A trailing CR at limit+1 is only valid if immediately followed by LF;
/// any non-LF byte must still raise FrameTooLarge without unbounded buffering.
test "invariant_framing_pending_cr_followed_by_non_lf_rejects" {
  let s0 = @transport.framing_state(max_frame_bytes=4)
  let s1 = @transport.framing_feed(s0, b"abcd\r")
  try @transport.framing_feed(s1.state, b"x\n") catch {
    @transport.FrameTooLarge(limit=4, actual=6) => ()
    _ => fail("unexpected framing error")
  } noraise {
    _ => fail("expected FrameTooLarge when CR at limit+1 is not followed by LF")
  }
}

///|
/// Invariant 3 (JSON-RPC Codec — Exact Int64 Round-Trip at Boundaries):
/// RequestId::Number preserves exact 64-bit signed integers including
/// Int64::min_value, Int64::max_value, and 2^53+1 (above IEEE-754 safe range).
test "invariant_jsonrpc_exact_int64_roundtrip" {
  let ids : Array[Int64] = [
    -9223372036854775808L, -9007199254740993L, -1L, 0L, 1L, 9007199254740993L, 9223372036854775807L,
  ]
  for id in ids {
    let msg = @jsonrpc.JsonRpcMessage::request(
      @jsonrpc.JsonRpcRequest::new(
        id=@jsonrpc.RequestId::Number(id),
        method_name="ping",
      ),
    )
    let wire = @jsonrpc.jsonrpc_encode(msg)
    let decoded = @jsonrpc.jsonrpc_decode(wire)
    assert_eq(decoded, msg)
  }
}

///|
/// Invariant 4 (v1 Session Fold — Batch vs Sequential Equivalence & Immutability):
/// session_update_apply_all(s, us) == fold_left(session_update_apply, Ok(s), us),
/// and input state `s` is never mutated even across mixed chunks, upserts, and errors.
test "invariant_v1_fold_batch_equals_sequential_and_immutable" {
  let chunk1 = @protocol.session_update_from_json(
    @json.parse(
      "{\"sessionUpdate\":\"agent_message_chunk\",\"messageId\":\"m1\",\"content\":{\"type\":\"text\",\"text\":\"a\"}}",
    ),
  )
  let chunk2 = @protocol.session_update_from_json(
    @json.parse(
      "{\"sessionUpdate\":\"agent_message_chunk\",\"messageId\":\"m1\",\"content\":{\"type\":\"text\",\"text\":\"b\"}}",
    ),
  )
  let base = match
    @protocol.session_update_apply(
      @protocol.session_update_fold(known_modes=[]),
      chunk1,
    ) {
    Ok(s) => s
    Err(_) => fail("unexpected")
  }
  let base_blocks_before = base.agent_messages[0].blocks.length()
  let batch = @protocol.session_update_apply_all(base, [chunk2, chunk2, chunk2])
  let mut seq = Ok(base)
  for u in [chunk2, chunk2, chunk2] {
    seq = match seq {
      Ok(s) => @protocol.session_update_apply(s, u)
      Err(e) => Err(e)
    }
  }
  assert_eq(batch, seq)
  // Input state must remain strictly unmutated.
  assert_eq(base.agent_messages[0].blocks.length(), base_blocks_before)
}

///|
/// Invariant 5 (v2 Session Fold — Batch vs Sequential Equivalence & Immutability on Error):
/// experimental_v2_session_fold_apply_all(s, us) == fold_left(apply, Ok(s), us),
/// and a mid-batch failure leaves `s` completely untouched.
test "invariant_v2_fold_batch_equals_sequential_and_error_atomic" {
  let c1 = @experimental.experimental_v2_decode_session_update(
    @json.parse(
      "{\"sessionUpdate\":\"agent_message_chunk\",\"messageId\":\"m1\",\"content\":{\"type\":\"text\",\"text\":\"hello\"}}",
    ),
  )
  let c2 = @experimental.experimental_v2_decode_session_update(
    @json.parse(
      "{\"sessionUpdate\":\"agent_message_chunk\",\"messageId\":\"m1\",\"content\":{\"type\":\"text\",\"text\":\" world\"}}",
    ),
  )
  let bad_state = @experimental.experimental_v2_decode_session_update(
    @json.parse(
      "{\"sessionUpdate\":\"state_update\",\"state\":\"requires_action\"}",
    ),
  )
  let base = match
    @experimental.experimental_v2_session_fold_apply(
      @experimental.experimental_v2_session_fold_new(),
      c1,
    ) {
    Ok(s) => s
    Err(_) => fail("unexpected")
  }
  let batch_ok = @experimental.experimental_v2_session_fold_apply_all(base, [
    c2, c2,
  ])
  let mut seq_ok = Ok(base)
  for u in [c2, c2] {
    seq_ok = match seq_ok {
      Ok(s) => @experimental.experimental_v2_session_fold_apply(s, u)
      Err(e) => Err(e)
    }
  }
  assert_eq(batch_ok, seq_ok)
  // Mid-batch error (idle -> requires_action) must fail atomically without mutating `base`.
  let batch_err = @experimental.experimental_v2_session_fold_apply_all(base, [
    c2, bad_state,
  ])
  assert_true(batch_err is Err(_))
  assert_eq(base.agent_messages[0].blocks.length(), 1)
}
