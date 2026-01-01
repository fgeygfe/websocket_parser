fn main {
  println("=== WebSocket Frame Parser Demo ===")
  println("")
  
  // 创建一个简单的WebSocket文本帧示例
  // FIN=1, Opcode=Text(0x1), MASK=1, Payload Length=5, Masking Key=[0x12, 0x34, 0x56, 0x78], Payload="Hello"
  // 第一个字节: 0x81 (FIN=1, Opcode=0x1)
  // 第二个字节: 0x85 (MASK=1, Payload Length=5)
  // 掩码键: [0x12, 0x34, 0x56, 0x78]
  // 负载: "Hello" = [0x48, 0x65, 0x6C, 0x6C, 0x6F]
  // 掩码后的负载: [0x48^0x12, 0x65^0x34, 0x6C^0x56, 0x6C^0x78, 0x6F^0x12]
  //              = [0x5A, 0x51, 0x3A, 0x14, 0x7D]
  
  let frame_bytes : Array[Byte] = [
    Byte::from_int(0x81),  // FIN=1, Opcode=Text
    Byte::from_int(0x85),  // MASK=1, Payload Length=5
    Byte::from_int(0x12), // Masking Key[0]
    Byte::from_int(0x34),  // Masking Key[1]
    Byte::from_int(0x56),  // Masking Key[2]
    Byte::from_int(0x78),  // Masking Key[3]
    Byte::from_int(0x5A),  // Payload[0] = 'H' ^ 0x12
    Byte::from_int(0x51),  // Payload[1] = 'e' ^ 0x34
    Byte::from_int(0x3A),  // Payload[2] = 'l' ^ 0x56
    Byte::from_int(0x14),  // Payload[3] = 'l' ^ 0x78
    Byte::from_int(0x7D)   // Payload[4] = 'o' ^ 0x12
  ]
  
  println("Input frame bytes: " + frame_bytes.length().to_string() + " bytes")
  println("")
  
  // Tokenize
  let lexer_tokens = @lexer.tokenize(frame_bytes)
  println("Tokens generated: " + lexer_tokens.length().to_string())
  println("")
  
  // 转换 lexer.Token 到 parser.Token
  fn convert_token(lex_token : @lexer.Token) -> @parser.Token {
    match lex_token {
      @lexer.EOF => @parser.EOF
      @lexer.FIRST_BYTE(b) => @parser.FIRST_BYTE(b)
      @lexer.SECOND_BYTE(b) => @parser.SECOND_BYTE(b)
      @lexer.EXTENDED_LENGTH_16(b1, b2) => @parser.EXTENDED_LENGTH_16(b1, b2)
      @lexer.EXTENDED_LENGTH_64(b1, b2, b3, b4, b5, b6, b7, b8) => @parser.EXTENDED_LENGTH_64(b1, b2, b3, b4, b5, b6, b7, b8)
      @lexer.MASKING_KEY(k1, k2, k3, k4) => @parser.MASKING_KEY(k1, k2, k3, k4)
      @lexer.PAYLOAD_BYTE(b) => @parser.PAYLOAD_BYTE(b)
    }
  }
  
  // 转换所有 tokens
  let parser_tokens : Array[(@parser.Token, Int, Int)] = {
    let result : Array[(@parser.Token, Int, Int)] = []
    for i = 0; i < lexer_tokens.length(); i = i + 1 {
      let (lex_token, start, end) = lexer_tokens[i]
      result.push((convert_token(lex_token), start, end))
    }
    result
  }
  
  // Parse
  let mut index = 0
  let tokens_ref = parser_tokens
  fn read_token() -> (@parser.Token, Int, Int) {
    if index < tokens_ref.length() {
      let token = tokens_ref[index]
      index += 1
      token
    } else {
      (@parser.EOF, 0, 0)
    }
  }
  
  try @parser.websocket_frame(read_token, 0) catch {
    err => {
      println("❌ Parse error: " + err.to_string())
      return
    }
  } noraise {
    frame => {
      println("✅ Parsing successful!")
      println("")
      println("Frame details:")
      println("- FIN: " + frame.fin.to_string())
      println("- RSV1: " + frame.rsv1.to_string())
      println("- RSV2: " + frame.rsv2.to_string())
      println("- RSV3: " + frame.rsv3.to_string())
      println("- Opcode: " + frame.opcode.to_string())
      println("- Masked: " + frame.masked.to_string())
      println("- Payload Length: " + frame.payload_length.to_string())
      println("- Payload: " + frame.payload.length().to_string() + " bytes")
      
      // 尝试将payload转换为字符串（如果是文本帧）
      if frame.opcode is @ast.Text {
        let mut text = ""
        for b in frame.payload {
          text = text + String::make(1, b.to_int().unsafe_to_char())
        }
        println("- Payload Text: \"" + text + "\"")
      }
      
      println("")
      println("Run `moon test` to see comprehensive test examples!")
    }
  }
}

