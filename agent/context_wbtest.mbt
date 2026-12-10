///|
/// White-box tests for the typed port classifier: a foreign exception thrown by
/// a broker implementation must become a redacted broker failure, while the
/// facade's own typed errors pass through untouched.
async test "context port classifier redacts foreign throws and passes typed errors" {
  let foreign = agent_context_exception_of(
    method_name="session/request_permission",
    HandlerError::Application(message="secret payload"),
  )
  assert_eq(
    foreign,
    Some(AgentContextBrokerFailure(method_name="session/request_permission")),
  )
  let typed = agent_context_exception_of(
    method_name="fs/read_text_file",
    AgentContextUnavailable(method_name="fs/read_text_file"),
  )
  assert_eq(typed, None)
}
