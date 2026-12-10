///|
/// One typed v2 Agent operation admitted by the adapter.  It carries only
/// immutable protocol values; connection state stays with the owner that
/// admitted it.  Envelope correlation reuses `@jsonrpc.RequestId` because the
/// invocation crosses the shared JSON-RPC engine boundary.
#derive(Eq, Debug)
pub(all) enum ExperimentalV2AgentInvocation {
  AuthLoginInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2LoginParams,
  )
  AuthLogoutInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2LogoutParams,
  )
  AuthStatusInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2AuthStatusParams,
  )
  SessionNewInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2NewSessionParams,
  )
  SessionListInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2ListSessionsParams,
  )
  SessionResumeInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2ResumeSessionParams,
  )
  SessionCloseInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2CloseSessionParams,
  )
  SessionPromptInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2PromptParams,
  )
  SessionSetConfigOptionInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2SetConfigOptionParams,
  )
  SessionDeleteInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2DeleteSessionParams,
  )
  SessionSetTitleInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2SetSessionTitleParams,
  )
  SessionForkInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2ForkSessionParams,
  )
  ToolCallCancelInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2CancelToolCallParams,
  )
  TerminalCancelInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2CancelTerminalParams,
  )
}

///|
pub extend ExperimentalV2AgentInvocation with Eq::{not_equal, equal}

///|
pub extend ExperimentalV2AgentInvocation with @moonbitlang/core/debug.Debug::{
  to_repr,
}

///|
/// The typed result of one executed invocation.  No wire response is produced
/// here; the owner loop serializes this completion through
/// `experimental_v2_agent_adapter_complete`.
#derive(Eq, Debug)
pub(all) enum ExperimentalV2AgentCompletion {
  AuthLoginCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[ExperimentalV2LoginResult, ExperimentalV2AgentHandlerError],
  )
  AuthLogoutCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[
      ExperimentalV2LogoutResult,
      ExperimentalV2AgentHandlerError,
    ],
  )
  AuthStatusCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[
      ExperimentalV2AuthStatusResult,
      ExperimentalV2AgentHandlerError,
    ],
  )
  SessionNewCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[
      ExperimentalV2NewSessionResult,
      ExperimentalV2AgentHandlerError,
    ],
  )
  SessionListCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[
      ExperimentalV2ListSessionsResult,
      ExperimentalV2AgentHandlerError,
    ],
  )
  SessionResumeCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[
      ExperimentalV2ResumeSessionResult,
      ExperimentalV2AgentHandlerError,
    ],
  )
  SessionCloseCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[
      ExperimentalV2CloseSessionResult,
      ExperimentalV2AgentHandlerError,
    ],
  )
  SessionPromptCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[
      ExperimentalV2PromptResult,
      ExperimentalV2AgentHandlerError,
    ],
  )
  SessionSetConfigOptionCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[
      ExperimentalV2SetConfigOptionResult,
      ExperimentalV2AgentHandlerError,
    ],
  )
  SessionDeleteCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[
      ExperimentalV2DeleteSessionResult,
      ExperimentalV2AgentHandlerError,
    ],
  )
  SessionSetTitleCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[
      ExperimentalV2SetSessionTitleResult,
      ExperimentalV2AgentHandlerError,
    ],
  )
  SessionForkCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[
      ExperimentalV2ForkSessionResult,
      ExperimentalV2AgentHandlerError,
    ],
  )
  ToolCallCancelCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[
      ExperimentalV2CancelToolCallResult,
      ExperimentalV2AgentHandlerError,
    ],
  )
  TerminalCancelCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[
      ExperimentalV2CancelTerminalResult,
      ExperimentalV2AgentHandlerError,
    ],
  )
}

///|
pub extend ExperimentalV2AgentCompletion with Eq::{not_equal, equal}

///|
pub extend ExperimentalV2AgentCompletion with @moonbitlang/core/debug.Debug::{
  to_repr,
}

///|
/// Normalize one executed handler exception without re-prefixing: the endpoint
/// seam has already attached the method name, so typed failures pass through
/// unchanged and only a foreign exception gets the generic application message.
fn experimental_v2_agent_exception(
  error : Error,
) -> ExperimentalV2AgentHandlerError {
  if @async.is_being_cancelled() || error is @async.WaitedTaskAlreadyCancelled {
    Cancelled
  } else {
    match error {
      ExperimentalV2AgentHandlerError::Application(message~) =>
        Application(message~)
      ExperimentalV2AgentHandlerError::InvalidParams(message~) =>
        InvalidParams(message~)
      ExperimentalV2AgentHandlerError::Cancelled => Cancelled
      ExperimentalV2AgentHandlerError::UnavailableOperation(method_name~) =>
        UnavailableOperation(method_name~)
      _ => Application(message="agent handler failed: " + error.to_string())
    }
  }
}

///|
/// Run one handler call and hand its outcome to `complete`, which builds the
/// arm-specific completion.  The completion enum carries the outcome as data
/// for the owner loop, so this is the single place a handler exception becomes
/// a typed v2 handler error.
async fn[T] experimental_v2_agent_capture(
  handler : async () -> T,
  complete : (Result[T, ExperimentalV2AgentHandlerError]) -> ExperimentalV2AgentCompletion,
) -> ExperimentalV2AgentCompletion noraise {
  let outcome : Result[T, ExperimentalV2AgentHandlerError] = try
    handler()
  catch {
    error => Err(experimental_v2_agent_exception(error))
  } noraise {
    value => Ok(value)
  }
  complete(outcome)
}

///|
/// Execute one already-admitted typed operation against the endpoint and its
/// outbound context.  This function owns no protocol state and cannot emit
/// stdout; it returns exactly one typed completion for the owner loop, with
/// service failures normalized to the v2 handler error.
pub async fn experimental_v2_agent_execute(
  invocation : ExperimentalV2AgentInvocation,
  endpoint : ExperimentalV2AgentEndpoint,
  context : ExperimentalV2AgentContext,
) -> ExperimentalV2AgentCompletion noraise {
  match invocation {
    AuthLoginInvocation(id~, params~) =>
      experimental_v2_agent_capture(
        async fn() { endpoint.auth_login(context, params) },
        result => AuthLoginCompleted(id~, result~),
      )
    AuthLogoutInvocation(id~, params~) =>
      experimental_v2_agent_capture(
        async fn() { endpoint.auth_logout(context, params) },
        result => AuthLogoutCompleted(id~, result~),
      )
    AuthStatusInvocation(id~, params~) =>
      experimental_v2_agent_capture(
        async fn() { endpoint.auth_status(context, params) },
        result => AuthStatusCompleted(id~, result~),
      )
    SessionNewInvocation(id~, params~) =>
      experimental_v2_agent_capture(
        async fn() { endpoint.new_session(context, params) },
        result => SessionNewCompleted(id~, result~),
      )
    SessionListInvocation(id~, params~) =>
      experimental_v2_agent_capture(
        async fn() { endpoint.list_sessions(context, params) },
        result => SessionListCompleted(id~, result~),
      )
    SessionResumeInvocation(id~, params~) =>
      experimental_v2_agent_capture(
        async fn() { endpoint.resume_session(context, params) },
        result => SessionResumeCompleted(id~, result~),
      )
    SessionCloseInvocation(id~, params~) =>
      experimental_v2_agent_capture(
        async fn() { endpoint.close_session(context, params) },
        result => SessionCloseCompleted(id~, result~),
      )
    SessionPromptInvocation(id~, params~) =>
      experimental_v2_agent_capture(
        async fn() { endpoint.prompt(context, params) },
        result => SessionPromptCompleted(id~, result~),
      )
    SessionSetConfigOptionInvocation(id~, params~) =>
      experimental_v2_agent_capture(
        async fn() { endpoint.set_config_option(context, params) },
        result => SessionSetConfigOptionCompleted(id~, result~),
      )
    SessionDeleteInvocation(id~, params~) =>
      experimental_v2_agent_capture(
        async fn() { endpoint.delete_session(context, params) },
        result => SessionDeleteCompleted(id~, result~),
      )
    SessionSetTitleInvocation(id~, params~) =>
      experimental_v2_agent_capture(
        async fn() { endpoint.set_session_title(context, params) },
        result => SessionSetTitleCompleted(id~, result~),
      )
    SessionForkInvocation(id~, params~) =>
      experimental_v2_agent_capture(
        async fn() { endpoint.fork_session(context, params) },
        result => SessionForkCompleted(id~, result~),
      )
    ToolCallCancelInvocation(id~, params~) =>
      experimental_v2_agent_capture(
        async fn() { endpoint.cancel_tool_call(context, params) },
        result => ToolCallCancelCompleted(id~, result~),
      )
    TerminalCancelInvocation(id~, params~) =>
      experimental_v2_agent_capture(
        async fn() { endpoint.cancel_terminal(context, params) },
        result => TerminalCancelCompleted(id~, result~),
      )
  }
}

///|
/// The stable wire method name of one typed invocation.  Runtime bridges use
/// it for trace intents only; it never replaces the typed completion.
pub fn experimental_v2_agent_invocation_method_name(
  invocation : ExperimentalV2AgentInvocation,
) -> String {
  match invocation {
    AuthLoginInvocation(id=_, params=_) => "auth/login"
    AuthLogoutInvocation(id=_, params=_) => "auth/logout"
    AuthStatusInvocation(id=_, params=_) => "auth/status"
    SessionNewInvocation(id=_, params=_) => "session/new"
    SessionListInvocation(id=_, params=_) => "session/list"
    SessionResumeInvocation(id=_, params=_) => "session/resume"
    SessionCloseInvocation(id=_, params=_) => "session/close"
    SessionPromptInvocation(id=_, params=_) => "session/prompt"
    SessionSetConfigOptionInvocation(id=_, params=_) =>
      "session/set_config_option"
    SessionDeleteInvocation(id=_, params=_) => "session/delete"
    SessionSetTitleInvocation(id=_, params=_) => "session/set_title"
    SessionForkInvocation(id=_, params=_) => "session/fork"
    ToolCallCancelInvocation(id=_, params=_) => "tool_call/cancel"
    TerminalCancelInvocation(id=_, params=_) => "terminal/cancel"
  }
}

///|
fn experimental_v2_agent_failed_completion(
  invocation : ExperimentalV2AgentInvocation,
  error~ : ExperimentalV2AgentHandlerError,
) -> ExperimentalV2AgentCompletion {
  match invocation {
    AuthLoginInvocation(id~, params=_) =>
      AuthLoginCompleted(id~, result=Err(error))
    AuthLogoutInvocation(id~, params=_) =>
      AuthLogoutCompleted(id~, result=Err(error))
    AuthStatusInvocation(id~, params=_) =>
      AuthStatusCompleted(id~, result=Err(error))
    SessionNewInvocation(id~, params=_) =>
      SessionNewCompleted(id~, result=Err(error))
    SessionListInvocation(id~, params=_) =>
      SessionListCompleted(id~, result=Err(error))
    SessionResumeInvocation(id~, params=_) =>
      SessionResumeCompleted(id~, result=Err(error))
    SessionCloseInvocation(id~, params=_) =>
      SessionCloseCompleted(id~, result=Err(error))
    SessionPromptInvocation(id~, params=_) =>
      SessionPromptCompleted(id~, result=Err(error))
    SessionSetConfigOptionInvocation(id~, params=_) =>
      SessionSetConfigOptionCompleted(id~, result=Err(error))
    SessionDeleteInvocation(id~, params=_) =>
      SessionDeleteCompleted(id~, result=Err(error))
    SessionSetTitleInvocation(id~, params=_) =>
      SessionSetTitleCompleted(id~, result=Err(error))
    SessionForkInvocation(id~, params=_) =>
      SessionForkCompleted(id~, result=Err(error))
    ToolCallCancelInvocation(id~, params=_) =>
      ToolCallCancelCompleted(id~, result=Err(error))
    TerminalCancelInvocation(id~, params=_) =>
      TerminalCancelCompleted(id~, result=Err(error))
  }
}

///|
/// Synthesize the redacted typed failure completion for one invocation.  The
/// owner task boundary uses this when async execution itself fails before a
/// typed completion exists.
pub fn experimental_v2_agent_failure_completion(
  invocation : ExperimentalV2AgentInvocation,
) -> ExperimentalV2AgentCompletion {
  experimental_v2_agent_failed_completion(
    invocation,
    error=Application(message="agent handler failed"),
  )
}

///|
/// Synthesize the typed cancellation completion for one invocation.  The
/// owner loop uses this when it grants an inbound cancellation so the
/// reservation and wire id settle through the normal completion path.
pub fn experimental_v2_agent_cancel_completion(
  invocation : ExperimentalV2AgentInvocation,
) -> ExperimentalV2AgentCompletion {
  experimental_v2_agent_failed_completion(invocation, error=Cancelled)
}
