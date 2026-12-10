///|
/// Errors raised by the newline-delimited transport boundary.
#derive(Eq, Debug)
pub(all) suberror FramingError {
  InvalidMaxFrameSize
  Closed
  EmptyFrame
  InvalidUtf8
  FrameTooLarge(limit~ : Int32, actual~ : Int32)
  UnexpectedEof
}

///|
pub extend FramingError with Eq::{not_equal, equal}

///|
pub extend FramingError with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// Immutable state for a newline-delimited decoder.
#derive(Eq, Debug)
pub(all) struct FramingState {
  pending : Bytes
  max_frame_bytes : Int32
  closed : Bool
}

///|
pub extend FramingState with Eq::{not_equal, equal}

///|
pub extend FramingState with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// Frames emitted by one feed operation and the state for the next operation.
#derive(Eq, Debug)
pub(all) struct FramingStep {
  state : FramingState
  frames : Array[String]
}

///|
pub extend FramingStep with Eq::{not_equal, equal}

///|
pub extend FramingStep with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// Create a decoder with a positive maximum payload size in bytes.
#warnings("-unused_value")
pub fn framing_state(
  max_frame_bytes~ : Int32,
) -> FramingState raise FramingError {
  if max_frame_bytes <= 0 {
    raise InvalidMaxFrameSize
  }
  { pending: b"", max_frame_bytes, closed: false, }
}

///|
fn decode_frame_view(
  view : BytesView,
  limit : Int32,
) -> String raise FramingError {
  let len = view.length()
  if len == 0 {
    raise EmptyFrame
  }
  if len > limit {
    raise FrameTooLarge(limit~, actual=len)
  }
  @utf8.decode(view) catch {
    _ => raise InvalidUtf8
  }
}

///|
/// Scan `bytes[start..len]` for the first `b'\n'` using unchecked indexing so
/// the native C backend emits a bounds-check-free, auto-vectorizable loop.
fn find_newline(bytes : Bytes, start : Int32, len : Int32) -> Int32 {
  let mut i = start
  while i < len {
    if bytes.unsafe_get(i) == b'\n' {
      return i
    }
    i = i + 1
  }
  -1
}

///|
/// Feed an arbitrary byte chunk. CRLF is accepted by stripping CR before LF,
/// including when CR and LF are split across chunk boundaries at `max_frame_bytes`.
#warnings("-unused_value")
pub fn framing_feed(
  state : FramingState,
  chunk : Bytes,
) -> FramingStep raise FramingError {
  if state.closed {
    raise Closed
  }
  let chunk_len = chunk.length()
  if chunk_len == 0 {
    return { state, frames: [], }
  }
  let pending_len = state.pending.length()
  let limit = state.max_frame_bytes
  // Invariant: `state.pending` never contains '\n', so we only scan `chunk`.
  let first_nl = find_newline(chunk, 0, chunk_len)
  if first_nl < 0 {
    let total = pending_len + chunk_len
    if total > limit &&
      !(total == limit + 1 && chunk.unsafe_get(chunk_len - 1) == b'\r') {
      raise FrameTooLarge(limit~, actual=total)
    }
    let pending = if pending_len == 0 {
      chunk
    } else {
      Bytes::add(state.pending, chunk)
    }
    return { state: { ..state, pending, }, frames: [], }
  }
  let frames : Array[String] = []
  // Emit first line (joining state.pending if non-empty).
  if pending_len == 0 {
    let line_end = if first_nl > 0 && chunk.unsafe_get(first_nl - 1) == b'\r' {
      first_nl - 1
    } else {
      first_nl
    }
    frames.push(
      decode_frame_view(chunk.exact_view(start=0, end=line_end), limit),
    )
  } else {
    let (p_end, c_end) = if first_nl > 0 &&
      chunk.unsafe_get(first_nl - 1) == b'\r' {
      (pending_len, first_nl - 1)
    } else if first_nl == 0 &&
      state.pending.unsafe_get(pending_len - 1) == b'\r' {
      (pending_len - 1, 0)
    } else {
      (pending_len, first_nl)
    }
    let line_len = p_end + c_end
    if line_len == 0 {
      raise EmptyFrame
    }
    if line_len > limit {
      raise FrameTooLarge(limit~, actual=line_len)
    }
    let view = if c_end == 0 {
      state.pending.exact_view(start=0, end=p_end)
    } else {
      let joined = Bytes::add(
        state.pending.exact_view(start=0, end=p_end).to_owned(),
        chunk.exact_view(start=0, end=c_end).to_owned(),
      )
      joined.exact_view(start=0, end=line_len)
    }
    frames.push(decode_frame_view(view, limit))
  }
  // Emit subsequent complete lines directly from `chunk` with zero copy.
  let mut line_start = first_nl + 1
  while line_start < chunk_len {
    let nl = find_newline(chunk, line_start, chunk_len)
    if nl < 0 {
      break
    }
    let line_end = if nl > line_start && chunk.unsafe_get(nl - 1) == b'\r' {
      nl - 1
    } else {
      nl
    }
    frames.push(
      decode_frame_view(chunk.exact_view(start=line_start, end=line_end), limit),
    )
    line_start = nl + 1
  }
  let rem_len = chunk_len - line_start
  if rem_len > limit &&
    !(rem_len == limit + 1 && chunk.unsafe_get(chunk_len - 1) == b'\r') {
    raise FrameTooLarge(limit~, actual=rem_len)
  }
  let pending = if rem_len == 0 {
    b""
  } else {
    chunk.exact_view(start=line_start, end=chunk_len).to_owned()
  }
  { state: { ..state, pending, }, frames, }
}

///|
/// Finish the stream. A partial line is never silently discarded.
#warnings("-unused_value")
pub fn framing_finish(state : FramingState) -> FramingStep raise FramingError {
  if state.closed {
    raise Closed
  }
  if !state.pending.is_empty() {
    raise UnexpectedEof
  }
  { state: { ..state, closed: true, }, frames: [], }
}
