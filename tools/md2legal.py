import os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
LABEL = re.compile(r"^(\d+\.\s*[^.。:：]{1,70}[.。])\s*(.*)$", re.S)


def parse(path):
    text = open(path, encoding="utf-8").read().replace("\r\n", "\n")
    out = []
    for block in re.split(r"\n\s*\n", text.strip()):
        block = block.strip()
        if not block or block == "---":
            continue
        if block.startswith("# "):
            for line in block.splitlines():
                if line.startswith("# "):
                    out.append((line[2:].strip(), "", True))
            continue
        lines = [("• " + x[2:].strip()) if x.startswith("- ") else x.strip() for x in block.splitlines()]
        block = "\n".join(lines)
        m = LABEL.match(block)
        if m:
            out.append((m.group(1).strip(), m.group(2).strip(), False))
        else:
            out.append(("", block, False))
    return out


def main():
    d = os.path.join(ROOT, "legal")
    lines = ["const Map<String, List<(String, String, bool)>> legalData = {"]
    for f in sorted(os.listdir(d)):
        if not f.endswith(".md"):
            continue
        lines.append("  '%s': [" % f[:-3])
        for t, b, h in parse(os.path.join(d, f)):
            lines.append("    (r'''%s''', r'''%s''', %s)," % (t, b, "true" if h else "false"))
        lines.append("  ],")
    lines.append("};")
    open(os.path.join(ROOT, "lib", "utils", "LegalData.utils.dart"), "w", encoding="utf-8").write("\n".join(lines) + "\n")


if __name__ == "__main__":
    sys.exit(main())
