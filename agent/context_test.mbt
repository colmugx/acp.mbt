///|
fn agent_context_test_permission_request() -> RequestPermissionRequest {
  {
    session_id: "session",
    tool_call: {
      tool_call_id: "tool-call",
      kind: Omitted,
      status: Omitted,
      title: Omitted,
      content: Omitted,
      locations: Omitted,
      raw_input: Omitted,
      raw_output: Omitted,
      meta: Omitted,
    },
    options: [],
    meta: Omitted,
  }
}

///|
fn agent_context_test_read_params() -> ReadTextFileParams {
  {
    session_id: "session",
    path: "/tmp/context.txt",
    line: Omitted,
    limit: Omitted,
    meta: Omitted,
  }
}

///|
fn agent_context_test_write_params() -> WriteTextFileParams {
  {
    session_id: "session",
    path: "/tmp/context.txt",
    content: "typed",
    meta: Omitted,
  }
}

///|
fn agent_context_test_terminal_create_params() -> TerminalCreateParams {
  {
    session_id: "session",
    command: "printf",
    args: Omitted,
    env: Omitted,
    cwd: Omitted,
    output_byte_limit: Omitted,
    meta: Omitted,
  }
}

///|
fn agent_context_test_terminal_output_params() -> TerminalOutputParams {
  { session_id: "session", terminal_id: "terminal", meta: Omitted, }
}

///|
fn agent_context_test_terminal_wait_params() -> TerminalWaitForExitParams {
  { session_id: "session", terminal_id: "terminal", meta: Omitted, }
}

///|
fn agent_context_test_terminal_kill_params() -> TerminalKillParams {
  { session_id: "session", terminal_id: "terminal", meta: Omitted, }
}

///|
fn agent_context_test_terminal_release_params() -> TerminalReleaseParams {
  { session_id: "session", terminal_id: "terminal", meta: Omitted, }
}

///|
fn agent_context_test_elicitation_params() -> ElicitationCreateParams {
  Form({
    scope: Request(String("request")),
    message: "Please choose",
    requested_schema: Json::object(Map([])),
    meta: Omitted,
  })
}

///|
fn agent_context_test_update_params() -> SessionUpdateParams {
  {
    session_id: "session",
    update: CurrentModeUpdate({ current_mode_id: "default", meta: Omitted, }),
    meta: Omitted,
  }
}

///|
fn agent_context_test_complete_params() -> ElicitationCompleteParams {
  { elicitation_id: "elicitation", meta: Omitted, }
}

///|
/// Fixture invariant check.  The typed broker ports declare a closed error set,
/// so a mismatched fixture is reported as a crashed fixture instead of
/// widening the port's effect with the test framework's own error.
fn[T : @moonbitlang/core/debug.Debug + Eq] agent_context_test_expect(
  actual : T,
  expected : T,
) -> Unit {
  if actual != expected {
    abort(
      "AgentContext fixture expected \{Repr(expected)}, got \{Repr(actual)}",
    )
  }
}

///|
async fn agent_context_test_all_requests(
  request : ClientRequest,
) -> @agent.AgentOutboundReply raise @agent.AgentContextError {
  @async.pause()
  match request {
    SessionRequestPermission(params) => {
      agent_context_test_expect(params.session_id, "session")
      agent_context_test_expect(params.tool_call.tool_call_id, "tool-call")
      AgentReplyRequestPermission({ outcome: Cancelled, meta: Omitted, })
    }
    FsReadTextFile(params) => {
      agent_context_test_expect(params.path, "/tmp/context.txt")
      AgentReplyFsReadTextFile({ content: "contents", meta: Omitted, })
    }
    FsWriteTextFile(params) => {
      agent_context_test_expect(params.content, "typed")
      AgentReplyFsWriteTextFile({ meta: Omitted, })
    }
    TerminalCreate(params) => {
      agent_context_test_expect(params.command, "printf")
      AgentReplyTerminalCreate({ terminal_id: "terminal", meta: Omitted, })
    }
    TerminalOutput(params) => {
      agent_context_test_expect(params.terminal_id, "terminal")
      AgentReplyTerminalOutput({
        output: "output",
        truncated: false,
        exit_status: Omitted,
        meta: Omitted,
      })
    }
    TerminalWaitForExit(params) => {
      agent_context_test_expect(params.terminal_id, "terminal")
      AgentReplyTerminalWaitForExit({
        exit_code: Value(0UL),
        signal: Omitted,
        meta: Omitted,
      })
    }
    TerminalKill(params) => {
      agent_context_test_expect(params.terminal_id, "terminal")
      AgentReplyTerminalKill({ meta: Omitted, })
    }
    TerminalRelease(params) => {
      agent_context_test_expect(params.terminal_id, "terminal")
      AgentReplyTerminalRelease({ meta: Omitted, })
    }
    ElicitationCreate(Form(params)) => {
      agent_context_test_expect(params.message, "Please choose")
      AgentReplyElicitationCreate({
        action: Accept,
        content: Omitted,
        meta: Omitted,
      })
    }
    ElicitationCreate(Url(_)) =>
      raise AgentContextReplyMismatch(method_name="elicitation/create")
  }
}

///|
async fn agent_context_test_notifications(
  notification : ClientNotification,
) -> Unit raise @agent.AgentContextError {
  @async.pause()
  match notification {
    SessionUpdate(params) =>
      agent_context_test_expect(params.session_id, "session")
    ElicitationComplete(params) =>
      agent_context_test_expect(params.elicitation_id, "elicitation")
    AuthStatusUpdate(params) =>
      agent_context_test_expect(params.state, Authenticated)
    CancelRequest(String(request_id)) =>
      agent_context_test_expect(request_id, "request")
    CancelRequest(Number(_)) | CancelRequest(Null) =>
      raise AgentContextBrokerFailure(method_name="session/cancel")
  }
}

///|
fn agent_context_test_all_methods_context() -> @agent.AgentContext {
  @agent.agent_context(
    request_broker=agent_context_test_all_requests,
    notification_broker=agent_context_test_notifications,
  )
}

///|
async test "AgentContext exposes every typed Client request and notification" {
  let context = agent_context_test_all_methods_context()
  let permission = context.request_permission(
    agent_context_test_permission_request(),
  )
  assert_true(permission.outcome is Cancelled)
  let read = context.read_text_file(agent_context_test_read_params())
  assert_eq(read.content, "contents")
  let write = context.write_text_file(agent_context_test_write_params())
  assert_true(write.meta is Omitted)
  let create = context.terminal_create(
    agent_context_test_terminal_create_params(),
  )
  assert_eq(create.terminal_id, "terminal")
  let output = context.terminal_output(
    agent_context_test_terminal_output_params(),
  )
  assert_eq(output.output, "output")
  let wait = context.terminal_wait_for_exit(
    agent_context_test_terminal_wait_params(),
  )
  assert_true(wait.exit_code is Value(0))
  let kill = context.terminal_kill(agent_context_test_terminal_kill_params())
  assert_true(kill.meta is Omitted)
  let release = context.terminal_release(
    agent_context_test_terminal_release_params(),
  )
  assert_true(release.meta is Omitted)
  let elicitation = context.elicitation_create(
    agent_context_test_elicitation_params(),
  )
  assert_true(elicitation.action is Accept)
  context.session_update(agent_context_test_update_params())
  context.elicitation_complete(agent_context_test_complete_params())
  context.cancel_request(String("request"))
}

///|
async fn agent_context_test_mismatch_request(
  request : ClientRequest,
) -> @agent.AgentOutboundReply raise @agent.AgentContextError {
  @async.pause()
  match request {
    SessionRequestPermission(_) =>
      AgentReplyFsReadTextFile({ content: "wrong", meta: Omitted, })
    other => raise AgentContextUnavailable(method_name=other.method_name())
  }
}

///|
async test "AgentContext rejects a reply with the wrong typed variant" {
  let context = @agent.agent_context(
    request_broker=agent_context_test_mismatch_request,
    notification_broker=agent_context_test_notifications,
  )
  try
    context.request_permission(agent_context_test_permission_request())
  catch {
    AgentContextReplyMismatch(method_name~) =>
      assert_eq(method_name, "session/request_permission")
    _ => fail("expected typed reply mismatch")
  } noraise {
    _ => fail("expected typed reply mismatch")
  }
}

///|
async fn agent_context_test_unavailable_request(
  request : ClientRequest,
) -> @agent.AgentOutboundReply raise @agent.AgentContextError {
  @async.pause()
  raise AgentContextUnavailable(method_name=request.method_name())
}

///|
async fn agent_context_test_cancelled_request(
  _request : ClientRequest,
) -> @agent.AgentOutboundReply raise @agent.AgentContextError {
  @async.pause()
  raise AgentContextCancelled(method_name="terminal/kill")
}

///|
async fn agent_context_test_broker_failure_request(
  _request : ClientRequest,
) -> @agent.AgentOutboundReply raise @agent.AgentContextError {
  @async.pause()
  raise AgentContextBrokerFailure(method_name="terminal/release")
}

///|
async fn agent_context_test_failing_notification(
  _notification : ClientNotification,
) -> Unit raise @agent.AgentContextError {
  @async.pause()
  raise AgentContextBrokerFailure(method_name="session/update")
}

///|
async test "AgentContext preserves typed unavailable cancellation and broker failures" {
  let unavailable = @agent.agent_context(
    request_broker=agent_context_test_unavailable_request,
    notification_broker=agent_context_test_notifications,
  )
  try unavailable.read_text_file(agent_context_test_read_params()) catch {
    AgentContextUnavailable(method_name~) =>
      assert_eq(method_name, "fs/read_text_file")
    _ => fail("expected unavailable error")
  } noraise {
    _ => fail("expected unavailable error")
  }

  let cancelled = @agent.agent_context(
    request_broker=agent_context_test_cancelled_request,
    notification_broker=agent_context_test_notifications,
  )
  try cancelled.terminal_kill(agent_context_test_terminal_kill_params()) catch {
    AgentContextCancelled(method_name~) =>
      assert_eq(method_name, "terminal/kill")
    _ => fail("expected cancellation error")
  } noraise {
    _ => fail("expected cancellation error")
  }

  let failed = @agent.agent_context(
    request_broker=agent_context_test_broker_failure_request,
    notification_broker=agent_context_test_failing_notification,
  )
  try
    failed.terminal_release(agent_context_test_terminal_release_params())
  catch {
    AgentContextBrokerFailure(method_name~) =>
      assert_eq(method_name, "terminal/release")
    _ => fail("expected broker failure")
  } noraise {
    _ => fail("expected broker failure")
  }
  try failed.session_update(agent_context_test_update_params()) catch {
    AgentContextBrokerFailure(method_name~) =>
      assert_eq(method_name, "session/update")
    _ => fail("expected notification broker failure")
  } noraise {
    _ => fail("expected notification broker failure")
  }
}

///|
async fn agent_context_test_first_context_request(
  request : ClientRequest,
) -> @agent.AgentOutboundReply raise @agent.AgentContextError {
  @async.pause()
  match request {
    SessionRequestPermission(_) =>
      AgentReplyRequestPermission({ outcome: Cancelled, meta: Omitted, })
    other => raise AgentContextUnavailable(method_name=other.method_name())
  }
}

///|
async fn agent_context_test_second_context_request(
  request : ClientRequest,
) -> @agent.AgentOutboundReply raise @agent.AgentContextError {
  @async.pause()
  match request {
    SessionRequestPermission(_) =>
      AgentReplyRequestPermission({
        outcome: Selected({ option_id: "allow", meta: Omitted, }),
        meta: Omitted,
      })
    other => raise AgentContextUnavailable(method_name=other.method_name())
  }
}

///|
async test "two AgentContext values keep caller transports isolated" {
  let first = @agent.agent_context(
    request_broker=agent_context_test_first_context_request,
    notification_broker=agent_context_test_notifications,
  )
  let second = @agent.agent_context(
    request_broker=agent_context_test_second_context_request,
    notification_broker=agent_context_test_notifications,
  )
  let first_result = first.request_permission(
    agent_context_test_permission_request(),
  )
  let second_result = second.request_permission(
    agent_context_test_permission_request(),
  )
  assert_true(first_result.outcome is Cancelled)
  assert_true(second_result.outcome is Selected(_))
}

///|
async test "AgentContext defaults the clientInfo accessor to Omitted" {
  let context = @agent.agent_context(
    request_broker=agent_context_test_all_requests,
    notification_broker=agent_context_test_notifications,
  )
  assert_true((context.client_info)() is Omitted)
}
