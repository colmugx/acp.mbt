///|
/// Shared wire-boundary integer & JSON string utilities used exclusively by
/// boundary codecs (`jsonrpc`, `protocol`, `experimental`).
#derive(Eq, Debug)
pub(all) enum WireIntError {
  Malformed
  NonFinite
  Fractional
  OutOfRange
  PrecisionUnavailable
}

///|
/// Write a JSON-escaped string directly into a `StringBuilder`, using a
/// zero-allocation fast path when no character requires escaping.
pub fn write_json_str(buf : StringBuilder, s : String) -> Unit {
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
/// Internal parsed decimal representation: `negative`, significant digits
/// `sig[first_nz..=last_nz]`, and trailing zeros after `last_nz`.
priv struct ParsedDecimal {
  negative : Bool
  sig : Array[Int32]
  first_nz : Int32
  sig_len : Int32
  trailing : Int32
}

///|
/// Parse a JSON number representation directly via `code_unit_at` without
/// allocating a `Array[Char]` or intermediate substrings.
fn parse_decimal_repr(text : String) -> Result[ParsedDecimal, WireIntError] {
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
    return Ok({
      negative: false,
      sig: [],
      first_nz: -1,
      sig_len: 0,
      trailing: 0,
    })
  }
  if exp_huge {
    return if exp_neg { Err(Fractional) } else { Err(OutOfRange) }
  }
  let signed_exp = if exp_neg { -exp } else { exp }
  let sig_len = last_nz - first_nz + 1
  let trailing = int_len + signed_exp - (last_nz + 1)
  if trailing < 0 {
    return Err(Fractional)
  }
  Ok({ negative, sig, first_nz, sig_len, trailing, })
}

///|
/// Parse an exact signed 64-bit integer from a JSON `Number(value, repr~)`.
pub fn decode_int64_number(
  value : Double,
  repr : String?,
) -> Result[Int64, WireIntError] {
  match repr {
    Some(text) =>
      match parse_decimal_repr(text) {
        Err(e) => Err(e)
        Ok(dec) => {
          if dec.first_nz < 0 {
            return Ok(0L)
          }
          let total_digits = dec.sig_len + dec.trailing
          if total_digits > 19 {
            return Err(OutOfRange)
          }
          let min_v : Int64 = -9223372036854775808L
          let max_v : Int64 = 9223372036854775807L
          let mut acc : Int64 = 0L
          for k = 0; k < total_digits; k = k + 1 {
            let d64 = (if k < dec.sig_len {
              dec.sig[dec.first_nz + k]
            } else {
              0
            }).to_int64()
            if dec.negative {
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
      }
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
/// Parse an exact unsigned 64-bit integer from a JSON `Number(value, repr~)`.
pub fn decode_uint64_number(
  value : Double,
  repr : String?,
) -> Result[UInt64, WireIntError] {
  match repr {
    Some(text) =>
      match parse_decimal_repr(text) {
        Err(e) => Err(e)
        Ok(dec) => {
          if dec.first_nz < 0 {
            return Ok(0UL)
          }
          if dec.negative {
            return Err(OutOfRange)
          }
          let total_digits = dec.sig_len + dec.trailing
          if total_digits > 20 {
            return Err(OutOfRange)
          }
          let max_div10 : UInt64 = 1844674407370955161UL
          let mut acc : UInt64 = 0UL
          for k = 0; k < total_digits; k = k + 1 {
            let d64 = (if k < dec.sig_len {
              dec.sig[dec.first_nz + k]
            } else {
              0
            }).to_uint64()
            if acc > max_div10 || (acc == max_div10 && d64 > 5UL) {
              return Err(OutOfRange)
            }
            acc = acc * 10UL + d64
          }
          Ok(acc)
        }
      }
    None =>
      if value.is_nan() || value.is_inf() {
        Err(NonFinite)
      } else if value < 0.0 {
        Err(OutOfRange)
      } else if value != value.floor() {
        Err(Fractional)
      } else if value > 9007199254740991.0 {
        Err(PrecisionUnavailable)
      } else {
        Ok(value.to_uint64())
      }
  }
}
