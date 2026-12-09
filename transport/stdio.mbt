///|
using @runtime {
  type RuntimeCancelOutboundHandler,
  type RuntimeHandlerPort,
  type RuntimeTraceEvent,
  type RuntimePorts,
}

///|
/// Thin native stdio adapter. The caller supplies the handler and redacted
/// trace sink; this adapter never writes diagnostics to stdout.
pub fn stdio_transport(
  handlers : RuntimeHandlerPort,
  cancel_outbound : RuntimeCancelOutboundHandler?,
  trace : (RuntimeTraceEvent) -> Unit,
) -> RuntimePorts {
  {
    reader: {
      read: max_len => {
        let buf = FixedArray::make(max_len, b'\x00')
        let n = @stdio.stdin.read_into(buf.mut_view())
        if n == 0 {
          None
        } else {
          Some(Bytes::from_array(buf[:n]))
        }
      },
    },
    writer: { write: frame => @stdio.Output::write(@stdio.stdout, frame), },
    handlers,
    cancel_outbound,
    trace,
  }
}
