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
  // Fast path: check if any char needs escaping (< 0x20, '"', '\\')
  let len = s.length()
  let mut needs_escape = false
  let mut i = 0
  while i < len {
    let c = s.code_unit_at(i).to_int()
    if c < 0x20 || c == 0x22 || c == 0x5C {
      needs_escape = true
      break
    }
    i = i + 1
  }
  if !needs_escape {
    buf.write_char('"')
    buf.write_string(s)
    buf.write_char('"')
  } else {
    buf.write_string(Json::string(s).stringify())
  }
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
priv enum JsonRpcInt64NumberError {
  Malformed
  NonFinite
  Fractional
  OutOfRange
  PrecisionUnavailable
}

///|
fn jsonrpc_int64_number(
  value : Double,
  repr : String?,
) -> Result[Int64, JsonRpcInt64NumberError] {
  match repr {
    Some(text) => jsonrpc_parse_int64_repr(text)
    None =>
      if value.is_nan() || value.is_inf() {
        Err(NonFinite)
      } else if value != value.floor() {
        Err(Fractional)
      } else if value.abs() > 9007199254740991.0 {
        Err(PrecisionUnavailable)
      } else {
        Ok(value.to_int64())
      }
  }
}

///|
fn jsonrpc_parse_int64_repr(
  text : String,
) -> Result[Int64, JsonRpcInt64NumberError] {
  let len = text.length()
  if len == 0 {
    return Err(Malformed)
  }
  let mut i = 0
  let negative = text.code_unit_at(0) == 0x2D // '-'
  if negative {
    i = 1
    if i == len {
      return Err(Malformed)
    }
  }
  let int_start = i
  let c0 = text.code_unit_at(i).to_int()
  if c0 == 0x30 {
    i = i + 1
    if i < len {
      let c1 = text.code_unit_at(i).to_int()
      if c1 >= 0x30 && c1 <= 0x39 {
        return Err(Malformed)
      }
    }
  } else if c0 >= 0x31 && c0 <= 0x39 {
    i = i + 1
    while i < len {
      let c = text.code_unit_at(i).to_int()
      if c >= 0x30 && c <= 0x39 {
        i = i + 1
      } else {
        break
      }
    }
  } else {
    return Err(Malformed)
  }
  let int_end = i
  let mut frac_start = i
  let mut frac_end = i
  if i < len && text.code_unit_at(i) == 0x2E { // '.'
    i = i + 1
    frac_start = i
    while i < len {
      let c = text.code_unit_at(i).to_int()
      if c >= 0x30 && c <= 0x39 {
        i = i + 1
      } else {
        break
      }
    }
    frac_end = i
    if frac_end == frac_start {
      return Err(Malformed)
    }
  }
  let mut exp : Int32 = 0
  let mut exp_neg = false
  let mut exp_huge = false
  if i < len && (text.code_unit_at(i) == 0x65 || text.code_unit_at(i) == 0x45) {
    i = i + 1
    if i < len && (text.code_unit_at(i) == 0x2B || text.code_unit_at(i) == 0x2D) {
      exp_neg = text.code_unit_at(i) == 0x2D
      i = i + 1
    }
    let exp_start = i
    while i < len {
      let c = text.code_unit_at(i).to_int()
      if c >= 0x30 && c <= 0x39 {
        if !exp_huge {
          let d = c - 0x30
          if exp > 10000 || exp * 10 > 100000 - d {
            exp_huge = true
          } else {
            exp = exp * 10 + d
          }
        }
        i = i + 1
      } else {
        break
      }
    }
    if i == exp_start {
      return Err(Malformed)
    }
  }
  if i != len {
    return Err(Malformed)
  }
  // Collect significant digits from int + frac parts, tracking leading/trailing zeros
  let sig : Array[Int32] = []
  let mut first_nz = -1
  let mut last_nz = -1
  let int_len = int_end - int_start
  let frac_len = frac_end - frac_start
  for k = 0; k < int_len; k = k + 1 {
    let d = text.code_unit_at(int_start + k).to_int() - 0x30
    if d != 0 && first_nz < 0 {
      first_nz = k
    }
    if d != 0 {
      last_nz = k
    }
    sig.push(d)
  }
  for k = 0; k < frac_len; k = k + 1 {
    let d = text.code_unit_at(frac_start + k).to_int() - 0x30
    let pos = int_len + k
    if d != 0 && first_nz < 0 {
      first_nz = pos
    }
    if d != 0 {
      last_nz = pos
    }
    sig.push(d)
  }
  if first_nz < 0 {
    return Ok(0L)
  }
  let signed_exp = if exp_neg { -exp } else { exp }
  if exp_huge {
    return if exp_neg { Err(Fractional) } else { Err(OutOfRange) }
  }
  let sig_len = last_nz - first_nz + 1
  // Decimal point is after index `int_len - 1`, shifted by `signed_exp`.
  // Last non-zero digit is at `last_nz`; trailing zeros after it = (int_len + signed_exp) - (last_nz + 1).
  let trailing = int_len + signed_exp - (last_nz + 1)
  if trailing < 0 {
    return Err(Fractional)
  }
  if sig_len + trailing > 19 {
    return Err(OutOfRange)
  }
  let min_v : Int64 = -9223372036854775808L
  let max_v : Int64 = 9223372036854775807L
  let mut acc : Int64 = 0L
  let total_digits = sig_len + trailing
  for k = 0; k < total_digits; k = k + 1 {
    let d64 = (if k < sig_len { sig[first_nz + k] } else { 0 }).to_int64()
    if negative {
      if acc < min_v / 10L || (acc == min_v / 10L && d64 > 8L) {
        return Err(OutOfRange)
      }
      acc = acc * 10L - d64
    } else {
      if acc > max_v / 10L || (acc == max_v / 10L && d64 > 7L) {
        return Err(OutOfRange)
      }
      acc = acc * 10L + d64
    }
  }
  Ok(acc)
}

///|
fn jsonrpc_int64_error_reason(error : JsonRpcInt64NumberError) -> String {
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
  match jsonrpc_int64_number(value, repr) {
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
  match jsonrpc_int64_number(value, repr) {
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
