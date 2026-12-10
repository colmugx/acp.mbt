///|
/// Phase of one session's foreground-work lifecycle.
#derive(Eq, Debug)
pub(all) enum ExperimentalV2TurnPhase {
  TurnIdle
  TurnRunning
  TurnRequiresAction
}

///|
/// Structured failures raised while folding typed v2 session updates.
#derive(Eq, Debug)
pub(all) suberror ExperimentalV2SessionFoldError {
  ChunkForUnknownToolCall(tool_call_id~ : String)
  IllegalStateTransition(
    from~ : ExperimentalV2TurnPhase,
    to~ : ExperimentalV2TurnPhase,
  )
  PlanVariantMissingPlanId
}

///|
/// One message aggregated from content chunks and whole-message upserts.
#derive(Eq, Debug)
pub(all) struct ExperimentalV2FoldedMessage {
  message_id : String
  blocks : Array[ExperimentalV2ContentBlock]
  meta : Json?
}

///|
/// One tool call aggregated from `tool_call_update` and `tool_call_content_chunk`.
#derive(Eq, Debug)
pub(all) struct ExperimentalV2FoldedToolCall {
  tool_call_id : String
  title : ExperimentalV2Patch[String]
  kind : ExperimentalV2Patch[ExperimentalV2ToolKind]
  status : ExperimentalV2Patch[ExperimentalV2ToolCallStatus]
  content : ExperimentalV2Patch[Array[ExperimentalV2ToolCallContent]]
  locations : ExperimentalV2Patch[Array[ExperimentalV2ToolCallLocation]]
  raw_input : ExperimentalV2Patch[Json]
  raw_output : ExperimentalV2Patch[Json]
  meta : ExperimentalV2Patch[Json]
}

///|
/// One agent-owned terminal aggregated from `terminal_update` and `terminal_output_chunk`.
#derive(Eq, Debug)
pub(all) struct ExperimentalV2FoldedTerminal {
  terminal_id : String
  command : ExperimentalV2Patch[String]
  cwd : ExperimentalV2Patch[String]
  output : ExperimentalV2Patch[ExperimentalV2TerminalOutput]
  exit_status : ExperimentalV2Patch[ExperimentalV2TerminalExitStatus]
  meta : ExperimentalV2Patch[Json]
  output_chunks : Array[String]
}

///|
/// One plan keyed by its `planId`.
#derive(Eq, Debug)
pub(all) struct ExperimentalV2FoldedPlan {
  plan_id : String
  content : ExperimentalV2PlanUpdateContent
  meta : Json?
}

///|
/// Pure per-session consumer state for a stream of typed v2 session updates.
#derive(Eq, Debug)
pub(all) struct ExperimentalV2SessionFold {
  phase : ExperimentalV2TurnPhase
  stop_reason : ExperimentalV2StopReason?
  user_messages : Array[ExperimentalV2FoldedMessage]
  agent_messages : Array[ExperimentalV2FoldedMessage]
  agent_thoughts : Array[ExperimentalV2FoldedMessage]
  tool_calls : Array[ExperimentalV2FoldedToolCall]
  terminals : Array[ExperimentalV2FoldedTerminal]
  plans : Array[ExperimentalV2FoldedPlan]
  config_options : Array[ExperimentalV2SessionConfigOption]?
  available_commands : Array[ExperimentalV2AvailableCommand]?
  session_title : String?
  session_updated_at : String?
  session_meta : Json?
  usage : ExperimentalV2UsageUpdate?
  preserved : Array[ExperimentalV2SessionUpdate]
}

///|
/// Initial consumer state for one session: idle, nothing reported yet.
pub fn experimental_v2_session_fold_new() -> ExperimentalV2SessionFold {
  {
    phase: TurnIdle,
    stop_reason: None,
    user_messages: [],
    agent_messages: [],
    agent_thoughts: [],
    tool_calls: [],
    terminals: [],
    plans: [],
    config_options: None,
    available_commands: None,
    session_title: None,
    session_updated_at: None,
    session_meta: None,
    usage: None,
    preserved: [],
  }
}

///|
fn[T] fold_patch(
  cur : ExperimentalV2Patch[T],
  patch : ExperimentalV2Patch[T],
) -> ExperimentalV2Patch[T] {
  match patch {
    PatchOmitted => cur
    PatchNull => PatchOmitted
    PatchValue(_) => patch
  }
}

///|
fn[T] fold_patch_arr(
  cur : ExperimentalV2Patch[Array[T]],
  patch : ExperimentalV2Patch[Array[T]],
) -> ExperimentalV2Patch[Array[T]] {
  match patch {
    PatchOmitted => cur
    PatchNull => PatchOmitted
    PatchValue(v) => PatchValue(v.copy())
  }
}

///|
fn[T] fold_patch_slot(cur : T?, patch : ExperimentalV2Patch[T]) -> T? {
  match patch {
    PatchOmitted => cur
    PatchNull => None
    PatchValue(v) => Some(v)
  }
}

///|
fn fold_tool_defaults(id : String) -> ExperimentalV2FoldedToolCall {
  {
    tool_call_id: id,
    title: PatchOmitted,
    kind: PatchOmitted,
    status: PatchOmitted,
    content: PatchOmitted,
    locations: PatchOmitted,
    raw_input: PatchOmitted,
    raw_output: PatchOmitted,
    meta: PatchOmitted,
  }
}

///|
fn fold_tool_patch(
  c : ExperimentalV2FoldedToolCall,
  u : ExperimentalV2ToolCallUpdate,
) -> ExperimentalV2FoldedToolCall {
  {
    ..c,
    title: fold_patch(c.title, u.title),
    kind: fold_patch(c.kind, u.kind),
    status: fold_patch(c.status, u.status),
    content: fold_patch_arr(c.content, u.content),
    locations: fold_patch_arr(c.locations, u.locations),
    raw_input: fold_patch(c.raw_input, u.raw_input),
    raw_output: fold_patch(c.raw_output, u.raw_output),
    meta: fold_patch(c.meta, u.meta),
  }
}

///|
fn fold_term_defaults(id : String) -> ExperimentalV2FoldedTerminal {
  {
    terminal_id: id,
    command: PatchOmitted,
    cwd: PatchOmitted,
    output: PatchOmitted,
    exit_status: PatchOmitted,
    meta: PatchOmitted,
    output_chunks: [],
  }
}

///|
fn fold_term_patch(
  t : ExperimentalV2FoldedTerminal,
  u : ExperimentalV2TerminalUpdate,
) -> ExperimentalV2FoldedTerminal {
  {
    ..t,
    command: fold_patch(t.command, u.command),
    cwd: fold_patch(t.cwd, u.cwd),
    output: fold_patch(t.output, u.output),
    exit_status: fold_patch(t.exit_status, u.exit_status),
    meta: fold_patch(t.meta, u.meta),
  }
}

///|
fn fold_raw_plan_id(raw : Json) -> String? {
  match raw {
    Object(fields) =>
      match fields.get("planId") {
        Some(String(id)) if id != "" => Some(id)
        _ => None
      }
    _ => None
  }
}

///|
priv struct FoldBatch {
  mut phase : ExperimentalV2TurnPhase
  mut stop_reason : ExperimentalV2StopReason?
  mut user_messages : Array[ExperimentalV2FoldedMessage]
  mut user_owned : Bool
  user_idx : Map[String, Int32]
  mut agent_messages : Array[ExperimentalV2FoldedMessage]
  mut agent_owned : Bool
  agent_idx : Map[String, Int32]
  mut agent_thoughts : Array[ExperimentalV2FoldedMessage]
  mut thought_owned : Bool
  thought_idx : Map[String, Int32]
  mut tool_calls : Array[ExperimentalV2FoldedToolCall]
  mut tool_owned : Bool
  tool_idx : Map[String, Int32]
  mut terminals : Array[ExperimentalV2FoldedTerminal]
  mut term_owned : Bool
  term_idx : Map[String, Int32]
  mut plans : Array[ExperimentalV2FoldedPlan]
  mut plan_owned : Bool
  plan_idx : Map[String, Int32]
  mut config_options : Array[ExperimentalV2SessionConfigOption]?
  mut available_commands : Array[ExperimentalV2AvailableCommand]?
  mut session_title : String?
  mut session_updated_at : String?
  mut session_meta : Json?
  mut usage : ExperimentalV2UsageUpdate?
  mut preserved : Array[ExperimentalV2SessionUpdate]
  mut preserved_owned : Bool
  owned_blocks : Map[Int64, Bool]
}

///|
fn FoldBatch::from(s : ExperimentalV2SessionFold) -> FoldBatch {
  {
    phase: s.phase,
    stop_reason: s.stop_reason,
    user_messages: s.user_messages,
    user_owned: false,
    user_idx: Map([]),
    agent_messages: s.agent_messages,
    agent_owned: false,
    agent_idx: Map([]),
    agent_thoughts: s.agent_thoughts,
    thought_owned: false,
    thought_idx: Map([]),
    tool_calls: s.tool_calls,
    tool_owned: false,
    tool_idx: Map([]),
    terminals: s.terminals,
    term_owned: false,
    term_idx: Map([]),
    plans: s.plans,
    plan_owned: false,
    plan_idx: Map([]),
    config_options: s.config_options,
    available_commands: s.available_commands,
    session_title: s.session_title,
    session_updated_at: s.session_updated_at,
    session_meta: s.session_meta,
    usage: s.usage,
    preserved: s.preserved,
    preserved_owned: false,
    owned_blocks: Map([]),
  }
}

///|
fn FoldBatch::finish(self : FoldBatch) -> ExperimentalV2SessionFold {
  {
    phase: self.phase,
    stop_reason: self.stop_reason,
    user_messages: self.user_messages,
    agent_messages: self.agent_messages,
    agent_thoughts: self.agent_thoughts,
    tool_calls: self.tool_calls,
    terminals: self.terminals,
    plans: self.plans,
    config_options: self.config_options,
    available_commands: self.available_commands,
    session_title: self.session_title,
    session_updated_at: self.session_updated_at,
    session_meta: self.session_meta,
    usage: self.usage,
    preserved: self.preserved,
  }
}

///|
fn batch_ensure_msgs(
  arr : Array[ExperimentalV2FoldedMessage],
  owned : Bool,
  idx : Map[String, Int32],
) -> Array[ExperimentalV2FoldedMessage] {
  if !owned {
    let copy = arr.copy()
    for i, m in copy {
      idx[m.message_id] = i
    }
    copy
  } else {
    arr
  }
}

///|
fn FoldBatch::apply_msg_chunk(
  self : FoldBatch,
  bucket : Int32,
  chunk : ExperimentalV2ContentChunk,
) -> Unit {
  let (arr, idx) = match bucket {
    0 => {
      if !self.user_owned {
        self.user_messages = batch_ensure_msgs(
          self.user_messages,
          false,
          self.user_idx,
        )
        self.user_owned = true
      }
      (self.user_messages, self.user_idx)
    }
    1 => {
      if !self.agent_owned {
        self.agent_messages = batch_ensure_msgs(
          self.agent_messages,
          false,
          self.agent_idx,
        )
        self.agent_owned = true
      }
      (self.agent_messages, self.agent_idx)
    }
    _ => {
      if !self.thought_owned {
        self.agent_thoughts = batch_ensure_msgs(
          self.agent_thoughts,
          false,
          self.thought_idx,
        )
        self.thought_owned = true
      }
      (self.agent_thoughts, self.thought_idx)
    }
  }
  match idx.get(chunk.message_id) {
    Some(i) => {
      let key = (bucket.to_int64() << 32) | i.to_int64()
      let m = arr[i]
      if self.owned_blocks.contains(key) {
        m.blocks.push(chunk.content)
      } else {
        let blocks = m.blocks.copy()
        blocks.push(chunk.content)
        arr[i] = { ..m, blocks, }
        self.owned_blocks[key] = true
      }
    }
    None => {
      let i = arr.length()
      idx[chunk.message_id] = i
      arr.push({
        message_id: chunk.message_id,
        blocks: [chunk.content],
        meta: None,
      })
      self.owned_blocks[(bucket.to_int64() << 32) | i.to_int64()] = true
    }
  }
  { ..state, terminals, }
}

///|
fn FoldBatch::apply_msg_upsert(
  self : FoldBatch,
  bucket : Int32,
  upsert : ExperimentalV2MessageUpsert,
) -> Unit {
  let (arr, idx) = match bucket {
    0 => {
      if !self.user_owned {
        self.user_messages = batch_ensure_msgs(
          self.user_messages,
          false,
          self.user_idx,
        )
        self.user_owned = true
      }
      (self.user_messages, self.user_idx)
    }
    1 => {
      if !self.agent_owned {
        self.agent_messages = batch_ensure_msgs(
          self.agent_messages,
          false,
          self.agent_idx,
        )
        self.agent_owned = true
      }
      (self.agent_messages, self.agent_idx)
    }
    _ => {
      if !self.thought_owned {
        self.agent_thoughts = batch_ensure_msgs(
          self.agent_thoughts,
          false,
          self.thought_idx,
        )
        self.thought_owned = true
      }
      (self.agent_thoughts, self.thought_idx)
    }
  }
  match idx.get(upsert.message_id) {
    Some(i) => {
      let m = arr[i]
      let blocks = match upsert.content {
        PatchOmitted => m.blocks
        PatchNull => {
          self.owned_blocks[(bucket.to_int64() << 32) | i.to_int64()] = true
          []
        }
        PatchValue(v) => {
          self.owned_blocks[(bucket.to_int64() << 32) | i.to_int64()] = true
          v.copy()
        }
      }
      arr[i] = { ..m, blocks, meta: fold_patch_slot(m.meta, upsert.meta), }
    }
    None => {
      let i = arr.length()
      idx[upsert.message_id] = i
      let blocks = match upsert.content {
        PatchValue(v) => v.copy()
        PatchOmitted | PatchNull => []
      }
      arr.push({
        message_id: upsert.message_id,
        blocks,
        meta: fold_patch_slot(None, upsert.meta),
      })
      self.owned_blocks[(bucket.to_int64() << 32) | i.to_int64()] = true
    }
  }
}

///|
fn FoldBatch::ensure_tools(self : FoldBatch) -> Unit {
  if !self.tool_owned {
    self.tool_calls = self.tool_calls.copy()
    for i, c in self.tool_calls {
      self.tool_idx[c.tool_call_id] = i
    }
    self.tool_owned = true
  }
}

///|
fn FoldBatch::ensure_terms(self : FoldBatch) -> Unit {
  if !self.term_owned {
    self.terminals = self.terminals.copy()
    for i, t in self.terminals {
      self.term_idx[t.terminal_id] = i
    }
    self.term_owned = true
  }
}

///|
fn FoldBatch::ensure_plans(self : FoldBatch) -> Unit {
  if !self.plan_owned {
    self.plans = self.plans.copy()
    for i, p in self.plans {
      self.plan_idx[p.plan_id] = i
    }
    self.plan_owned = true
  }
}

///|
fn FoldBatch::push_preserved(
  self : FoldBatch,
  u : ExperimentalV2SessionUpdate,
) -> Unit {
  if !self.preserved_owned {
    self.preserved = self.preserved.copy()
    self.preserved_owned = true
  }
  self.preserved.push(u)
}

///|
fn FoldBatch::apply_one(
  self : FoldBatch,
  update : ExperimentalV2SessionUpdate,
) -> ExperimentalV2SessionFoldError? {
  match update {
    Known(UpdateUserMessageChunk(c)) => self.apply_msg_chunk(0, c)
    Known(UpdateUserMessage(u)) => self.apply_msg_upsert(0, u)
    Known(UpdateAgentMessageChunk(c)) => self.apply_msg_chunk(1, c)
    Known(UpdateAgentMessage(u)) => self.apply_msg_upsert(1, u)
    Known(UpdateAgentThoughtChunk(c)) => self.apply_msg_chunk(2, c)
    Known(UpdateAgentThought(u)) => self.apply_msg_upsert(2, u)
    Known(UpdateState(su)) =>
      match su {
        Known(StateRunning(_)) => {
          self.phase = TurnRunning
          self.stop_reason = None
        }
        Known(StateRequiresAction(_)) =>
          if self.phase is TurnIdle {
            return Some(
              IllegalStateTransition(from=self.phase, to=TurnRequiresAction),
            )
          } else {
            self.phase = TurnRequiresAction
          }
        Known(StateIdle(idle)) => {
          self.phase = TurnIdle
          self.stop_reason = idle.stop_reason
        }
        Extension(..) | Future(..) =>
          self.push_preserved(Known(UpdateState(su)))
      }
    Known(UpdateToolCall(u)) => {
      self.ensure_tools()
      match self.tool_idx.get(u.tool_call_id) {
        Some(i) => self.tool_calls[i] = fold_tool_patch(self.tool_calls[i], u)
        None => {
          let i = self.tool_calls.length()
          self.tool_idx[u.tool_call_id] = i
          self.tool_calls.push(
            fold_tool_patch(fold_tool_defaults(u.tool_call_id), u),
          )
        }
      }
    }
    Known(UpdateToolCallContentChunk(c)) => {
      self.ensure_tools()
      match self.tool_idx.get(c.tool_call_id) {
        None =>
          return Some(ChunkForUnknownToolCall(tool_call_id=c.tool_call_id))
        Some(i) => {
          let key = (3L << 32) | i.to_int64()
          let call = self.tool_calls[i]
          match call.content {
            PatchValue(items) =>
              if self.owned_blocks.contains(key) {
                items.push(c.content)
              } else {
                let appended = items.copy()
                appended.push(c.content)
                self.tool_calls[i] = { ..call, content: PatchValue(appended), }
                self.owned_blocks[key] = true
              }
            PatchOmitted | PatchNull => {
              self.tool_calls[i] = { ..call, content: PatchValue([c.content]), }
              self.owned_blocks[key] = true
            }
          }
        }
      }
    }
    Known(UpdateTerminal(u)) => {
      self.ensure_terms()
      match self.term_idx.get(u.terminal_id) {
        Some(i) => self.terminals[i] = fold_term_patch(self.terminals[i], u)
        None => {
          let i = self.terminals.length()
          self.term_idx[u.terminal_id] = i
          self.terminals.push(
            fold_term_patch(fold_term_defaults(u.terminal_id), u),
          )
        }
      }
    }
    Known(UpdateTerminalOutputChunk(c)) => {
      self.ensure_terms()
      match self.term_idx.get(c.terminal_id) {
        Some(i) => {
          let key = (4L << 32) | i.to_int64()
          let t = self.terminals[i]
          if self.owned_blocks.contains(key) {
            t.output_chunks.push(c.data)
          } else {
            let chunks = t.output_chunks.copy()
            chunks.push(c.data)
            self.terminals[i] = { ..t, output_chunks: chunks, }
            self.owned_blocks[key] = true
          }
        }
        None => {
          let i = self.terminals.length()
          self.term_idx[c.terminal_id] = i
          let t = fold_term_defaults(c.terminal_id)
          self.terminals.push({ ..t, output_chunks: [c.data], })
          self.owned_blocks[(4L << 32) | i.to_int64()] = true
        }
      }
    }
    Known(UpdatePlan(u)) => {
      let plan_id = match u.plan {
        Known(PlanItemsContent(items)) => items.plan_id
        Extension(raw~, ..) | Future(raw~, ..) =>
          match fold_raw_plan_id(raw) {
            Some(id) => id
            None => return Some(PlanVariantMissingPlanId)
          }
      }
      self.ensure_plans()
      let folded : ExperimentalV2FoldedPlan = {
        plan_id,
        content: u.plan,
        meta: u.meta,
      }
      match self.plan_idx.get(plan_id) {
        Some(i) => self.plans[i] = folded
        None => {
          self.plan_idx[plan_id] = self.plans.length()
          self.plans.push(folded)
        }
      }
    }
    Known(UpdateAvailableCommands(u)) =>
      self.available_commands = Some(u.available_commands.copy())
    Known(UpdateConfigOptions(u)) =>
      self.config_options = Some(u.config_options.copy())
    Known(UpdateSessionInfo(u)) => {
      self.session_title = fold_patch_slot(self.session_title, u.title)
      self.session_updated_at = fold_patch_slot(
        self.session_updated_at,
        u.updated_at,
      )
      self.session_meta = fold_patch_slot(self.session_meta, u.meta)
    }
    Known(UpdateUsage(u)) => self.usage = Some(u)
    Extension(..) | Future(..) => self.push_preserved(update)
  }
  None
}

///|
/// Apply a batch of typed session updates in O(N) time without mutating `state`.
pub fn experimental_v2_session_fold_apply_all(
  state : ExperimentalV2SessionFold,
  updates : ArrayView[ExperimentalV2SessionUpdate],
) -> Result[ExperimentalV2SessionFold, ExperimentalV2SessionFoldError] {
  let batch = FoldBatch::from(state)
  for u in updates {
    match batch.apply_one(u) {
      Some(err) => return Err(err)
      None => ()
    }
  }
  Ok(batch.finish())
}

///|
/// Apply one typed session update without mutating `state`.
pub fn experimental_v2_session_fold_apply(
  state : ExperimentalV2SessionFold,
  update : ExperimentalV2SessionUpdate,
) -> Result[ExperimentalV2SessionFold, ExperimentalV2SessionFoldError] {
  let batch = FoldBatch::from(state)
  match batch.apply_one(update) {
    Some(err) => Err(err)
    None => Ok(batch.finish())
  }
}
