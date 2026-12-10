///|
/// Decode one complete JSON-RPC message from JSON text.
pub fn jsonrpc_decode(
  source : String,
) -> JsonRpcMessage raise JsonRpcCodecError {
  let value = @json.parse(source) catch {
    error => raise ParseError(message=error.to_string())
  }
  jsonrpc_decode_json(value)
}

///|
/// Decode one JSON-RPC message from an already parsed JSON value.
pub fn jsonrpc_decode_json(
  value : Json,
) -> JsonRpcMessage raise JsonRpcCodecError {
  match value {
    Object(fields) => decode_message_object(fields)
    _ => raise InvalidRequest(reason="JSON-RPC envelope must be an object")
  }
}

///|
fn write_json_str(buf : StringBuilder, s : String) -> Unit {
  @wire.write_json_str(buf, s)
}

///|
fn write_request_id(buf : StringBuilder, id : RequestId) -> Unit {
  match id {
    String(v) => write_json_str(buf, v)
    Number(v) => buf.write_string(v.to_string())
    Null => buf.write_string("null")
  }
}

///|
fn write_rpc_id(buf : StringBuilder, id : JsonRpcId) -> Unit {
  match id {
    String(v) => write_json_str(buf, v)
    Number(v) => buf.write_string(v.to_string())
    Null => buf.write_string("null")
  }
}

///|
/// Encode one JSON-RPC message directly as compact JSON text without
/// allocating an intermediate envelope `Map`.
pub fn jsonrpc_encode(
  message : JsonRpcMessage,
) -> String raise JsonRpcCodecError {
  let buf = StringBuilder(capacity=128)
  buf.write_string("{\"jsonrpc\":\"2.0\"")
  match message {
    Request(req) => {
      validate_params(req.params)
      buf.write_string(",\"id\":")
      write_request_id(buf, req.id)
      buf.write_string(",\"method\":")
      write_json_str(buf, req.method_name)
      match req.params {
        None => ()
        Some(p) => {
          buf.write_string(",\"params\":")
          buf.write_string(p.stringify())
        }
      }
    }
    Notification(notif) => {
      validate_params(notif.params)
      buf.write_string(",\"method\":")
      write_json_str(buf, notif.method_name)
      match notif.params {
        None => ()
        Some(p) => {
          buf.write_string(",\"params\":")
          buf.write_string(p.stringify())
        }
      }
    }
    Response(Success(ok)) => {
      buf.write_string(",\"id\":")
      write_request_id(buf, ok.id)
      buf.write_string(",\"result\":")
      buf.write_string(ok.result.stringify())
    }
    Response(Error(fail)) => {
      validate_error_code(fail.error.code)
      buf.write_string(",\"id\":")
      write_rpc_id(buf, fail.id)
      buf.write_string(",\"error\":{\"code\":")
      buf.write_string(fail.error.code.to_int().to_string())
      buf.write_string(",\"message\":")
      write_json_str(buf, fail.error.message)
      match fail.error.data {
        None => ()
        Some(d) => {
          buf.write_string(",\"data\":")
          buf.write_string(d.stringify())
        }
      }
      buf.write_char('}')
    }
  }
  buf.write_char('}')
  buf.to_string()
}

///|
/// Encode one JSON-RPC message as a JSON value.
pub fn jsonrpc_to_json(
  message : JsonRpcMessage,
) -> Json raise JsonRpcCodecError {
  let fields : Map[String, Json] = Map([], capacity=4)
  fields["jsonrpc"] = Json::string(JSON_RPC_VERSION)
  match message {
    Request(req) => {
      validate_params(req.params)
      fields["id"] = encode_request_id(req.id)
      fields["method"] = Json::string(req.method_name)
      match req.params {
        None => ()
        Some(p) => fields["params"] = p
      }
    }
    Notification(notif) => {
      validate_params(notif.params)
      fields["method"] = Json::string(notif.method_name)
      match notif.params {
        None => ()
        Some(p) => fields["params"] = p
      }
    }
    Response(Success(ok)) => {
      fields["id"] = encode_request_id(ok.id)
      fields["result"] = ok.result
    }
    Response(Error(fail)) => {
      fields["id"] = encode_id(fail.id)
      validate_error_code(fail.error.code)
      let err_fields : Map[String, Json] = Map([], capacity=3)
      let code = fail.error.code.to_int()
      err_fields["code"] = Json::number(code.to_double(), repr=code.to_string())
      err_fields["message"] = Json::string(fail.error.message)
      match fail.error.data {
        None => ()
        Some(d) => err_fields["data"] = d
      }
      fields["error"] = Json::object(err_fields)
    }
  }
  Json::object(fields)
}

///|
fn encode_id(id : JsonRpcId) -> Json {
  match id {
    String(v) => Json::string(v)
    Number(v) => Json::number(v.to_double(), repr=v.to_string())
    Null => Json::null()
  }
}

///|
fn encode_request_id(id : RequestId) -> Json {
  match id {
    String(v) => Json::string(v)
    Number(v) => Json::number(v.to_double(), repr=v.to_string())
    Null => Json::null()
  }
}

///|
fn validate_params(params : Json?) -> Unit raise JsonRpcCodecError {
  match params {
    None | Some(Array(_) | Object(_) | Null) => ()
    Some(_) =>
      raise InvalidParams(reason="params must be an object, array, or null")
  }
}

///|
fn decode_message_object(
  fields : Map[String, Json],
) -> JsonRpcMessage raise JsonRpcCodecError {
  match fields.get("jsonrpc") {
    Some(String(v)) =>
      if v != JSON_RPC_VERSION {
        raise InvalidField(path="jsonrpc", reason="must be exactly \"2.0\"")
      }
    Some(_) => raise InvalidField(path="jsonrpc", reason="must be a string")
    None => raise MissingField(path="jsonrpc")
  }
  let method_val = fields.get("method")
  let result_val = fields.get("result")
  let error_val = fields.get("error")
  let id_val = fields.get("id")
  let params_val = fields.get("params")
  match method_val {
    Some(m) => {
      if result_val is Some(_) || error_val is Some(_) {
        raise InvalidRequest(
          reason="method envelope cannot contain result or error",
        )
      }
      let method_name = match m {
        String(s) => s
        _ => raise InvalidField(path="method", reason="must be a string")
      }
      validate_params(params_val)
      match id_val {
        Some(id_json) =>
          Request({
            id: decode_request_id(id_json),
            method_name,
            params: params_val,
          })
        None => Notification({ method_name, params: params_val, })
      }
    }
    None =>
      match (result_val, error_val) {
        (None, None) =>
          raise InvalidRequest(
            reason="message must contain method or result/error",
          )
        (Some(_), Some(_)) => {
          if params_val is Some(_) {
            raise InvalidRequest(
              reason="response envelope cannot contain params",
            )
          }
          if id_val is None {
            raise MissingField(path="id")
          }
          raise ConflictingFields(path="result,error")
        }
        (Some(result), None) => {
          if params_val is Some(_) {
            raise InvalidRequest(
              reason="response envelope cannot contain params",
            )
          }
          match id_val {
            None => raise MissingField(path="id")
            Some(id_json) =>
              Response(Success({ id: decode_request_id(id_json), result, }))
          }
        }
        (None, Some(err_json)) => {
          if params_val is Some(_) {
            raise InvalidRequest(
              reason="response envelope cannot contain params",
            )
          }
          match id_val {
            None => raise MissingField(path="id")
            Some(id_json) =>
              Response(
                Error({ id: decode_id(id_json), error: decode_error(err_json), }),
              )
          }
        }
      }
  }
}

///|
fn decode_request_id(value : Json) -> RequestId raise JsonRpcCodecError {
  match value {
    String(v) => String(v)
    Number(v, repr~) => Number(decode_request_integer(v, repr))
    Null => Null
    _ => raise InvalidId(reason="request id must be a string, integer, or null")
  }
}

///|
fn decode_id(value : Json) -> JsonRpcId raise JsonRpcCodecError {
  match value {
    String(v) => String(v)
    Number(v, repr~) => Number(decode_request_integer(v, repr))
    Null => Null
    _ =>
      raise InvalidId(reason="response id must be a string, integer, or null")
  }
}

///|
fn jsonrpc_int64_error_reason(error : @wire.WireIntError) -> String {
  match error {
    Malformed => "must be a valid JSON number"
    NonFinite => "must be a finite integer"
    Fractional => "must be an integer"
    OutOfRange => "must fit in signed 64-bit integer"
    PrecisionUnavailable =>
      "must be an exactly represented signed 64-bit integer"
  }
}

///|
fn decode_request_integer(
  value : Double,
  repr : String?,
) -> Int64 raise JsonRpcCodecError {
  match @wire.decode_int64_number(value, repr) {
    Ok(v) => v
    Err(e) => raise InvalidId(reason=jsonrpc_int64_error_reason(e))
  }
}

///|
pub fn jsonrpc_decode_int64(
  value : Double,
  repr : String?,
  path~ : String,
) -> Int64 raise JsonRpcCodecError {
  match @wire.decode_int64_number(value, repr) {
    Ok(v) => v
    Err(e) => raise InvalidInteger(path~, reason=jsonrpc_int64_error_reason(e))
  }
}

///|
fn decode_integer(value : Double) -> Int32 raise JsonRpcCodecError {
  if value.is_nan() || value.is_inf() {
    raise InvalidId(reason="number must be finite")
  }
  if value != value.floor() {
    raise InvalidId(reason="number must be an integer")
  }
  if value < -2147483648.0 || value > 2147483647.0 {
    raise InvalidId(reason="integer is outside the Int32 range")
  }
  value.to_int()
}

///|
fn decode_error(value : Json) -> JsonRpcError raise JsonRpcCodecError {
  match value {
    Object(fields) => {
      let code = match fields.get("code") {
        Some(Number(v, ..)) =>
          decode_integer(v) catch {
            _ =>
              raise InvalidError(reason="error.code must be a finite integer")
          }
        Some(_) => raise InvalidError(reason="error.code must be a number")
        None => raise InvalidError(reason="error.code is required")
      }
      let message = match fields.get("message") {
        Some(String(v)) => v
        Some(_) => raise InvalidError(reason="error.message must be a string")
        None => raise InvalidError(reason="error.message is required")
      }
      {
        code: JsonRpcErrorCode::from_int(code),
        message,
        data: fields.get("data"),
      }
    }
    _ => raise InvalidError(reason="error must be an object")
  }
}
