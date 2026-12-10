///|
/// White-box tests for the typed port classifier.  The port contract is closed
/// to `ClientConnectionError`, so the classifier exists to keep the documented
/// mapping total: a foreign runtime exception is redacted into a broker
/// failure or a typed cancel, while the facade's own errors pass through.
async test "connection port classifier passes typed errors and redacts foreign ones" {
  let foreign = client_connection_exception(
    method_name="initialize",
    Failure("transport detail must not cross the facade"),
  )
  assert_eq(
    foreign,
    Some(ClientConnectionBrokerFailure(method_name="initialize")),
  )
  let typed = client_connection_exception(
    method_name="session/new",
    ClientConnectionUnavailable(method_name="session/new"),
  )
  assert_eq(typed, None)
}
