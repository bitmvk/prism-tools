import io
import re
import subprocess
import sys
import tokenize
from collections.abc import Callable, Iterator
from pathlib import Path

COMMENT = "comment"
SHEBANG = "#!"


def outside_strings(strings: str, comment: str) -> Callable[[str], Iterator[int]]:
    token = re.compile(f"{strings}|(?P<{COMMENT}>{comment})", re.S | re.M)

    def comment_offsets(source: str) -> Iterator[int]:
        return (m.start() for m in token.finditer(source) if m.group(COMMENT) is not None)

    return lambda source: (source.count("\n", 0, at) + 1 for at in comment_offsets(source))


def python_comment_lines(source: str) -> Iterator[int]:
    tokens = tokenize.generate_tokens(io.StringIO(source).readline)
    return (t.start[0] for t in tokens if t.type == tokenize.COMMENT)


ONE_LINE_STRINGS = r""""(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'"""
INCLUDE_LINE = r'^\s*#include[^\n]*?"[^"\n]*"'
LUAU_LONG_STRING = r"(?<!--)\[(?P<level>=*)\[.*?\](?P=level)\]"
LUAU_INTERPOLATED_STRING = r"`(?:\\.|[^`\\])*`"
LUAU_DIRECTIVE_LINE = r"^--!(?:strict|nonstrict|nocheck|native|optimize [0-2])$"
TOML_MULTILINE_STRINGS = r'"""(?:\\.|[^\\])*?"""|\'\'\'.*?\'\'\''
TOML_LITERAL_STRING = r"'[^'\n]*'"
TOML_BASIC_STRING = r'"(?:\\.|[^"\\\n])*"'
SHELL_HEREDOC = r"<<-?\s*(?P<quote>['\"]?)(?P<end>\w+)(?P=quote)[^\n]*\n.*?^\t*(?P=end)$"
SHELL_STRINGS = r"""\\.|'[^']*'|"(?:\\.|[^"\\])*\""""
SHELL_COMMENT_AT_WORD_START = r"(?<![^\s;&|()])#"

COMMENT_LINES_BY_EXTENSION = {
    ".wgsl": outside_strings(INCLUDE_LINE, r"//|/\*"),
    ".luau": outside_strings(
        f"{LUAU_DIRECTIVE_LINE}|{LUAU_LONG_STRING}|{ONE_LINE_STRINGS}|{LUAU_INTERPOLATED_STRING}",
        "--",
    ),
    ".toml": outside_strings(f"{TOML_MULTILINE_STRINGS}|{TOML_BASIC_STRING}|{TOML_LITERAL_STRING}", "#"),
    ".sh": outside_strings(f"{SHELL_HEREDOC}|{SHELL_STRINGS}", SHELL_COMMENT_AT_WORD_START),
    ".py": python_comment_lines,
}


def comment_lines(source: str, extension: str) -> list[int]:
    has_shebang = source.startswith(SHEBANG)
    lines = COMMENT_LINES_BY_EXTENSION[extension](source)
    return sorted({line for line in lines if not (has_shebang and line == 1)})


def checked_files(repo: Path) -> list[Path]:
    listed = subprocess.run(
        ["git", "-C", repo, "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
        check=True,
        capture_output=True,
        text=True,
    ).stdout.split("\0")
    files = (repo / name for name in listed if name)
    return [f for f in files if f.suffix in COMMENT_LINES_BY_EXTENSION and f.is_file()]


def main() -> None:
    repo = Path(__file__).resolve().parent.parent
    files = checked_files(repo)
    found = [
        f"{file.relative_to(repo)}:{line}: comment"
        for file in files
        for line in comment_lines(file.read_text(), file.suffix)
    ]
    if found:
        sys.exit("\n".join([*found, "Comments are not allowed: say it with names and structure (see AGENTS.md)."]))
    print(f"no comments in {len(files)} files")


if __name__ == "__main__":
    main()
