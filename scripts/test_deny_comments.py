import unittest

from deny_comments import comment_lines


class CommentLines(unittest.TestCase):
    def assert_comments(self, extension: str, source: str, lines: list[int]) -> None:
        self.assertEqual(comment_lines(source, extension), lines, source)

    def test_wgsl_line_and_block_comments_are_found(self):
        self.assert_comments(".wgsl", "let a = 1.0 / 2.0;\nlet b = a; // half\n/* c */\n", [2, 3])

    def test_a_wgsl_include_is_not_a_comment(self):
        self.assert_comments(".wgsl", '#include "shared//light.wgsl"\nfn f() {}\n', [])

    def test_luau_comments_are_found_outside_strings(self):
        self.assert_comments(".luau", 'local a = "--"\nlocal b = 1 -- one\n--[[ c ]]\n', [2, 3])

    def test_a_luau_long_string_may_hold_dashes_and_quotes(self):
        self.assert_comments(".luau", 'local a = [=[ " -- ]] ]=]\nlocal b = `--{a}`\n', [])

    def test_a_luau_directive_is_not_a_comment(self):
        self.assert_comments(".luau", "--!strict\nreturn {}\n", [])

    def test_a_luau_comment_that_only_looks_like_a_directive_is_found(self):
        self.assert_comments(".luau", "--!because\n--!strict -- c\nlocal a = 1 --!strict\n", [1, 2, 3])

    def test_a_luau_negated_operand_is_not_a_comment(self):
        self.assert_comments(".luau", "return a - -b\n", [])

    def test_toml_comments_are_found_outside_strings(self):
        source = "a = \"#\"\nb = '\\'\nc = \"\"\"\n# text\n\"\"\"\nd = 1 # one\n"
        self.assert_comments(".toml", source, [6])

    def test_shell_comments_are_found_outside_strings_and_words(self):
        source = "#!/usr/bin/env bash\necho \"$#\" '# no' ${a#b} \\# x#y\nls # list\n(#sub\n"
        self.assert_comments(".sh", source, [3, 4])

    def test_a_shell_heredoc_is_text(self):
        self.assert_comments(".sh", "cat <<'END'\nit's # text\nEND\nls # list\n", [4])

    def test_python_comments_are_found_outside_strings(self):
        self.assert_comments(".py", "#!/usr/bin/env python3\na = '# no'\nb = 1  # one\n", [3])

    def test_a_shebang_counts_only_on_the_first_line(self):
        self.assert_comments(".sh", "ls\n#!/bin/sh\n", [2])


if __name__ == "__main__":
    unittest.main()
