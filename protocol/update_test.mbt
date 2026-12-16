///|
fn update_test_omitted_json() -> @protocol.ProtocolNullable[Json] {
  Omitted
}

///|
fn update_test_content_chunk() -> @protocol.ContentChunk {
  {
    content: Text({
      annotations: Omitted,
      text: "streamed text",
      meta: update_test_omitted_json(),
    }),
    message_id: Value("message-1"),
    meta: update_test_omitted_json(),
  }
}

///|
fn update_test_tool_call() -> @protocol.ToolCall {
  {
    tool_call_id: "call-1",
    title: "Run command",
    kind: Value(Execute),
    status: Value(InProgress),
    content: Omitted,
    locations: Omitted,
    raw_input: Value({ "command": Json::string("echo ok") }),
    raw_output: Omitted,
    meta: update_test_omitted_json(),
  }
}

///|
fn update_test_tool_call_update() -> @protocol.ToolCallUpdate {
  {
    tool_call_id: "call-1",
    kind: Omitted,
    status: Value(Completed),
    title: Omitted,
    content: Null,
    locations: Omitted,
    raw_input: Omitted,
    raw_output: Value(Json::string("ok")),
    meta: update_test_omitted_json(),
  }
}

///|
fn update_test_plan() -> @protocol.Plan {
  {
    entries: [
      {
        content: "Inspect the repository",
        priority: High,
        status: Completed,
        meta: update_test_omitted_json(),
      },
      {
        content: "Apply the change",
        priority: Medium,
        status: InProgress,
        meta: update_test_omitted_json(),
      },
      {
        content: "Run verification",
        priority: Low,
        status: Pending,
        meta: update_test_omitted_json(),
      },
    ],
    meta: update_test_omitted_json(),
  }
}

///|
fn update_test_commands() -> @protocol.AvailableCommandsUpdate {
  {
    available_commands: [
      {
        name: "help",
        description: "Show help",
        input: Value(
          Unstructured({
            hint: "optional topic",
            meta: update_test_omitted_json(),
          }),
        ),
        meta: update_test_omitted_json(),
      },
    ],
    meta: update_test_omitted_json(),
  }
}

///|
fn update_test_config() -> @protocol.ConfigOptionUpdate {
  {
    config_options: [
      {
        id: "model",
        name: "Model",
        description: Value("Model selection"),
        category: Value(Model),
        kind: Select({
          current_value: "fast",
          options: Ungrouped([
            {
              value: "fast",
              name: "Fast",
              description: Null,
              meta: update_test_omitted_json(),
            },
          ]),
        }),
        meta: update_test_omitted_json(),
      },
      {
        id: "thinking",
        name: "Thinking",
        description: Omitted,
        category: Value(ThoughtLevel),
        kind: Boolean({ current_value: true, }),
        meta: update_test_omitted_json(),
      },
      {
        id: "safety",
        name: "Safety",
        description: Null,
        category: Null,
        kind: Select({
          current_value: "strict",
          options: Grouped([
            {
              group: "safety",
              name: "Safety",
              options: [
                {
                  value: "strict",
                  name: "Strict",
                  description: Omitted,
                  meta: update_test_omitted_json(),
                },
              ],
              meta: update_test_omitted_json(),
            },
          ]),
        }),
        meta: update_test_omitted_json(),
      },
    ],
    meta: update_test_omitted_json(),
  }
}

///|
test "all stable session update variants round trip" {
  let chunk = update_test_content_chunk()
  let updates : Array[@protocol.SessionUpdate] = [
    UserMessageChunk(chunk),
    AgentMessageChunk(chunk),
    AgentThoughtChunk(chunk),
    ToolCall(update_test_tool_call()),
    ToolCallUpdate(update_test_tool_call_update()),
    Plan(update_test_plan()),
    AvailableCommandsUpdate(update_test_commands()),
    CurrentModeUpdate({
      current_mode_id: "default",
      meta: update_test_omitted_json(),
    }),
    ConfigOptionUpdate(update_test_config()),
    SessionInfoUpdate({
      title: Null,
      updated_at: Value("2026-08-11T00:00:00Z"),
      meta: update_test_omitted_json(),
    }),
    UsageUpdate({
      used: 128,
      size: 4096,
      cost: Value({
        amount: 0.25,
        currency: "USD",
        meta: update_test_omitted_json(),
      }),
      meta: update_test_omitted_json(),
    }),
  ]
  for update in updates {
    assert_eq(
      @protocol.session_update_from_json(
        @protocol.session_update_to_json(update),
      ),
      update,
    )
  }
}

///|
test "session update patch omission and null remain distinct" {
  let omitted : @protocol.SessionUpdate = ToolCallUpdate({
    tool_call_id: "call-1",
    kind: Omitted,
    status: Omitted,
    title: Omitted,
    content: Omitted,
    locations: Omitted,
    raw_input: Omitted,
    raw_output: Omitted,
    meta: Omitted,
  })
  let cleared : @protocol.SessionUpdate = ToolCallUpdate({
    tool_call_id: "call-1",
    kind: Null,
    status: Null,
    title: Null,
    content: Null,
    locations: Null,
    raw_input: Null,
    raw_output: Null,
    meta: Null,
  })
  assert_eq(
    @protocol.session_update_from_json(
      @protocol.session_update_to_json(omitted),
    ),
    omitted,
  )
  assert_eq(
    @protocol.session_update_from_json(
      @protocol.session_update_to_json(cleared),
    ),
    cleared,
  )
}

///|
test "session info validates and round trips absolute directories" {
  let info : @protocol.SessionInfo = {
    session_id: "session-1",
    cwd: "/tmp/acp",
    additional_directories: Value(["/tmp/acp/src"]),
    title: Value("ACP session"),
    updated_at: Null,
    meta: update_test_omitted_json(),
  }
  assert_eq(
    @protocol.session_info_from_json(@protocol.session_info_to_json(info)),
    info,
  )
}

///|
test "session update discriminator and required fields fail explicitly" {
  try
    @protocol.session_update_from_json(@protocol.protocol_parse_json("{}"))
  catch {
    MissingField(path="sessionUpdate.sessionUpdate") => ()
    _ => fail("expected missing session update discriminator")
  } noraise {
    _ => fail("expected missing discriminator to fail")
  }
  try
    @protocol.session_update_from_json(
      @protocol.protocol_parse_json("{\"sessionUpdate\":\"unknown\"}"),
    )
  catch {
    InvalidDiscriminator(path="sessionUpdate.sessionUpdate", value="unknown") =>
      ()
    _ => fail("expected unknown session update discriminator")
  } noraise {
    _ => fail("expected unknown discriminator to fail")
  }
  try
    @protocol.session_update_from_json(
      @protocol.protocol_parse_json("{\"sessionUpdate\":7}"),
    )
  catch {
    ExpectedString(path="sessionUpdate.sessionUpdate") => ()
    _ => fail("expected non-string discriminator error")
  } noraise {
    _ => fail("expected non-string discriminator to fail")
  }
  try
    @protocol.session_update_from_json(
      @protocol.protocol_parse_json(
        "{\"sessionUpdate\":\"plan\",\"entries\":[{\"content\":\"x\",\"priority\":\"high\",\"status\":\"pending\",\"extra\":true}]}",
      ),
    )
  catch {
    UnknownField(path="sessionUpdate.entries[0].extra") => ()
    _ => fail("expected unknown payload field error")
  } noraise {
    _ => fail("expected unknown payload field to fail")
  }
}

///|
test "session update nested values validate types and paths" {
  try
    @protocol.session_update_from_json(
      @protocol.protocol_parse_json(
        "{\"sessionUpdate\":\"usage_update\",\"used\":-1,\"size\":1}",
      ),
    )
  catch {
    InvalidField(path="sessionUpdate.used", reason=_) => ()
    _ => fail("expected unsigned usage validation error")
  } noraise {
    _ => fail("expected negative usage to fail")
  }
  try
    @protocol.session_update_from_json(
      @protocol.protocol_parse_json(
        "{\"sessionUpdate\":\"config_option_update\",\"configOptions\":[{\"id\":\"x\",\"name\":\"X\",\"type\":\"unknown\"}]}",
      ),
    )
  catch {
    InvalidDiscriminator(
      path="sessionUpdate.configOptions[0].type",
      value="unknown",
    ) => ()
    _ => fail("expected unknown config option discriminator")
  } noraise {
    _ => fail("expected unknown config option type to fail")
  }
  try
    @protocol.session_info_from_json(
      @protocol.protocol_parse_json(
        "{\"sessionId\":\"s\",\"cwd\":\"relative\"}",
      ),
    )
  catch {
    InvalidPath(path="sessionInfo.cwd", value="relative") => ()
    _ => fail("expected session cwd path validation error")
  } noraise {
    _ => fail("expected relative session cwd to fail")
  }
}

///|
test "usage update preserves exact uint64 numbers and round trips" {
  let source = "{\"sessionUpdate\":\"usage_update\",\"used\":9007199254740993,\"size\":18446744073709551615}"
  let update = @protocol.session_update_from_json(
    @protocol.protocol_parse_json(source),
  )
  match update {
    UsageUpdate(value) => {
      assert_eq(value.used, 9007199254740993UL)
      assert_eq(value.size, 18446744073709551615UL)
      assert_eq(
        @protocol.session_update_from_json(
          @protocol.session_update_to_json(update),
        ),
        update,
      )
    }
    _ => fail("expected usage update")
  }
}

///|
test "uint64 numbers accept exact integral exponents and reject invalid values" {
  let exponent = @protocol.protocol_parse_json(
    "{\"sessionUpdate\":\"usage_update\",\"used\":1e+3,\"size\":1000e-3}",
  )
  let decoded = @protocol.session_update_from_json(exponent)
  match decoded {
    UsageUpdate(value) => {
      assert_eq(value.used, 1000UL)
      assert_eq(value.size, 1UL)
    }
    _ => fail("expected usage update")
  }
  for
    source in [
      "{\"sessionUpdate\":\"usage_update\",\"used\":18446744073709551616,\"size\":1}",
      "{\"sessionUpdate\":\"usage_update\",\"used\":-1,\"size\":1}", "{\"sessionUpdate\":\"usage_update\",\"used\":1.5,\"size\":1}",
      "{\"sessionUpdate\":\"usage_update\",\"used\":1e-3,\"size\":1}",
    ] {
    try
      @protocol.session_update_from_json(@protocol.protocol_parse_json(source))
    catch {
      InvalidField(path="sessionUpdate.used", reason=_) => ()
      _ => fail("expected invalid uint64 usage value")
    } noraise {
      _ => fail("expected invalid uint64 usage value to fail")
    }
  }
}

///|
fn update_test_chunk(
  text : String,
  message_id~ : @protocol.ProtocolNullable[@protocol.MessageId] = Value(
    "message-1",
  ),
) -> @protocol.ContentChunk {
  {
    content: Text({
      annotations: Omitted,
      text,
      meta: update_test_omitted_json(),
    }),
    message_id,
    meta: update_test_omitted_json(),
  }
}

///|
fn update_test_fold() -> @protocol.SessionUpdateFold {
  @protocol.session_update_fold(known_modes=["default", "extended"])
}

///|
fn update_test_chunk_text(
  blocks : Array[@protocol.ContentBlock],
  index : Int32,
) -> String raise Failure {
  match blocks[index] {
    Text(content) => content.text
    _ => fail("expected text content block")
  }
}

///|
test "e01 fold user message chunks aggregate by message id" {
  let state = @protocol.session_update_apply(
    update_test_fold(),
    UserMessageChunk(update_test_chunk("Hello")),
  )
  let state = @protocol.session_update_apply(
    state,
    UserMessageChunk(update_test_chunk(" world")),
  )
  let state = @protocol.session_update_apply(
    state,
    UserMessageChunk(update_test_chunk("!", message_id=Omitted)),
  )
  assert_eq(state.user_messages.length(), 2)
  assert_eq(state.user_messages[0].message_id, Value("message-1"))
  assert_eq(state.user_messages[0].blocks.length(), 2)
  assert_eq(update_test_chunk_text(state.user_messages[0].blocks, 0), "Hello")
  assert_eq(update_test_chunk_text(state.user_messages[0].blocks, 1), " world")
  assert_eq(state.user_messages[1].message_id, Omitted)
  assert_eq(state.user_messages[1].blocks.length(), 1)
  assert_eq(update_test_chunk_text(state.user_messages[1].blocks, 0), "!")
  assert_eq(state.agent_messages.length(), 0)
  assert_eq(state.agent_thoughts.length(), 0)
}

///|
test "e01 user message chunk missing content and wrong block rejected" {
  try
    @protocol.session_update_from_json(
      @protocol.protocol_parse_json(
        "{\"sessionUpdate\":\"user_message_chunk\",\"messageId\":\"m1\"}",
      ),
    )
  catch {
    MissingField(path="sessionUpdate.content") => ()
    _ => fail("expected missing chunk content error")
  } noraise {
    _ => fail("expected missing chunk content to fail")
  }
  try
    @protocol.session_update_from_json(
      @protocol.protocol_parse_json(
        "{\"sessionUpdate\":\"user_message_chunk\",\"content\":{\"type\":\"text\",\"text\":7}}",
      ),
    )
  catch {
    ExpectedString(path="sessionUpdate.content.text") => ()
    _ => fail("expected malformed text block error")
  } noraise {
    _ => fail("expected malformed text block to fail")
  }
}

///|
test "e02 fold agent message id change starts a new message" {
  let state = @protocol.session_update_apply(
    update_test_fold(),
    AgentMessageChunk(update_test_chunk("first", message_id=Value("a"))),
  )
  let state = @protocol.session_update_apply(
    state,
    AgentMessageChunk(update_test_chunk(" more", message_id=Value("a"))),
  )
  let state = @protocol.session_update_apply(
    state,
    AgentMessageChunk(update_test_chunk("second", message_id=Value("b"))),
  )
  assert_eq(state.agent_messages.length(), 2)
  assert_eq(state.agent_messages[0].message_id, Value("a"))
  assert_eq(state.agent_messages[0].blocks.length(), 2)
  assert_eq(update_test_chunk_text(state.agent_messages[0].blocks, 0), "first")
  assert_eq(update_test_chunk_text(state.agent_messages[0].blocks, 1), " more")
  assert_eq(state.agent_messages[1].message_id, Value("b"))
  assert_eq(state.agent_messages[1].blocks.length(), 1)
  assert_eq(update_test_chunk_text(state.agent_messages[1].blocks, 0), "second")
  assert_eq(state.user_messages.length(), 0)
}

///|
test "e03 fold agent thought chunks never merge into agent messages" {
  let state = @protocol.session_update_apply(
    update_test_fold(),
    AgentMessageChunk(update_test_chunk("answer", message_id=Value("shared"))),
  )
  let state = @protocol.session_update_apply(
    state,
    AgentThoughtChunk(
      update_test_chunk("reasoning", message_id=Value("shared")),
    ),
  )
  assert_eq(state.agent_messages.length(), 1)
  assert_eq(state.agent_messages[0].blocks.length(), 1)
  assert_eq(update_test_chunk_text(state.agent_messages[0].blocks, 0), "answer")
  assert_eq(state.agent_thoughts.length(), 1)
  assert_eq(state.agent_thoughts[0].message_id, Value("shared"))
  assert_eq(state.agent_thoughts[0].blocks.length(), 1)
  assert_eq(
    update_test_chunk_text(state.agent_thoughts[0].blocks, 0),
    "reasoning",
  )
}

///|
test "e04 fold tool call creates once and rejects duplicate id" {
  let state = @protocol.session_update_apply(
    update_test_fold(),
    ToolCall(update_test_tool_call()),
  )
  assert_eq(state.tool_calls.length(), 1)
  assert_eq(state.tool_calls[0].tool_call_id, "call-1")
  assert_eq(state.tool_calls[0].title, "Run command")
  let duplicate : @protocol.ToolCall = {
    ..update_test_tool_call(),
    title: "Run command again",
  }
  try @protocol.session_update_apply(state, ToolCall(duplicate)) catch {
    DuplicateToolCall(tool_call_id="call-1") => ()
    _ => fail("expected duplicate tool call id to be rejected")
  } noraise {
    _ => fail("expected duplicate tool call id to be rejected")
  }
  assert_eq(state.tool_calls.length(), 1)
  assert_eq(state.tool_calls[0].title, "Run command")
}

///|
test "e05 fold tool call update patches known call and rejects unknown id" {
  let existing : @protocol.ToolCall = {
    ..update_test_tool_call(),
    content: Value([
      Content({
        content: Text({
          annotations: Omitted,
          text: "partial output",
          meta: update_test_omitted_json(),
        }),
        meta: update_test_omitted_json(),
      }),
    ]),
  }
  let state = @protocol.session_update_apply(
    update_test_fold(),
    ToolCall(existing),
  )
  let patch : @protocol.ToolCallUpdate = {
    tool_call_id: "call-1",
    kind: Null,
    status: Value(Completed),
    title: Null,
    content: Null,
    locations: Value([
      {
        path: "/tmp/acp/out.txt",
        line: Omitted,
        meta: update_test_omitted_json(),
      },
    ]),
    raw_input: Omitted,
    raw_output: Value(Json::string("ok")),
    meta: update_test_omitted_json(),
  }
  let state = @protocol.session_update_apply(state, ToolCallUpdate(patch))
  assert_eq(state.tool_calls.length(), 1)
  let call = state.tool_calls[0]
  assert_eq(call.tool_call_id, "call-1")
  assert_eq(call.kind, Omitted)
  assert_eq(call.status, Value(Completed))
  assert_eq(call.title, "Run command")
  assert_eq(call.content, Omitted)
  match call.locations {
    Value(locations) => {
      assert_eq(locations.length(), 1)
      assert_eq(locations[0].path, "/tmp/acp/out.txt")
    }
    _ => fail("expected replaced locations to be recorded")
  }
  assert_eq(call.raw_input, existing.raw_input)
  assert_eq(call.raw_output, Value(Json::string("ok")))
  let unknown : @protocol.ToolCallUpdate = {
    ..update_test_tool_call_update(),
    tool_call_id: "call-missing",
  }
  try @protocol.session_update_apply(state, ToolCallUpdate(unknown)) catch {
    UnknownToolCall(tool_call_id="call-missing") => ()
    _ => fail("expected unknown tool call id to be rejected")
  } noraise {
    _ => fail("expected unknown tool call id to be rejected")
  }
  assert_eq(state.tool_calls.length(), 1)
}

///|
test "e06 fold plan update replaces the entire plan" {
  let state = @protocol.session_update_apply(
    update_test_fold(),
    Plan(update_test_plan()),
  )
  match state.plan {
    Some(plan) => assert_eq(plan, update_test_plan())
    None => fail("expected plan to be recorded")
  }
  let replacement : @protocol.Plan = {
    entries: [
      {
        content: "Only remaining task",
        priority: High,
        status: InProgress,
        meta: update_test_omitted_json(),
      },
    ],
    meta: update_test_omitted_json(),
  }
  let state = @protocol.session_update_apply(state, Plan(replacement))
  match state.plan {
    Some(plan) => {
      assert_eq(plan.entries.length(), 1)
      assert_eq(plan.entries[0].content, "Only remaining task")
    }
    None => fail("expected replacement plan to be recorded")
  }
}

///|
test "e07 fold available commands update replaces the whole list" {
  let stale : @protocol.AvailableCommandsUpdate = {
    available_commands: [
      {
        name: "help",
        description: "Show help",
        input: Omitted,
        meta: update_test_omitted_json(),
      },
      {
        name: "run",
        description: "Run a task",
        input: Omitted,
        meta: update_test_omitted_json(),
      },
    ],
    meta: update_test_omitted_json(),
  }
  let state = @protocol.session_update_apply(
    update_test_fold(),
    AvailableCommandsUpdate(stale),
  )
  assert_eq(state.available_commands.length(), 2)
  let replacement = update_test_commands()
  let state = @protocol.session_update_apply(
    state,
    AvailableCommandsUpdate(replacement),
  )
  assert_eq(state.available_commands, replacement.available_commands)
  assert_eq(state.available_commands.length(), 1)
  assert_eq(state.available_commands[0].name, "help")
  assert_eq(state.available_commands[0].description, "Show help")
  match state.available_commands[0].input {
    Value(Unstructured(input)) => assert_eq(input.hint, "optional topic")
    _ => fail("expected command input definition to be preserved")
  }
}

///|
test "e08 fold current mode update validates against known modes" {
  let state = @protocol.session_update_apply(
    update_test_fold(),
    CurrentModeUpdate({
      current_mode_id: "extended",
      meta: update_test_omitted_json(),
    }),
  )
  match state.current_mode_id {
    Some(mode_id) => assert_eq(mode_id, "extended")
    None => fail("expected current mode id to be recorded")
  }
  try
    @protocol.session_update_apply(
      state,
      CurrentModeUpdate({
        current_mode_id: "bogus",
        meta: update_test_omitted_json(),
      }),
    )
  catch {
    UnknownMode(mode_id="bogus") => ()
    _ => fail("expected unknown mode id to be rejected")
  } noraise {
    _ => fail("expected unknown mode id to be rejected")
  }
  match state.current_mode_id {
    Some(mode_id) => assert_eq(mode_id, "extended")
    None => fail("expected rejected mode update to leave state unchanged")
  }
  let unaware = @protocol.session_update_fold(known_modes=[])
  try
    @protocol.session_update_apply(
      unaware,
      CurrentModeUpdate({
        current_mode_id: "default",
        meta: update_test_omitted_json(),
      }),
    )
  catch {
    UnknownMode(mode_id="default") => ()
    _ => fail("expected empty known mode set to reject every mode update")
  } noraise {
    _ => fail("expected empty known mode set to reject every mode update")
  }
}

///|
test "e09 fold config option update replaces the complete set" {
  let state = @protocol.session_update_apply(
    update_test_fold(),
    ConfigOptionUpdate(update_test_config()),
  )
  assert_eq(state.config_options.length(), 3)
  let replacement : @protocol.ConfigOptionUpdate = {
    config_options: [
      {
        id: "thinking",
        name: "Thinking",
        description: Omitted,
        category: Value(ThoughtLevel),
        kind: Boolean({ current_value: false, }),
        meta: update_test_omitted_json(),
      },
    ],
    meta: update_test_omitted_json(),
  }
  let state = @protocol.session_update_apply(
    state,
    ConfigOptionUpdate(replacement),
  )
  assert_eq(state.config_options, replacement.config_options)
  assert_eq(state.config_options.length(), 1)
  assert_eq(state.config_options[0].id, "thinking")
  match state.config_options[0].kind {
    Boolean(kind) => assert_eq(kind.current_value, false)
    _ => fail("expected boolean config option kind")
  }
}

///|
test "e10 fold session info update tri-state and timestamp validation" {
  let state = @protocol.session_update_apply(
    update_test_fold(),
    SessionInfoUpdate({
      title: Value("ACP session"),
      updated_at: Value("2026-08-11T00:00:00Z"),
      meta: update_test_omitted_json(),
    }),
  )
  assert_eq(state.session_title, Value("ACP session"))
  assert_eq(state.session_updated_at, Value("2026-08-11T00:00:00Z"))
  let state = @protocol.session_update_apply(
    state,
    SessionInfoUpdate({
      title: Null,
      updated_at: Omitted,
      meta: update_test_omitted_json(),
    }),
  )
  assert_eq(state.session_title, Null)
  assert_eq(state.session_updated_at, Value("2026-08-11T00:00:00Z"))
  let state = @protocol.session_update_apply(
    state,
    SessionInfoUpdate({
      title: Value("Renamed"),
      updated_at: Value("2026-08-11t12:34:56.789+05:30"),
      meta: update_test_omitted_json(),
    }),
  )
  assert_eq(state.session_title, Value("Renamed"))
  assert_eq(state.session_updated_at, Value("2026-08-11t12:34:56.789+05:30"))
  for
    timestamp in [
      "not-a-timestamp", "2026-13-01T00:00:00Z", "2026-02-30T00:00:00Z", "2026-08-11 00:00:00Z",
      "2026-08-11T00:00:00", "2026-8-11T00:00:00Z", "2026-08-11T24:00:00Z", "2026-08-11T00:00:00.",
    ] {
    try
      @protocol.session_update_apply(
        state,
        SessionInfoUpdate({
          title: Omitted,
          updated_at: Value(timestamp),
          meta: update_test_omitted_json(),
        }),
      )
    catch {
      InvalidTimestamp(field="updatedAt", value=invalid) =>
        assert_eq(invalid, timestamp)
      _ => fail("expected invalid timestamp to be rejected: " + timestamp)
    } noraise {
      _ => fail("expected invalid timestamp to be rejected: " + timestamp)
    }
  }
  assert_eq(state.session_title, Value("Renamed"))
  assert_eq(state.session_updated_at, Value("2026-08-11t12:34:56.789+05:30"))
  let leap = @protocol.session_update_apply(
    state,
    SessionInfoUpdate({
      title: Omitted,
      updated_at: Value("2028-02-29T23:59:60Z"),
      meta: update_test_omitted_json(),
    }),
  )
  assert_eq(leap.session_updated_at, Value("2028-02-29T23:59:60Z"))
  let other = update_test_fold()
  let isolated = @protocol.session_update_apply(
    other,
    SessionInfoUpdate({
      title: Value("Other session"),
      updated_at: Omitted,
      meta: update_test_omitted_json(),
    }),
  )
  assert_eq(isolated.session_title, Value("Other session"))
  assert_eq(state.session_title, Value("Renamed"))
}

///|
test "e11 fold usage update replaces prior usage" {
  let state = @protocol.session_update_apply(
    update_test_fold(),
    UsageUpdate({
      used: 128,
      size: 4096,
      cost: Value({
        amount: 0.25,
        currency: "USD",
        meta: update_test_omitted_json(),
      }),
      meta: update_test_omitted_json(),
    }),
  )
  match state.usage {
    Some(usage) => {
      assert_eq(usage.used, 128UL)
      assert_eq(usage.size, 4096UL)
      assert_true(usage.cost is Value(_))
    }
    None => fail("expected usage to be recorded")
  }
  let replacement : @protocol.UsageUpdate = {
    used: 256,
    size: 8192,
    cost: Omitted,
    meta: update_test_omitted_json(),
  }
  let replaced = @protocol.session_update_apply(state, UsageUpdate(replacement))
  match replaced.usage {
    Some(usage) => assert_eq(usage, replacement)
    None => fail("expected replacement usage to be recorded")
  }
}

///|
test "fold session update apply is pure and deterministic" {
  let initial = update_test_fold()
  let state = @protocol.session_update_apply(
    initial,
    UserMessageChunk(update_test_chunk("Hello")),
  )
  let again_a = @protocol.session_update_apply(
    state,
    UserMessageChunk(update_test_chunk(" again")),
  )
  let again_b = @protocol.session_update_apply(
    state,
    UserMessageChunk(update_test_chunk(" again")),
  )
  assert_eq(again_a, again_b)
  assert_eq(state.user_messages.length(), 1)
  assert_eq(state.user_messages[0].blocks.length(), 1)
  assert_eq(again_a.user_messages.length(), 1)
  assert_eq(again_a.user_messages[0].blocks.length(), 2)
  let mode = @protocol.session_update_apply(
    state,
    CurrentModeUpdate({
      current_mode_id: "default",
      meta: update_test_omitted_json(),
    }),
  )
  assert_eq(mode.known_modes, ["default", "extended"])
  assert_eq(mode.user_messages.length(), 1)
}

///|
test "extended v1 session update variants round trip cleanly" {
  let samples : Array[Json] = [
    {
      "sessionUpdate": "plan_update",
      "plan": {
        "type": "items",
        "planId": "plan-1",
        "entries": [
          { "content": "Inspect", "priority": "high", "status": "in_progress" },
        ],
      },
    },
    {
      "sessionUpdate": "plan_update",
      "plan": {
        "type": "markdown",
        "planId": "plan-2",
        "content": "# Plan\n- Step 1",
        "path": "/workspace/PLAN.md",
      },
    },
    { "sessionUpdate": "plan_removed", "planId": "plan-2" },
    {
      "sessionUpdate": "notice",
      "severity": "warning",
      "title": "Rate limit approaching",
      "description": "90% of hourly budget used",
    },
    {
      "sessionUpdate": "notice",
      "severity": "_custom_hint",
      "title": "Custom severity notice",
    },
    {
      "sessionUpdate": "compaction_update",
      "compactionId": "cmp-1",
      "status": "completed",
      "summary": [{ "type": "text", "text": "Compacted 12 messages" }],
      "error": null,
    },
    {
      "sessionUpdate": "compaction_summary_chunk",
      "compactionId": "cmp-1",
      "content": { "type": "text", "text": "Summary part 1" },
    },
    {
      "sessionUpdate": "subagent_update",
      "sessionId": "child-1",
      "title": "Researcher",
      "description": "Inspecting schema",
      "capabilities": { "cancel": {} },
      "state": {
        "state": "idle",
        "stopReason": "error",
        "error": { "code": -32603, "message": "boom" },
      },
      "cwd": "/workspace/child",
      "additionalDirectories": ["/workspace/shared"],
    },
    {
      "sessionUpdate": "subagent_update",
      "sessionId": "child-2",
      "state": { "state": "_paused", "reason": "quota" },
    },
    {
      "sessionUpdate": "session_message",
      "messageId": "msg-1",
      "senderSessionId": "parent",
      "recipientSessionId": "child-1",
      "senderMessageId": "parent-msg-1",
      "recipientMessageId": "child-msg-1",
      "content": [{ "type": "text", "text": "Run tests" }],
    },
    {
      "sessionUpdate": "session_message_chunk",
      "messageId": "msg-1",
      "content": { "type": "text", "text": " and report" },
    },
  ]
  for sample in samples {
    let decoded = @protocol.session_update_from_json(sample)
    assert_eq(@protocol.session_update_to_json(decoded), sample)
  }
}

///|
test "extended v1 session update codecs reject invalid fields and paths" {
  try
    @protocol.session_update_from_json({
      "sessionUpdate": "notice",
      "severity": "info",
      "title": "",
    })
  catch {
    InvalidField(path="sessionUpdate.title", ..) => ()
    _ => fail("expected InvalidField for empty notice title")
  } noraise {
    _ => fail("expected InvalidField for empty notice title")
  }

  try
    @protocol.session_update_from_json({
      "sessionUpdate": "plan_update",
      "plan": {
        "type": "markdown",
        "planId": "p1",
        "content": "hi",
        "path": "relative/PLAN.md",
      },
    })
  catch {
    InvalidPath(path="sessionUpdate.plan.path", ..) => ()
    _ => fail("expected InvalidPath for relative plan markdown path")
  } noraise {
    _ => fail("expected InvalidPath for relative plan markdown path")
  }

  try
    @protocol.session_update_from_json({
      "sessionUpdate": "subagent_update",
      "sessionId": "child-1",
      "cwd": "relative/dir",
    })
  catch {
    InvalidPath(path="sessionUpdate.cwd", ..) => ()
    _ => fail("expected InvalidPath for relative subagent cwd")
  } noraise {
    _ => fail("expected InvalidPath for relative subagent cwd")
  }
}

///|
test "fold handles extended v1 updates consistently between single and batch apply" {
  let updates : Array[@protocol.SessionUpdate] = [
    PlanUpdate({
      plan: Items({
        plan_id: "p1",
        entries: [
          { content: "A", priority: High, status: Pending, meta: Omitted, },
        ],
        meta: Omitted,
      }),
      meta: Omitted,
    }),
    PlanUpdate({
      plan: Markdown({
        plan_id: "p1",
        content: "# Replaced",
        path: Value("/tmp/plan.md"),
        meta: Omitted,
      }),
      meta: Omitted,
    }),
    PlanRemoved({ plan_id: "unknown-plan", meta: Omitted, }),
    Notice({
      severity: Info,
      title: "Heads up",
      description: Omitted,
      meta: Omitted,
    }),
    CompactionSummaryChunk({
      compaction_id: "c1",
      content: Text({ text: "Part 1", annotations: Omitted, meta: Omitted, }),
      meta: Omitted,
    }),
    CompactionUpdate({
      compaction_id: "c1",
      status: Completed,
      summary: Omitted,
      error: Omitted,
      meta: Omitted,
    }),
    SubagentUpdate({
      session_id: "child-1",
      title: Value("Worker"),
      description: Value("Initial"),
      capabilities: Value({ cancel: Value({ meta: Omitted, }), meta: Omitted, }),
      state: Value(Running(meta=Omitted)),
      cwd: Value("/work"),
      additional_directories: Omitted,
      meta: Omitted,
    }),
    SubagentUpdate({
      session_id: "child-1",
      title: Omitted,
      description: Null,
      capabilities: Omitted,
      state: Value(Idle(stop_reason=Value(EndTurn), meta=Omitted)),
      cwd: Omitted,
      additional_directories: Omitted,
      meta: Omitted,
    }),
    SessionMessageChunk({
      message_id: "m1",
      content: Text({ text: "Hello", annotations: Omitted, meta: Omitted, }),
      meta: Omitted,
    }),
    SessionMessage({
      message_id: "m1",
      sender_session_id: Value("parent"),
      recipient_session_id: Value("child-1"),
      sender_message_id: Omitted,
      recipient_message_id: Omitted,
      content: Omitted,
      meta: Omitted,
    }),
  ]
  let mut single = update_test_fold()
  for update in updates {
    single = @protocol.session_update_apply(single, update)
  }
  let batch = @protocol.session_update_apply_all(update_test_fold(), updates)
  assert_eq(single, batch)
  assert_eq(single.plans.length(), 1)
  assert_true(single.plans[0].plan is Markdown({ plan_id: "p1", .. }))
  assert_eq(single.notices.length(), 1)
  assert_eq(single.compactions.length(), 1)
  assert_eq(single.compactions[0].status, Completed)
  assert_true(single.compactions[0].summary is Value([_]))
  assert_eq(single.subagents.length(), 1)
  assert_eq(single.subagents[0].title, Value("Worker"))
  assert_eq(single.subagents[0].description, Omitted)
  assert_true(
    single.subagents[0].state is Value(Idle(stop_reason=Value(EndTurn), ..)),
  )
  assert_eq(single.session_messages.length(), 1)
  assert_eq(single.session_messages[0].sender_session_id, Value("parent"))
  assert_true(single.session_messages[0].content is Value([_]))

  let removed = @protocol.session_update_apply(
    single,
    PlanRemoved({ plan_id: "p1", meta: Omitted, }),
  )
  assert_eq(removed.plans.length(), 0)
}
