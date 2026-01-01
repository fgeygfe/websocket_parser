# WebSocket Frame Parser

一个使用 [MoonBit 语言](https://www.moonbitlang.com/) 实现的 WebSocket 帧解析器，包含完整的词法分析器（Lexer）和语法分析器（Parser）。

[![License](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)
[![MoonBit](https://img.shields.io/badge/MoonBit-0.1.0-orange.svg)](https://www.moonbitlang.com/)

## ✨ 特性

- 🚀 **完整的 WebSocket 帧解析** - 支持标准 WebSocket 帧格式
- 🔧 **基于 MoonYacc** - 使用 LR 语法分析器生成器构建
- ⚡ **手动实现词法分析器** - 针对二进制协议优化的字节流解析
- 🌳 **AST 生成** - 将 WebSocket 帧解析为抽象语法树（Abstract Syntax Tree）
- ✅ **全面测试** - 包含多个测试用例，覆盖各种 WebSocket 帧类型
- 📦 **模块化设计** - 清晰的分层架构（Lexer、Parser、AST）
- 🎯 **支持所有帧类型** - 文本帧、二进制帧、关闭帧、Ping/Pong 帧等

## 📋 支持的 WebSocket 特性

- ✅ FIN 位：标识是否是最后一帧
- ✅ RSV 位：保留位（RSV1、RSV2、RSV3）
- ✅ 操作码：Continuation、Text、Binary、Close、Ping、Pong
- ✅ MASK 位：标识是否使用掩码
- ✅ 负载长度：支持 7 位、16 位和 64 位长度
- ✅ 掩码键：4 字节掩码键
- ✅ 负载数据：自动解码掩码后的数据

## 🏗️ 项目结构

```
websocket_parser/
├── src/
│   ├── lib/
│   │   ├── ast/              # 抽象语法树定义
│   │   │   ├── ast.mbt       # AST 数据结构
│   │   │   └── moon.pkg.json
│   │   ├── lexer/            # 词法分析器
│   │   │   ├── lexer.mbt     # 词法分析器实现（手动实现）
│   │   │   └── moon.pkg.json
│   │   └── parser/           # 语法分析器
│   │       ├── parser.mbty   # MoonYacc 语法定义
│   │       ├── parser.mbt    # 生成的 Parser 代码（自动生成，已加入 .gitignore）
│   │       └── moon.pkg.json
│   ├── main/                 # 主程序
│   │   ├── main.mbt
│   │   └── moon.pkg.json
│   └── test/                 # 测试文件
│       ├── parser_wbtest.mbt # 解析器测试
│       └── moon.pkg.json
├── moon.mod.json             # MoonBit 项目配置
├── .gitignore                # Git 忽略文件（包含自动生成的文件）
├── LICENSE                   # Apache-2.0 许可证
└── README.md                 # 本文档
```

## 🚀 快速开始

### 前置要求

- [MoonBit CLI](https://www.moonbitlang.com/download/) - 安装 MoonBit 工具链

### 自动生成的文件

本项目使用 MoonYacc 生成部分代码。以下文件是自动生成的，已加入 `.gitignore`：

- `src/lib/parser/parser.mbt` - 由 `parser.mbty` 通过 MoonYacc 生成
- `src/lib/parser/parser.mbt.map.json` - MoonYacc 生成的映射文件

**重要提示：** 不要手动编辑这些自动生成的文件。修改应该针对源文件（`parser.mbty`），然后运行 `moon build` 重新生成。

**注意：** 词法分析器（`src/lib/lexer/lexer.mbt`）是手动实现的，因为 WebSocket 是二进制协议，需要处理字节流和条件逻辑，不适合使用基于正则表达式的词法分析器生成器。

### 安装

```bash
# 克隆仓库
git clone <repository-url>
cd websocket_parser

# 构建项目
moon build
```

### 基本使用

```moonbit
import "@websocket_parser/lib/lexer"
import "@websocket_parser/lib/parser"
import "@websocket_parser/lib/ast"

fn main {
  // 准备 WebSocket 帧字节数组
  let frame_bytes : Array[Byte] = [
    Byte::from_int(0x81),  // FIN=1, Opcode=Text
    Byte::from_int(0x05),  // MASK=0, Payload Length=5
    Byte::from_int(0x48),  // 'H'
    Byte::from_int(0x65),  // 'e'
    Byte::from_int(0x6C),  // 'l'
    Byte::from_int(0x6C),  // 'l'
    Byte::from_int(0x6F)   // 'o'
  ]
  
  // 第一步：词法分析（返回 lexer.Token）
  let lexer_tokens = @lexer.tokenize(frame_bytes)
  
  // 第二步：转换 lexer.Token 到 parser.Token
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
  
  // 第三步：准备 token 读取函数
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
  
  // 第四步：语法分析
  try @parser.websocket_frame(read_token, 0) catch {
    err => {
      println("解析错误：")
      println(err)
    }
  } noraise {
    result => {
      println("解析成功：")
      println(result)  // 输出 AST
    }
  }
}
```

### 运行示例

```bash
# 编译并运行（JavaScript 目标）
moon run --target js src/main

# 编译并运行（WebAssembly 目标）
moon run --target wasm-gc src/main
```

## 🧪 测试

项目包含全面的测试套件，覆盖各种 WebSocket 帧解析场景。

### 运行测试

```bash
# 运行所有测试
moon test

# 运行特定目标的测试
moon test --target wasm-gc
moon test --target js
```

### 测试覆盖

测试文件 `src/test/parser_wbtest.mbt` 包含以下测试用例：

1. **基础帧测试**
   - 简单文本帧
   - 掩码文本帧
   - 二进制帧
   - 关闭帧
   - Ping/Pong 帧

2. **扩展长度测试**
   - 16 位扩展长度
   - 64 位扩展长度

3. **掩码解码测试**
   - 验证掩码数据的正确解码

## 🔧 技术细节

### 词法分析器（Lexer）

词法分析器负责将 WebSocket 帧字节流转换为 Token 流。

**技术实现：**
- 手动实现字节流解析（因为 WebSocket 是二进制协议）
- 识别帧头、扩展长度、掩码键和负载数据
- 支持 7 位、16 位和 64 位负载长度
- 处理条件逻辑（根据前一个字节决定下一步读取什么）
- 支持动态长度数据的解析

**为什么手动实现？**
- WebSocket 是二进制协议，需要处理字节流而非文本
- 需要条件解析逻辑（如：根据第二个字节的值决定读取 2 字节还是 8 字节扩展长度）
- MoonLex 等工具主要设计用于文本解析，不适合二进制协议
- 手动实现可以精确控制解析流程，性能更好
- 避免了 lexer 和 parser 之间的循环依赖问题

**支持的 Token 类型：**

```moonbit
// lexer 模块的 Token 类型
pub enum Token {
  EOF                      // 文件结束
  FIRST_BYTE(Byte)         // 第一个字节：FIN + RSV + Opcode
  SECOND_BYTE(Byte)        // 第二个字节：MASK + Payload Length
  EXTENDED_LENGTH_16(Byte, Byte)  // 16位扩展长度
  EXTENDED_LENGTH_64(Byte, Byte, Byte, Byte, Byte, Byte, Byte, Byte)  // 64位扩展长度
  MASKING_KEY(Byte, Byte, Byte, Byte)  // 掩码键
  PAYLOAD_BYTE(Byte)       // 负载数据字节
}
```

**注意：** parser 模块也有对应的 Token 类型（由 MoonYacc 生成），两者结构相同但类型不同，需要转换后才能使用。

### 语法分析器（Parser）

使用 [MoonYacc](https://github.com/moonbitlang/yacc) 生成的 LR 语法分析器。

**语法规则摘要：**

```
websocket_frame → FIRST_BYTE SECOND_BYTE extended_length_opt masking_key_opt payload_data EOF

extended_length_opt → 
  | EXTENDED_LENGTH_16
  | EXTENDED_LENGTH_64
  | ε

payload_length_value → 
  | SECOND_BYTE extended_length_opt

masking_key_opt → 
  | MASKING_KEY
  | ε

payload_data → 
  | PAYLOAD_BYTE payload_data
  | ε
```

**注意：** `parser.mbt` 文件由 MoonYacc 从 `parser.mbty` 自动生成，已加入 `.gitignore`。

### 抽象语法树（AST）

解析器生成的 AST 使用以下数据结构：

```moonbit
// WebSocket 操作码
pub enum Opcode {
  Continuation  // 0x0
  Text          // 0x1
  Binary        // 0x2
  Close         // 0x8
  Ping          // 0x9
  Pong          // 0xA
}

// WebSocket 帧结构
pub struct Frame {
  fin : Bool           // FIN 位
  rsv1 : Bool          // RSV1 位
  rsv2 : Bool          // RSV2 位
  rsv3 : Bool          // RSV3 位
  opcode : Opcode      // 操作码
  masked : Bool        // MASK 位
  payload_length : Int // 负载长度
  masking_key : Option[Array[Byte]] // 掩码键
  payload : Array[Byte] // 负载数据（已解码）
}
```

## 📚 API 参考

### Lexer API

```moonbit
// 将 WebSocket 帧字节数组 tokenize
// 返回 lexer 模块自己的 Token 类型
pub fn tokenize(input : Array[Byte]) -> Array[(Token, Int, Int)]
```

**参数：**
- `input`: WebSocket 帧字节数组

**返回值：**
- `@lexer.Token` 数组，每个元素是 `(token, start_pos, end_pos)` 三元组
- 注意：返回的是 `@lexer.Token`，需要转换为 `@parser.Token` 才能用于解析器

**Token 转换：**
由于 lexer 和 parser 使用不同的 Token 类型（避免循环依赖），需要在使用前进行转换：

```moonbit
fn convert_token(lex_token : @lexer.Token) -> @parser.Token {
  match lex_token {
    @lexer.EOF => @parser.EOF
    @lexer.FIRST_BYTE(b) => @parser.FIRST_BYTE(b)
    @lexer.SECOND_BYTE(b) => @parser.SECOND_BYTE(b)
    // ... 其他 token 类型的转换
  }
}
```

### Parser API

```moonbit
// 解析 WebSocket 帧
pub fn websocket_frame(
  read_token : () -> (Token, Int, Int),
  start_pos : Int
) -> Result[Frame, ParseError]!
```

**参数：**
- `read_token`: 读取下一个 token 的函数
- `start_pos`: 起始位置（通常为 0）

**返回值：**
- 成功：`Frame` - WebSocket 帧 AST
- 失败：`ParseError` - 解析错误信息

## 🤝 贡献

欢迎贡献！如果你发现 bug 或有改进建议，请：

1. Fork 本仓库
2. 创建你的特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交你的更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 开启一个 Pull Request

### 开发指南

1. **修改语法规则**：编辑 `src/lib/parser/parser.mbty`，然后运行 `moon build` 重新生成 `parser.mbt`
   - 注意：`parser.mbt` 是自动生成的，不要手动编辑
   - 修改 `parser.mbty` 后，运行 `moon build` 会自动重新生成 `parser.mbt`

2. **修改词法分析器**：直接编辑 `src/lib/lexer/lexer.mbt`
   - 词法分析器是手动实现的，可以直接修改
   - 由于 WebSocket 是二进制协议，需要处理字节流和条件逻辑

3. **添加测试**：在 `src/test/parser_wbtest.mbt` 中添加测试用例

4. **重新构建**：`moon build`（会自动运行 MoonYacc）

5. **运行测试**：`moon test`

6. **更新接口**：运行 `moon info && moon fmt` 更新接口并格式化代码

**注意：**
- `src/lib/parser/parser.mbt` 是自动生成的文件，已加入 `.gitignore`
- `src/lib/lexer/lexer.mbt` 是手动实现的源代码文件，可以自由编辑
- 不要手动编辑自动生成的文件，修改应该针对源文件（`parser.mbty`）

## 📄 许可证

本项目采用 Apache-2.0 许可证 - 查看 [LICENSE](LICENSE) 文件了解详情。

## 🙏 致谢

- [MoonBit](https://www.moonbitlang.com/) - 现代化的编程语言
- [MoonYacc](https://github.com/moonbitlang/yacc) - LR 语法分析器生成器

---

**Happy Parsing! 🎉**
