# mmap-cj

跨平台内存映射文件库，支持 Linux、macOS、Windows。

## 功能

- 跨平台 API（`@When` 条件编译按目标平台择一编译平台实现）
- 内存映射文件读写
- 数据同步到磁盘（msync/FlushViewOfFile）
- 自动资源管理

## 构建

```shell
cjpm build                                  # 按宿主平台自动选择实现

# 交叉编译（需本机装有对应 target 的 modules）
cjpm build --target=x86_64-pc-windows-gnu
```

## 使用

```cangjie
import mmapcj.MmapFile

let mmapFile = MmapFile("/path/to/file", 1024 * 1024)

mmapFile.write("Hello World".toArray(), 0)
mmapFile.sync()

let data = mmapFile.read(0, 11)
println(String.fromUtf8(data))

mmapFile.close()
```

## API

| 方法 | 说明 |
|------|------|
| `init(path, size, readOnly!)` | 创建/打开映射文件 |
| `write(data, offset)` | 写入数据 |
| `read(offset, len)` | 读取数据 |
| `sync()` | 同步到磁盘 |
| `close()` | 关闭映射 |
| `size` | 映射大小 |
| `path` | 文件路径 |
| `closed` | 是否已关闭 |

## 平台实现

| 平台 | API |
|------|-----|
| Linux | mmap/munmap/msync |
| macOS | mmap/munmap/msync |
| Windows | CreateFileW/CreateFileMappingW/FlushViewOfFile |

## 测试

```shell
cjpm test                                   # 按宿主平台自动选择实现

# 三平台真机验证由 GitHub Actions 完成：
#   macOS  → macos-14（Apple Silicon；仓颉正式版无 darwin-x64 构建）
#   Windows→ windows-latest
```

## 项目结构

```
mmap-cj/
├── cjpm.toml
├── src/
│   ├── mmap.cj          包声明与 MmapException
│   ├── mmap_linux.cj    Linux 实现（mmap/munmap/msync）
│   ├── mmap_darwin.cj   macOS 实现
│   ├── mmap_windows.cj  Windows 实现（UTF-16 路径）
│   └── mmap_test.cj     单元测试（按平台 @When 择一）
```

## 许可证

Apache-2.0