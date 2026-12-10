///|
fn direct_map_error(
  method_name : String,
  error : Error,
) -> @agent.AgentContextError {
  match error {
    @acp_error.HandlerError::Cancelled => AgentContextCancelled(method_name~)
    @acp_error.HandlerError::UnavailableOperation(method_name~) =>
      AgentContextUnavailable(method_name~)
    _ => AgentContextBrokerFailure(method_name~)
  }
}

///|
async fn[T] direct_call(
  method_name : String,
  f : async () -> T,
) -> T raise @agent.AgentContextError {
  f() catch {
    error => raise direct_map_error(method_name, error)
  }
}

///|
/// Pure-ADT in-process bridge from an `AgentContext` directly into a
/// `ClientEndpoint`.  Unlike `agent_context_over_channel` (which encodes and
/// decodes JSON-RPC frames at the wire boundary), this bridge passes internal
/// ADTs directly with zero JSON serialization or deserialization.
pub fn agent_context_direct(
  client : @client.ClientEndpoint,
  client_info~ : () -> @protocol_data.ProtocolNullable[
    @protocol_data.Implementation,
  ] = fn() { Omitted },
) -> @agent.AgentContext {
  let request_broker : @agent.AgentContextRequestBroker = async fn(
    request : ClientRequest,
  ) -> @agent.AgentOutboundReply raise @agent.AgentContextError {
    match request {
      SessionRequestPermission(params) =>
        direct_call("session/request_permission", async fn() {
          @agent.AgentOutboundReply::AgentReplyRequestPermission(
            client.request_permission(params),
          )
        })
      FsReadTextFile(params) =>
        direct_call("fs/read_text_file", async fn() {
          @agent.AgentOutboundReply::AgentReplyFsReadTextFile(
            client.read_text_file(params),
          )
        })
      FsWriteTextFile(params) =>
        direct_call("fs/write_text_file", async fn() {
          @agent.AgentOutboundReply::AgentReplyFsWriteTextFile(
            client.write_text_file(params),
          )
        })
      TerminalCreate(params) =>
        direct_call("terminal/create", async fn() {
          @agent.AgentOutboundReply::AgentReplyTerminalCreate(
            client.terminal_create(params),
          )
        })
      TerminalOutput(params) =>
        direct_call("terminal/output", async fn() {
          @agent.AgentOutboundReply::AgentReplyTerminalOutput(
            client.terminal_output(params),
          )
        })
      TerminalWaitForExit(params) =>
        direct_call("terminal/wait_for_exit", async fn() {
          @agent.AgentOutboundReply::AgentReplyTerminalWaitForExit(
            client.terminal_wait_for_exit(params),
          )
        })
      TerminalKill(params) =>
        direct_call("terminal/kill", async fn() {
          @agent.AgentOutboundReply::AgentReplyTerminalKill(
            client.terminal_kill(params),
          )
        })
      TerminalRelease(params) =>
        direct_call("terminal/release", async fn() {
          @agent.AgentOutboundReply::AgentReplyTerminalRelease(
            client.terminal_release(params),
          )
        })
      ElicitationCreate(Form(params)) =>
        direct_call("elicitation/create", async fn() {
          @agent.AgentOutboundReply::AgentReplyElicitationCreate(
            client.elicitation_form(params),
          )
        })
      ElicitationCreate(Url(params)) =>
        direct_call("elicitation/create", async fn() {
          @agent.AgentOutboundReply::AgentReplyElicitationCreate(
            client.elicitation_url(params),
          )
        })
    }
  }
  let notification_broker : @agent.AgentContextNotificationBroker = async fn(
    notification : ClientNotification,
  ) -> Unit raise @agent.AgentContextError {
    match notification {
      SessionUpdate(params) =>
        direct_call("session/update", async fn() {
          client.session_update(params)
        })
      ElicitationComplete(params) =>
        direct_call("elicitation/complete", async fn() {
          client.elicitation_complete(params)
        })
      AuthStatusUpdate(params) =>
        direct_call("auth/status_update", async fn() {
          client.auth_status_update(params)
        })
      CancelRequest(_) => ()
    }
  }
  @agent.agent_context(request_broker~, notification_broker~, client_info~)
}
