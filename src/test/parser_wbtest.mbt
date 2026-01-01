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

fn parse_frame(bytes : Array[Byte]) -> Result[@ast.Frame, @parser.ParseError] {
  let lexer_tokens = @lexer.tokenize(bytes)
  
  // 转换所有 tokens
  let parser_tokens : Array[(@parser.Token, Int, Int)] = {
    let mut result : Array[(@parser.Token, Int, Int)] = []
    for i = 0; i < lexer_tokens.length(); i = i + 1 {
      let (lex_token, start, end) = lexer_tokens[i]
      result.push((convert_token(lex_token), start, end))
    }
    result
  }
  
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
  
  try {
    Ok(@parser.websocket_frame(read_token, 0))
  } catch {
    err => Err(err)
  }
}

test "parse simple text frame" {
  // FIN=1, Opcode=Text, MASK=0, Payload="Hello"
  let bytes : Array[Byte] = [
    Byte::from_int(0x81),  // FIN=1, Opcode=Text
    Byte::from_int(0x05),  // MASK=0, Payload Length=5
    Byte::from_int(0x48),  // 'H'
    Byte::from_int(0x65),  // 'e'
    Byte::from_int(0x6C),  // 'l'
    Byte::from_int(0x6C),  // 'l'
    Byte::from_int(0x6F)   // 'o'
  ]
  
  let result = parse_frame(bytes)
  assert_true(result is Ok(_))
  match result {
    Ok(frame) => {
      assert_true(frame.fin)
      assert_true(frame.opcode is @ast.Text)
      assert_false(frame.masked)
      assert_eq(frame.payload_length, 5)
    }
    _ => panic()
  }
  let expected = 
    #|Ok(Frame{fin: true, opcode: Text, masked: false, payload_length: 5, payload: [5 bytes]})
  inspect(result, content=expected)
}

test "parse masked text frame" {
  // FIN=1, Opcode=Text, MASK=1, Payload="Hello" (masked)
  let bytes : Array[Byte] = [
    Byte::from_int(0x81),  // FIN=1, Opcode=Text
    Byte::from_int(0x85),  // MASK=1, Payload Length=5
    Byte::from_int(0x12),  // Masking Key[0]
    Byte::from_int(0x34),  // Masking Key[1]
    Byte::from_int(0x56),  // Masking Key[2]
    Byte::from_int(0x78),  // Masking Key[3]
    Byte::from_int(0x5A),  // Payload[0] = 'H' ^ 0x12
    Byte::from_int(0x51),  // Payload[1] = 'e' ^ 0x34
    Byte::from_int(0x3A),  // Payload[2] = 'l' ^ 0x56
    Byte::from_int(0x14),  // Payload[3] = 'l' ^ 0x78
    Byte::from_int(0x7D)   // Payload[4] = 'o' ^ 0x12
  ]
  
  let result = parse_frame(bytes)
  assert_true(result is Ok(_))
  match result {
    Ok(frame) => {
      assert_true(frame.fin)
      assert_true(frame.opcode is @ast.Text)
      assert_true(frame.masked)
      assert_eq(frame.payload_length, 5)
      // 验证解码后的payload是"Hello"
      let mut text = ""
      for b in frame.payload {
        text = text + String::make(1, b.to_int().unsafe_to_char())
      }
      assert_eq(text, "Hello")
    }
    _ => panic()
  }
  let expected = 
    #|Ok(Frame{fin: true, opcode: Text, masked: true, payload_length: 5, payload: [5 bytes]})
  inspect(result, content=expected)
}

test "parse binary frame" {
  // FIN=1, Opcode=Binary, MASK=0, Payload=[0x01, 0x02, 0x03]
  let bytes : Array[Byte] = [
    Byte::from_int(0x82),  // FIN=1, Opcode=Binary
    Byte::from_int(0x03),  // MASK=0, Payload Length=3
    Byte::from_int(0x01),
    Byte::from_int(0x02),
    Byte::from_int(0x03)
  ]
  
  let result = parse_frame(bytes)
  assert_true(result is Ok(_))
  match result {
    Ok(frame) => {
      assert_true(frame.fin)
      assert_true(frame.opcode is @ast.Binary)
      assert_false(frame.masked)
      assert_eq(frame.payload_length, 3)
    }
    _ => panic()
  }
  let expected = 
    #|Ok(Frame{fin: true, opcode: Binary, masked: false, payload_length: 3, payload: [3 bytes]})
  inspect(result, content=expected)
}

test "parse close frame" {
  // FIN=1, Opcode=Close, MASK=0, Payload=[]
  let bytes : Array[Byte] = [
    Byte::from_int(0x88),  // FIN=1, Opcode=Close
    Byte::from_int(0x00)   // MASK=0, Payload Length=0
  ]
  
  let result = parse_frame(bytes)
  assert_true(result is Ok(_))
  match result {
    Ok(frame) => {
      assert_true(frame.fin)
      assert_true(frame.opcode is @ast.Close)
      assert_eq(frame.payload_length, 0)
    }
    _ => panic()
  }
  let expected = 
    #|Ok(Frame{fin: true, opcode: Close, masked: false, payload_length: 0, payload: [0 bytes]})
  inspect(result, content=expected)
}

test "parse ping frame" {
  // FIN=1, Opcode=Ping, MASK=0, Payload="ping"
  let bytes : Array[Byte] = [
    Byte::from_int(0x89),  // FIN=1, Opcode=Ping
    Byte::from_int(0x04),  // MASK=0, Payload Length=4
    Byte::from_int(0x70),  // 'p'
    Byte::from_int(0x69),  // 'i'
    Byte::from_int(0x6E),  // 'n'
    Byte::from_int(0x67)   // 'g'
  ]
  
  let result = parse_frame(bytes)
  assert_true(result is Ok(_))
  match result {
    Ok(frame) => {
      assert_true(frame.fin)
      assert_true(frame.opcode is @ast.Ping)
      assert_eq(frame.payload_length, 4)
    }
    _ => panic()
  }
  let expected = 
    #|Ok(Frame{fin: true, opcode: Ping, masked: false, payload_length: 4, payload: [4 bytes]})
  inspect(result, content=expected)
}

test "parse frame with extended length 16" {
  // FIN=1, Opcode=Text, MASK=0, Payload Length=126 (使用16位扩展长度)
  let bytes : Array[Byte] = [
    Byte::from_int(0x81),  // FIN=1, Opcode=Text
    Byte::from_int(0x7E),  // MASK=0, Payload Length=126 (表示使用16位扩展长度)
    Byte::from_int(0x00),  // Extended Length (high byte)
    Byte::from_int(0x80),  // Extended Length (low byte) = 128
    // 128字节的payload（这里只创建前几个字节作为示例）
  ]
  
  // 添加128字节的payload
  let mut full_bytes = bytes
  for i = 0; i < 128; i = i + 1 {
    full_bytes.push(Byte::from_int(i % 256))
  }
  
  let result = parse_frame(full_bytes)
  assert_true(result is Ok(_))
  match result {
    Ok(frame) => {
      assert_eq(frame.payload_length, 128)
      assert_eq(frame.payload.length(), 128)
    }
    _ => panic()
  }
  let expected = 
    #|Ok(Frame{fin: true, opcode: Text, masked: false, payload_length: 128, payload: [128 bytes]})
  inspect(result, content=expected)
}

