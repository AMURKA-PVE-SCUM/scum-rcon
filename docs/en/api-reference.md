🌐 **Language / Язык:** [Русский](../api-reference.md) · **English** | [← Home (README)](../../README.en.md)

# API Reference

Contract between the SCUM-RCON server and automated clients (bots, panels, `ScumRconApi`). All extensions are backwards-compatible with standard Source RCON text clients.

## Request Switches

Trailing switches are parsed from the **end** of the command line before dispatch:

| Feature | Syntax | Behavior |
| --- | --- | --- |
| JSON output | `json`, `--json`, `format=json` | Returns a JSON object instead of plain text |
| Dry run | `dryrun`, `--dry-run` | Mutating commands report plan without executing |
| Plan | `plan`, `--plan` | Describes execution plan for any command without running it |
| Idempotency key | `key=<opaque>` | Replaying the same mutating request returns the cached first reply (5 min TTL, up to 1024 entries; `ERR:` replies are not cached) |
| Pagination | `offset=N`, `limit=N`, `page=N`, `per_page=N` | Slices long line-oriented replies (`page` is 1-based, default `per_page=50`) |

## Response Formats

### Text Format
Errors start with `ERR: `, followed by `code: <error_code>` and optional `usage: <syntax>`. Paginated replies append `page: <first>-<last> of <total>`.

### JSON Format
Error envelope:
```json
{
  "ok": false,
  "code": "invalid_argument",
  "message": "argument 2 must be a number, got 'abc'",
  "usage": "usage: SetTime <numeric>"
}
```

Success envelope:
```json
{
  "ok": true,
  "total": 120,
  "offset": 0,
  "limit": 50,
  "data": "line 1\nline 2\n..."
}
```

## Error Codes

| `ErrorCode` | Wire code | Meaning |
| --- | --- | --- |
| `None` | `ok` | Success |
| `UnknownCommand` | `unknown_command` | Verb not found |
| `InvalidArgument` | `invalid_argument` | Schema validation or argument parsing failed |
| `NotFound` | `not_found` | Player, base, item, or vehicle not found |
| `Disabled` | `disabled` | Command disabled on dedicated server (client debug) |
| `Busy` | `busy` | Execution lane or DB worker saturated; retry later |
| `Internal` | `internal` | Unexpected failure |
| `Unauthorized` | `unauthorized` | Auth failed or IP banned |
| `RateLimited` | `rate_limited` | Per-connection rate limit exceeded |
| `Unsupported` | `unsupported` | Unsupported in current configuration |

## Command Catalog & Versioning

- `ListCommands json` returns `{ "ok": true, "schema": "<16-hex FNV-1a>", "count": 412, "commands": [...] }`.
- `ApiVersion json` returns protocol version (`"2"`), build string, and schema digest.
- `PollEvents [SinceSeq] json` streams live kernel events (`pvp_kill`, `flag_overtake`, `vehicle_destroyed`, `player_login`, `player_logout`).
