///|
/// A plan represented as structured entries with a stable `planId`.
#derive(Eq, Debug)
pub(all) struct PlanItems {
  plan_id : PlanId
  entries : Array[PlanEntry]
  meta : ProtocolNullable[Json]
}

///|
pub extend PlanItems with Eq::{not_equal, equal}

///|
pub extend PlanItems with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// A plan represented as Markdown with a stable `planId`.
#derive(Eq, Debug)
pub(all) struct PlanMarkdown {
  plan_id : PlanId
  content : String
  path : ProtocolNullable[String]
  meta : ProtocolNullable[Json]
}

///|
pub extend PlanMarkdown with Eq::{not_equal, equal}

///|
pub extend PlanMarkdown with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// Updated content for an ID-addressed plan.
#derive(Eq, Debug)
pub(all) enum PlanUpdateContent {
  Items(PlanItems)
  Markdown(PlanMarkdown)
}

///|
pub extend PlanUpdateContent with Eq::{not_equal, equal}

///|
pub extend PlanUpdateContent with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// Return the stable `planId` carried by a `PlanUpdateContent` variant.
pub fn PlanUpdateContent::plan_id(self : PlanUpdateContent) -> PlanId {
  match self {
    Items(value) => value.plan_id
    Markdown(value) => value.plan_id
  }
}

///|
/// A content update replacing the plan identified by `plan.plan_id()`.
#derive(Eq, Debug)
pub(all) struct PlanUpdate {
  plan : PlanUpdateContent
  meta : ProtocolNullable[Json]
}

///|
pub extend PlanUpdate with Eq::{not_equal, equal}

///|
pub extend PlanUpdate with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// Removal notice for a plan identified by `planId`.
#derive(Eq, Debug)
pub(all) struct PlanRemoved {
  plan_id : PlanId
  meta : ProtocolNullable[Json]
}

///|
pub extend PlanRemoved with Eq::{not_equal, equal}

///|
pub extend PlanRemoved with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// Presentation severity hint for a live session notice.
#derive(Eq, Debug)
pub(all) enum NoticeSeverity {
  Info
  Warning
  Error
  Other(String)
}

///|
pub extend NoticeSeverity with Eq::{not_equal, equal}

///|
pub extend NoticeSeverity with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// Fire-and-forget live notice for the user.
#derive(Eq, Debug)
pub(all) struct Notice {
  severity : NoticeSeverity
  title : String
  description : ProtocolNullable[String]
  meta : ProtocolNullable[Json]
}

///|
pub extend Notice with Eq::{not_equal, equal}

///|
pub extend Notice with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// Lifecycle status of an ID-addressed context compaction.
#derive(Eq, Debug)
pub(all) enum CompactionStatus {
  InProgress
  Completed
  Failed
  Cancelled
  Other(String)
}

///|
pub extend CompactionStatus with Eq::{not_equal, equal}

///|
pub extend CompactionStatus with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// A context compaction upsert keyed by `compactionId`.
#derive(Eq, Debug)
pub(all) struct CompactionUpdate {
  compaction_id : CompactionId
  status : CompactionStatus
  summary : ProtocolNullable[Array[ContentBlock]]
  error : ProtocolNullable[String]
  meta : ProtocolNullable[Json]
}

///|
pub extend CompactionUpdate with Eq::{not_equal, equal}

///|
pub extend CompactionUpdate with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// A streamed content block appended to a context compaction's summary.
#derive(Eq, Debug)
pub(all) struct CompactionSummaryChunk {
  compaction_id : CompactionId
  content : ContentBlock
  meta : ProtocolNullable[Json]
}

///|
pub extend CompactionSummaryChunk with Eq::{not_equal, equal}

///|
pub extend CompactionSummaryChunk with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// Client-initiated session mutations permitted for a specific subagent session.
#derive(Eq, Debug)
pub(all) struct SubagentSessionCapabilities {
  cancel : ProtocolNullable[CapabilityMarker]
  meta : ProtocolNullable[Json]
}

///|
pub extend SubagentSessionCapabilities with Eq::{not_equal, equal}

///|
pub extend SubagentSessionCapabilities with @moonbitlang/core/debug.Debug::{
  to_repr,
}

///|
/// Reason a child session's foreground work entered the `idle` state.
#derive(Eq, Debug)
pub(all) enum IdleStopReason {
  EndTurn
  MaxTokens
  MaxTurnRequests
  Refusal
  Cancelled
  Error(ProtocolNullable[@jsonrpc.JsonRpcError])
  Other(stop_reason~ : String, extra~ : Map[String, Json])
}

///|
pub extend IdleStopReason with Eq::{not_equal, equal}

///|
pub extend IdleStopReason with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// Current foreground-work state snapshot of a reusable child session.
#derive(Eq, Debug)
pub(all) enum StateUpdate {
  Running(meta~ : ProtocolNullable[Json])
  Idle(
    stop_reason~ : ProtocolNullable[IdleStopReason],
    meta~ : ProtocolNullable[Json],
  )
  RequiresAction(meta~ : ProtocolNullable[Json])
  Unknown(meta~ : ProtocolNullable[Json])
  Other(state~ : String, fields~ : Map[String, Json])
}

///|
pub extend StateUpdate with Eq::{not_equal, equal}

///|
pub extend StateUpdate with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// Notification announcing or patching a child subagent session association.
#derive(Eq, Debug)
pub(all) struct SubagentUpdate {
  session_id : SessionId
  title : ProtocolNullable[String]
  description : ProtocolNullable[String]
  capabilities : ProtocolNullable[SubagentSessionCapabilities]
  state : ProtocolNullable[StateUpdate]
  cwd : ProtocolNullable[String]
  additional_directories : ProtocolNullable[Array[String]]
  meta : ProtocolNullable[Json]
}

///|
pub extend SubagentUpdate with Eq::{not_equal, equal}

///|
pub extend SubagentUpdate with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// An upsert for an inter-session message observed in a session's transcript.
#derive(Eq, Debug)
pub(all) struct SessionMessage {
  message_id : MessageId
  sender_session_id : ProtocolNullable[SessionId]
  recipient_session_id : ProtocolNullable[SessionId]
  sender_message_id : ProtocolNullable[MessageId]
  recipient_message_id : ProtocolNullable[MessageId]
  content : ProtocolNullable[Array[ContentBlock]]
  meta : ProtocolNullable[Json]
}

///|
pub extend SessionMessage with Eq::{not_equal, equal}

///|
pub extend SessionMessage with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// A streamed content block appended to an inter-session message.
#derive(Eq, Debug)
pub(all) struct SessionMessageChunk {
  message_id : MessageId
  content : ContentBlock
  meta : ProtocolNullable[Json]
}

///|
pub extend SessionMessageChunk with Eq::{not_equal, equal}

///|
pub extend SessionMessageChunk with @moonbitlang/core/debug.Debug::{to_repr}

///|
fn encode_content_block_array(
  blocks : Array[ContentBlock],
) -> Json raise ProtocolDecodeError {
  let items : Array[Json] = []
  for block in blocks {
    items.push(content_block_to_json(block))
  }
  Json::array(items)
}

///|
fn decode_content_block_array(
  value : Json,
  path~ : String,
) -> Array[ContentBlock] raise ProtocolDecodeError {
  let raw_items = protocol_require_array(value, path~)
  let items : Array[ContentBlock] = []
  for i, item in raw_items {
    items.push(
      content_block_from_json(item, path=path + "[" + i.to_string() + "]"),
    )
  }
  items
}

///|
fn encode_plan_update_content(
  value : PlanUpdateContent,
) -> Json raise ProtocolDecodeError {
  let fields : Map[String, Json] = Map([])
  match value {
    Items(items) => {
      fields["type"] = Json::string("items")
      fields["planId"] = Json::string(items.plan_id)
      let encoded_entries : Array[Json] = []
      for entry in items.entries {
        encoded_entries.push(encode_plan_entry(entry))
      }
      fields["entries"] = Json::array(encoded_entries)
      protocol_put_meta(fields, items.meta)
    }
    Markdown(md) => {
      fields["type"] = Json::string("markdown")
      fields["planId"] = Json::string(md.plan_id)
      fields["content"] = Json::string(md.content)
      match md.path {
        Omitted => ()
        Null => fields["path"] = Json::null()
        Value(path) => {
          let validated = protocol_validate_absolute_path(
            path,
            field_path="plan.path",
          )
          fields["path"] = Json::string(validated)
        }
      }
      protocol_put_meta(fields, md.meta)
    }
  }
  Json::object(fields)
}

///|
fn decode_plan_update_content(
  value : Json,
  path~ : String,
) -> PlanUpdateContent raise ProtocolDecodeError {
  let fields = protocol_require_object(value, path~)
  let kind = protocol_required_string(fields, "type", path=path + ".type")
  match kind {
    "items" => {
      protocol_reject_unknown(
        fields,
        ["type", "planId", "entries", "_meta"],
        prefix=path,
      )
      let plan_id = protocol_required_string(
        fields,
        "planId",
        path=path + ".planId",
      )
      let raw_entries = match fields.get("entries") {
        Some(raw) => protocol_require_array(raw, path=path + ".entries")
        None => raise MissingField(path=path + ".entries")
      }
      let entries : Array[PlanEntry] = []
      for i, item in raw_entries {
        entries.push(
          decode_plan_entry(item, path=path + ".entries[" + i.to_string() + "]"),
        )
      }
      let meta = protocol_meta(fields, path=path + "._meta")
      Items({ plan_id, entries, meta, })
    }
    "markdown" => {
      protocol_reject_unknown(
        fields,
        ["type", "planId", "content", "path", "_meta"],
        prefix=path,
      )
      let plan_id = protocol_required_string(
        fields,
        "planId",
        path=path + ".planId",
      )
      let content = protocol_required_string(
        fields,
        "content",
        path=path + ".content",
      )
      let plan_path = match
        protocol_nullable_string(fields, "path", path=path + ".path") {
        Omitted => Omitted
        Null => Null
        Value(p) =>
          Value(protocol_validate_absolute_path(p, field_path=path + ".path"))
      }
      let meta = protocol_meta(fields, path=path + "._meta")
      Markdown({ plan_id, content, path: plan_path, meta, })
    }
    _ => raise InvalidDiscriminator(path=path + ".type", value=kind)
  }
}

///|
/// Encode a `PlanUpdate` payload (without the outer `sessionUpdate` tag).
pub fn plan_update_to_json(
  value : PlanUpdate,
) -> Json raise ProtocolDecodeError {
  let fields : Map[String, Json] = Map([])
  fields["plan"] = encode_plan_update_content(value.plan)
  protocol_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
/// Decode a `PlanUpdate` payload.
pub fn plan_update_from_json(
  value : Json,
  path~ : String = "planUpdate",
) -> PlanUpdate raise ProtocolDecodeError {
  let fields = protocol_require_object(value, path~)
  protocol_reject_unknown(fields, ["plan", "_meta"], prefix=path)
  let raw_plan = protocol_required(fields, "plan", path=path + ".plan")
  let plan = decode_plan_update_content(raw_plan, path=path + ".plan")
  let meta = protocol_meta(fields, path=path + "._meta")
  { plan, meta, }
}

///|
/// Encode a `PlanRemoved` payload.
pub fn plan_removed_to_json(
  value : PlanRemoved,
) -> Json raise ProtocolDecodeError {
  let fields : Map[String, Json] = Map([])
  fields["planId"] = Json::string(value.plan_id)
  protocol_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
/// Decode a `PlanRemoved` payload.
pub fn plan_removed_from_json(
  value : Json,
  path~ : String = "planRemoved",
) -> PlanRemoved raise ProtocolDecodeError {
  let fields = protocol_require_object(value, path~)
  protocol_reject_unknown(fields, ["planId", "_meta"], prefix=path)
  let plan_id = protocol_required_string(
    fields,
    "planId",
    path=path + ".planId",
  )
  let meta = protocol_meta(fields, path=path + "._meta")
  { plan_id, meta, }
}

///|
fn encode_notice_severity(value : NoticeSeverity) -> Json {
  Json::string(
    match value {
      Info => "info"
      Warning => "warning"
      Error => "error"
      Other(raw) => raw
    },
  )
}

///|
fn decode_notice_severity(
  value : Json,
  path~ : String,
) -> NoticeSeverity raise ProtocolDecodeError {
  match protocol_decode_string(value, path~) {
    "info" => Info
    "warning" => Warning
    "error" => Error
    other => Other(other)
  }
}

///|
/// Encode a `Notice` payload.
pub fn notice_to_json(value : Notice) -> Json raise ProtocolDecodeError {
  if value.title.length() == 0 {
    raise InvalidField(path="notice.title", reason="must be non-empty")
  }
  let fields : Map[String, Json] = Map([])
  fields["severity"] = encode_notice_severity(value.severity)
  fields["title"] = Json::string(value.title)
  match value.description {
    Omitted => ()
    Null => fields["description"] = Json::null()
    Value(desc) => fields["description"] = Json::string(desc)
  }
  protocol_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
/// Decode a `Notice` payload.
pub fn notice_from_json(
  value : Json,
  path~ : String = "notice",
) -> Notice raise ProtocolDecodeError {
  let fields = protocol_require_object(value, path~)
  protocol_reject_unknown(
    fields,
    ["severity", "title", "description", "_meta"],
    prefix=path,
  )
  let raw_severity = protocol_required(
    fields,
    "severity",
    path=path + ".severity",
  )
  let severity = decode_notice_severity(raw_severity, path=path + ".severity")
  let title = protocol_required_string(fields, "title", path=path + ".title")
  if title.length() == 0 {
    raise InvalidField(path=path + ".title", reason="must be non-empty")
  }
  let description = protocol_nullable_string(
    fields,
    "description",
    path=path + ".description",
  )
  let meta = protocol_meta(fields, path=path + "._meta")
  { severity, title, description, meta, }
}

///|
fn encode_compaction_status(value : CompactionStatus) -> Json {
  Json::string(
    match value {
      InProgress => "in_progress"
      Completed => "completed"
      Failed => "failed"
      Cancelled => "cancelled"
      Other(raw) => raw
    },
  )
}

///|
fn decode_compaction_status(
  value : Json,
  path~ : String,
) -> CompactionStatus raise ProtocolDecodeError {
  match protocol_decode_string(value, path~) {
    "in_progress" => InProgress
    "completed" => Completed
    "failed" => Failed
    "cancelled" => Cancelled
    other => Other(other)
  }
}

///|
/// Encode a `CompactionUpdate` payload.
pub fn compaction_update_to_json(
  value : CompactionUpdate,
) -> Json raise ProtocolDecodeError {
  let fields : Map[String, Json] = Map([])
  fields["compactionId"] = Json::string(value.compaction_id)
  fields["status"] = encode_compaction_status(value.status)
  match value.summary {
    Omitted => ()
    Null => fields["summary"] = Json::null()
    Value(blocks) => fields["summary"] = encode_content_block_array(blocks)
  }
  match value.error {
    Omitted => ()
    Null => fields["error"] = Json::null()
    Value(msg) => fields["error"] = Json::string(msg)
  }
  protocol_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
/// Decode a `CompactionUpdate` payload.
pub fn compaction_update_from_json(
  value : Json,
  path~ : String = "compactionUpdate",
) -> CompactionUpdate raise ProtocolDecodeError {
  let fields = protocol_require_object(value, path~)
  protocol_reject_unknown(
    fields,
    ["compactionId", "status", "summary", "error", "_meta"],
    prefix=path,
  )
  let compaction_id = protocol_required_string(
    fields,
    "compactionId",
    path=path + ".compactionId",
  )
  let raw_status = protocol_required(fields, "status", path=path + ".status")
  let status = decode_compaction_status(raw_status, path=path + ".status")
  let summary : ProtocolNullable[Array[ContentBlock]] = match
    protocol_field(fields, "summary") {
    Omitted => Omitted
    Null => Null
    Value(raw) => Value(decode_content_block_array(raw, path=path + ".summary"))
  }
  let error = protocol_nullable_string(fields, "error", path=path + ".error")
  let meta = protocol_meta(fields, path=path + "._meta")
  { compaction_id, status, summary, error, meta, }
}

///|
/// Encode a `CompactionSummaryChunk` payload.
pub fn compaction_summary_chunk_to_json(
  value : CompactionSummaryChunk,
) -> Json raise ProtocolDecodeError {
  let fields : Map[String, Json] = Map([])
  fields["compactionId"] = Json::string(value.compaction_id)
  fields["content"] = content_block_to_json(value.content)
  protocol_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
/// Decode a `CompactionSummaryChunk` payload.
pub fn compaction_summary_chunk_from_json(
  value : Json,
  path~ : String = "compactionSummaryChunk",
) -> CompactionSummaryChunk raise ProtocolDecodeError {
  let fields = protocol_require_object(value, path~)
  protocol_reject_unknown(
    fields,
    ["compactionId", "content", "_meta"],
    prefix=path,
  )
  let compaction_id = protocol_required_string(
    fields,
    "compactionId",
    path=path + ".compactionId",
  )
  let raw_content = protocol_required(fields, "content", path=path + ".content")
  let content = content_block_from_json(raw_content, path=path + ".content")
  let meta = protocol_meta(fields, path=path + "._meta")
  { compaction_id, content, meta, }
}

///|
fn encode_subagent_session_capabilities(
  value : SubagentSessionCapabilities,
) -> Json raise ProtocolDecodeError {
  let fields : Map[String, Json] = Map([])
  match value.cancel {
    Omitted => ()
    Null => fields["cancel"] = Json::null()
    Value(marker) => fields["cancel"] = capability_marker_to_json(marker)
  }
  protocol_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
fn decode_subagent_session_capabilities(
  value : Json,
  path~ : String,
) -> SubagentSessionCapabilities raise ProtocolDecodeError {
  let fields = protocol_require_object(value, path~)
  protocol_reject_unknown(fields, ["cancel", "_meta"], prefix=path)
  let cancel : ProtocolNullable[CapabilityMarker] = match
    protocol_field(fields, "cancel") {
    Omitted => Omitted
    Null => Null
    Value(raw) => Value(capability_marker_from_json(raw, path=path + ".cancel"))
  }
  let meta = protocol_meta(fields, path=path + "._meta")
  { cancel, meta, }
}

///|
fn encode_jsonrpc_error_object(value : @jsonrpc.JsonRpcError) -> Json {
  let fields : Map[String, Json] = Map([])
  fields["code"] = Json::number(value.code.to_int().to_double())
  fields["message"] = Json::string(value.message)
  match value.data {
    Some(data) => fields["data"] = data
    None => ()
  }
  Json::object(fields)
}

///|
fn decode_jsonrpc_error_object(
  value : Json,
  path~ : String,
) -> @jsonrpc.JsonRpcError raise ProtocolDecodeError {
  let fields = protocol_require_object(value, path~)
  protocol_reject_unknown(fields, ["code", "message", "data"], prefix=path)
  let raw_code = protocol_required(fields, "code", path=path + ".code")
  let code_i64 = protocol_decode_int64(raw_code, path=path + ".code")
  if code_i64 < -2147483648L || code_i64 > 2147483647L {
    raise InvalidField(
      path=path + ".code",
      reason="must fit in signed 32-bit integer",
    )
  }
  let code = @jsonrpc.JsonRpcErrorCode::from_int(code_i64.to_int())
  let message = protocol_required_string(
    fields,
    "message",
    path=path + ".message",
  )
  let data = fields.get("data")
  @jsonrpc.JsonRpcError::new(code~, message~, data?)
}

///|
fn encode_state_update(value : StateUpdate) -> Json raise ProtocolDecodeError {
  let fields : Map[String, Json] = Map([])
  match value {
    Running(meta~) => {
      fields["state"] = Json::string("running")
      protocol_put_meta(fields, meta)
    }
    Idle(stop_reason~, meta~) => {
      fields["state"] = Json::string("idle")
      match stop_reason {
        Omitted => ()
        Null => fields["stopReason"] = Json::null()
        Value(EndTurn) => fields["stopReason"] = Json::string("end_turn")
        Value(MaxTokens) => fields["stopReason"] = Json::string("max_tokens")
        Value(MaxTurnRequests) =>
          fields["stopReason"] = Json::string("max_turn_requests")
        Value(Refusal) => fields["stopReason"] = Json::string("refusal")
        Value(Cancelled) => fields["stopReason"] = Json::string("cancelled")
        Value(Error(err)) => {
          fields["stopReason"] = Json::string("error")
          match err {
            Omitted => ()
            Null => fields["error"] = Json::null()
            Value(rpc_err) =>
              fields["error"] = encode_jsonrpc_error_object(rpc_err)
          }
        }
        Value(Other(stop_reason=raw_reason, extra~)) => {
          for k, v in extra {
            if k != "state" && k != "stopReason" && k != "_meta" {
              fields[k] = v
            }
          }
          fields["stopReason"] = Json::string(raw_reason)
        }
      }
      protocol_put_meta(fields, meta)
    }
    RequiresAction(meta~) => {
      fields["state"] = Json::string("requires_action")
      protocol_put_meta(fields, meta)
    }
    Unknown(meta~) => {
      fields["state"] = Json::string("unknown")
      protocol_put_meta(fields, meta)
    }
    Other(state=raw_state, fields=extra) => {
      for k, v in extra {
        fields[k] = v
      }
      fields["state"] = Json::string(raw_state)
    }
  }
  Json::object(fields)
}

///|
fn decode_state_update(
  value : Json,
  path~ : String,
) -> StateUpdate raise ProtocolDecodeError {
  let fields = protocol_require_object(value, path~)
  let kind = protocol_required_string(fields, "state", path=path + ".state")
  match kind {
    "running" => {
      protocol_reject_unknown(fields, ["state", "_meta"], prefix=path)
      let meta = protocol_meta(fields, path=path + "._meta")
      Running(meta~)
    }
    "idle" => {
      let meta = protocol_meta(fields, path=path + "._meta")
      let stop_reason : ProtocolNullable[IdleStopReason] = match
        protocol_field(fields, "stopReason") {
        Omitted => {
          protocol_reject_unknown(
            fields,
            ["state", "stopReason", "_meta"],
            prefix=path,
          )
          Omitted
        }
        Null => {
          protocol_reject_unknown(
            fields,
            ["state", "stopReason", "_meta"],
            prefix=path,
          )
          Null
        }
        Value(raw_reason) =>
          match protocol_decode_string(raw_reason, path=path + ".stopReason") {
            "end_turn" => {
              protocol_reject_unknown(
                fields,
                ["state", "stopReason", "_meta"],
                prefix=path,
              )
              Value(EndTurn)
            }
            "max_tokens" => {
              protocol_reject_unknown(
                fields,
                ["state", "stopReason", "_meta"],
                prefix=path,
              )
              Value(MaxTokens)
            }
            "max_turn_requests" => {
              protocol_reject_unknown(
                fields,
                ["state", "stopReason", "_meta"],
                prefix=path,
              )
              Value(MaxTurnRequests)
            }
            "refusal" => {
              protocol_reject_unknown(
                fields,
                ["state", "stopReason", "_meta"],
                prefix=path,
              )
              Value(Refusal)
            }
            "cancelled" => {
              protocol_reject_unknown(
                fields,
                ["state", "stopReason", "_meta"],
                prefix=path,
              )
              Value(Cancelled)
            }
            "error" => {
              protocol_reject_unknown(
                fields,
                ["state", "stopReason", "error", "_meta"],
                prefix=path,
              )
              let err : ProtocolNullable[@jsonrpc.JsonRpcError] = match
                protocol_field(fields, "error") {
                Omitted => Omitted
                Null => Null
                Value(raw_err) =>
                  Value(
                    decode_jsonrpc_error_object(raw_err, path=path + ".error"),
                  )
              }
              Value(Error(err))
            }
            other_reason => {
              let extra : Map[String, Json] = Map([])
              for k, v in fields {
                if k != "state" && k != "stopReason" && k != "_meta" {
                  extra[k] = v
                }
              }
              Value(Other(stop_reason=other_reason, extra~))
            }
          }
      }
      Idle(stop_reason~, meta~)
    }
    "requires_action" => {
      protocol_reject_unknown(fields, ["state", "_meta"], prefix=path)
      let meta = protocol_meta(fields, path=path + "._meta")
      RequiresAction(meta~)
    }
    "unknown" => {
      protocol_reject_unknown(fields, ["state", "_meta"], prefix=path)
      let meta = protocol_meta(fields, path=path + "._meta")
      Unknown(meta~)
    }
    other_state => {
      let extra : Map[String, Json] = Map([])
      for k, v in fields {
        if k != "state" {
          extra[k] = v
        }
      }
      Other(state=other_state, fields=extra)
    }
  }
}

///|
/// Encode a `SubagentUpdate` payload.
pub fn subagent_update_to_json(
  value : SubagentUpdate,
) -> Json raise ProtocolDecodeError {
  let fields : Map[String, Json] = Map([])
  fields["sessionId"] = Json::string(value.session_id)
  match value.title {
    Omitted => ()
    Null => fields["title"] = Json::null()
    Value(title) => fields["title"] = Json::string(title)
  }
  match value.description {
    Omitted => ()
    Null => fields["description"] = Json::null()
    Value(desc) => fields["description"] = Json::string(desc)
  }
  match value.capabilities {
    Omitted => ()
    Null => fields["capabilities"] = Json::null()
    Value(caps) =>
      fields["capabilities"] = encode_subagent_session_capabilities(caps)
  }
  match value.state {
    Omitted => ()
    Null => fields["state"] = Json::null()
    Value(st) => fields["state"] = encode_state_update(st)
  }
  match value.cwd {
    Omitted => ()
    Null => fields["cwd"] = Json::null()
    Value(cwd) => {
      let validated = protocol_validate_absolute_path(
        cwd,
        field_path="subagentUpdate.cwd",
      )
      fields["cwd"] = Json::string(validated)
    }
  }
  match value.additional_directories {
    Omitted => ()
    Null => fields["additionalDirectories"] = Json::null()
    Value(dirs) => {
      let encoded : Array[Json] = []
      for i, dir in dirs {
        let validated = protocol_validate_absolute_path(
          dir,
          field_path="subagentUpdate.additionalDirectories[" +
            i.to_string() +
            "]",
        )
        encoded.push(Json::string(validated))
      }
      fields["additionalDirectories"] = Json::array(encoded)
    }
  }
  protocol_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
/// Decode a `SubagentUpdate` payload.
pub fn subagent_update_from_json(
  value : Json,
  path~ : String = "subagentUpdate",
) -> SubagentUpdate raise ProtocolDecodeError {
  let fields = protocol_require_object(value, path~)
  protocol_reject_unknown(
    fields,
    [
      "sessionId", "title", "description", "capabilities", "state", "cwd", "additionalDirectories",
      "_meta",
    ],
    prefix=path,
  )
  let session_id = protocol_required_string(
    fields,
    "sessionId",
    path=path + ".sessionId",
  )
  let title = protocol_nullable_string(fields, "title", path=path + ".title")
  let description = protocol_nullable_string(
    fields,
    "description",
    path=path + ".description",
  )
  let capabilities : ProtocolNullable[SubagentSessionCapabilities] = match
    protocol_field(fields, "capabilities") {
    Omitted => Omitted
    Null => Null
    Value(raw) =>
      Value(
        decode_subagent_session_capabilities(raw, path=path + ".capabilities"),
      )
  }
  let state : ProtocolNullable[StateUpdate] = match
    protocol_field(fields, "state") {
    Omitted => Omitted
    Null => Null
    Value(raw) => Value(decode_state_update(raw, path=path + ".state"))
  }
  let cwd : ProtocolNullable[String] = match
    protocol_nullable_string(fields, "cwd", path=path + ".cwd") {
    Omitted => Omitted
    Null => Null
    Value(dir) =>
      Value(protocol_validate_absolute_path(dir, field_path=path + ".cwd"))
  }
  let additional_directories : ProtocolNullable[Array[String]] = match
    protocol_field(fields, "additionalDirectories") {
    Omitted => Omitted
    Null => Null
    Value(raw) => {
      let arr = protocol_require_array(
        raw,
        path=path + ".additionalDirectories",
      )
      let dirs : Array[String] = []
      for i, item in arr {
        let item_path = path + ".additionalDirectories[" + i.to_string() + "]"
        let dir = protocol_decode_string(item, path=item_path)
        dirs.push(protocol_validate_absolute_path(dir, field_path=item_path))
      }
      Value(dirs)
    }
  }
  let meta = protocol_meta(fields, path=path + "._meta")
  {
    session_id,
    title,
    description,
    capabilities,
    state,
    cwd,
    additional_directories,
    meta,
  }
}

///|
/// Encode a `SessionMessage` payload.
pub fn session_message_to_json(
  value : SessionMessage,
) -> Json raise ProtocolDecodeError {
  let fields : Map[String, Json] = Map([])
  fields["messageId"] = Json::string(value.message_id)
  match value.sender_session_id {
    Omitted => ()
    Null => fields["senderSessionId"] = Json::null()
    Value(id) => fields["senderSessionId"] = Json::string(id)
  }
  match value.recipient_session_id {
    Omitted => ()
    Null => fields["recipientSessionId"] = Json::null()
    Value(id) => fields["recipientSessionId"] = Json::string(id)
  }
  match value.sender_message_id {
    Omitted => ()
    Null => fields["senderMessageId"] = Json::null()
    Value(id) => fields["senderMessageId"] = Json::string(id)
  }
  match value.recipient_message_id {
    Omitted => ()
    Null => fields["recipientMessageId"] = Json::null()
    Value(id) => fields["recipientMessageId"] = Json::string(id)
  }
  match value.content {
    Omitted => ()
    Null => fields["content"] = Json::null()
    Value(blocks) => fields["content"] = encode_content_block_array(blocks)
  }
  protocol_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
/// Decode a `SessionMessage` payload.
pub fn session_message_from_json(
  value : Json,
  path~ : String = "sessionMessage",
) -> SessionMessage raise ProtocolDecodeError {
  let fields = protocol_require_object(value, path~)
  protocol_reject_unknown(
    fields,
    [
      "messageId", "senderSessionId", "recipientSessionId", "senderMessageId", "recipientMessageId",
      "content", "_meta",
    ],
    prefix=path,
  )
  let message_id = protocol_required_string(
    fields,
    "messageId",
    path=path + ".messageId",
  )
  let sender_session_id = protocol_nullable_string(
    fields,
    "senderSessionId",
    path=path + ".senderSessionId",
  )
  let recipient_session_id = protocol_nullable_string(
    fields,
    "recipientSessionId",
    path=path + ".recipientSessionId",
  )
  let sender_message_id = protocol_nullable_string(
    fields,
    "senderMessageId",
    path=path + ".senderMessageId",
  )
  let recipient_message_id = protocol_nullable_string(
    fields,
    "recipientMessageId",
    path=path + ".recipientMessageId",
  )
  let content : ProtocolNullable[Array[ContentBlock]] = match
    protocol_field(fields, "content") {
    Omitted => Omitted
    Null => Null
    Value(raw) => Value(decode_content_block_array(raw, path=path + ".content"))
  }
  let meta = protocol_meta(fields, path=path + "._meta")
  {
    message_id,
    sender_session_id,
    recipient_session_id,
    sender_message_id,
    recipient_message_id,
    content,
    meta,
  }
}

///|
/// Encode a `SessionMessageChunk` payload.
pub fn session_message_chunk_to_json(
  value : SessionMessageChunk,
) -> Json raise ProtocolDecodeError {
  let fields : Map[String, Json] = Map([])
  fields["messageId"] = Json::string(value.message_id)
  fields["content"] = content_block_to_json(value.content)
  protocol_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
/// Decode a `SessionMessageChunk` payload.
pub fn session_message_chunk_from_json(
  value : Json,
  path~ : String = "sessionMessageChunk",
) -> SessionMessageChunk raise ProtocolDecodeError {
  let fields = protocol_require_object(value, path~)
  protocol_reject_unknown(
    fields,
    ["messageId", "content", "_meta"],
    prefix=path,
  )
  let message_id = protocol_required_string(
    fields,
    "messageId",
    path=path + ".messageId",
  )
  let raw_content = protocol_required(fields, "content", path=path + ".content")
  let content = content_block_from_json(raw_content, path=path + ".content")
  let meta = protocol_meta(fields, path=path + "._meta")
  { message_id, content, meta, }
}

///|
fn session_update_upsert_plan(
  plans : Array[PlanUpdate],
  update : PlanUpdate,
) -> Array[PlanUpdate] {
  let next = plans.copy()
  let target_id = update.plan.plan_id()
  for i, existing in next {
    if existing.plan.plan_id() == target_id {
      next[i] = update
      return next
    }
  }
  next.push(update)
  next
}

///|
fn session_update_remove_plan(
  plans : Array[PlanUpdate],
  plan_id : PlanId,
) -> Array[PlanUpdate] {
  let next : Array[PlanUpdate] = []
  for existing in plans {
    if existing.plan.plan_id() != plan_id {
      next.push(existing)
    }
  }
  next
}

///|
fn session_update_patch_content_blocks(
  current : ProtocolNullable[Array[ContentBlock]],
  patch : ProtocolNullable[Array[ContentBlock]],
) -> ProtocolNullable[Array[ContentBlock]] {
  match patch {
    Omitted => current
    Null => Omitted
    Value(blocks) =>
      if blocks.length() == 0 {
        Omitted
      } else {
        Value(blocks.copy())
      }
  }
}

///|
fn session_update_upsert_compaction(
  compactions : Array[CompactionUpdate],
  patch : CompactionUpdate,
) -> Array[CompactionUpdate] {
  let next = compactions.copy()
  for i, existing in next {
    if existing.compaction_id == patch.compaction_id {
      next[i] = {
        compaction_id: existing.compaction_id,
        status: patch.status,
        summary: session_update_patch_content_blocks(
          existing.summary,
          patch.summary,
        ),
        error: session_update_patch_field(existing.error, patch.error),
        meta: session_update_patch_field(existing.meta, patch.meta),
      }
      return next
    }
  }
  next.push({
    compaction_id: patch.compaction_id,
    status: patch.status,
    summary: session_update_patch_content_blocks(Omitted, patch.summary),
    error: session_update_patch_field(Omitted, patch.error),
    meta: session_update_patch_field(Omitted, patch.meta),
  })
  next
}

///|
fn session_update_append_compaction_chunk(
  compactions : Array[CompactionUpdate],
  chunk : CompactionSummaryChunk,
) -> Array[CompactionUpdate] {
  let next = compactions.copy()
  for i, existing in next {
    if existing.compaction_id == chunk.compaction_id {
      let blocks = match existing.summary {
        Value(items) => items.copy()
        Omitted | Null => []
      }
      blocks.push(chunk.content)
      next[i] = { ..existing, summary: Value(blocks), }
      return next
    }
  }
  next.push({
    compaction_id: chunk.compaction_id,
    status: InProgress,
    summary: Value([chunk.content]),
    error: Omitted,
    meta: Omitted,
  })
  next
}

///|
fn session_update_upsert_subagent(
  subagents : Array[SubagentUpdate],
  patch : SubagentUpdate,
) -> Array[SubagentUpdate] {
  let next = subagents.copy()
  for i, existing in next {
    if existing.session_id == patch.session_id {
      next[i] = {
        session_id: existing.session_id,
        title: session_update_patch_field(existing.title, patch.title),
        description: session_update_patch_field(
          existing.description,
          patch.description,
        ),
        capabilities: session_update_patch_field(
          existing.capabilities,
          patch.capabilities,
        ),
        state: session_update_patch_field(existing.state, patch.state),
        cwd: session_update_patch_field(existing.cwd, patch.cwd),
        additional_directories: session_update_patch_collection(
          existing.additional_directories,
          patch.additional_directories,
        ),
        meta: session_update_patch_field(existing.meta, patch.meta),
      }
      return next
    }
  }
  next.push({
    session_id: patch.session_id,
    title: session_update_patch_field(Omitted, patch.title),
    description: session_update_patch_field(Omitted, patch.description),
    capabilities: session_update_patch_field(Omitted, patch.capabilities),
    state: session_update_patch_field(Omitted, patch.state),
    cwd: session_update_patch_field(Omitted, patch.cwd),
    additional_directories: session_update_patch_collection(
      Omitted,
      patch.additional_directories,
    ),
    meta: session_update_patch_field(Omitted, patch.meta),
  })
  next
}

///|
fn session_update_upsert_session_message(
  messages : Array[SessionMessage],
  patch : SessionMessage,
) -> Array[SessionMessage] {
  let next = messages.copy()
  for i, existing in next {
    if existing.message_id == patch.message_id {
      next[i] = {
        message_id: existing.message_id,
        sender_session_id: session_update_patch_field(
          existing.sender_session_id,
          patch.sender_session_id,
        ),
        recipient_session_id: session_update_patch_field(
          existing.recipient_session_id,
          patch.recipient_session_id,
        ),
        sender_message_id: session_update_patch_field(
          existing.sender_message_id,
          patch.sender_message_id,
        ),
        recipient_message_id: session_update_patch_field(
          existing.recipient_message_id,
          patch.recipient_message_id,
        ),
        content: session_update_patch_content_blocks(
          existing.content,
          patch.content,
        ),
        meta: session_update_patch_field(existing.meta, patch.meta),
      }
      return next
    }
  }
  next.push({
    message_id: patch.message_id,
    sender_session_id: session_update_patch_field(
      Omitted,
      patch.sender_session_id,
    ),
    recipient_session_id: session_update_patch_field(
      Omitted,
      patch.recipient_session_id,
    ),
    sender_message_id: session_update_patch_field(
      Omitted,
      patch.sender_message_id,
    ),
    recipient_message_id: session_update_patch_field(
      Omitted,
      patch.recipient_message_id,
    ),
    content: session_update_patch_content_blocks(Omitted, patch.content),
    meta: session_update_patch_field(Omitted, patch.meta),
  })
  next
}

///|
fn session_update_append_session_message_chunk(
  messages : Array[SessionMessage],
  chunk : SessionMessageChunk,
) -> Array[SessionMessage] {
  let next = messages.copy()
  for i, existing in next {
    if existing.message_id == chunk.message_id {
      let blocks = match existing.content {
        Value(items) => items.copy()
        Omitted | Null => []
      }
      blocks.push(chunk.content)
      next[i] = { ..existing, content: Value(blocks), }
      return next
    }
  }
  next.push({
    message_id: chunk.message_id,
    sender_session_id: Omitted,
    recipient_session_id: Omitted,
    sender_message_id: Omitted,
    recipient_message_id: Omitted,
    content: Value([chunk.content]),
    meta: Omitted,
  })
  next
}
