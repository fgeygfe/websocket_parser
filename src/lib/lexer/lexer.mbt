
// LexError 保留用于未来可能的错误处理
// pub suberror LexError {
//   EndOfInput
//   UnexpectedEndOfFile
//   InvalidByte
// }

pub enum Token {
  EOF
  FIRST_BYTE(Byte)
  SECOND_BYTE(Byte)
  EXTENDED_LENGTH_16(Byte, Byte)
  EXTENDED_LENGTH_64(Byte, Byte, Byte, Byte, Byte, Byte, Byte, Byte)
  MASKING_KEY(Byte, Byte, Byte, Byte)
  PAYLOAD_BYTE(Byte)
} derive(Show)

///|
/// 将 lexer.Token 转换为 parser.Token
/// 注意：这个函数需要在 parser 模块可用后使用
///|
pub fn convert_token(lex_token : Token) -> Token {
  // 这个函数在实际使用时会被替换为转换到 parser.Token
  // 由于 parser 是自动生成的，我们在使用的地方进行转换
  lex_token
}

///|
/// 从字节数组解析WebSocket帧的token流
/// 返回 lexer 自己的 Token 类型
///|
pub fn tokenize(
  input : Array[Byte]
) -> Array[(Token, Int, Int)] {
  let tokens : Array[(Token, Int, Int)] = []
  let mut pos = 0
  
  if pos >= input.length() {
    tokens.push((EOF, pos, pos))
    return tokens
  }
  
  // 第一个字节：FIN + RSV + Opcode
  let first_byte = input[pos]
  tokens.push((FIRST_BYTE(first_byte), pos, pos + 1))
  pos += 1
  
  if pos >= input.length() {
    tokens.push((EOF, pos, pos))
    return tokens
  }
  
  // 第二个字节：MASK + Payload Length
  let second_byte = input[pos]
  tokens.push((SECOND_BYTE(second_byte), pos, pos + 1))
  pos += 1
  
  // 解析负载长度
  let payload_len_7bit = (second_byte.to_int() & 0x7F)
  let mut payload_length = payload_len_7bit
  
  // 如果长度是126，需要读取2字节的扩展长度
  if payload_len_7bit == 126 {
    if pos + 2 > input.length() {
      tokens.push((EOF, pos, pos))
      return tokens
    }
    let b1 = input[pos]
    let b2 = input[pos + 1]
    tokens.push((EXTENDED_LENGTH_16(b1, b2), pos, pos + 2))
    payload_length = (b1.to_int() << 8) | b2.to_int()
    pos += 2
  } else if payload_len_7bit == 127 {
    // 如果长度是127，需要读取8字节的扩展长度
    if pos + 8 > input.length() {
      tokens.push((EOF, pos, pos))
      return tokens
    }
    let b1 = input[pos]
    let b2 = input[pos + 1]
    let b3 = input[pos + 2]
    let b4 = input[pos + 3]
    let b5 = input[pos + 4]
    let b6 = input[pos + 5]
    let b7 = input[pos + 6]
    let b8 = input[pos + 7]
    tokens.push((EXTENDED_LENGTH_64(b1, b2, b3, b4, b5, b6, b7, b8), pos, pos + 8))
    // 只使用低32位（实际WebSocket规范中，高32位必须为0）
    payload_length = (b5.to_int() << 24) | (b6.to_int() << 16) | (b7.to_int() << 8) | b8.to_int()
    pos += 8
  }
  
  // 检查是否有掩码
  let masked = ((second_byte.to_int() & 0x80) != 0)
  
  // 如果有掩码，读取4字节的掩码键
  if masked {
    if pos + 4 > input.length() {
      tokens.push((EOF, pos, pos))
      return tokens
    }
    let k1 = input[pos]
    let k2 = input[pos + 1]
    let k3 = input[pos + 2]
    let k4 = input[pos + 3]
    tokens.push((MASKING_KEY(k1, k2, k3, k4), pos, pos + 4))
    pos += 4
  }
  
  // 读取负载数据
  let payload_end = pos + payload_length
  if payload_end > input.length() {
    // 数据不完整，只读取可用的部分
    while pos < input.length() {
      tokens.push((PAYLOAD_BYTE(input[pos]), pos, pos + 1))
      pos += 1
    }
    tokens.push((EOF, pos, pos))
    return tokens
  }
  
  while pos < payload_end {
    tokens.push((PAYLOAD_BYTE(input[pos]), pos, pos + 1))
    pos += 1
  }
  
  // 添加EOF
  tokens.push((EOF, pos, pos))
  tokens
}

