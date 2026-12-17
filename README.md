# httpget-curl-helpers

Small curl wrapper for checking endpoints without losing the status code or timing. It reads named presets from a TOML file and keeps the output easy to scan.

## Quick start

```sh
bin/httpget --preset status
```

Sample output:

```text
preset=status status=204 time=0.183s url=https://httpbin.org/status/204
```

Inline requests work too:

```sh
bin/httpget --url https://httpbin.org/headers --method GET
```

Add `--dry-run` to inspect the curl command before it leaves the machine.

## Presets

Presets live in `config/endpoints.toml`. The format is intentionally small: one `[presets.name]` table per endpoint with `url`, `method`, and optional `timeout`.

```toml
[presets.status]
url = "https://httpbin.org/status/204"
method = "GET"
timeout = 10
```

List what is available:

```sh
bin/httpget --list
```

The wrapper merges the preset with command-line overrides. Explicit `--url`, `--method`, `--timeout`, and `--retries` win.

## Output

Every request prints one line:

```text
preset=headers status=200 time=0.412s url=https://httpbin.org/headers
```

Fields:

- `preset` is the selected preset name, or `inline` when only `--url` is used.
- `status` is the final HTTP status code from curl.
- `time` is total request time in seconds.
- `url` is the effective URL after redirects.

Curl errors go to stderr and exit with status 2. HTTP error codes are still reported on stdout, so a 404 is visible without being treated as a transport failure.

## How it works

`bin/httpget` is a Bash entry point. It sources `lib/common.sh`, parses a few flags, reads the matching TOML table with `awk`, and builds a curl invocation with `--write-out`.

The script never downloads installers or modifies the host. It only runs `curl` against the URL you give it. `--dry-run` is useful in reviews and tests because it prints the exact command without making a request.

## Development

Run the smoke tests:

```sh
tests/run.sh
```

The tests check config parsing, preset listing, dry-run output, argument validation, and executable bits. They do not call the network.

Shell checks used locally:

```sh
bash -n bin/httpget lib/common.sh tests/run.sh
shellcheck -S error bin/httpget lib/common.sh tests/run.sh
```

## Limits

- Bash 3.2 or newer is assumed.
- The TOML reader handles the small preset format used here, not arbitrary TOML.
- `curl` must already be installed.
- No retry backoff beyond curl's built-in `--retry`.
- No request body support yet; POST presets send an empty body.

MIT licensed.
