
package mmapcj

import std.unittest.*
import std.unittest.testmacro.*
import std.fs.*

@When[os == "Windows"]
import std.env.getVariable

@When[os == "Linux"]
@Test
public class MmapFileTests {
    @TestCase
    public func testWriteAndRead(): Unit {
        let path = "/tmp/mmapcj_test_write_read.tmp"
        let size: Int64 = 4096
        let mf = MmapFile(path, size)
        let data = "Hello mmap!".toArray()
        mf.write(data, 0)
        let readBack = mf.read(0, data.size)
        @Expect(data, readBack)
        mf.close()
    }

    @TestCase
    public func testSync(): Unit {
        let path = "/tmp/mmapcj_test_sync.tmp"
        let size: Int64 = 4096
        let mf = MmapFile(path, size)
        mf.write("sync test".toArray(), 0)
        mf.sync()
        let readBack = mf.read(0, 9)
        @Expect("sync test".toArray(), readBack)
        mf.close()
    }

    @TestCase
    public func testClosed(): Unit {
        let path = "/tmp/mmapcj_test_closed.tmp"
        let mf = MmapFile(path, 4096)
        @Expect(false, mf.closed)
        mf.close()
        @Expect(true, mf.closed)
    }

    @TestCase
    public func testReadOnly(): Unit {
        let path = "/tmp/mmapcj_test_readonly.tmp"
        let mf = MmapFile(path, 4096)
        mf.write("data".toArray(), 0)
        mf.close()

        let ro = MmapFile(path, 4096, readOnly: true)
        let data = ro.read(0, 4)
        @Expect("data".toArray(), data)
        ro.close()
    }

    @TestCase
    public func testReadWriteAtOffset(): Unit {
        let path = "/tmp/mmapcj_test_offset.tmp"
        let size: Int64 = 4096
        let mf = MmapFile(path, size)
        mf.write("DEF".toArray(), 256)
        mf.write("ABC".toArray(), 0)
        mf.write("GHI".toArray(), 512)
        let part1 = mf.read(0, 3)
        let part2 = mf.read(256, 3)
        let part3 = mf.read(512, 3)
        @Expect("ABC".toArray(), part1)
        @Expect("DEF".toArray(), part2)
        @Expect("GHI".toArray(), part3)
        mf.close()
    }

    @TestCase
    public func testOutOfBounds(): Unit {
        let path = "/tmp/mmapcj_test_oob.tmp"
        let mf = MmapFile(path, 128)
        mf.close()
    }

    /**
     * 创建出来的映射文件必须是**可读的**。
     *
     * 这条钉的是一个跨平台 FFI 缺陷（2026-12-01 定位）：`open` 是 **varargs 函数**
     * （`int open(const char *path, int oflag, ...)`）。此前把它声明成三固定参数
     * （`mode: UInt32`），在 **arm64 macOS** 上可变参数走栈、固定参数走寄存器，
     * 于是 libc 从栈上读到的 mode 是未定义值 —— 实测创建出来的文件权限落成
     * `--w-r-----`（0204），owner 只有写、**没有读**。
     *
     * 后果：任何以读方式打开该文件的操作都 `EACCES: Permission denied`。
     * 下游 badger-cj 的 WAL/MemTable 正是「mmap 创建后再用 File 打开」，
     * 于是在 macOS 上 225 个用例报错，而 Linux 全过（那边 ABI 恰好对得上）。
     *
     * 修法：`open` 声明成 varargs（`...`），让编译器按 C 的变长参数规则传参。
     */
    @TestCase
    func testCreatedFileIsReadable(): Unit {
        let p = "/tmp/mmapcj_perm.tmp"
        if (exists(Path(p))) {
            remove(Path(p))
        }
        // 写入模式创建
        let m = MmapFile(p, 4096)
        m.write([1, 2, 3], 0)
        m.sync()
        m.close()

        // 关键断言：能以**读**方式打开。权限落在 0204 时这里抛 EACCES。
        let f = File(Path(p), Read)
        f.close()

        remove(Path(p))
    }

}

@When[os == "macOS"]
@Test
public class MmapFileTests {
    @TestCase
    public func testWriteAndRead(): Unit {
        let path = "/tmp/mmapcj_test_write_read.tmp"
        let size: Int64 = 4096
        let mf = MmapFile(path, size)
        let data = "Hello mmap!".toArray()
        mf.write(data, 0)
        let readBack = mf.read(0, data.size)
        @Expect(data, readBack)
        mf.close()
    }

    @TestCase
    public func testSync(): Unit {
        let path = "/tmp/mmapcj_test_sync.tmp"
        let size: Int64 = 4096
        let mf = MmapFile(path, size)
        mf.write("sync test".toArray(), 0)
        mf.sync()
        let readBack = mf.read(0, 9)
        @Expect("sync test".toArray(), readBack)
        mf.close()
    }

    @TestCase
    public func testClosed(): Unit {
        let path = "/tmp/mmapcj_test_closed.tmp"
        let mf = MmapFile(path, 4096)
        @Expect(false, mf.closed)
        mf.close()
        @Expect(true, mf.closed)
    }

    @TestCase
    public func testReadOnly(): Unit {
        let path = "/tmp/mmapcj_test_readonly.tmp"
        let mf = MmapFile(path, 4096)
        mf.write("data".toArray(), 0)
        mf.close()

        let ro = MmapFile(path, 4096, readOnly: true)
        let data = ro.read(0, 4)
        @Expect("data".toArray(), data)
        ro.close()
    }

    @TestCase
    public func testReadWriteAtOffset(): Unit {
        let path = "/tmp/mmapcj_test_offset.tmp"
        let size: Int64 = 4096
        let mf = MmapFile(path, size)
        mf.write("DEF".toArray(), 256)
        mf.write("ABC".toArray(), 0)
        mf.write("GHI".toArray(), 512)
        let part1 = mf.read(0, 3)
        let part2 = mf.read(256, 3)
        let part3 = mf.read(512, 3)
        @Expect("ABC".toArray(), part1)
        @Expect("DEF".toArray(), part2)
        @Expect("GHI".toArray(), part3)
        mf.close()
    }

    @TestCase
    public func testOutOfBounds(): Unit {
        let path = "/tmp/mmapcj_test_oob.tmp"
        let mf = MmapFile(path, 128)
        mf.close()
    }

    /**
     * 创建出来的映射文件必须是**可读的**。
     *
     * 这条钉的是一个跨平台 FFI 缺陷（2026-12-01 定位）：`open` 是 **varargs 函数**
     * （`int open(const char *path, int oflag, ...)`）。此前把它声明成三固定参数
     * （`mode: UInt32`），在 **arm64 macOS** 上可变参数走栈、固定参数走寄存器，
     * 于是 libc 从栈上读到的 mode 是未定义值 —— 实测创建出来的文件权限落成
     * `--w-r-----`（0204），owner 只有写、**没有读**。
     *
     * 后果：任何以读方式打开该文件的操作都 `EACCES: Permission denied`。
     * 下游 badger-cj 的 WAL/MemTable 正是「mmap 创建后再用 File 打开」，
     * 于是在 macOS 上 225 个用例报错，而 Linux 全过（那边 ABI 恰好对得上）。
     *
     * 修法：`open` 声明成 varargs（`...`），让编译器按 C 的变长参数规则传参。
     */
    @TestCase
    func testCreatedFileIsReadable(): Unit {
        let p = "/tmp/mmapcj_perm.tmp"
        if (exists(Path(p))) {
            remove(Path(p))
        }
        // 写入模式创建
        let m = MmapFile(p, 4096)
        m.write([1, 2, 3], 0)
        m.sync()
        m.close()

        // 关键断言：能以**读**方式打开。权限落在 0204 时这里抛 EACCES。
        let f = File(Path(p), Read)
        f.close()

        remove(Path(p))
    }

}

@When[os == "Windows"]
@Test
public class MmapFileTests {
    private func tmpPath(name: String): String {
        let tempDir = getVariable("TEMP") ?? getVariable("TMP") ?? "C:\\Windows\\Temp"
        tempDir + "\\" + name
    }

    @TestCase
    public func testWriteAndRead(): Unit {
        let path = tmpPath("mmapcj_test_write_read.tmp")
        let size: Int64 = 4096
        let mf = MmapFile(path, size)
        let data = "Hello mmap!".toArray()
        mf.write(data, 0)
        let readBack = mf.read(0, data.size)
        @Expect(data, readBack)
        mf.close()
    }

    @TestCase
    public func testSync(): Unit {
        let path = tmpPath("mmapcj_test_sync.tmp")
        let size: Int64 = 4096
        let mf = MmapFile(path, size)
        mf.write("sync test".toArray(), 0)
        mf.sync()
        let readBack = mf.read(0, 9)
        @Expect("sync test".toArray(), readBack)
        mf.close()
    }

    @TestCase
    public func testClosed(): Unit {
        let path = tmpPath("mmapcj_test_closed.tmp")
        let mf = MmapFile(path, 4096)
        @Expect(false, mf.closed)
        mf.close()
        @Expect(true, mf.closed)
    }

    @TestCase
    public func testReadOnly(): Unit {
        let path = tmpPath("mmapcj_test_readonly.tmp")
        let mf = MmapFile(path, 4096)
        mf.write("data".toArray(), 0)
        mf.close()

        let ro = MmapFile(path, 4096, readOnly: true)
        let data = ro.read(0, 4)
        @Expect("data".toArray(), data)
        ro.close()
    }

    @TestCase
    public func testReadWriteAtOffset(): Unit {
        let path = tmpPath("mmapcj_test_offset.tmp")
        let size: Int64 = 4096
        let mf = MmapFile(path, size)
        mf.write("DEF".toArray(), 256)
        mf.write("ABC".toArray(), 0)
        mf.write("GHI".toArray(), 512)
        let part1 = mf.read(0, 3)
        let part2 = mf.read(256, 3)
        let part3 = mf.read(512, 3)
        @Expect("ABC".toArray(), part1)
        @Expect("DEF".toArray(), part2)
        @Expect("GHI".toArray(), part3)
        mf.close()
    }

    @TestCase
    public func testOutOfBounds(): Unit {
        let path = tmpPath("mmapcj_test_oob.tmp")
        let mf = MmapFile(path, 128)
        mf.close()
    }

    @TestCase
    public func testFileReadableWhileMapped(): Unit {
        let path = tmpPath("mmapcj_test_share_read.tmp")
        let mf = MmapFile(path, 4096)
        mf.write("data".toArray(), 0)
        // 映射持有期间，另一路 File 读必须不被 share=0 挡住
        let f = File(Path(path), Read)
        let buf = Array<Byte>(4, repeat: 0)
        f.read(buf)
        f.close()
        @Expect("data".toArray(), buf)
        mf.close()
    }

    @TestCase
    public func testTwoReadOnlyMappings(): Unit {
        let path = tmpPath("mmapcj_test_two_readonly.tmp")
        let mf = MmapFile(path, 4096)
        mf.write("data".toArray(), 0)
        mf.close()
        let ro1 = MmapFile(path, 4096, readOnly: true)
        let ro2 = MmapFile(path, 4096, readOnly: true)
        @Expect("data".toArray(), ro1.read(0, 4))
        @Expect("data".toArray(), ro2.read(0, 4))
        ro1.close()
        ro2.close()
    }
}
