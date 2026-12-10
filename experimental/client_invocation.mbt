///|
/// One immutable typed Agent-to-Client operation admitted by the v2 Client
/// adapter.  The invocation carries protocol data only; connection state
/// remains with the owner loop that supplied the admission state.  Envelope
/// correlation reuses `@jsonrpc.RequestId` because the invocation crosses the
/// shared JSON-RPC engine boundary.
#derive(Eq, Debug)
pub(all) enum ExperimentalV2ClientInvocation {
  RequestPermissionInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2RequestPermissionRequest,
  )
  ElicitationCreateInvocation(
    id~ : @jsonrpc.RequestId,
    params~ : ExperimentalV2ElicitationCreateRequest,
  )
  SessionUpdateInvocation(params~ : ExperimentalV2UpdateSessionNotification)
  ElicitationCompleteInvocation(
    params~ : ExperimentalV2CompleteElicitationNotification,
  )
  AuthStatusUpdateInvocation(
    params~ : ExperimentalV2AuthStatusUpdateNotification,
  )
}

///|
pub extend ExperimentalV2ClientInvocation with Eq::{not_equal, equal}

///|
pub extend ExperimentalV2ClientInvocation with @moonbitlang/core/debug.Debug::{
  to_repr,
}

///|
/// The typed result of one executed invocation.  No wire response is produced
/// here; the owner loop serializes this completion through
/// `experimental_v2_client_adapter_complete`.
#derive(Eq, Debug)
pub(all) enum ExperimentalV2ClientCompletion {
  RequestPermissionCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[
      ExperimentalV2RequestPermissionResponse,
      ExperimentalV2ClientHandlerError,
    ],
  )
  ElicitationCreateCompleted(
    id~ : @jsonrpc.RequestId,
    result~ : Result[
      ExperimentalV2ElicitationCreateResponse,
      ExperimentalV2ClientHandlerError,
    ],
  )
  SessionUpdateCompleted(
    result~ : Result[Unit, ExperimentalV2ClientHandlerError],
  )
  ElicitationCompleteCompleted(
    result~ : Result[Unit, ExperimentalV2ClientHandlerError],
  )
  AuthStatusUpdateCompleted(
    result~ : Result[Unit, ExperimentalV2ClientHandlerError],
  )
}

///|
pub extend ExperimentalV2ClientCompletion with Eq::{not_equal, equal}

///|
pub extend ExperimentalV2ClientCompletion with @moonbitlang/core/debug.Debug::{
  to_repr,
}

///|
/// The stable wire method name of one typed invocation.  Runtime bridges use
/// it for trace intents only; it never replaces the typed completion.
pub fn experimental_v2_client_invocation_method_name(
  invocation : ExperimentalV2ClientInvocation,
) -> String {
  match invocation {
    RequestPermissionInvocation(id=_, params=_) => "session/request_permission"
    ElicitationCreateInvocation(id=_, params=_) => "elicitation/create"
    SessionUpdateInvocation(params=_) => "session/update"
    ElicitationCompleteInvocation(params=_) => "elicitation/complete"
    AuthStatusUpdateInvocation(params=_) => "auth/status_update"
  }
}

///|
/// Convert one executed handler's outcome into the typed completion result
/// without re-normalizing: the endpoint seam has already prefixed typed
/// failures with their method name, so they pass through unchanged and only a
/// foreign exception gets the generic application message.
fn experimental_v2_client_exception(
  error : Error,
) -> ExperimentalV2ClientHandlerError {
  if @async.is_being_cancelled() || error is @async.WaitedTaskAlreadyCancelled {
    Cancelled
  } else {
    match error {
      ExperimentalV2ClientHandlerError::Application(message~) =>
        Application(message~)
      ExperimentalV2ClientHandlerError::InvalidParams(message~) =>
        InvalidParams(message~)
      ExperimentalV2ClientHandlerError::Cancelled => Cancelled
      ExperimentalV2ClientHandlerError::UnavailableOperation(method_name~) =>
        UnavailableOperation(method_name~)
      _ => Application(message="client handler failed: " + error.to_string())
    }
  }
}

///|
/// Run one handler call and hand its outcome to `complete`, which builds the
/// arm-specific completion.  The completion enum carries the outcome as data
/// for the owner loop, so this is the single place a handler exception becomes
/// a typed v2 handler error.
async fn[T] experimental_v2_client_capture(
  handler : async () -> T,
  complete : (Result[T, ExperimentalV2ClientHandlerError]) -> ExperimentalV2ClientCompletion,
) -> ExperimentalV2ClientCompletion noraise {
  let outcome : Result[T, ExperimentalV2ClientHandlerError] = try
    handler()
  catch {
    error => Err(experimental_v2_client_exception(error))
  } noraise {
    value => Ok(value)
  }
  complete(outcome)
}

///|
/// Execute one already-admitted typed operation against the endpoint.  This
/// function owns no protocol state and cannot emit stdout; it returns exactly
/// one typed completion for the owner loop, with service failures normalized
/// to the v2 Client handler error.
pub async fn experimental_v2_client_execute(
  invocation : ExperimentalV2ClientInvocation,
  endpoint : ExperimentalV2ClientEndpoint,
) -> ExperimentalV2ClientCompletion noraise {
  match invocation {
    RequestPermissionInvocation(id~, params~) =>
      experimental_v2_client_capture(
        async fn() { endpoint.request_permission(params) },
        result => RequestPermissionCompleted(id~, result~),
      )
    ElicitationCreateInvocation(id~, params~) =>
      experimental_v2_client_capture(
        async fn() { endpoint.elicitation_create(params) },
        result => ElicitationCreateCompleted(id~, result~),
      )
    SessionUpdateInvocation(params~) =>
      experimental_v2_client_capture(
        async fn() { endpoint.session_update(params) },
        result => SessionUpdateCompleted(result~),
      )
    ElicitationCompleteInvocation(params~) =>
      experimental_v2_client_capture(
        async fn() { endpoint.elicitation_complete(params) },
        result => ElicitationCompleteCompleted(result~),
      )
    AuthStatusUpdateInvocation(params~) =>
      experimental_v2_client_capture(
        async fn() { endpoint.auth_status_update(params) },
        result => AuthStatusUpdateCompleted(result~),
      )
  }
}

///|
fn experimental_v2_client_failed_completion(
  invocation : ExperimentalV2ClientInvocation,
  error~ : ExperimentalV2ClientHandlerError,
) -> ExperimentalV2ClientCompletion {
  match invocation {
    RequestPermissionInvocation(id~, params=_) =>
      RequestPermissionCompleted(id~, result=Err(error))
    ElicitationCreateInvocation(id~, params=_) =>
      ElicitationCreateCompleted(id~, result=Err(error))
    SessionUpdateInvocation(params=_) =>
      SessionUpdateCompleted(result=Err(error))
    ElicitationCompleteInvocation(params=_) =>
      ElicitationCompleteCompleted(result=Err(error))
    AuthStatusUpdateInvocation(params=_) =>
      AuthStatusUpdateCompleted(result=Err(error))
  }
}

///|
/// Synthesize the redacted typed failure completion for one invocation.  The
/// owner task boundary uses this when async execution itself fails before a
/// typed completion exists.
pub fn experimental_v2_client_failure_completion(
  invocation : ExperimentalV2ClientInvocation,
) -> ExperimentalV2ClientCompletion {
  experimental_v2_client_failed_completion(
    invocation,
    error=Application(message="client handler failed"),
  )
}

///|
/// Synthesize the typed cancellation completion for one invocation.  The
/// owner loop uses this when it grants an inbound cancellation so the wire id
/// settles through the normal completion path.
pub fn experimental_v2_client_cancel_completion(
  invocation : ExperimentalV2ClientInvocation,
) -> ExperimentalV2ClientCompletion {
  experimental_v2_client_failed_completion(invocation, error=Cancelled)
}
