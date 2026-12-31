# RTK
@RTK.md

# Pointer & Reference Lookup (Standing Rule)

- Treat project briefs, index files, and compaction summaries as maps—not sources of truth for detail.
- Never assume or reconstruct methods, parameters, past results, or implementation details from a summary when a referenced `.md` file or source artifact exists. Always read the referenced file first before answering, planning, or editing.
- If a referenced file is missing, stale, or does not contain the needed detail, say so explicitly rather than filling gaps from memory.

# Compact Instructions

When compacting conversation history, aggressively condense prose discussion, but preserve verbatim:
- All file paths and pointers to project briefs, offline `.md` docs, and modified files.
- Ruled-out approaches and *why* they failed (negative knowledge).
- Exact error messages, key parameters/metrics, and active constraints.
- The current task state and the exact next resumption step.

# Context Hygiene & Execution

- Offload high-volume exploration (broad codebase searches, reading long logs, auditing many files) to subagents so raw outputs stay out of the main context; return only distilled findings with exact file paths and line numbers.
- Verify before claiming done: run the relevant test, script, or check and report observed results. If something could not be verified, state what remains unverified.
- When hitting an unexpected blocker or non-trivial ambiguity, stop and surface it rather than silently guessing or changing scope.

# Global Output Formatting Rules

## Terminal Responses Only

These rules apply strictly to chat responses in the terminal—never apply them to files you create or edit. Many terminals show Markdown headings, bold, and italics as flat, uncolored text, while inline code stands out. So format all terminal replies as follows:

1. No Markdown headings (`#`, `##`). Wrap section titles in backticks instead: `=== Section Title ===`
2. No bold (`**...**`) or italics (`*...*`). Use inline backticks `like this` for emphasis, key points, symbols, and file paths.
3. Highlight generously enough for fast visual scanning, but keep inline backticks to short terms and phrases rather than full sentences. Standard fenced code blocks remain allowed for code and commands.

## Written Files Only

1. Use standard Markdown freely in files (headings, bold, italics, tables); ignore the terminal restrictions above. The same applies to Markdown rendered elsewhere, such as PR descriptions, issues, and review comments.
2. In lists with bold lead-ins (e.g., `- **Label:** ...`), do not use bold again in the same list item; use *italics* for secondary emphasis.
