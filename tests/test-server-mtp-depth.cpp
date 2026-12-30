#include "../tools/server/server-mtp-depth.h"
#include <cassert>
#include <string>

int main() {
    server_mtp_depth a, b;
    std::string s;
    auto feed = [&](const std::string & part) {
        for (char c : part) { s.push_back(c); a.update(s); }
    };
    feed("Natural language about Python, C++ and SQL.\n");
    assert(a.limit(-1)==1 && a.limit(0)==0);
    feed("  ````python\nprint(123)\n```\n");
    assert(a.limit(-1)==-1 && a.limit(2)==2 && a.limit(0)==0);
    b.update("unrelated answer");
    assert(b.limit(-1)==1);
    feed("````\n日本語の解説\n");
    assert(a.limit(-1)==1);
    feed("~~~sql\nSELECT * FROM t;\n~~~\n");
    assert(a.limit(-1)==1);
    for (const auto * line : {"import csv\n", "SELECT id FROM t;", "fn main() {", "#include <iostream>", "const f = 3;"}) {
        a = {};
        a.update(line);
        assert(a.limit(-1)==-1);
    }
    a.update("hi");
    assert(a.limit(-1)==1);
    a = {};
    a.update("Use `x` in this text.\n今日は晴れ。\n中文 설명");
    assert(a.limit(-1)==1);
}
