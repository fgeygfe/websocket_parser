///|
/// WebSocket 帧的抽象语法树定义
///|

///|
/// WebSocket 操作码
///|
pub(all) enum Opcode {
  Continuation  // 0x0 - 延续帧
  Text          // 0x1 - 文本帧
  Binary        // 0x2 - 二进制帧
  Close         // 0x8 - 关闭帧
  Ping          // 0x9 - Ping帧
  Pong          // 0xA - Pong帧
} derive(Eq, Compare, Show)

///|
/// WebSocket 帧结构
///|
pub(all) struct Frame {
  fin : Bool           // FIN 位：是否是最后一帧
  rsv1 : Bool          // RSV1 位：保留位1
  rsv2 : Bool          // RSV2 位：保留位2
  rsv3 : Bool          // RSV3 位：保留位3
  opcode : Opcode      // 操作码
  masked : Bool        // MASK 位：是否掩码
  payload_length : Int // 负载长度
  masking_key : Option[Array[Byte]] // 掩码键（4字节，如果masked=true）
  payload : Array[Byte] // 负载数据
} derive(Eq, Compare)

pub impl Show for Frame with output(self, logger) {
  logger.write_string("Frame{")
  logger.write_string("fin: ")
  logger.write_string(self.fin.to_string())
  logger.write_string(", opcode: ")
  self.opcode.output(logger)
  logger.write_string(", masked: ")
  logger.write_string(self.masked.to_string())
  logger.write_string(", payload_length: ")
  logger.write_string(self.payload_length.to_string())
  logger.write_string(", payload: [")
  logger.write_string(self.payload.length().to_string())
  logger.write_string(" bytes]")
  logger.write_string("}")
}

