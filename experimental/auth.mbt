///|
/// Known payload of an `AuthMethod` with the `type: "agent"` discriminator:
/// the Agent handles authentication itself through `auth/login`.
#derive(Eq, Debug)
pub(all) struct ExperimentalV2AuthMethodAgent {
  method_id : String
  name : String
  description : String?
  meta : Json?
}

///|
pub extend ExperimentalV2AuthMethodAgent with Eq::{not_equal, equal}

///|
pub extend ExperimentalV2AuthMethodAgent with @moonbitlang/core/debug.Debug::{
  to_repr,
}

///|
/// One advertised authentication method.  The schema has an open fallback:
/// `_`-prefixed and unknown types stay as `Extension`/`Future` raw payloads.
pub type ExperimentalV2AuthMethod = ExperimentalV2Open[
  ExperimentalV2AuthMethodAgent,
]

///|
pub fn experimental_v2_decode_auth_method(
  value : Json,
  path~ : String = "authMethod",
) -> ExperimentalV2AuthMethod raise ExperimentalV2DecodeError {
  experimental_v2_decode_open(
    value,
    tag_key="type",
    ["agent"],
    (_, payload) => {
      let fields = experimental_v2_require_object(payload, path~)
      experimental_v2_reject_unknown(
        fields,
        ["type", "methodId", "name", "description", "_meta"],
        prefix=path,
      )
      let method_id = experimental_v2_validate_id(
        experimental_v2_decode_string(
          experimental_v2_required(fields, "methodId", path=path + ".methodId"),
          path=path + ".methodId",
        ),
        field_path=path + ".methodId",
      )
      let name = experimental_v2_decode_string(
        experimental_v2_required(fields, "name", path=path + ".name"),
        path=path + ".name",
      )
      let description = experimental_v2_decode_optional(
        fields,
        "description",
        path=path + ".description",
        (value, path) => experimental_v2_decode_string(value, path~),
      )
      let meta = experimental_v2_nested_meta(fields, path=path + "._meta")
      { method_id, name, description, meta, }
    },
    path~,
  )
}

///|
pub fn experimental_v2_encode_auth_method(
  value : ExperimentalV2AuthMethod,
) -> Json raise ExperimentalV2DecodeError {
  experimental_v2_encode_open(value, tag_key="type", known => {
    let fields : Map[String, Json] = Map([])
    fields["type"] = Json::string("agent")
    fields["methodId"] = Json::string(known.method_id)
    fields["name"] = Json::string(known.name)
    experimental_v2_put_optional(fields, "description", known.description, value => {
      Json::string(value)
    })
    experimental_v2_put_meta(fields, known.meta)
    Json::object(fields)
  })
}

///|
fn experimental_v2_decode_auth_methods(
  value : Json,
  path~ : String,
) -> Array[ExperimentalV2AuthMethod] raise ExperimentalV2DecodeError {
  experimental_v2_decode_array(value, path~, (item, item_path) => {
    experimental_v2_decode_auth_method(item, path=item_path)
  })
}

///|
fn experimental_v2_encode_auth_methods(
  values : Array[ExperimentalV2AuthMethod],
) -> Json raise ExperimentalV2DecodeError {
  experimental_v2_encode_array(values, experimental_v2_encode_auth_method)
}

///|
/// Parameters of `auth/login`.
#derive(Eq, Debug)
pub(all) struct ExperimentalV2LoginParams {
  method_id : String
  meta : Json?
}

///|
pub extend ExperimentalV2LoginParams with Eq::{not_equal, equal}

///|
pub extend ExperimentalV2LoginParams with @moonbitlang/core/debug.Debug::{
  to_repr,
}

///|
pub fn experimental_v2_decode_login_params(
  value : Json,
  path~ : String = "auth/login",
) -> ExperimentalV2LoginParams raise ExperimentalV2DecodeError {
  let fields = experimental_v2_require_object(value, path~)
  experimental_v2_reject_unknown(fields, ["_meta", "methodId"], prefix=path)
  let method_id = experimental_v2_validate_id(
    experimental_v2_decode_string(
      experimental_v2_required(fields, "methodId", path=path + ".methodId"),
      path=path + ".methodId",
    ),
    field_path=path + ".methodId",
  )
  let meta = experimental_v2_nested_meta(fields, path=path + "._meta")
  { method_id, meta, }
}

///|
pub fn experimental_v2_encode_login_params(
  value : ExperimentalV2LoginParams,
) -> Json raise ExperimentalV2DecodeError {
  let fields : Map[String, Json] = Map([])
  fields["methodId"] = Json::string(value.method_id)
  experimental_v2_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
/// Result of `auth/login`; it carries only protocol metadata.
#derive(Eq, Debug)
pub(all) struct ExperimentalV2LoginResult {
  meta : Json?
}

///|
pub extend ExperimentalV2LoginResult with Eq::{not_equal, equal}

///|
pub extend ExperimentalV2LoginResult with @moonbitlang/core/debug.Debug::{
  to_repr,
}

///|
pub fn experimental_v2_decode_login_result(
  value : Json,
  path~ : String = "auth/login",
) -> ExperimentalV2LoginResult raise ExperimentalV2DecodeError {
  let fields = experimental_v2_require_object(value, path~)
  experimental_v2_reject_unknown(fields, ["_meta"], prefix=path)
  { meta: experimental_v2_nested_meta(fields, path=path + "._meta"), }
}

///|
pub fn experimental_v2_encode_login_result(
  value : ExperimentalV2LoginResult,
) -> Json raise ExperimentalV2DecodeError {
  let fields : Map[String, Json] = Map([])
  experimental_v2_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
/// Parameters of `auth/logout`; it carries only protocol metadata.
#derive(Eq, Debug)
pub(all) struct ExperimentalV2LogoutParams {
  meta : Json?
}

///|
pub extend ExperimentalV2LogoutParams with Eq::{not_equal, equal}

///|
pub extend ExperimentalV2LogoutParams with @moonbitlang/core/debug.Debug::{
  to_repr,
}

///|
pub fn experimental_v2_decode_logout_params(
  value : Json,
  path~ : String = "auth/logout",
) -> ExperimentalV2LogoutParams raise ExperimentalV2DecodeError {
  let fields = experimental_v2_require_object(value, path~)
  experimental_v2_reject_unknown(fields, ["_meta"], prefix=path)
  { meta: experimental_v2_nested_meta(fields, path=path + "._meta"), }
}

///|
pub fn experimental_v2_encode_logout_params(
  value : ExperimentalV2LogoutParams,
) -> Json raise ExperimentalV2DecodeError {
  let fields : Map[String, Json] = Map([])
  experimental_v2_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
/// Result of `auth/logout`; it carries only protocol metadata.
#derive(Eq, Debug)
pub(all) struct ExperimentalV2LogoutResult {
  meta : Json?
}

///|
pub extend ExperimentalV2LogoutResult with Eq::{not_equal, equal}

///|
pub extend ExperimentalV2LogoutResult with @moonbitlang/core/debug.Debug::{
  to_repr,
}

///|
pub fn experimental_v2_decode_logout_result(
  value : Json,
  path~ : String = "auth/logout",
) -> ExperimentalV2LogoutResult raise ExperimentalV2DecodeError {
  let fields = experimental_v2_require_object(value, path~)
  experimental_v2_reject_unknown(fields, ["_meta"], prefix=path)
  { meta: experimental_v2_nested_meta(fields, path=path + "._meta"), }
}

///|
pub fn experimental_v2_encode_logout_result(
  value : ExperimentalV2LogoutResult,
) -> Json raise ExperimentalV2DecodeError {
  let fields : Map[String, Json] = Map([])
  experimental_v2_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
/// The Agent's authentication state, with open fallback for extensions and
/// future ACP variants.
#derive(Eq, Debug)
pub(all) enum ExperimentalV2AuthState {
  AuthStateAuthenticated
  AuthStateUnauthenticated
  AuthStateNotRequired
  AuthStateUnknown
  AuthStateExtension(tag~ : String)
  AuthStateFuture(raw~ : String)
}

///|
pub extend ExperimentalV2AuthState with Eq::{not_equal, equal}

///|
pub extend ExperimentalV2AuthState with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub fn experimental_v2_decode_auth_state(
  value : Json,
  path~ : String = "state",
) -> ExperimentalV2AuthState raise ExperimentalV2DecodeError {
  let tag = experimental_v2_decode_string(value, path~)
  match tag {
    "authenticated" => AuthStateAuthenticated
    "unauthenticated" => AuthStateUnauthenticated
    "not_required" => AuthStateNotRequired
    "unknown" => AuthStateUnknown
    _ =>
      if tag.has_prefix("_") {
        AuthStateExtension(tag~)
      } else {
        AuthStateFuture(raw=tag)
      }
  }
}

///|
pub fn experimental_v2_encode_auth_state(
  value : ExperimentalV2AuthState,
) -> Json {
  match value {
    AuthStateAuthenticated => Json::string("authenticated")
    AuthStateUnauthenticated => Json::string("unauthenticated")
    AuthStateNotRequired => Json::string("not_required")
    AuthStateUnknown => Json::string("unknown")
    AuthStateExtension(tag~) => Json::string(tag)
    AuthStateFuture(raw~) => Json::string(raw)
  }
}

///|
/// Display-only description of an account or credential configured on the Agent.
#derive(Eq, Debug)
pub(all) struct ExperimentalV2AuthAccount {
  label : String
  description : String?
  active : Bool?
  name : String?
  email : String?
  organization : String?
  meta : Json?
}

///|
pub extend ExperimentalV2AuthAccount with Eq::{not_equal, equal}

///|
pub extend ExperimentalV2AuthAccount with @moonbitlang/core/debug.Debug::{
  to_repr,
}

///|
pub fn experimental_v2_decode_auth_account(
  value : Json,
  path~ : String = "account",
) -> ExperimentalV2AuthAccount raise ExperimentalV2DecodeError {
  let fields = experimental_v2_require_object(value, path~)
  experimental_v2_reject_unknown(
    fields,
    ["label", "description", "active", "name", "email", "organization", "_meta"],
    prefix=path,
  )
  let label = experimental_v2_decode_string(
    experimental_v2_required(fields, "label", path=path + ".label"),
    path=path + ".label",
  )
  let description = experimental_v2_decode_optional(
    fields,
    "description",
    path=path + ".description",
    (value, path) => experimental_v2_decode_string(value, path~),
  )
  let active = experimental_v2_decode_optional(
    fields,
    "active",
    path=path + ".active",
    (value, path) => experimental_v2_decode_boolean(value, path~),
  )
  let name = experimental_v2_decode_optional(
    fields,
    "name",
    path=path + ".name",
    (value, path) => experimental_v2_decode_string(value, path~),
  )
  let email = experimental_v2_decode_optional(
    fields,
    "email",
    path=path + ".email",
    (value, path) => experimental_v2_decode_string(value, path~),
  )
  let organization = experimental_v2_decode_optional(
    fields,
    "organization",
    path=path + ".organization",
    (value, path) => experimental_v2_decode_string(value, path~),
  )
  let meta = experimental_v2_nested_meta(fields, path=path + "._meta")
  { label, description, active, name, email, organization, meta, }
}

///|
pub fn experimental_v2_encode_auth_account(
  value : ExperimentalV2AuthAccount,
) -> Json raise ExperimentalV2DecodeError {
  let fields : Map[String, Json] = Map([])
  fields["label"] = Json::string(value.label)
  experimental_v2_put_optional(fields, "description", value.description, v => {
    Json::string(v)
  })
  experimental_v2_put_optional(fields, "active", value.active, v => {
    Json::boolean(v)
  })
  experimental_v2_put_optional(fields, "name", value.name, v => Json::string(v))
  experimental_v2_put_optional(fields, "email", value.email, v => {
    Json::string(v)
  })
  experimental_v2_put_optional(fields, "organization", value.organization, v => {
    Json::string(v)
  })
  experimental_v2_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
/// Parameters of `auth/status`; it carries only protocol metadata.
#derive(Eq, Debug)
pub(all) struct ExperimentalV2AuthStatusParams {
  meta : Json?
}

///|
pub extend ExperimentalV2AuthStatusParams with Eq::{not_equal, equal}

///|
pub extend ExperimentalV2AuthStatusParams with @moonbitlang/core/debug.Debug::{
  to_repr,
}

///|
pub fn experimental_v2_decode_auth_status_params(
  value : Json,
  path~ : String = "auth/status",
) -> ExperimentalV2AuthStatusParams raise ExperimentalV2DecodeError {
  let fields = experimental_v2_require_object(value, path~)
  experimental_v2_reject_unknown(fields, ["_meta"], prefix=path)
  { meta: experimental_v2_nested_meta(fields, path=path + "._meta"), }
}

///|
pub fn experimental_v2_encode_auth_status_params(
  value : ExperimentalV2AuthStatusParams,
) -> Json raise ExperimentalV2DecodeError {
  let fields : Map[String, Json] = Map([])
  experimental_v2_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
/// Response of `auth/status`.
#derive(Eq, Debug)
pub(all) struct ExperimentalV2AuthStatusResult {
  state : ExperimentalV2AuthState
  accounts : Array[ExperimentalV2AuthAccount]?
  meta : Json?
}

///|
pub extend ExperimentalV2AuthStatusResult with Eq::{not_equal, equal}

///|
pub extend ExperimentalV2AuthStatusResult with @moonbitlang/core/debug.Debug::{
  to_repr,
}

///|
pub fn experimental_v2_decode_auth_status_result(
  value : Json,
  path~ : String = "auth/status",
) -> ExperimentalV2AuthStatusResult raise ExperimentalV2DecodeError {
  let fields = experimental_v2_require_object(value, path~)
  experimental_v2_reject_unknown(
    fields,
    ["state", "accounts", "_meta"],
    prefix=path,
  )
  let state = experimental_v2_decode_auth_state(
    experimental_v2_required(fields, "state", path=path + ".state"),
    path=path + ".state",
  )
  let accounts = experimental_v2_decode_optional(
    fields,
    "accounts",
    path=path + ".accounts",
    (value, path) => {
      experimental_v2_decode_array(value, path~, (item, item_path) => {
        experimental_v2_decode_auth_account(item, path=item_path)
      })
    },
  )
  let meta = experimental_v2_nested_meta(fields, path=path + "._meta")
  { state, accounts, meta, }
}

///|
pub fn experimental_v2_encode_auth_status_result(
  value : ExperimentalV2AuthStatusResult,
) -> Json raise ExperimentalV2DecodeError {
  let fields : Map[String, Json] = Map([])
  fields["state"] = experimental_v2_encode_auth_state(value.state)
  experimental_v2_put_optional(fields, "accounts", value.accounts, items => {
    experimental_v2_encode_array(items, experimental_v2_encode_auth_account)
  })
  experimental_v2_put_meta(fields, value.meta)
  Json::object(fields)
}

///|
/// Parameters of the `auth/status_update` Agent->Client notification.
#derive(Eq, Debug)
pub(all) struct ExperimentalV2AuthStatusUpdateNotification {
  state : ExperimentalV2AuthState
  accounts : Array[ExperimentalV2AuthAccount]?
  meta : Json?
}

///|
pub extend ExperimentalV2AuthStatusUpdateNotification with Eq::{
  not_equal,
  equal,
}

///|
pub extend ExperimentalV2AuthStatusUpdateNotification with @moonbitlang/core/debug.Debug::{
  to_repr,
}

///|
pub fn experimental_v2_decode_auth_status_update_notification(
  value : Json,
  path~ : String = "auth/status_update",
) -> ExperimentalV2AuthStatusUpdateNotification raise ExperimentalV2DecodeError {
  let fields = experimental_v2_require_object(value, path~)
  experimental_v2_reject_unknown(
    fields,
    ["state", "accounts", "_meta"],
    prefix=path,
  )
  let state = experimental_v2_decode_auth_state(
    experimental_v2_required(fields, "state", path=path + ".state"),
    path=path + ".state",
  )
  let accounts = experimental_v2_decode_optional(
    fields,
    "accounts",
    path=path + ".accounts",
    (value, path) => {
      experimental_v2_decode_array(value, path~, (item, item_path) => {
        experimental_v2_decode_auth_account(item, path=item_path)
      })
    },
  )
  let meta = experimental_v2_nested_meta(fields, path=path + "._meta")
  { state, accounts, meta, }
}

///|
pub fn experimental_v2_encode_auth_status_update_notification(
  value : ExperimentalV2AuthStatusUpdateNotification,
) -> Json raise ExperimentalV2DecodeError {
  let fields : Map[String, Json] = Map([])
  fields["state"] = experimental_v2_encode_auth_state(value.state)
  experimental_v2_put_optional(fields, "accounts", value.accounts, items => {
    experimental_v2_encode_array(items, experimental_v2_encode_auth_account)
  })
  experimental_v2_put_meta(fields, value.meta)
  Json::object(fields)
}
