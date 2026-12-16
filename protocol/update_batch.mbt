///|
fn v1_batch_append(
  msgs : Array[SessionUpdateMessage],
  idx : Map[String, Int32],
  owned_blocks : Map[Int64, Bool],
  bucket : Int64,
  chunk : ContentChunk,
) -> Unit {
  match chunk.message_id {
    Value(id) =>
      match idx.get(id) {
        Some(i) => {
          let key = (bucket << 32) | i.to_int64()
          if owned_blocks.contains(key) {
            msgs[i].blocks.push(chunk.content)
          } else {
            let blocks = msgs[i].blocks.copy()
            blocks.push(chunk.content)
            msgs[i] = { message_id: msgs[i].message_id, blocks, }
            owned_blocks[key] = true
          }
        }
        None => {
          let i = msgs.length()
          idx[id] = i
          msgs.push({ message_id: chunk.message_id, blocks: [chunk.content], })
          owned_blocks[(bucket << 32) | i.to_int64()] = true
        }
      }
    _ => msgs.push({ message_id: chunk.message_id, blocks: [chunk.content], })
  }
}

///|
fn v1_index_msgs(
  msgs : Array[SessionUpdateMessage],
  idx : Map[String, Int32],
) -> Array[SessionUpdateMessage] {
  let copy = msgs.copy()
  for i, m in copy {
    match m.message_id {
      Value(id) => idx[id] = i
      _ => ()
    }
  }
  copy
}

///|
/// Apply a batch of v1 session updates in O(N) time without mutating `state`.
pub fn session_update_apply_all(
  state : SessionUpdateFold,
  updates : ArrayView[SessionUpdate],
) -> SessionUpdateFold raise SessionUpdateFoldError {
  let mut user_messages = state.user_messages
  let mut user_owned = false
  let user_idx : Map[String, Int32] = Map([])
  let mut agent_messages = state.agent_messages
  let mut agent_owned = false
  let agent_idx : Map[String, Int32] = Map([])
  let mut agent_thoughts = state.agent_thoughts
  let mut thought_owned = false
  let thought_idx : Map[String, Int32] = Map([])
  let owned_blocks : Map[Int64, Bool] = Map([])
  let mut tool_calls = state.tool_calls
  let mut tool_owned = false
  let tool_idx : Map[String, Int32] = Map([])
  let mut plan = state.plan
  let mut available_commands = state.available_commands
  let mut current_mode_id = state.current_mode_id
  let mut config_options = state.config_options
  let mut session_title = state.session_title
  let mut session_updated_at = state.session_updated_at
  let mut usage = state.usage
  let mut plans = state.plans
  let mut notices = state.notices
  let mut notices_owned = false
  let mut compactions = state.compactions
  let mut subagents = state.subagents
  let mut session_messages = state.session_messages
  for update in updates {
    match update {
      UserMessageChunk(chunk) => {
        if !user_owned {
          user_messages = v1_index_msgs(user_messages, user_idx)
          user_owned = true
        }
        v1_batch_append(user_messages, user_idx, owned_blocks, 0L, chunk)
      }
      AgentMessageChunk(chunk) => {
        if !agent_owned {
          agent_messages = v1_index_msgs(agent_messages, agent_idx)
          agent_owned = true
        }
        v1_batch_append(agent_messages, agent_idx, owned_blocks, 1L, chunk)
      }
      AgentThoughtChunk(chunk) => {
        if !thought_owned {
          agent_thoughts = v1_index_msgs(agent_thoughts, thought_idx)
          thought_owned = true
        }
        v1_batch_append(agent_thoughts, thought_idx, owned_blocks, 2L, chunk)
      }
      ToolCall(call) => {
        if !tool_owned {
          tool_calls = tool_calls.copy()
          for i, c in tool_calls {
            tool_idx[c.tool_call_id] = i
          }
          tool_owned = true
        }
        if tool_idx.contains(call.tool_call_id) {
          raise DuplicateToolCall(tool_call_id=call.tool_call_id)
        }
        tool_idx[call.tool_call_id] = tool_calls.length()
        tool_calls.push(call)
      }
      ToolCallUpdate(patch) => {
        if !tool_owned {
          tool_calls = tool_calls.copy()
          for i, c in tool_calls {
            tool_idx[c.tool_call_id] = i
          }
          tool_owned = true
        }
        match tool_idx.get(patch.tool_call_id) {
          Some(i) =>
            tool_calls[i] = session_update_patch_tool_call(tool_calls[i], patch)
          None => raise UnknownToolCall(tool_call_id=patch.tool_call_id)
        }
      }
      Plan(v) => plan = Some(v)
      AvailableCommandsUpdate(v) =>
        available_commands = v.available_commands.copy()
      CurrentModeUpdate(v) =>
        if session_update_mode_known(state.known_modes, v.current_mode_id) {
          current_mode_id = Some(v.current_mode_id)
        } else {
          raise UnknownMode(mode_id=v.current_mode_id)
        }
      ConfigOptionUpdate(v) => config_options = v.config_options.copy()
      SessionInfoUpdate(v) => {
        match v.title {
          Omitted => ()
          updated => session_title = updated
        }
        match v.updated_at {
          Omitted => ()
          Null => session_updated_at = Null
          Value(ts) =>
            if session_update_is_valid_timestamp(ts) {
              session_updated_at = Value(ts)
            } else {
              raise InvalidTimestamp(field="updatedAt", value=ts)
            }
        }
      }
      UsageUpdate(v) => usage = Some(v)
      PlanUpdate(v) => plans = session_update_upsert_plan(plans, v)
      PlanRemoved(v) => plans = session_update_remove_plan(plans, v.plan_id)
      Notice(v) => {
        if !notices_owned {
          notices = notices.copy()
          notices_owned = true
        }
        notices.push(v)
      }
      CompactionUpdate(v) =>
        compactions = session_update_upsert_compaction(compactions, v)
      CompactionSummaryChunk(v) =>
        compactions = session_update_append_compaction_chunk(compactions, v)
      SubagentUpdate(v) =>
        subagents = session_update_upsert_subagent(subagents, v)
      SessionMessage(v) =>
        session_messages = session_update_upsert_session_message(
          session_messages, v,
        )
      SessionMessageChunk(v) =>
        session_messages = session_update_append_session_message_chunk(
          session_messages, v,
        )
    }
  }
  {
    ..state,
    user_messages,
    agent_messages,
    agent_thoughts,
    tool_calls,
    plan,
    available_commands,
    current_mode_id,
    config_options,
    session_title,
    session_updated_at,
    usage,
    plans,
    notices,
    compactions,
    subagents,
    session_messages,
  }
}
